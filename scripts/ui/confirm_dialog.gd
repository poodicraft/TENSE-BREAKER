class_name ConfirmBox
extends Control
## Small modal "Are you sure?" dialog. await box.ask() -> bool

signal answered(yes: bool)

var message := "Are you sure?"
var yes_text := "Yes"
var no_text := "No"
var _no: Button


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var d := ColorRect.new()
	d.color = Color(0.03, 0.02, 0.08, 0.7)
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(d)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(320, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	var l := UITheme.label(message, 15)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(l)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	var yes := UITheme.button(yes_text, 110)
	_no = UITheme.button(no_text, 110)
	hb.add_child(yes)
	hb.add_child(_no)
	yes.pressed.connect(func(): _finish(true))
	_no.pressed.connect(func(): _finish(false))
	_no.grab_focus.call_deferred()


func ask() -> bool:
	return await answered


func _finish(v: bool) -> void:
	Audio.sfx("confirm" if v else "back")
	answered.emit(v)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish(false)
