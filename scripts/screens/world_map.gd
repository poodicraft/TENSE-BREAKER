extends Control
## World map / world select. Shows the five worlds, their stages, shards and
## records, and leads to the Shop, Achievements, Grammar Guide and Settings.

const BG_KEYS := {1: "w1", 2: "w2", 3: "w3", 4: "w4", 5: "vortex"}
const NODE_Y := 178.0

var world := 1
var selected := 0                 # global stage index
var _backdrop: Backdrop
var _world_title: Label
var _world_tense: Label
var _world_shards: Label
var _lock_note: Label
var _nodes_root: Control
var _node_buttons: Array[Button] = []
var _node_pos: Array[Vector2] = []
var _hero: AnimatedSprite2D
var _info_name: Label
var _info_detail: Label
var _info_shards: HBoxContainer
var _play: Button
var _prev_btn: Button
var _next_btn: Button
var _modal: Control = null
var _t := 0.0
var _coins_label: Label
var _level_label: Label
var _xp_bar: ProgressBar
var _hint_label: Label
var _shard_total: Label
var _home_btn: Button = null
var _home_pos := Vector2.ZERO
var _home_sel := false


func _ready() -> void:
	Game.return_scene = "res://scenes/world_map.tscn"
	Audio.play_music("map")
	selected = clampi(Game.current_stage_index, 0, Game.furthest_unlocked())
	if not Game.is_stage_unlocked(selected):
		selected = Game.furthest_unlocked()
	world = int(Game.stage(selected)["world"])
	_backdrop = Backdrop.new()
	_backdrop.key = BG_KEYS[world]
	_backdrop.dim = 0.35
	add_child(_backdrop)
	_build_top_bar()
	_build_world_header()
	_nodes_root = Control.new()
	_nodes_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_nodes_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nodes_root.draw.connect(_draw_path)
	add_child(_nodes_root)
	_hero = AnimatedSprite2D.new()
	_hero.sprite_frames = FX.frames("res://assets/sprites/player_%s.png" % Game.data.get("skin", "tempo"), 16, 20,
		{"idle": [[0, 1, 0, 2], 3, true], "run": [[3, 4, 5, 6], 10, true]})
	_hero.play("idle")
	_hero.scale = Vector2(2, 2)
	add_child(_hero)
	_build_info()
	_build_bottom()
	_show_world(world, true)
	Game.coins_changed.connect(func(_v): _refresh_top())


# ------------------------------------------------------------------ layout
func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	bar.theme_type_variation = "DarkPanel"
	bar.position = Vector2(6, 4)
	bar.size = Vector2(628, 24)
	add_child(bar)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	bar.add_child(hb)
	hb.add_child(_icon("xp"))
	_level_label = UITheme.label("", 13, UITheme.COL_GOLD)
	hb.add_child(_level_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(90, 8)
	_xp_bar.show_percentage = false
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(_xp_bar)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	hb.add_child(_icon("shard"))
	_shard_total = UITheme.label("", 13)
	hb.add_child(_shard_total)
	hb.add_child(_icon("hint"))
	_hint_label = UITheme.label("", 13)
	hb.add_child(_hint_label)
	hb.add_child(_icon("coin"))
	_coins_label = UITheme.label("", 13, UITheme.COL_GOLD)
	hb.add_child(_coins_label)
	_refresh_top()


func _icon(n: String) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load("res://assets/ui/icon_%s.png" % n)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	tr.custom_minimum_size = Vector2(16, 16)
	return tr


func _refresh_top() -> void:
	var lvl := int(Game.data["level"])
	_level_label.text = "LV %d" % lvl
	_xp_bar.max_value = Game.xp_to_next(lvl)
	_xp_bar.value = int(Game.data["xp"])
	var ts := Game.total_shards()
	_shard_total.text = "%d/%d" % [ts.x, ts.y]
	_hint_label.text = str(int(Game.data["hint_tokens"]))
	_coins_label.text = str(int(Game.data["coins"]))


func _build_world_header() -> void:
	_prev_btn = UITheme.button("<", 28)
	_prev_btn.position = Vector2(80, 46)
	_prev_btn.focus_mode = Control.FOCUS_NONE
	_prev_btn.pressed.connect(func(): _change_world(-1))
	add_child(_prev_btn)
	_next_btn = UITheme.button(">", 28)
	_next_btn.position = Vector2(532, 46)
	_next_btn.focus_mode = Control.FOCUS_NONE
	_next_btn.pressed.connect(func(): _change_world(1))
	add_child(_next_btn)
	_world_title = UITheme.title("", 14)
	_world_title.position = Vector2(110, 38)
	_world_title.size = Vector2(420, 20)
	_world_title.add_theme_constant_override("outline_size", 4)
	_world_title.add_theme_color_override("font_outline_color", Color("1a1423"))
	add_child(_world_title)
	_world_tense = UITheme.label("", 15)
	_world_tense.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world_tense.position = Vector2(110, 60)
	_world_tense.size = Vector2(420, 18)
	_world_tense.add_theme_constant_override("outline_size", 4)
	_world_tense.add_theme_color_override("font_outline_color", Color("1a1423"))
	add_child(_world_tense)
	_world_shards = UITheme.label("", 12, UITheme.COL_MUTED)
	_world_shards.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world_shards.position = Vector2(110, 79)
	_world_shards.size = Vector2(420, 16)
	add_child(_world_shards)
	var hint := UITheme.label("Q / E: change world", 10, UITheme.COL_MUTED)
	hint.position = Vector2(8, 96)
	hint.visible = not Game.touch_mode
	add_child(hint)
	_lock_note = UITheme.label("", 14, UITheme.COL_BAD)
	_lock_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lock_note.position = Vector2(60, 208)
	_lock_note.size = Vector2(520, 20)
	_lock_note.add_theme_constant_override("outline_size", 4)
	_lock_note.add_theme_color_override("font_outline_color", Color("1a1423"))
	add_child(_lock_note)


func _build_info() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(120, 228)
	panel.size = Vector2(400, 70)
	add_child(panel)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	panel.add_child(hb)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 1)
	hb.add_child(vb)
	_info_name = UITheme.label("", 16, UITheme.COL_GOLD)
	vb.add_child(_info_name)
	_info_detail = UITheme.label("", 12, UITheme.COL_MUTED)
	vb.add_child(_info_detail)
	_info_shards = HBoxContainer.new()
	_info_shards.add_theme_constant_override("separation", 2)
	vb.add_child(_info_shards)
	_play = UITheme.button("PLAY", 90)
	_play.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_play.pressed.connect(_play_selected)
	hb.add_child(_play)


func _build_bottom() -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.position = Vector2(0, 322)
	hb.size = Vector2(640, 26)
	add_child(hb)
	var items := [
		["Shop", func(): Transition.change_scene("res://scenes/shop.tscn")],
		["Achievements", func(): Transition.change_scene("res://scenes/achievements.tscn")],
		["Grammar Guide", _open_guide],
		["Settings", _open_settings],
		["Main Menu", func(): Transition.change_scene("res://scenes/main_menu.tscn")],
	]
	for it in items:
		var b := UITheme.button(it[0], 112)
		var cb: Callable = it[1]
		b.pressed.connect(func():
			if _modal == null and not Transition.busy:
				Audio.sfx("confirm")
				cb.call())
		hb.add_child(b)


# ------------------------------------------------------------------ worlds
func _world_unlocked(w: int) -> bool:
	for i in Game.STAGES.size():
		if int(Game.STAGES[i]["world"]) == w:
			return Game.is_stage_unlocked(i)
	return false


func _world_stages(w: int) -> Array[int]:
	var out: Array[int] = []
	for i in Game.STAGES.size():
		if int(Game.STAGES[i]["world"]) == w:
			out.append(i)
	return out


func _change_world(d: int) -> void:
	var nw := clampi(world + d, 1, 5)
	if nw == world:
		Audio.sfx("denied")
		return
	Audio.sfx("select")
	_show_world(nw, false)


func _show_world(w: int, first: bool) -> void:
	world = w
	var info: Dictionary = Game.WORLDS[w]
	_backdrop.set_world(BG_KEYS[w], first)
	var col: Color = info["color"]
	_world_title.text = ("WORLD %d: " % w if w <= 4 else "FINAL: ") + String(info["name"]).to_upper()
	_world_title.add_theme_color_override("font_color", col.lightened(0.35))
	_world_tense.text = "Grammar: " + String(info["tense_name"])
	if w <= 4:
		var ws := Game.world_shards(w)
		_world_shards.text = "Time Shards: %d / %d" % [ws.x, ws.y]
	else:
		_world_shards.text = "All four tenses at once!"
	_prev_btn.disabled = w <= 1
	_next_btn.disabled = w >= 5
	var unlocked := _world_unlocked(w)
	_lock_note.text = "" if unlocked else "LOCKED - defeat the boss of World %d first" % (w - 1)
	for b in _node_buttons:
		b.queue_free()
	_node_buttons.clear()
	_node_pos.clear()
	var ids := _world_stages(w)
	var xs: Array = [320.0] if ids.size() == 1 else []
	if ids.size() > 1:
		for k in ids.size():
			xs.append(140.0 + k * (360.0 / (ids.size() - 1)))
	for k in ids.size():
		var i: int = ids[k]
		var st: Dictionary = Game.stage(i)
		var b := Button.new()
		b.flat = true
		b.custom_minimum_size = Vector2(36, 36)
		b.size = Vector2(36, 36)
		b.position = Vector2(xs[k] - 18, NODE_Y - 18 + (sin(k * 2.0) * 10.0 if ids.size() > 1 else 0.0))
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("focus", UITheme.flat(Color(1, 1, 1, 0.08), UITheme.COL_GOLD, 2))
		var icon := TextureRect.new()
		var kind := "locked"
		if Game.is_stage_unlocked(i):
			kind = "done" if Game.is_stage_done(i) else ("boss" if st["boss"] else "open")
		icon.texture = load("res://assets/ui/node_%s.png" % kind)
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = 2
		icon.offset_top = 2
		icon.offset_right = -2
		icon.offset_bottom = -2
		icon.stretch_mode = TextureRect.STRETCH_SCALE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
		var lbl := UITheme.label(String(st["id"]), 11, UITheme.COL_TEXT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.position = Vector2(-22, 36)
		lbl.size = Vector2(80, 14)
		lbl.add_theme_constant_override("outline_size", 3)
		lbl.add_theme_color_override("font_outline_color", Color("1a1423"))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lbl)
		b.focus_entered.connect(func(): _select(i))
		b.mouse_entered.connect(func(): b.grab_focus())
		b.pressed.connect(_play_selected)
		_nodes_root.add_child(b)
		_node_buttons.append(b)
		_node_pos.append(b.position + Vector2(18, 18))
	# focus neighbours so left/right walk the path
	for k in _node_buttons.size():
		var b := _node_buttons[k]
		b.focus_neighbor_left = b.get_path_to(_node_buttons[max(0, k - 1)])
		b.focus_neighbor_right = b.get_path_to(_node_buttons[min(_node_buttons.size() - 1, k + 1)])
		b.focus_neighbor_bottom = b.get_path_to(_play)
		b.focus_neighbor_top = b.get_path_to(b)
	_play.focus_neighbor_top = _play.get_path_to(_node_buttons[0])
	_build_home_node(w)
	var pick := 0
	for k in ids.size():
		if Game.is_stage_unlocked(ids[k]):
			pick = k
		if ids[k] == selected:
			pick = k
			break
	var target := _node_buttons[pick]
	_hero.position = _node_pos[pick] + Vector2(0, -30)
	_home_sel = false
	target.grab_focus.call_deferred()
	_select(ids[pick])
	_nodes_root.queue_redraw()


## Tempo's house: a branch off the path before the boss, opens the group chat.
func _build_home_node(w: int) -> void:
	if _home_btn != null:
		_home_btn.queue_free()
		_home_btn = null
	if not Game.HOME_UNLOCK.has(w):
		return
	var before := _node_buttons.size() - 2 if _node_buttons.size() >= 2 else 0
	var after := _node_buttons.size() - 1
	if _node_buttons.size() >= 2:
		_home_pos = (_node_pos[before] + _node_pos[after]) / 2.0 + Vector2(0, -46)
	else:
		_home_pos = _node_pos[0] + Vector2(-120, -8)
	var unlocked := Game.is_home_unlocked(w)
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = Vector2(36, 36)
	b.size = Vector2(36, 36)
	b.position = _home_pos - Vector2(18, 18)
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", UITheme.flat(Color(1, 1, 1, 0.08), UITheme.COL_GOLD, 2))
	var icon := TextureRect.new()
	icon.texture = load("res://assets/ui/node_home.png")
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 2
	icon.offset_top = 2
	icon.offset_right = -2
	icon.offset_bottom = -2
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.modulate = Color.WHITE if unlocked else Color(0.4, 0.4, 0.5)
	b.add_child(icon)
	if unlocked and not Game.is_home_done(w):
		var badge := TextureRect.new()
		badge.texture = load("res://assets/home/badge.png")
		badge.position = Vector2(26, 0)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(badge)
	var done := Game.is_home_done(w)
	var lbl := UITheme.label("Home", 11, UITheme.COL_GOOD if done else UITheme.COL_TEXT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-22, 36)
	lbl.size = Vector2(80, 14)
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.add_theme_color_override("font_outline_color", Color("1a1423"))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(lbl)
	b.focus_entered.connect(_select_home)
	b.mouse_entered.connect(func(): b.grab_focus())
	b.pressed.connect(_play_selected)
	_nodes_root.add_child(b)
	_home_btn = b
	# keyboard: ... stage 2 -> home -> boss
	var nb := _node_buttons[before]
	var na := _node_buttons[after]
	if _node_buttons.size() >= 2:
		nb.focus_neighbor_right = nb.get_path_to(b)
		b.focus_neighbor_left = b.get_path_to(nb)
	else:
		b.focus_neighbor_left = b.get_path_to(b)
	b.focus_neighbor_right = b.get_path_to(na)
	na.focus_neighbor_left = na.get_path_to(b)
	b.focus_neighbor_bottom = b.get_path_to(_play)
	b.focus_neighbor_top = b.get_path_to(b)


func _select_home() -> void:
	_home_sel = true
	var prev_pos := _hero.position
	var dest := _home_pos + Vector2(0, -30)
	if dest.distance_to(prev_pos) > 2.0:
		_hero.play("run")
		_hero.flip_h = dest.x < prev_pos.x
		var tw := create_tween()
		tw.tween_property(_hero, "position", dest, 0.25)
		tw.tween_callback(func(): _hero.play("idle"))
	var unlocked := Game.is_home_unlocked(world)
	var tense_name := String(Game.WORLDS[world]["tense_name"])
	_info_name.text = "Tempo's House"
	var lines := []
	if not unlocked:
		lines.append("Locked - clear stage %s first." % Game.HOME_UNLOCK[world])
	elif world <= 4:
		lines.append("Group chat with friends: reply in the %s!" % tense_name)
	else:
		lines.append("Group chat with friends: all four tenses!")
	var rec := Game.home_record(world)
	if rec.get("done", false):
		lines.append("Chat done%s" % ("   PERFECT CHAT" if rec.get("perfect", false) else ""))
	elif unlocked:
		lines.append("New messages are waiting for you!")
	_info_detail.text = "\n".join(lines)
	for c in _info_shards.get_children():
		c.queue_free()
	if rec.get("done", false):
		_info_shards.add_child(_icon("trophy" if rec.get("perfect", false) else "star"))
	_play.disabled = not unlocked
	_play.text = ("CHAT" if not rec.get("done", false) else "VISIT") if unlocked else "LOCKED"


func _select(i: int) -> void:
	_home_sel = false
	var prev_pos := _hero.position
	selected = i
	var st: Dictionary = Game.stage(i)
	var ids := _world_stages(world)
	var k := ids.find(i)
	if k >= 0 and k < _node_pos.size():
		var dest := _node_pos[k] + Vector2(0, -30)
		if dest.distance_to(prev_pos) > 2.0:
			_hero.play("run")
			_hero.flip_h = dest.x < prev_pos.x
			var tw := create_tween()
			tw.tween_property(_hero, "position", dest, 0.25)
			tw.tween_callback(func(): _hero.play("idle"))
	var unlocked := Game.is_stage_unlocked(i)
	_info_name.text = "%s  %s" % [st["id"], st["name"]]
	var rec := Game.stage_record(String(st["id"]))
	var lines := []
	if not unlocked:
		lines.append("Locked - clear the previous stage first.")
	elif st["boss"]:
		lines.append("BOSS BATTLE - answer to land your hits!")
	else:
		lines.append("Stage - find the 3 Time Shards!")
	if rec.get("done", false):
		var t := float(rec.get("best_time", 0.0))
		lines.append("Best time %d:%02d%s" % [int(t) / 60, int(t) % 60, "   PERFECT GRAMMAR" if rec.get("perfect", false) else ""])
	_info_detail.text = "\n".join(lines)
	for c in _info_shards.get_children():
		c.queue_free()
	if not st["boss"]:
		for s in 3:
			_info_shards.add_child(_icon("shard" if rec["shards"][s] else "shard_empty"))
	elif rec.get("done", false):
		_info_shards.add_child(_icon("trophy"))
	_play.disabled = not unlocked
	_play.text = ("REPLAY" if rec.get("done", false) else "PLAY") if unlocked else "LOCKED"


func _play_selected() -> void:
	if _modal != null or Transition.busy:
		return
	if _home_sel:
		if not Game.is_home_unlocked(world):
			Audio.sfx("denied")
			return
		Audio.sfx("door")
		Game.home_world = world
		Transition.change_scene("res://scenes/home.tscn")
		return
	if not Game.is_stage_unlocked(selected):
		Audio.sfx("denied")
		return
	Audio.sfx("portal")
	Game.current_stage_index = selected
	Transition.change_scene("res://scenes/level.tscn")


func _draw_path() -> void:
	if _home_btn != null and not _node_pos.is_empty():
		var from := _node_pos[_node_pos.size() - 2] if _node_pos.size() >= 2 else _node_pos[0]
		var hcol := UITheme.COL_GOOD if Game.is_home_done(world) else Color(1, 1, 1, 0.25)
		var hn := int(from.distance_to(_home_pos) / 9.0)
		for j in range(1, hn):
			var hp := from.lerp(_home_pos, float(j) / hn)
			_nodes_root.draw_rect(Rect2(hp - Vector2(2, 2), Vector2(4, 4)), Color("1a1423"))
			_nodes_root.draw_rect(Rect2(hp - Vector2(1, 1), Vector2(2, 2)), hcol)
	if _node_pos.size() < 2:
		return
	var ids := _world_stages(world)
	for k in _node_pos.size() - 1:
		var a := _node_pos[k]
		var b := _node_pos[k + 1]
		var done := Game.is_stage_done(ids[k])
		var col := UITheme.COL_GOLD if done else Color(1, 1, 1, 0.35)
		var n := int(a.distance_to(b) / 9.0)
		for j in range(1, n):
			var p := a.lerp(b, float(j) / n)
			_nodes_root.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color("1a1423"))
			_nodes_root.draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), col)


# ------------------------------------------------------------------ modals
func _open_settings() -> void:
	var p := SettingsPanel.new()
	_modal = p
	add_child(p)
	await p.closed
	_modal = null
	_refocus()


func _open_guide() -> void:
	var g := GrammarGuide.new()
	g.start_tense = String(Game.WORLDS[world]["tense"])
	_modal = g
	add_child(g)
	await g.closed
	_modal = null
	_refocus()


func _refocus() -> void:
	if _home_sel and _home_btn != null:
		_home_btn.grab_focus()
		return
	var ids := _world_stages(world)
	var k := ids.find(selected)
	if k >= 0 and k < _node_buttons.size():
		_node_buttons[k].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _modal != null or Transition.busy:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_Q, KEY_PAGEUP:
				_change_world(-1)
				get_viewport().set_input_as_handled()
			KEY_E, KEY_PAGEDOWN, KEY_TAB:
				_change_world(1)
				get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.sfx("back")
		Transition.change_scene("res://scenes/main_menu.tscn")


func _process(delta: float) -> void:
	_t += delta
	for k in _node_buttons.size():
		var b := _node_buttons[k]
		if b.has_focus():
			b.scale = Vector2.ONE * (1.0 + sin(_t * 6.0) * 0.06)
			b.pivot_offset = Vector2(18, 18)
		else:
			b.scale = Vector2.ONE
	if _home_btn != null:
		_home_btn.pivot_offset = Vector2(18, 18)
		_home_btn.scale = Vector2.ONE * (1.0 + sin(_t * 6.0) * 0.06) if _home_btn.has_focus() else Vector2.ONE
