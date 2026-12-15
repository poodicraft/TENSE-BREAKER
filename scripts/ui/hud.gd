class_name HUD
extends CanvasLayer
## In-game heads-up display: hearts, lives, coins, shards, XP, boss bar.

var level: Node
var _hearts: HBoxContainer
var _lives: Label
var _coins: Label
var _shards: Array[TextureRect] = []
var _xp_bar: ProgressBar
var _lvl: Label
var _banner: Control
var _boss_box: VBoxContainer
var _boss_bar: ProgressBar
var _boss_name: Label
var _boss_hint: Label
var _streak: Label
var _hint_tokens: Label
var _heart_full: AtlasTexture
var _heart_empty: AtlasTexture
var _coin_icon: TextureRect


func _ready() -> void:
	layer = 10
	_heart_full = FX.region("res://assets/ui/hud_heart.png", Rect2(0, 0, 16, 16))
	_heart_empty = FX.region("res://assets/ui/hud_heart.png", Rect2(16, 0, 16, 16))
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- top-left: hearts + lives
	var tl := VBoxContainer.new()
	tl.position = Vector2(8, 6)
	tl.add_theme_constant_override("separation", 2)
	root.add_child(tl)
	_hearts = HBoxContainer.new()
	_hearts.add_theme_constant_override("separation", 1)
	tl.add_child(_hearts)
	var lv := HBoxContainer.new()
	tl.add_child(lv)
	var face := TextureRect.new()
	face.texture = FX.region("res://assets/sprites/player_%s.png" % Game.data["skin"], Rect2(0, 0, 16, 12))
	lv.add_child(face)
	_lives = Label.new()
	_lives.theme_type_variation = "HudLabel"
	lv.add_child(_lives)

	# --- top-right: coins, shards, xp
	var tr := VBoxContainer.new()
	tr.position = Vector2(640 - 132, 6)
	tr.custom_minimum_size = Vector2(124, 0)
	tr.add_theme_constant_override("separation", 2)
	root.add_child(tr)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	tr.add_child(row)
	_coin_icon = TextureRect.new()
	_coin_icon.texture = load("res://assets/ui/icon_coin.png")
	row.add_child(_coin_icon)
	_coins = Label.new()
	_coins.theme_type_variation = "HudLabel"
	_coins.custom_minimum_size = Vector2(36, 0)
	row.add_child(_coins)
	var srow := HBoxContainer.new()
	srow.alignment = BoxContainer.ALIGNMENT_END
	srow.add_theme_constant_override("separation", 0)
	tr.add_child(srow)
	for i in 3:
		var t := TextureRect.new()
		t.texture = load("res://assets/ui/icon_shard_empty.png")
		srow.add_child(t)
		_shards.append(t)
	var xrow := HBoxContainer.new()
	xrow.alignment = BoxContainer.ALIGNMENT_END
	tr.add_child(xrow)
	_lvl = Label.new()
	_lvl.theme_type_variation = "HudLabel"
	_lvl.add_theme_font_size_override("font_size", 11)
	xrow.add_child(_lvl)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(70, 6)
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp_bar.show_percentage = false
	_xp_bar.add_theme_stylebox_override("fill", UITheme.flat(Color("5effa0"), Color("1a1423"), 1))
	xrow.add_child(_xp_bar)
	_hint_tokens = Label.new()
	_hint_tokens.theme_type_variation = "HudLabel"
	_hint_tokens.add_theme_font_size_override("font_size", 11)
	_hint_tokens.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tr.add_child(_hint_tokens)

	_streak = Label.new()
	_streak.theme_type_variation = "HudLabel"
	_streak.add_theme_color_override("font_color", Color("ffb347"))
	_streak.position = Vector2(8, 44)
	_streak.add_theme_font_size_override("font_size", 12)
	root.add_child(_streak)

	# --- boss bar
	_boss_box = VBoxContainer.new()
	_boss_box.position = Vector2(170, 326)
	_boss_box.custom_minimum_size = Vector2(300, 0)
	_boss_box.visible = false
	root.add_child(_boss_box)
	_boss_name = Label.new()
	_boss_name.add_theme_font_override("font", UITheme.bold())
	_boss_name.add_theme_font_size_override("font_size", 11)
	_boss_name.add_theme_color_override("font_color", Color("ff5d73"))
	_boss_name.add_theme_color_override("font_outline_color", Color("1a1423"))
	_boss_name.add_theme_constant_override("outline_size", 4)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_name)
	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(300, 10)
	_boss_bar.show_percentage = false
	_boss_bar.add_theme_stylebox_override("fill", UITheme.flat(Color("ff3b5c"), Color("1a1423"), 1))
	_boss_bar.add_theme_stylebox_override("background", UITheme.flat(Color("2a1020"), Color("1a1423"), 1))
	_boss_box.add_child(_boss_bar)
	# one-line "what to do now" hint during boss fights (below the touch
	# pause button, between the hearts and the coin counter)
	_boss_hint = Label.new()
	_boss_hint.name = "BossHint"
	_boss_hint.position = Vector2(130, 30)
	_boss_hint.size = Vector2(380, 16)
	_boss_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	_boss_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_boss_hint.clip_text = true
	_boss_hint.add_theme_font_override("font", UITheme.bold())
	_boss_hint.add_theme_font_size_override("font_size", 11)
	_boss_hint.add_theme_color_override("font_outline_color", Color("1a1423"))
	_boss_hint.add_theme_constant_override("outline_size", 4)
	_boss_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_boss_hint)

	Game.coins_changed.connect(func(_v): refresh())
	Game.xp_changed.connect(func(_a, _b): refresh())
	refresh()


func refresh() -> void:
	if level == null:
		return
	var p = level.player
	if p:
		set_hearts(p.hp, p.max_hp)
	_lives.text = "x%d" % level.lives
	_coins.text = str(Game.data["coins"])
	for i in 3:
		_shards[i].texture = load("res://assets/ui/icon_shard.png" if level.shards_run[i] or level.shard_saved(i) else "res://assets/ui/icon_shard_empty.png")
		_shards[i].modulate = Color(1, 1, 1, 1) if level.shards_run[i] else Color(1, 1, 1, 0.55 if level.shard_saved(i) else 1.0)
	_shards[0].get_parent().visible = level.shard_total > 0
	var lvl := int(Game.data["level"])
	_lvl.text = "Lv %d " % lvl
	_xp_bar.max_value = Game.xp_to_next(lvl)
	_xp_bar.value = int(Game.data["xp"])
	_hint_tokens.text = "Hints: %d" % int(Game.data["hint_tokens"])
	_streak.text = ("Streak x%d" % Game.streak) if Game.streak >= 2 else ""


func set_hearts(hp: int, max_hp: int) -> void:
	for c in _hearts.get_children():
		c.queue_free()
	for i in max_hp:
		var t := TextureRect.new()
		t.texture = _heart_full if i < hp else _heart_empty
		_hearts.add_child(t)


func bump_coins() -> void:
	_coin_icon.pivot_offset = Vector2(8, 8)
	_coin_icon.scale = Vector2(1.4, 1.4)
	create_tween().tween_property(_coin_icon, "scale", Vector2.ONE, 0.15)


func show_boss(name: String, max_hits: int) -> void:
	_boss_box.visible = true
	_boss_name.text = name.to_upper()
	_boss_bar.max_value = max_hits
	_boss_bar.value = max_hits


func set_boss(hits_left: int) -> void:
	var tw := create_tween()
	tw.tween_property(_boss_bar, "value", float(hits_left), 0.4)


func hide_boss() -> void:
	_boss_box.visible = false


func boss_hint(text: String, color := Color("ffd23f")) -> void:
	if _boss_hint == null:
		return
	_boss_hint.text = text
	_boss_hint.add_theme_color_override("font_color", color)
	_boss_hint.modulate.a = 0.0
	_boss_hint.create_tween().tween_property(_boss_hint, "modulate:a", 1.0, 0.25)


func banner(title: String, subtitle := "", color := Color("ffd23f"), time := 2.6) -> void:
	if _banner and is_instance_valid(_banner):
		_banner.queue_free()
	var box := VBoxContainer.new()
	box.position = Vector2(0, 70)
	box.size = Vector2(640, 60)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.process_mode = Node.PROCESS_MODE_ALWAYS
	var t := UITheme.title(title, 16, color)
	box.add_child(t)
	if subtitle != "":
		var s := Label.new()
		s.text = subtitle
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.add_theme_font_size_override("font_size", 14)
		s.add_theme_color_override("font_outline_color", Color("1a1423"))
		s.add_theme_constant_override("outline_size", 4)
		box.add_child(s)
	add_child(box)
	_banner = box
	box.modulate.a = 0.0
	var tw := box.create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.3)
	tw.tween_interval(time)
	tw.tween_property(box, "modulate:a", 0.0, 0.5)
	tw.tween_callback(box.queue_free)
