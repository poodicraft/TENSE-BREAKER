extends Control
## Scrolling credits. Any key speeds up; Esc / Enter returns.

const LINES := [
	["title", "TENSE BREAKER"],
	["text", "A Grammar Adventure Through Time"],
	["gap", ""],
	["head", "GAME DESIGN & PROGRAMMING"],
	["text", "The Tense Breaker Team"],
	["gap", ""],
	["head", "PIXEL ART"],
	["text", "All characters, worlds, bosses and icons"],
	["text", "were drawn pixel by pixel for this game."],
	["gap", ""],
	["head", "MUSIC & SOUND"],
	["text", "Original chiptune soundtrack and sound effects,"],
	["text", "synthesized especially for Tense Breaker."],
	["gap", ""],
	["head", "GRAMMAR CONTENT"],
	["text", "208 questions about Present Simple,"],
	["text", "Present Progressive, Past Simple and Future Simple,"],
	["text", "including Wh- and Yes / No questions,"],
	["text", "and 30 group-chat replies in TimeTalk."],
	["gap", ""],
	["head", "FONTS"],
	["text", "Pixel Operator by Jayvee Enaguas (CC0)"],
	["text", "Press Start 2P by CodeMan38"],
	["small", "Pixel Operator: CC0. Press Start 2P: SIL Open Font License 1.1"],
	["gap", ""],
	["head", "MADE WITH"],
	["text", "Godot Engine 4  -  godotengine.org"],
	["small", "Godot is released under the MIT license."],
	["gap", ""],
	["head", "SPECIAL THANKS"],
	["text", "Every student who ever said \"I goed\""],
	["text", "and then learned \"I went\"."],
	["gap", ""],
	["gap", ""],
	["head", "THANK YOU FOR PLAYING!"],
	["text", "Keep practising - the timeline needs you."],
]

var _holding := false
var _box: VBoxContainer
var _speed := 22.0
var _done := false


func _ready() -> void:
	Audio.play_music("ending" if Game.data.get("game_completed", false) else "menu")
	var bd := Backdrop.new()
	bd.key = "vortex"
	bd.dim = 0.55
	bd.speed = 8.0
	add_child(bd)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	_box.position = Vector2(40, 370)
	_box.size = Vector2(560, 0)
	add_child(_box)
	for l in LINES:
		var node: Control
		match l[0]:
			"title":
				node = UITheme.title(l[1], 24)
			"head":
				node = UITheme.title(l[1], 10, UITheme.COL_GOLD)
			"text":
				node = UITheme.label(l[1], 16)
			"small":
				node = UITheme.label(l[1], 12, UITheme.COL_MUTED)
			_:
				node = Control.new()
				node.custom_minimum_size = Vector2(0, 14)
		if node is Label:
			node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			node.add_theme_constant_override("outline_size", 4)
			node.add_theme_color_override("font_outline_color", Color("1a1423"))
		_box.add_child(node)
	var skip := UITheme.label("Hold the screen: faster" if Game.touch_mode else "Hold Space: faster    Esc: back", 11, UITheme.COL_MUTED)
	skip.position = Vector2(8, 342)
	add_child(skip)
	var back := UITheme.button("Back", 80)
	back.position = Vector2(552, 328)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func():
		Audio.sfx("back")
		_leave())
	add_child(back)


func _process(delta: float) -> void:
	var fast := Input.is_action_pressed("jump") or Input.is_action_pressed("ui_accept") or _holding
	_box.position.y -= _speed * delta * (5.0 if fast else 1.0)
	if not _done and _box.position.y + _box.size.y < 150:
		_box.position.y = 150 - _box.size.y
		_done = true
		await get_tree().create_timer(3.0).timeout
		_leave()


func _leave() -> void:
	if Transition.busy:
		return
	Transition.change_scene("res://scenes/main_menu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_holding = event.pressed
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		Audio.sfx("back")
		_leave()
