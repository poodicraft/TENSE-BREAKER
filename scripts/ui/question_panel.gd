class_name QuestionPanel
extends Control
## The grammar challenge window. Usage:
##   var panel := QuestionPanel.new(); layer.add_child(panel)
##   var ok: bool = await panel.run(question, {"title": "GRAMMAR GATE", "time": 20.0, "xp": 20})

signal _answered
signal _continued

var q: Dictionary
var opts: Dictionary
var result := false
var answer_time := 0.0
var timed_out := false

var _buttons: Array[Button] = []
var _panel: PanelContainer
var _timer_bar: ProgressBar
var _timer_label: Label
var _time_left := 0.0
var _time_total := 0.0
var _done := false
var _input_delay := 0.3
var _hint_used := false
var _hint_label: Label
var _feedback: VBoxContainer
var _continue: Button
var _last_tick := -1
var _elapsed := 0.0
var _shake_x := 0.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func run(question: Dictionary, options: Dictionary) -> bool:
	q = question
	opts = options
	if q.is_empty():
		queue_free()
		return true
	_build()
	_center_panel()
	_panel.scale = Vector2(0.7, 0.7)
	_panel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.15)
	Audio.sfx("pause")
	await _answered
	await _continued
	var tw2 := create_tween()
	tw2.tween_property(_panel, "modulate:a", 0.0, 0.12)
	tw2.parallel().tween_property(self, "modulate:a", 0.0, 0.15)
	await tw2.finished
	queue_free()
	return result


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.08, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(540, 0)
	add_child(_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_panel.add_child(vb)

	# header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	vb.add_child(header)
	var badge := PanelContainer.new()
	var col := Questions.tense_color(q["tense"])
	var sb := UITheme.flat(col.darkened(0.35), col, 1)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 3
	sb.content_margin_bottom = 2
	badge.add_theme_stylebox_override("panel", sb)
	var bl := Label.new()
	bl.text = Questions.tense_name(q["tense"]).to_upper()
	bl.add_theme_font_override("font", UITheme.bold())
	bl.add_theme_font_size_override("font_size", 10)
	badge.add_child(bl)
	header.add_child(badge)
	var title := Label.new()
	title.text = opts.get("title", "GRAMMAR CHALLENGE")
	title.add_theme_font_override("font", UITheme.bold())
	title.add_theme_font_size_override("font_size", 10)
	title.add_theme_color_override("font_color", UITheme.COL_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(title)
	var diff := HBoxContainer.new()
	diff.add_theme_constant_override("separation", 0)
	diff.tooltip_text = "Difficulty"
	for k in 3:
		var star := TextureRect.new()
		star.texture = load("res://assets/ui/icon_star.png")
		star.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		star.modulate = Color.WHITE if k < int(q.get("difficulty", 1)) else Color(0.3, 0.3, 0.4, 0.6)
		diff.add_child(star)
	header.add_child(diff)

	var type_l := Label.new()
	type_l.text = q["type_label"]
	type_l.theme_type_variation = "SmallLabel"
	type_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(type_l)

	var prompt := RichTextLabel.new()
	prompt.bbcode_enabled = true
	prompt.fit_content = true
	prompt.scroll_active = false
	prompt.custom_minimum_size = Vector2(500, 0)
	prompt.add_theme_font_size_override("normal_font_size", 19)
	prompt.add_theme_font_size_override("bold_font_size", 19)
	prompt.text = "[center]" + _format_prompt() + "[/center]"
	vb.add_child(prompt)

	# timer
	var limit := float(opts.get("time", 0.0))
	if limit > 0.0:
		if bool(Game.setting("relaxed_timer")):
			limit *= 1.5
		limit += 5.0 * Game.upgrade_level("time")
		_time_left = limit
		_time_total = limit
		var th := HBoxContainer.new()
		vb.add_child(th)
		var icon := TextureRect.new()
		icon.texture = load("res://assets/ui/icon_clock.png")
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		th.add_child(icon)
		_timer_bar = ProgressBar.new()
		_timer_bar.show_percentage = false
		_timer_bar.custom_minimum_size = Vector2(0, 8)
		_timer_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_timer_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_timer_bar.max_value = limit
		_timer_bar.value = limit
		th.add_child(_timer_bar)
		_timer_label = Label.new()
		_timer_label.custom_minimum_size = Vector2(34, 0)
		_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		th.add_child(_timer_label)

	# answers
	var long := false
	for o in q["options"]:
		if String(o).length() > 18:
			long = true
	var grid := GridContainer.new()
	grid.columns = 1 if long else 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	vb.add_child(grid)
	for i in q["options"].size():
		var b := Button.new()
		b.text = "%d   %s" % [i + 1, q["options"][i]]
		b.custom_minimum_size = Vector2(508 if long else 250, 26)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 15)
		b.clip_text = false
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(_choose.bind(i))
		b.mouse_entered.connect(func(): if not _done and not b.disabled: b.grab_focus())
		grid.add_child(b)
		_buttons.append(b)
	if grid.columns == 2:
		_buttons[0].focus_neighbor_bottom = _buttons[2].get_path()

	# footer
	var foot := HBoxContainer.new()
	vb.add_child(foot)
	var help := Label.new()
	help.text = "Tap an answer" if Game.touch_mode else "Press 1-4 or click an answer"
	help.theme_type_variation = "SmallLabel"
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(help)
	_hint_label = Label.new()
	_hint_label.theme_type_variation = "SmallLabel"
	# the hint can also be clicked or tapped
	_hint_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_hint_label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_hint_label.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
				and not _done and _input_delay <= 0.0:
			_hint_label.accept_event()
			_use_hint())
	foot.add_child(_hint_label)
	_update_hint_label()

	# feedback (hidden until answered)
	_feedback = VBoxContainer.new()
	_feedback.visible = false
	_feedback.add_theme_constant_override("separation", 4)
	vb.add_child(_feedback)
	_buttons[0].grab_focus()


func _format_prompt() -> String:
	var p: String = q["prompt"]
	match q["type"]:
		"fix":
			return "Which sentence fixes the mistake?\n[color=#ff8a9a]\"%s\"[/color]" % p
		"ask":
			return "Which question gets this answer?\n[color=#7ff0b0]\"%s\"[/color]" % p
		"order":
			return "Put the words in the right order:\n[color=#7fd4ff]%s[/color]" % p
	# a second line is the reply to the question (Wh- and Yes / No questions)
	var parts := p.split("\n", true, 1)
	var text := parts[0].replace("___", "[color=#ffd23f]_____[/color]")
	if parts.size() > 1:
		var reply := parts[1].replace("___", "[color=#ffd23f]_____[/color]")
		text += "\n[font_size=16][color=#7ff0b0]- %s[/color][/font_size]" % reply
	return text


func _update_hint_label() -> void:
	var n := int(Game.data["hint_tokens"])
	if _hint_used:
		_hint_label.text = "Hint used"
	elif n > 0:
		_hint_label.text = ("Hint (%d left)" if Game.touch_mode else "[H] Hint (%d left)") % n
	else:
		_hint_label.text = "No hints left"
	var can := not _hint_used and n > 0
	_hint_label.add_theme_color_override("font_color", UITheme.COL_GOLD if can else UITheme.COL_MUTED)


func _center_panel() -> void:
	if _panel == null:
		return
	var vp := get_viewport_rect().size
	_panel.size = _panel.get_combined_minimum_size()
	_panel.position = ((vp - _panel.size) / 2.0).round()
	_panel.position.y = maxf(_panel.position.y, 4.0)
	_panel.position.x += _shake_x
	_panel.pivot_offset = _panel.size / 2.0


func _process(delta: float) -> void:
	_center_panel()
	_input_delay -= delta
	if _done:
		return
	_elapsed += delta
	if _time_total > 0.0:
		_time_left -= delta
		_timer_bar.value = _time_left
		_timer_label.text = "%ds" % ceili(maxf(0.0, _time_left))
		var frac := _time_left / _time_total
		var fill := UITheme.flat(UITheme.COL_GOOD if frac > 0.5 else (UITheme.COL_GOLD if frac > 0.25 else UITheme.COL_BAD), Color("1a1423"), 1)
		_timer_bar.add_theme_stylebox_override("fill", fill)
		var sec := ceili(_time_left)
		if sec <= 5 and sec != _last_tick and sec > 0:
			_last_tick = sec
			Audio.sfx("tick")
		if _time_left <= 0.0:
			timed_out = true
			_choose(-1)


func _input(event: InputEvent) -> void:
	if _done:
		if _continue and _input_delay <= 0.0 and (event.is_action_pressed("ui_accept") or event.is_action_pressed("jump") or event.is_action_pressed("interact")):
			get_viewport().set_input_as_handled()
			_continue.emit_signal("pressed")
		return
	if _input_delay > 0.0:
		if event is InputEventKey or event is InputEventMouseButton:
			get_viewport().set_input_as_handled()
		return
	for i in 4:
		if event.is_action_pressed("answer_%d" % (i + 1)) and i < _buttons.size() and not _buttons[i].disabled:
			get_viewport().set_input_as_handled()
			_choose(i)
			return
	if event.is_action_pressed("hint"):
		get_viewport().set_input_as_handled()
		_use_hint()


func _use_hint() -> void:
	if _hint_used or int(Game.data["hint_tokens"]) <= 0:
		Audio.sfx("denied")
		return
	_hint_used = true
	Game.data["hint_tokens"] = int(Game.data["hint_tokens"]) - 1
	var wrong := []
	for i in _buttons.size():
		if i != q["correct"]:
			wrong.append(i)
	wrong.shuffle()
	for k in 2:
		var b := _buttons[wrong[k]]
		b.disabled = true
		b.modulate.a = 0.35
	if _buttons[q["correct"]]:
		_buttons[q["correct"]].grab_focus()
	Audio.sfx("confirm")
	_update_hint_label()


func _choose(i: int) -> void:
	if _done or (_input_delay > 0.0 and i >= 0):
		return
	_done = true
	answer_time = _elapsed
	result = i == int(q["correct"])
	for b in _buttons:
		b.disabled = true
		b.focus_mode = Control.FOCUS_NONE
	var good := _buttons[int(q["correct"])]
	good.theme_type_variation = "CorrectButton"
	good.modulate.a = 1.0
	if i >= 0 and not result:
		_buttons[i].theme_type_variation = "WrongButton"
		_buttons[i].modulate.a = 1.0
	_show_feedback()
	_answered.emit()


func _show_feedback() -> void:
	_feedback.visible = true
	var head := Label.new()
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_override("font", UITheme.title_font())
	head.add_theme_font_size_override("font_size", 16)
	head.add_theme_color_override("font_outline_color", Color("1a1423"))
	head.add_theme_constant_override("outline_size", 4)
	_feedback.add_child(head)
	if result:
		Audio.sfx("correct")
		var lines := ["CORRECT!", "GREAT JOB!", "EXCELLENT!", "PERFECT!", "WELL DONE!"]
		head.text = lines.pick_random()
		head.add_theme_color_override("font_color", UITheme.COL_GOOD)
		var xp := int(opts.get("xp", 0))
		var sub := Label.new()
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.text = opts.get("success_text", "+%d XP" % xp if xp > 0 else "")
		if Game.streak >= 2:
			sub.text += "   Streak x%d!" % (Game.streak + 1)
		sub.add_theme_color_override("font_color", UITheme.COL_GOLD)
		_feedback.add_child(sub)
		_panel_pulse(Color(0.6, 1.0, 0.7))
	else:
		Audio.sfx("wrong")
		head.text = "TIME'S UP!" if timed_out else "NOT QUITE..."
		head.add_theme_color_override("font_color", UITheme.COL_BAD)
		var ans := RichTextLabel.new()
		ans.bbcode_enabled = true
		ans.fit_content = true
		ans.scroll_active = false
		ans.add_theme_font_size_override("normal_font_size", 14)
		ans.text = "[center]Correct answer: [color=#5effa0]%s[/color]\n[color=#c9c3ef]%s[/color][/center]" % [q["answer"], q["explain"]]
		_feedback.add_child(ans)
		_shake_panel()
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_feedback.add_child(hb)
	_continue = Button.new()
	_continue.text = "Continue"
	_continue.custom_minimum_size = Vector2(140, 22)
	_continue.pressed.connect(_on_continue)
	hb.add_child(_continue)
	_continue.grab_focus()
	_input_delay = 0.45 if result else 0.8
	if result:
		get_tree().create_timer(1.6, true).timeout.connect(_on_continue)


func _on_continue() -> void:
	if _continue == null or not is_instance_valid(_continue) or _continue.disabled:
		return
	if _input_delay > 0.0 and not result:
		return
	_continue.disabled = true
	Audio.sfx("confirm")
	_continued.emit()


func _panel_pulse(c: Color) -> void:
	var tw := create_tween()
	tw.tween_property(_panel, "modulate", c, 0.1)
	tw.tween_property(_panel, "modulate", Color.WHITE, 0.25)


func _shake_panel() -> void:
	var tw := create_tween()
	for k in 6:
		tw.tween_property(self, "_shake_x", 4.0 if k % 2 == 0 else -4.0, 0.04)
	tw.tween_property(self, "_shake_x", 0.0, 0.04)
