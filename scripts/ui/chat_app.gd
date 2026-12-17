class_name ChatApp
extends Control
## TimeTalk, the group chat on Tempo's computer. Friends post messages and
## at every choice the player picks the reply that follows the world's tense
## rules. A wrong pick gets a private tip from GrammarBot and another try.
## Emits `finished` with {"completed": bool, "first_try": int, "total": int}.

signal finished(result: Dictionary)
signal _picked

const C_TITLE := Color("0f0d22")
const C_SERVERS := Color("16142b")
const C_CHANNELS := Color("1f1c3b")
const C_MAIN := Color("27244a")
const C_INPUT := Color("332f5e")
const C_ACCENT := Color("7c6cff")
const C_LINE := Color("1a1734")
const TENSE_COLORS := {
	"present_simple": Color("3f8cff"), "present_progressive": Color("ff2bd6"),
	"past_simple": Color("ffb347"), "future_simple": Color("b46cff"),
}
const TENSE_NAMES := {
	"present_simple": "Present Simple", "present_progressive": "Present Progressive",
	"past_simple": "Past Simple", "future_simple": "Future Simple",
}

var world := 1
var chat: Dictionary = {}
var friends: Dictionary = {}

var _steps: Array = []
var _msg_list: VBoxContainer
var _scroll: ScrollContainer
var _typing: Label
var _bottom: Control            # the area under the messages (input / choice / summary)
var _last_sender := ""
var _last_text_box: VBoxContainer
var _minutes := 0
var _msg_count := 0
var _skip := false
var _running := false
var _modal: Control = null
# current choice
var _choice: Dictionary = {}
var _opts: Array = []
var _buttons: Array[Button] = []
var _tries := 0
var _hint_used := false
var _hint_label: Label
var _first_try := 0
var _total := 0
var _done := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	chat = Questions.chats.get(str(world), {})
	friends = Questions.chat_friends
	_steps = chat.get("steps", [])
	_build()
	_run()


# ================================================================== layout
func _rect(parent: Control, color: Color, pos: Vector2, sz: Vector2) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.position = pos
	r.size = sz
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _round(color: Color, radius: int, border := Color.TRANSPARENT, bw := 0) -> StyleBoxFlat:
	var sb := UITheme.flat(color, border, bw)
	sb.set_corner_radius_all(radius)
	return sb


func _build() -> void:
	_rect(self, C_MAIN, Vector2.ZERO, Vector2(640, 360))
	# window title bar
	_rect(self, C_TITLE, Vector2.ZERO, Vector2(640, 14))
	var ic := TextureRect.new()
	ic.texture = load("res://assets/home/app_icon.png")
	ic.position = Vector2(4, 1)
	ic.scale = Vector2(0.75, 0.75)
	add_child(ic)
	var tl := UITheme.label("TimeTalk", 11, UITheme.COL_MUTED)
	tl.position = Vector2(20, -1)
	add_child(tl)
	var wb := UITheme.label("_     []", 11, UITheme.COL_MUTED)
	wb.position = Vector2(588, -1)
	add_child(wb)
	# the window's close button logs off, like Esc
	var xb := UITheme.label("x", 11, UITheme.COL_MUTED)
	xb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xb.position = Vector2(620, -1)
	xb.size = Vector2(20, 14)
	xb.mouse_filter = Control.MOUSE_FILTER_STOP
	xb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	xb.mouse_entered.connect(func(): xb.add_theme_color_override("font_color", Color("ff6b81")))
	xb.mouse_exited.connect(func(): xb.add_theme_color_override("font_color", UITheme.COL_MUTED))
	xb.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			xb.accept_event()
			_close_pressed())
	add_child(xb)
	_build_servers()
	_build_channels()
	_build_main()


func _build_servers() -> void:
	_rect(self, C_SERVERS, Vector2(0, 14), Vector2(36, 346))
	var items := [["app", C_ACCENT], ["TS", Color("ffd23f")], ["SC", Color("3fbf6a")], ["AR", Color("ff6f91")], ["+", Color("3a3570")]]
	for k in items.size():
		var y := 22 + k * 32 + (6 if k > 0 else 0)
		var p := Panel.new()
		p.position = Vector2(5, y)
		p.size = Vector2(26, 26)
		var active: bool = items[k][0] == "TS"
		p.add_theme_stylebox_override("panel", _round(items[k][1] if k != 4 else Color("2a2650"), 8 if active else 13))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(p)
		if k == 0:
			var t := TextureRect.new()
			t.texture = load("res://assets/home/app_icon.png")
			t.position = Vector2(5, 5)
			p.add_child(t)
		else:
			var l := UITheme.label(items[k][0], 12, Color("1a1423") if k != 4 else Color("5effa0"))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.size = Vector2(26, 26)
			p.add_child(l)
		if active:
			_rect(self, Color.WHITE, Vector2(0, y + 5), Vector2(3, 16))
		if k == 0:
			_rect(self, Color("3a3570"), Vector2(9, y + 31), Vector2(18, 2))


func _build_channels() -> void:
	_rect(self, C_CHANNELS, Vector2(36, 14), Vector2(116, 346))
	_rect(self, C_LINE, Vector2(36, 38), Vector2(116, 1))
	var sn := UITheme.label("Tempo's Squad", 13, UITheme.COL_TEXT)
	sn.position = Vector2(44, 17)
	add_child(sn)
	var cap := UITheme.label("TEXT CHANNELS", 9, UITheme.COL_MUTED)
	cap.position = Vector2(42, 44)
	add_child(cap)
	var channels := ["general", "gaming", "homework-help", "party-planning", "art-corner"]
	var cur := String(chat.get("channel", "general"))
	var y := 58
	for c in channels:
		if c == cur:
			var hl := Panel.new()
			hl.position = Vector2(40, y - 1)
			hl.size = Vector2(108, 16)
			hl.add_theme_stylebox_override("panel", _round(Color("3a3570"), 3))
			hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(hl)
		var l := UITheme.label("# " + c, 12, UITheme.COL_TEXT if c == cur else Color("8a84b8"))
		l.position = Vector2(44, y - 2)
		add_child(l)
		y += 18
	var vc := UITheme.label("VOICE", 9, UITheme.COL_MUTED)
	vc.position = Vector2(42, y + 6)
	add_child(vc)
	var lounge := UITheme.label("( ) Lounge", 12, Color("8a84b8"))
	lounge.position = Vector2(44, y + 18)
	add_child(lounge)
	# friends online
	var oc := UITheme.label("ONLINE - 5", 9, UITheme.COL_MUTED)
	oc.position = Vector2(42, 214)
	add_child(oc)
	var yy := 228
	for id in ["mia", "leo", "zoe", "max"]:
		var av := TextureRect.new()
		av.texture = load("res://assets/home/avatar_%s.png" % id)
		av.position = Vector2(42, yy)
		add_child(av)
		_rect(self, UITheme.COL_GOOD, Vector2(54, yy + 12), Vector2(4, 4))
		var nm := UITheme.label(String(friends.get(id, {}).get("name", id)), 12, Color(String(friends.get(id, {}).get("color", "#ffffff"))))
		nm.position = Vector2(62, yy - 4)
		add_child(nm)
		var st := UITheme.label(String(friends.get(id, {}).get("status", "")), 8, UITheme.COL_MUTED)
		st.clip_text = true
		st.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		add_child(st)
		st.position = Vector2(62, yy + 11)
		st.size = Vector2(86, 10)
		yy += 25
	# own user panel
	_rect(self, Color("1a1734"), Vector2(36, 334), Vector2(116, 26))
	var me := TextureRect.new()
	me.texture = _player_avatar()
	me.position = Vector2(42, 339)
	add_child(me)
	_rect(self, UITheme.COL_GOOD, Vector2(54, 351), Vector2(4, 4))
	var mn := UITheme.label("Tempo", 12, UITheme.COL_GOLD)
	mn.position = Vector2(62, 332)
	add_child(mn)
	var ms := UITheme.label("Online", 8, UITheme.COL_MUTED)
	ms.position = Vector2(62, 348)
	add_child(ms)


func _build_main() -> void:
	var col := VBoxContainer.new()
	col.position = Vector2(152, 14)
	col.size = Vector2(488, 346)
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	# channel header
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", _box(C_MAIN, Vector4(8, 4, 8, 4), C_LINE))
	head.custom_minimum_size = Vector2(0, 24)
	col.add_child(head)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	head.add_child(hb)
	hb.add_child(UITheme.label("# " + String(chat.get("channel", "general")), 14, UITheme.COL_TEXT))
	var sep := UITheme.label("|", 12, Color("4a4580"))
	hb.add_child(sep)
	var topic := UITheme.label(String(chat.get("topic", "")), 11, UITheme.COL_MUTED)
	topic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topic.clip_text = true
	topic.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(topic)
	var tense := String(chat.get("tense", "mixed"))
	var chip := UITheme.label(TENSE_NAMES.get(tense, "All four tenses"), 10, Color("120f26"))
	chip.add_theme_stylebox_override("normal", _round(TENSE_COLORS.get(tense, UITheme.COL_GOLD), 3))
	chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(chip)
	# messages
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 6 if side != "right" else 10)
	_scroll.add_child(pad)
	_msg_list = VBoxContainer.new()
	_msg_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_msg_list.add_theme_constant_override("separation", 6)
	pad.add_child(_msg_list)
	_add_welcome()
	# "... is typing" line
	_typing = UITheme.label("", 10, UITheme.COL_MUTED)
	_typing.custom_minimum_size = Vector2(0, 13)
	var tm := MarginContainer.new()
	tm.add_theme_constant_override("margin_left", 10)
	tm.add_child(_typing)
	col.add_child(tm)
	# bottom area
	_bottom = MarginContainer.new()
	for side in ["left", "right", "bottom"]:
		_bottom.add_theme_constant_override("margin_" + side, 8)
	col.add_child(_bottom)
	_show_input()


func _box(bg: Color, margins: Vector4, bottom_line := Color.TRANSPARENT) -> StyleBoxFlat:
	var sb := UITheme.flat(bg)
	sb.content_margin_left = margins.x
	sb.content_margin_top = margins.y
	sb.content_margin_right = margins.z
	sb.content_margin_bottom = margins.w
	if bottom_line.a > 0.0:
		sb.border_width_bottom = 1
		sb.border_color = bottom_line
	return sb


func _player_avatar() -> Texture2D:
	return FX.region("res://assets/sprites/player_%s.png" % Game.data.get("skin", "tempo"), Rect2(0, 0, 16, 16))


func _avatar(id: String) -> Texture2D:
	if id == "you":
		return _player_avatar()
	return load("res://assets/home/avatar_%s.png" % id)


func _add_welcome() -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	var t := UITheme.label("Welcome to #%s!" % String(chat.get("channel", "general")), 15, UITheme.COL_TEXT)
	vb.add_child(t)
	var s := UITheme.label("This is the start of the chat with Mia, Leo, Zoe and Max.", 11, UITheme.COL_MUTED)
	vb.add_child(s)
	var rule := UITheme.label(String(chat.get("rule", "")), 11, TENSE_COLORS.get(String(chat.get("tense", "")), UITheme.COL_GOLD).lightened(0.3))
	vb.add_child(rule)
	_msg_list.add_child(vb)
	_rect_line()


func _rect_line() -> void:
	var line := ColorRect.new()
	line.color = Color("3a3570")
	line.custom_minimum_size = Vector2(0, 1)
	_msg_list.add_child(line)


# ================================================================== messages
func _timestamp() -> String:
	var base := String(chat.get("time", "4:00 PM"))
	var parts := base.split(" ")
	var hm := parts[0].split(":")
	var total := int(hm[0]) * 60 + int(hm[1]) + _minutes
	var h := (total / 60 - 1) % 12 + 1
	return "Today at %d:%02d %s" % [h, total % 60, parts[1] if parts.size() > 1 else "PM"]


func _add_message(sender: String, text: String) -> VBoxContainer:
	_msg_count += 1
	if _msg_count % 3 == 0:
		_minutes += 1
	if sender == _last_sender and _last_text_box != null:
		var cont := _text_label(text)
		_last_text_box.add_child(cont)
		_scroll_down()
		return _last_text_box
	_last_sender = sender
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var av_box := Control.new()
	av_box.custom_minimum_size = Vector2(18, 18)
	var av := TextureRect.new()
	av.texture = _avatar(sender)
	av.position = Vector2(0, 2)
	av_box.add_child(av)
	row.add_child(av_box)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 0)
	row.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	vb.add_child(head)
	var name_text := "Tempo" if sender == "you" else String(friends.get(sender, {}).get("name", sender))
	var col := UITheme.COL_GOLD if sender == "you" else Color(String(friends.get(sender, {}).get("color", "#ffffff")))
	head.add_child(UITheme.label(name_text, 12, col))
	var ts := UITheme.label(_timestamp(), 9, Color("8a84b8"))
	ts.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(ts)
	vb.add_child(_text_label(text))
	_msg_list.add_child(row)
	_last_text_box = vb
	_pop_in(row)
	_scroll_down()
	return vb


func _text_label(text: String) -> Label:
	var l := UITheme.label(text, 12, Color("e8e4ff"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _add_system(text: String) -> void:
	var l := UITheme.label("->  " + text, 10, UITheme.COL_MUTED)
	_msg_list.add_child(l)
	_last_sender = ""
	_last_text_box = null
	_scroll_down()


func _add_bot_tip(wrong: String, explain: String) -> void:
	var panel := PanelContainer.new()
	var sb := _box(Color("2e2a58"), Vector4(8, 4, 8, 5))
	sb.border_width_left = 3
	sb.border_color = UITheme.COL_BAD
	panel.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	var av := TextureRect.new()
	av.texture = load("res://assets/home/avatar_bot.png")
	av.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(av)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 0)
	row.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	vb.add_child(head)
	head.add_child(UITheme.label("GrammarBot", 12, Color("a7b1bf")))
	var tag := UITheme.label("BOT", 8, Color.WHITE)
	tag.add_theme_stylebox_override("normal", _round(C_ACCENT, 2))
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(tag)
	head.add_child(UITheme.label("Only you can see this", 9, Color("8a84b8")))
	var w := UITheme.label("\"%s\" doesn't sound right." % wrong, 12, Color("ff9aa8"))
	w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(w)
	var e := UITheme.label(explain, 12, Color("e8e4ff"))
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(e)
	_msg_list.add_child(panel)
	_last_sender = ""
	_last_text_box = null
	_pop_in(panel)
	_scroll_down()


func _add_reactions(box: VBoxContainer) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	var n := 1 + randi() % 3
	for k in 2:
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", _box(Color("3a3570"), Vector4(4, 0, 5, 0)))
		var inner := HBoxContainer.new()
		inner.add_theme_constant_override("separation", 2)
		chip.add_child(inner)
		var ic := TextureRect.new()
		ic.texture = load("res://assets/ui/icon_%s.png" % ("heart" if k == 0 else "star"))
		ic.custom_minimum_size = Vector2(12, 12)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		inner.add_child(ic)
		inner.add_child(UITheme.label(str(n if k == 0 else 1 + (n % 2)), 10, UITheme.COL_TEXT))
		hb.add_child(chip)
	box.add_child(hb)
	_pop_in(hb)
	_scroll_down()


func _pop_in(c: Control) -> void:
	c.modulate.a = 0.0
	create_tween().tween_property(c, "modulate:a", 1.0, 0.18)


func _scroll_down() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


# ================================================================== bottom area
func _clear_bottom() -> void:
	for c in _bottom.get_children():
		c.queue_free()
	_buttons.clear()


func _show_input() -> void:
	_clear_bottom()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _round(C_INPUT, 5))
	p.custom_minimum_size = Vector2(0, 26)
	var hb := HBoxContainer.new()
	p.add_child(hb)
	var plus := UITheme.label("  +  ", 14, Color("8a84b8"))
	hb.add_child(plus)
	var l := UITheme.label("Message #%s" % String(chat.get("channel", "general")), 12, Color("7a74a8"))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(l)
	_bottom.add_child(p)


func _show_choice() -> void:
	_clear_bottom()
	var c: Dictionary = _choice
	var p := PanelContainer.new()
	var sb := _round(C_INPUT, 5, C_ACCENT, 1)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", sb)
	_bottom.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	p.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	vb.add_child(head)
	head.add_child(UITheme.label("YOUR REPLY", 11, UITheme.COL_GOLD))
	var tense := String(c.get("tense", "present_simple"))
	var chip_text: String = TENSE_NAMES[tense] if String(chat.get("tense")) != "mixed" else "Which tense? Look at the time words!"
	var chip := UITheme.label(chip_text, 10, Color("120f26"))
	chip.add_theme_stylebox_override("normal", _round(TENSE_COLORS[tense] if String(chat.get("tense")) != "mixed" else UITheme.COL_GOLD, 3))
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(chip)
	var sit := UITheme.label(String(c["situation"]), 12, UITheme.COL_TEXT)
	sit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(sit)
	for i in _opts.size():
		var b := Button.new()
		b.text = "%d   %s" % [i + 1, _opts[i]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 21)
		b.add_theme_font_size_override("font_size", 12)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.focus_mode = Control.FOCUS_ALL
		b.pressed.connect(_pick.bind(i))
		b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
		b.focus_entered.connect(func(): Audio.sfx("select", 0.0, -6.0))
		vb.add_child(b)
		_buttons.append(b)
	var foot := HBoxContainer.new()
	vb.add_child(foot)
	var keys := UITheme.label("Tap a reply" if Game.touch_mode else "Press 1 - 3 or click a reply", 9, UITheme.COL_MUTED)
	keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(keys)
	_hint_label = UITheme.label("", 9, UITheme.COL_MUTED)
	# the hint can also be clicked or tapped
	_hint_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_hint_label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_hint_label.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
				and _modal == null and not _choice.is_empty():
			_hint_label.accept_event()
			_use_hint())
	foot.add_child(_hint_label)
	_update_hint()
	_buttons[0].grab_focus.call_deferred()
	_pop_in(p)


func _update_hint() -> void:
	if _hint_label == null or not is_instance_valid(_hint_label):
		return
	var n := int(Game.data["hint_tokens"])
	if _hint_used:
		_hint_label.text = "Hint used"
	else:
		_hint_label.text = (("Hint (%d left)" if Game.touch_mode else "[H] Hint (%d left)") % n) if n > 0 else "No hints left"
	var can := not _hint_used and n > 0
	_hint_label.add_theme_color_override("font_color", UITheme.COL_GOLD if can else UITheme.COL_MUTED)


func _show_summary(result: Dictionary) -> void:
	_clear_bottom()
	var p := PanelContainer.new()
	var sb := _round(C_INPUT, 5, UITheme.COL_GOOD, 1)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	_bottom.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	p.add_child(vb)
	vb.add_child(UITheme.title("CHAT COMPLETE!", 12, UITheme.COL_GOOD))
	var line := UITheme.label("Replies right the first time: %d / %d" % [_first_try, _total], 13, UITheme.COL_TEXT)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(line)
	var rw := "+%d XP" % int(result.get("xp", 0))
	if int(result.get("coins", 0)) > 0:
		rw += "    +%d coins" % int(result["coins"])
	if _first_try == _total:
		rw += "    Perfect chat!"
	var rl := UITheme.label(rw, 13, UITheme.COL_GOLD)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(rl)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	var again := UITheme.button("Chat again", 110)
	again.pressed.connect(_restart)
	hb.add_child(again)
	var off := UITheme.button("Log off", 110)
	off.pressed.connect(func():
		Audio.sfx("confirm")
		finished.emit({"completed": true, "first_try": _first_try, "total": _total}))
	hb.add_child(off)
	off.grab_focus.call_deferred()
	_pop_in(p)


# ================================================================== flow
func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec and not _skip and is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time()


func _run() -> void:
	_running = true
	_first_try = 0
	_total = 0
	_done = false
	await _wait(0.6)
	for st in _steps:
		if not is_inside_tree():
			return
		_skip = false
		if st.has("system"):
			await _wait(0.35)
			_add_system(String(st["system"]))
		elif st.has("from"):
			var who: String = st["from"]
			var text: String = st["text"]
			_typing.text = "%s is typing..." % String(friends.get(who, {}).get("name", who))
			await _wait(clampf(0.45 + text.length() * 0.028, 0.8, 2.0))
			_typing.text = ""
			_add_message(who, text)
			Audio.sfx("message", 0.05, -4.0)
			await _wait(0.25)
		elif st.has("choice"):
			_skip = false
			await _ask(st["choice"])
	_typing.text = ""
	_done = true
	_running = false
	await _wait(0.5)
	var result := Game.complete_home(world, _first_try, _total)
	if result.get("first", false):
		Audio.sfx("levelup")
	_show_summary(result)


func _ask(c: Dictionary) -> void:
	_choice = c
	_opts = [c["answer"]] + c["wrong"]
	_opts.shuffle()
	_tries = 0
	_hint_used = false
	_total += 1
	Audio.sfx("bell", 0.0, -8.0)
	_show_choice()
	await _picked


func _pick(i: int) -> void:
	if _choice.is_empty() or i < 0 or i >= _buttons.size() or _buttons[i].disabled or _modal != null:
		return
	var text: String = _opts[i]
	if text == _choice["answer"]:
		if _tries == 0:
			_first_try += 1
			Game.record_answer(true, 0.0, false)
			Game.add_xp(10)
		Audio.sfx("send")
		Audio.sfx("correct", 0.0, -6.0)
		_choice = {}
		_show_input()
		var box := _add_message("you", text)
		_add_reactions_later(box)
		_picked.emit()
	else:
		if _tries == 0:
			Game.record_answer(false, 0.0, false)
		_tries += 1
		Audio.sfx("wrong")
		var b := _buttons[i]
		b.disabled = true
		b.add_theme_stylebox_override("disabled", UITheme.tex_box("res://assets/ui/button_wrong.png"))
		b.add_theme_color_override("font_disabled_color", Color("ffd0d6"))
		_shake(b)
		_add_bot_tip(text, String(_choice["explain"]))
		for k in _buttons.size():
			if not _buttons[k].disabled:
				_buttons[k].grab_focus()
				break


func _add_reactions_later(box: VBoxContainer) -> void:
	await _wait(0.6)
	if is_instance_valid(box):
		_add_reactions(box)


func _use_hint() -> void:
	if _choice.is_empty() or _hint_used or int(Game.data["hint_tokens"]) <= 0:
		Audio.sfx("denied")
		return
	for i in _opts.size():
		if _opts[i] != _choice["answer"] and not _buttons[i].disabled:
			_hint_used = true
			Game.data["hint_tokens"] = int(Game.data["hint_tokens"]) - 1
			_buttons[i].disabled = true
			_buttons[i].modulate.a = 0.35
			Audio.sfx("confirm")
			_update_hint()
			for k in _buttons.size():
				if not _buttons[k].disabled:
					_buttons[k].grab_focus()
					break
			return


func _shake(c: Control) -> void:
	var x := c.position.x
	var tw := create_tween()
	for k in 4:
		tw.tween_property(c, "position:x", x + (4 if k % 2 == 0 else -4), 0.04)
	tw.tween_property(c, "position:x", x, 0.04)


func _restart() -> void:
	Audio.sfx("confirm")
	for c in _msg_list.get_children():
		c.queue_free()
	_last_sender = ""
	_last_text_box = null
	_minutes = 0
	_msg_count = 0
	_add_welcome()
	_show_input()
	_run()


func _ask_leave() -> void:
	var box := ConfirmBox.new()
	box.message = "Log off now? This chat will not be saved."
	box.yes_text = "Log off"
	box.no_text = "Stay"
	_modal = box
	add_child(box)
	var yes: bool = await box.ask()
	_modal = null
	if yes:
		finished.emit({"completed": false, "first_try": _first_try, "total": _total})
	elif not _buttons.is_empty():
		for b in _buttons:
			if is_instance_valid(b) and not b.disabled:
				b.grab_focus()
				break


func _close_pressed() -> void:
	if _modal != null:
		return
	if _done:
		finished.emit({"completed": true, "first_try": _first_try, "total": _total})
	else:
		_ask_leave()


func _unhandled_input(event: InputEvent) -> void:
	if _modal != null:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close_pressed()
		return
	if not _choice.is_empty():
		for k in 3:
			if event.is_action_pressed("answer_%d" % (k + 1)):
				get_viewport().set_input_as_handled()
				_pick(k)
				return
		if event.is_action_pressed("hint"):
			get_viewport().set_input_as_handled()
			_use_hint()
		return
	# speed up the friends' typing
	if _running and (event.is_action_pressed("ui_accept") or event.is_action_pressed("jump")
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)):
		_skip = true
