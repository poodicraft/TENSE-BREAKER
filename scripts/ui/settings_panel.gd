class_name SettingsPanel
extends Control
## Volume sliders, fullscreen, screen shake and timer assist.

signal closed

var _first: Control


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.08, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(380, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	panel.add_child(vb)
	vb.add_child(UITheme.title("SETTINGS", 16))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)
	for pair in [["Master Volume", "master"], ["Music Volume", "music"], ["Sound Effects", "sfx"]]:
		var l := UITheme.label(pair[0], 14)
		l.custom_minimum_size = Vector2(120, 0)
		grid.add_child(l)
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = float(Game.setting(pair[1]))
		s.custom_minimum_size = Vector2(170, 16)
		s.focus_mode = Control.FOCUS_ALL
		var pct := UITheme.label("%d%%" % int(s.value * 100), 13, UITheme.COL_GOLD)
		pct.custom_minimum_size = Vector2(40, 0)
		var key: String = pair[1]
		s.value_changed.connect(func(v):
			pct.text = "%d%%" % int(v * 100)
			Game.set_setting(key, v)
			if key == "sfx" or key == "master":
				Audio.sfx("coin"))
		grid.add_child(s)
		grid.add_child(pct)
		if _first == null:
			_first = s
	for pair in [["Fullscreen" if Game.touch_mode else "Fullscreen (F11)", "fullscreen"], ["Screen Shake", "shake"], ["Relaxed Timers (+50% time)", "relaxed_timer"]]:
		var cb := CheckButton.new()
		cb.text = pair[0]
		cb.button_pressed = bool(Game.setting(pair[1]))
		var key2: String = pair[1]
		cb.toggled.connect(func(v):
			Audio.sfx("confirm")
			Game.set_setting(key2, v))
		vb.add_child(cb)
	var keys := UITheme.label("Move: A/D or Arrows   Jump: Space/W/Up   Interact: E\nAnswer: 1-4 or mouse   Hint: H   Pause: Esc", 11, UITheme.COL_MUTED)
	if Game.touch_mode:
		keys.text = "Touch: arrow buttons to move, JUMP to jump, USE at gates.\nTap answers and replies.   II pauses the game."
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(keys)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hb)
	var back := UITheme.button("Back", 120)
	back.pressed.connect(_close)
	hb.add_child(back)
	_first.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	Audio.sfx("back")
	closed.emit()
	queue_free()
