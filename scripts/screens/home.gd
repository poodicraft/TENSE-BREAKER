extends Control
## Tempo's house. Tempo walks in, goes to the computer and opens TimeTalk,
## the group chat with Mia, Leo, Zoe and Max. The window shows the world
## outside. Game.home_world picks the world (and so the chat and its tense).

const FLOOR_Y := 262.0      # where the back wall meets the floor
const FEET_Y := 306.0       # Tempo's feet
const DOOR_X := 62.0
const PC_X := 470.0
const SPEED := 130.0
const BG_KEYS := {1: "w1", 2: "w2", 3: "w3", 4: "w4", 5: "vortex"}

var world := 1
var _player: AnimatedSprite2D
var _door: TextureRect
var _monitor: TextureRect
var _badge: TextureRect
var _prompt: Label
var _help: Label
var _chat_layer: CanvasLayer
var _chat: ChatApp
var _state := "enter"        # enter, walk, chat, leave
var _t := 0.0
var _vx := 0.0


func _ready() -> void:
	world = clampi(Game.home_world, 1, 5)
	Audio.play_music("home")
	_build_room()
	_build_ui()
	_enter()


# ------------------------------------------------------------------ room
func _tex(path: String, pos: Vector2, scale_ := 2.0, parent: Node = self) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.position = pos
	t.scale = Vector2(scale_, scale_)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


func _tiled(path: String, pos: Vector2, sz: Vector2) -> void:
	var t := TextureRect.new()
	t.texture = load(path)
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.position = pos
	t.size = sz / 2.0
	t.scale = Vector2(2, 2)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)


func _build_room() -> void:
	_tiled("res://assets/home/wall.png", Vector2.ZERO, Vector2(640, 232))
	_tiled("res://assets/home/wainscot.png", Vector2(0, 230), Vector2(640, 32))
	_tiled("res://assets/home/floor.png", Vector2(0, FLOOR_Y), Vector2(640, 98))
	var base := ColorRect.new()
	base.color = Color("1a1423")
	base.position = Vector2(0, FLOOR_Y - 2)
	base.size = Vector2(640, 3)
	add_child(base)
	# ceiling shadow
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.03, 0.12, 0.35)
	shade.size = Vector2(640, 18)
	add_child(shade)
	# window with the world outside
	var outside := Control.new()
	outside.clip_contents = true
	outside.position = Vector2(258, 96)
	outside.size = Vector2(76, 52)
	add_child(outside)
	var bd := Backdrop.new()
	bd.key = BG_KEYS[world]
	bd.dim = 0.15
	bd.speed = 6.0
	bd.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bd.position = Vector2(-60, -30)
	bd.size = Vector2(200, 112)
	outside.add_child(bd)
	_tex("res://assets/home/window.png", Vector2(250, 88))
	_tex("res://assets/home/curtain.png", Vector2(234, 82))
	var cr := _tex("res://assets/home/curtain.png", Vector2(334, 82))
	cr.flip_h = true
	# wall decorations
	_tex("res://assets/home/clock.png", Vector2(134, 60))
	_tex("res://assets/home/poster.png", Vector2(378, 96))
	_tex("res://assets/home/shelf.png", Vector2(484, 60))
	# furniture
	_door = _tex("res://assets/home/door.png", Vector2(26, FLOOR_Y - 84 + 2))
	_door.texture = FX.region("res://assets/home/door.png", Rect2(22, 0, 22, 42))
	_tex("res://assets/home/rug.png", Vector2(214, 290))
	_tex("res://assets/home/bed.png", Vector2(96, 232))
	_tex("res://assets/home/plant.png", Vector2(352, 238))
	_tex("res://assets/home/lamp.png", Vector2(420, 206))
	_tex("res://assets/home/desk.png", Vector2(466, 230))
	_monitor = _tex("res://assets/home/monitor.png", Vector2(484, 184))
	_monitor.texture = FX.region("res://assets/home/monitor.png", Rect2(30, 0, 30, 24))
	_tex("res://assets/home/keyboard.png", Vector2(490, 226))
	_tex("res://assets/home/tower.png", Vector2(594, 226))
	# lamp glow
	var glow := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.9, 0.6, 0.22))
	g.set_color(1, Color(1.0, 0.9, 0.6, 0.0))
	gt.gradient = g
	gt.width = 64
	gt.height = 64
	glow.texture = gt
	glow.position = Vector2(368, 160)
	glow.size = Vector2(128, 128)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	# notification badge on the screen
	_badge = _tex("res://assets/home/badge.png", Vector2(536, 178))
	# Tempo
	_player = AnimatedSprite2D.new()
	_player.sprite_frames = FX.frames("res://assets/sprites/player_%s.png" % Game.data.get("skin", "tempo"), 16, 20,
		{"idle": [[0, 1, 0, 2], 3, true], "run": [[3, 4, 5, 6], 10, true]})
	_player.scale = Vector2(2, 2)
	_player.position = Vector2(DOOR_X, FEET_Y - 20)
	_player.play("idle")
	add_child(_player)
	# chair in front of Tempo when he sits at the desk
	_tex("res://assets/home/chair.png", Vector2(432, 242))
	# evening light over everything
	var tint := ColorRect.new()
	tint.color = Color(0.1, 0.05, 0.2, 0.12)
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tint)


func _build_ui() -> void:
	var info: Dictionary = Game.WORLDS[world]
	var head := PanelContainer.new()
	head.theme_type_variation = "DarkPanel"
	head.position = Vector2(6, 6)
	add_child(head)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	head.add_child(vb)
	vb.add_child(UITheme.title("TEMPO'S HOUSE", 10))
	var sub := UITheme.label(("World %d: " % world if world <= 4 else "Final: ") + String(info["name"]), 11, Color(info["color"]).lightened(0.4))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	_help = UITheme.label("A / D: walk     E: use     Esc: leave", 10, UITheme.COL_MUTED)
	_help.position = Vector2(8, 344)
	add_child(_help)
	var touch := TouchControls.new()
	touch.buttons = ["left", "right", "use", "pause"]
	touch.pause_label = "EXIT"
	touch.blocked = func() -> bool: return _state != "walk"
	touch.use_ready = func() -> bool: return _prompt.text != ""
	add_child(touch)
	_prompt = UITheme.label("", 13, UITheme.COL_GOLD)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.size = Vector2(220, 16)
	_prompt.add_theme_constant_override("outline_size", 4)
	_prompt.add_theme_color_override("font_outline_color", Color("1a1423"))
	add_child(_prompt)
	_chat_layer = CanvasLayer.new()
	_chat_layer.layer = 10
	add_child(_chat_layer)


# ------------------------------------------------------------------ flow
func _enter() -> void:
	_state = "enter"
	Audio.sfx("door")
	_player.play("run")
	var tw := create_tween()
	tw.tween_property(_player, "position:x", DOOR_X + 60.0, 0.55)
	tw.tween_callback(func():
		_door.texture = FX.region("res://assets/home/door.png", Rect2(0, 0, 22, 42))
		Audio.sfx("door", 0.0, -6.0)
		_player.play("idle")
		_state = "walk"
		Transition.toast("New messages in TimeTalk!", Color("b7a8ff")))


func _open_chat() -> void:
	_state = "chat"
	_prompt.text = ""
	_player.play("idle")
	_player.flip_h = false
	Audio.sfx("confirm")
	# zoom towards the screen, then show the app
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(2.2, 2.2), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position", Vector2(320, 180) - Vector2(514, 196) * 2.2, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	_chat = ChatApp.new()
	_chat.world = world
	_chat.modulate.a = 0.0
	_chat_layer.add_child(_chat)
	create_tween().tween_property(_chat, "modulate:a", 1.0, 0.2)
	scale = Vector2.ONE
	position = Vector2.ZERO
	_badge.visible = false
	_chat.finished.connect(_on_chat_finished)


func _on_chat_finished(_result: Dictionary) -> void:
	if _state != "chat" or _chat == null:
		return
	_state = "closing"
	var tw := create_tween()
	tw.tween_property(_chat, "modulate:a", 0.0, 0.2)
	await tw.finished
	_chat.queue_free()
	_chat = null
	_monitor.texture = FX.region("res://assets/home/monitor.png", Rect2(0, 0, 30, 24))
	_leave()


func _leave() -> void:
	if _state == "leave":
		return
	_state = "leave"
	_prompt.text = ""
	_player.play("run")
	_player.flip_h = true
	var dist := absf(_player.position.x - DOOR_X)
	var tw := create_tween()
	tw.tween_property(_player, "position:x", DOOR_X, maxf(0.2, dist / (SPEED * 1.6)))
	tw.tween_callback(func():
		_door.texture = FX.region("res://assets/home/door.png", Rect2(22, 0, 22, 42))
		Audio.sfx("door")
		_player.play("idle"))
	tw.tween_property(_player, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func():
		Game.current_stage_index = Game.stage_index(Game.HOME_NEXT[world])
		Game.save_game()
		Transition.change_scene("res://scenes/world_map.tscn"))


func _process(delta: float) -> void:
	_t += delta
	_badge.position.y = 178.0 + round(sin(_t * 5.0) * 1.5)
	_help.visible = not Game.touch_mode
	if _state != "walk":
		return
	var dir := Input.get_axis("move_left", "move_right")
	_player.position.x = clampf(_player.position.x + dir * SPEED * delta, 40.0, 560.0)
	if absf(dir) > 0.1:
		_player.flip_h = dir < 0.0
		_player.play("run")
	else:
		_player.play("idle")
	var x := _player.position.x
	if x >= PC_X - 40.0:
		_prompt.text = Game.key_name("interact") + ": Open TimeTalk"
		_prompt.position = Vector2(404, 156)
	elif x <= DOOR_X + 40.0:
		_prompt.text = Game.key_name("interact") + ": Leave"
		_prompt.position = Vector2(DOOR_X - 110 + 4, 150)
	else:
		_prompt.text = ""
	_prompt.modulate.a = 0.75 + 0.25 * sin(_t * 6.0)


func _unhandled_input(event: InputEvent) -> void:
	if _state != "walk" or Transition.busy:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		var x := _player.position.x
		if x >= PC_X - 40.0:
			_open_chat()
		elif x <= DOOR_X + 40.0:
			_leave()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_leave()
