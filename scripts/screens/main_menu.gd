extends Control
## Title screen: Continue, New Game, World Select, Shop, Achievements,
## Settings, Credits, Quit.

const WORLD_KEYS := ["w1", "w2", "w3", "w4"]

var _backdrop: Backdrop
var _title: Label
var _title_shadow: Label
var _runner: AnimatedSprite2D
var _menu: VBoxContainer
var _t := 0.0
var _cycle := 0.0
var _world_i := 0
var _modal: Control = null


func _ready() -> void:
	# Developer shortcut: "-- --stage=2-1" jumps straight into a stage.
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stage="):
			Game.current_stage_index = Game.stage_index(a.substr(8))
			Game.data["worlds_seen"] = [1, 2, 3, 4]
			get_tree().change_scene_to_file.call_deferred("res://scenes/level.tscn")
			return
	Game.return_scene = "res://scenes/main_menu.tscn"
	Audio.play_music("menu")
	_backdrop = Backdrop.new()
	_backdrop.key = "w1"
	_backdrop.dim = 0.15
	_backdrop.speed = 40.0
	add_child(_backdrop)
	# ground strip with a running hero
	var ground := ColorRect.new()
	ground.color = Color(0.06, 0.04, 0.12, 0.85)
	ground.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ground.offset_top = -34
	add_child(ground)
	var stripe := ColorRect.new()
	stripe.color = UITheme.COL_GOLD
	stripe.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	stripe.offset_top = -35
	stripe.offset_bottom = -33
	add_child(stripe)
	_runner = AnimatedSprite2D.new()
	_runner.sprite_frames = FX.frames("res://assets/sprites/player_%s.png" % Game.data.get("skin", "tempo"), 16, 20,
		{"run": [[3, 4, 5, 6], 10, true]})
	_runner.play("run")
	_runner.scale = Vector2(2, 2)
	_runner.position = Vector2(110, 360 - 35 - 20)
	add_child(_runner)

	_title_shadow = UITheme.title("TENSE BREAKER", 32, Color("1a1423"))
	_title_shadow.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(_title_shadow)
	_title = UITheme.title("TENSE BREAKER", 32, UITheme.COL_GOLD)
	_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(_title)
	var sub := UITheme.label("A Grammar Adventure Through Time", 16, UITheme.COL_TEXT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.offset_top = 56
	sub.add_theme_constant_override("outline_size", 4)
	sub.add_theme_color_override("font_outline_color", Color("1a1423"))
	add_child(sub)

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 2)
	var menu_bg := PanelContainer.new()
	menu_bg.theme_type_variation = "DarkPanel"
	menu_bg.modulate.a = 0.85
	add_child(menu_bg)
	_menu.position = Vector2(320 - 85, 84)
	_menu.size = Vector2(170, 0)
	add_child(_menu)
	var has := Game.has_save()
	if has:
		_add("Continue", _on_continue)
	_add("New Game", _on_new)
	if has:
		_add("World Select", _on_continue)
		_add("Shop", func(): _go("res://scenes/shop.tscn"))
		_add("Achievements", func(): _go("res://scenes/achievements.tscn"))
	_add("Settings", _on_settings)
	_add("Credits", func(): _go("res://scenes/credits.tscn"))
	_add("Quit", Game.quit_game)
	_menu.get_child(0).grab_focus.call_deferred()
	await get_tree().process_frame
	menu_bg.position = _menu.position - Vector2(8, 6)
	menu_bg.size = _menu.size + Vector2(16, 12)

	var info := UITheme.label("v1.5   Move: WASD / Arrows   Jump: Space   Interact: E   Pause: Esc", 11, UITheme.COL_MUTED)
	if Game.touch_mode:
		info.text = "v1.5   Touch controls: arrows to move, JUMP, USE and II to pause"
	info.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.offset_top = -22
	info.offset_bottom = -6
	add_child(info)
	if has:
		var st := UITheme.label("Level %d\nCoins %d\nShards %d/%d" % [int(Game.data["level"]), int(Game.data["coins"]),
			Game.total_shards().x, Game.total_shards().y], 12, UITheme.COL_GOLD)
		st.position = Vector2(8, 6)
		add_child(st)


func _add(text: String, cb: Callable) -> void:
	var b := UITheme.button(text, 170)
	b.pressed.connect(func():
		if _modal == null and not Transition.busy:
			Audio.sfx("confirm")
			cb.call())
	_menu.add_child(b)


func _go(path: String) -> void:
	Game.return_scene = "res://scenes/main_menu.tscn"
	Transition.change_scene(path)


func _on_continue() -> void:
	Transition.change_scene("res://scenes/world_map.tscn")


func _on_new() -> void:
	if Game.has_save():
		var box := ConfirmBox.new()
		box.message = "Start a new game?\nYour current progress will be erased."
		box.yes_text = "Erase & Start"
		box.no_text = "Cancel"
		_modal = box
		add_child(box)
		var ok: bool = await box.ask()
		_modal = null
		if not ok:
			_menu.get_child(1).grab_focus()
			return
	Game.new_game()
	Game.data["pending_story"] = "intro"
	Transition.change_scene("res://scenes/story.tscn")


func _on_settings() -> void:
	var p := SettingsPanel.new()
	_modal = p
	add_child(p)
	await p.closed
	_modal = null
	for c in _menu.get_children():
		if c.text == "Settings":
			c.grab_focus()


func _process(delta: float) -> void:
	_t += delta
	var y := 16.0 + sin(_t * 2.0) * 3.0
	_title.position.y = y
	_title_shadow.position = Vector2(3, y + 3)
	var hue := fmod(_t * 0.05, 1.0)
	_title.add_theme_color_override("font_color", UITheme.COL_GOLD.lerp(Color.from_hsv(hue, 0.5, 1.0), 0.25))
	_runner.position.y = 360 - 35 - 20 + (abs(sin(_t * 10.0)) * -1.0)
	_cycle += delta
	if _cycle > 7.0:
		_cycle = 0.0
		_world_i = (_world_i + 1) % WORLD_KEYS.size()
		_backdrop.set_world(WORLD_KEYS[_world_i])
