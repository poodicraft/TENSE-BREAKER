class_name PauseMenu
extends Control
## In-game pause menu.

var level: Node
var _vb: VBoxContainer
var _resume: Button


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.08, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(240, 0)
	cc.add_child(panel)
	_vb = VBoxContainer.new()
	_vb.add_theme_constant_override("separation", 6)
	panel.add_child(_vb)
	_vb.add_child(UITheme.title("PAUSED", 16))
	var info := UITheme.label("%s  %s" % [level.stage_info["id"], level.stage_info["name"]], 13, UITheme.COL_MUTED)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vb.add_child(info)
	_resume = _add("Resume", _on_resume)
	_add("Tense Tip", _on_tip)
	_add("Settings", _on_settings)
	_add("Restart Stage", func(): level.restart())
	_add("World Map", func(): level.to_map())
	_add("Main Menu", func():
		get_tree().paused = false
		Transition.change_scene("res://scenes/main_menu.tscn"))
	_resume.grab_focus()


func _add(text: String, cb: Callable) -> Button:
	var b := UITheme.button(text, 200)
	b.pressed.connect(func():
		Audio.sfx("confirm")
		cb.call())
	_vb.add_child(b)
	return b


func _on_resume() -> void:
	get_tree().paused = false
	queue_free()


func _on_tip() -> void:
	visible = false
	var card := TenseCard.new()
	card.tense = level.tense if level.tense != "mixed" else "present_simple"
	get_parent().add_child(card)
	await card.closed
	visible = true
	_resume.grab_focus()


func _on_settings() -> void:
	visible = false
	var s := SettingsPanel.new()
	get_parent().add_child(s)
	await s.closed
	visible = true
	_resume.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.sfx("back")
		_on_resume()
