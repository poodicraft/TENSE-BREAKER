class_name Level
extends Node2D
## Loads a stage from data/levels/<file>.txt, builds tiles, collision,
## entities, background and UI, and runs the stage's gameplay flow.

const T := 16
const PROPS := {
	1: ["w1_flower_red", "w1_flower_yellow", "w1_bush", "w1_lamp", "w1_tree", "w1_mailbox", "w1_fence"],
	2: ["w2_antenna", "w2_crate", "w2_holoplant", "w2_neonsign", "w2_vent"],
	3: ["w3_column", "w3_banner", "w3_skulls", "w3_mushroom"],
	4: ["w4_dish", "w4_crystal", "w4_beacon", "w4_rock"],
}

var stage_index := 0
var stage_info: Dictionary
var world := 1
var tileset_world := 1
var meta := {}
var tips := []
var grid: PackedStringArray = []
var w := 0
var h := 0
var tense := "present_simple"
var dmin := 1
var dmax := 2
var timer_seconds := 22.0
var dark := false
var is_boss := false

var player: Player
var entities: Node2D
var hud: HUD
var qlayer: CanvasLayer
var overlay_layer: CanvasLayer
var boss: Node = null
var boss_spawn := Vector2.ZERO
var crystal_spots: Array = []
var start_pos := Vector2.ZERO
var checkpoint_pos := Vector2.ZERO
var current_checkpoint: Node = null
var lives := 3
var shards_run := [false, false, false]
var shard_total := 0
var correct_run := 0
var wrong_run := 0
var coins_run := 0
var xp_run := 0
var elapsed := 0.0
var busy := false
var finished := false
var paused_menu: Control = null

var _tiles: TileMapLayer
var _back_tiles: TileMapLayer
var _bridge_layer: TileMapLayer
var _bridges: Array = []           # Array of Array[Vector2i]
var _prompt: Node2D
var _prompt_label: Label
var _focus: Node = null
var _rng := RandomNumberGenerator.new()
var _solid := {}                   # Vector2i -> true


func _ready() -> void:
	stage_index = Game.current_stage_index
	stage_info = Game.stage(stage_index)
	if not _load_file("res://data/levels/%s.txt" % stage_info["file"]):
		push_error("Stage file missing - returning to map")
		Transition.change_scene("res://scenes/world_map.tscn")
		return
	_rng.seed = hash(stage_info["id"])
	lives = Game.start_lives()
	_build_background()
	_build_tiles()
	_build_abyss()
	entities = Node2D.new()
	entities.name = "Entities"
	add_child(entities)
	_build_collision()
	_spawn_entities()
	_spawn_props()
	_spawn_player()
	_build_ui()
	if dark:
		var cm := CanvasModulate.new()
		cm.color = Color(0.3, 0.27, 0.42)
		add_child(cm)
		player.enable_light()
	_ambient()
	Audio.play_music(meta.get("music", "world1"))
	_intro()


# =================================================================== loading
func _load_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	var in_grid := false
	var rows: Array[String] = []
	while not f.eof_reached():
		var line := f.get_line()
		if not in_grid:
			if line.strip_edges() == "---":
				in_grid = true
				continue
			var eq := line.find("=")
			if eq < 0:
				continue
			var k := line.substr(0, eq)
			var v := line.substr(eq + 1)
			if k == "tip":
				var parts := v.split(",", true, 2)
				tips.append([int(parts[0]), int(parts[1]), parts[2]])
			else:
				meta[k] = v
		else:
			if line == "" and f.eof_reached():
				break
			rows.append("" if line == "." else line)
	f.close()
	h = rows.size()
	for r in rows:
		w = maxi(w, r.length())
	for r in rows:
		grid.append(r.rpad(w))
	world = int(meta.get("world", "1"))
	tileset_world = world if world <= 4 else 2
	tense = meta.get("tense", "present_simple")
	dmin = int(meta.get("dmin", "1"))
	dmax = int(meta.get("dmax", "2"))
	timer_seconds = float(meta.get("timer", "22"))
	dark = meta.get("dark", "0") == "1"
	is_boss = meta.has("boss")
	return h > 0


func cell(x: int, y: int) -> String:
	if y >= h:
		return "#"
	if x < 0 or x >= w or y < 0:
		return " "
	return grid[y][x]


## Darkens the bottom of bottomless pits so they read as dangerous.
func _build_abyss() -> void:
	var dark_col := Color(0.06, 0.03, 0.12, 0.92)
	var x := 0
	while x < w:
		if grid[h - 1][x] == "#":
			x += 1
			continue
		var x0 := x
		while x < w and grid[h - 1][x] != "#":
			x += 1
		var top_row := h - 4
		for nx in [x0 - 1, x]:
			if nx < 0 or nx >= w:
				continue
			for ry in range(h - 10, h):
				if grid[ry][nx] == "#":
					top_row = mini(top_row, ry)
					break
		var top := float(top_row) * T
		var mid := float(h) * T - 6.0
		var bot := float(h) * T + 80.0
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([Vector2(x0 * T, top), Vector2(x * T, top), Vector2(x * T, mid), Vector2(x0 * T, mid),
			Vector2(x0 * T, bot), Vector2(x * T, bot)])
		poly.polygons = [PackedInt32Array([0, 1, 2, 3]), PackedInt32Array([3, 2, 5, 4])]
		poly.vertex_colors = PackedColorArray([Color(dark_col, 0.0), Color(dark_col, 0.0), dark_col, dark_col, dark_col, dark_col])
		poly.z_index = -5
		add_child(poly)


func _is_ground(x: int, y: int) -> bool:
	if x < 0 or x >= w:
		return y >= 0 and cell(clampi(x, 0, w - 1), y) == "#"
	if y < 0:
		return false
	return cell(x, y) == "#"


# =================================================================== building
func _build_background() -> void:
	var bg := Node2D.new()
	bg.name = "Background"
	bg.z_index = -50
	add_child(bg)
	var key: String = meta.get("bg", "w1")
	var scales := [0.0, 0.2, 0.45]
	var count := 1 if key == "vortex" else 3
	for i in count:
		var path := "res://assets/backgrounds/%s_%d.png" % [key, i] if key != "vortex" else "res://assets/backgrounds/vortex.png"
		if not ResourceLoader.exists(path):
			continue
		var p := Parallax2D.new()
		p.scroll_scale = Vector2(scales[i], 0.0)
		p.repeat_size = Vector2(640, 0)
		p.repeat_times = 3
		var s := Sprite2D.new()
		s.texture = load(path)
		s.centered = false
		p.add_child(s)
		bg.add_child(p)


func _make_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/tiles/tiles_w%d.png" % tileset_world)
	src.texture_region_size = Vector2i(T, T)
	for y in 3:
		for x in 16:
			src.create_tile(Vector2i(x, y))
	ts.add_source(src, 0)
	return ts


func _build_tiles() -> void:
	var ts := _make_tileset()
	_back_tiles = TileMapLayer.new()
	_back_tiles.tile_set = ts
	_back_tiles.z_index = -5
	add_child(_back_tiles)
	_tiles = TileMapLayer.new()
	_tiles.tile_set = ts
	add_child(_tiles)
	_bridge_layer = TileMapLayer.new()
	_bridge_layer.tile_set = ts
	add_child(_bridge_layer)
	for y in h:
		for x in w:
			var c := cell(x, y)
			match c:
				"#":
					var m := 0
					if _is_ground(x, y - 1):
						m |= 1
					if _is_ground(x + 1, y):
						m |= 2
					if y + 1 >= h or _is_ground(x, y + 1):
						m |= 4
					if _is_ground(x - 1, y):
						m |= 8
					var variant := 1 if ((x * 7 + y * 13) % 5 == 0) else 0
					_tiles.set_cell(Vector2i(x, y), 0, Vector2i(m, variant))
					_solid[Vector2i(x, y)] = true
				"=":
					var l := cell(x - 1, y) == "="
					var r := cell(x + 1, y) == "="
					var part := 3
					if l and r:
						part = 1
					elif r:
						part = 0
					elif l:
						part = 2
					_tiles.set_cell(Vector2i(x, y), 0, Vector2i(part, 2))
				"^":
					_tiles.set_cell(Vector2i(x, y), 0, Vector2i(4, 2))
				":":
					_back_tiles.set_cell(Vector2i(x, y), 0, Vector2i(8 + (x + y) % 2, 2))
				"b":
					_bridge_layer.set_cell(Vector2i(x, y), 0, Vector2i(7, 2))
	# solid ground continues below the map so pits look like real holes
	# (nothing is drawn under open pits)


func _build_collision() -> void:
	var body := StaticBody2D.new()
	body.name = "Solid"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	# horizontal runs per row, then merge identical runs vertically
	var runs := {}  # "x0:x1" -> Array of [y0, y1]
	var rects := []
	for y in h:
		var x := 0
		while x < w:
			if cell(x, y) == "#":
				var x0 := x
				while x < w and cell(x, y) == "#":
					x += 1
				rects.append(Rect2i(x0, y, x - x0, 1))
			else:
				x += 1
	var merged := []
	var open := {}
	for r in rects:
		var key := "%d:%d" % [r.position.x, r.size.x]
		if open.has(key) and open[key].end.y == r.position.y:
			open[key] = Rect2i(open[key].position, Vector2i(r.size.x, open[key].size.y + 1))
		else:
			if open.has(key):
				merged.append(open[key])
			open[key] = r
	for k in open:
		merged.append(open[k])
	for r in merged:
		var extra := 64 if r.end.y >= h else 0
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(r.size.x * T, r.size.y * T + extra)
		cs.shape = sh
		cs.position = Vector2(r.position.x * T, r.position.y * T) + sh.size / 2.0
		body.add_child(cs)
	# level side walls
	for side in [-1, 1]:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(32, h * T + 800)
		cs.shape = sh
		cs.position = Vector2(-16 if side < 0 else w * T + 16, h * T / 2.0 - 300)
		body.add_child(cs)
	# one-way platforms
	var ow := StaticBody2D.new()
	ow.name = "OneWay"
	ow.collision_layer = 1 << 1
	ow.collision_mask = 0
	add_child(ow)
	for y in h:
		var x := 0
		while x < w:
			if cell(x, y) == "=":
				var x0 := x
				while x < w and cell(x, y) == "=":
					x += 1
				var cs := CollisionShape2D.new()
				var sh := RectangleShape2D.new()
				sh.size = Vector2((x - x0) * T, 6)
				cs.shape = sh
				cs.one_way_collision = true
				cs.position = Vector2(x0 * T + sh.size.x / 2.0, y * T + 3)
				ow.add_child(cs)
			else:
				x += 1
	# spikes
	for y in h:
		for x in w:
			if cell(x, y) == "^":
				var a := Area2D.new()
				a.collision_layer = 1 << 4
				a.monitoring = false
				a.set_meta("kind", "hazard")
				var cs := CollisionShape2D.new()
				var sh := RectangleShape2D.new()
				sh.size = Vector2(14, 7)
				cs.shape = sh
				cs.position = Vector2(x * T + 8, y * T + 12)
				a.add_child(cs)
				entities.add_child(a)


func _feet(x: int, y: int) -> Vector2:
	return Vector2(x * T + 8, (y + 1) * T)


func _spawn_entities() -> void:
	var shard_cells := []
	var switches := []
	var bridge_cells := {}
	for y in h:
		for x in w:
			var c := cell(x, y)
			match c:
				"P":
					start_pos = _feet(x, y)
				"o", "+":
					var p := Pickup.new()
					p.kind = "coin" if c == "o" else "heart"
					p.level = self
					p.position = Vector2(x * T + 8, y * T + 8)
					p.add_to_group("coins" if c == "o" else "hearts")
					entities.add_child(p)
				"*":
					shard_cells.append(Vector2i(x, y))
				"C":
					var cp := Checkpoint.new()
					cp.level = self
					cp.position = _feet(x, y)
					entities.add_child(cp)
				"E":
					var e := ExitPortal.new()
					e.level = self
					e.position = _feet(x, y)
					entities.add_child(e)
				"D", "T":
					var g := GrammarGate.new()
					g.level = self
					g.timed = c == "T"
					g.position = _feet(x, y)
					g.height = (y + 1) * T + 200
					entities.add_child(g)
				"B":
					switches.append(Vector2i(x, y))
				"b":
					bridge_cells[Vector2i(x, y)] = true
				"?":
					var ch := QuestionChest.new()
					ch.level = self
					ch.position = _feet(x, y)
					entities.add_child(ch)
				"S":
					var s := GoldenScroll.new()
					s.level = self
					s.position = _feet(x, y)
					entities.add_child(s)
				"J":
					var sp := Spring.new()
					sp.level = self
					sp.position = _feet(x, y)
					entities.add_child(sp)
				"M", "V":
					var mp := MovingPlatform.new()
					mp.world = tileset_world
					mp.position = Vector2(x * T, y * T)
					var n := 0
					if c == "M":
						while cell(x + n + 1, y) == "-":
							n += 1
						mp.travel = Vector2(n * T, 0)
					else:
						while cell(x, y + n + 1) == "|":
							n += 1
						mp.travel = Vector2(0, n * T)
					entities.add_child(mp)
				"L":
					var lz := Laser.new()
					lz.world = world
					lz.position = Vector2(x * T, y * T)
					var yy := y + 1
					while yy < h and cell(x, yy) != "#":
						yy += 1
					lz.length = (yy - y) * T
					lz.phase = float(x % 7) * 0.45
					entities.add_child(lz)
				"x":
					var cb := CrumbleBlock.new()
					cb.world = tileset_world
					cb.level = self
					cb.position = Vector2(x * T, y * T)
					entities.add_child(cb)
				"t":
					_spawn_torch(Vector2(x * T + 8, y * T + 8))
				"w", "f", "j", "s", "G":
					var en := Enemy.new()
					var kinds := {"w": "walker", "f": "flyer", "j": "jumper", "s": "shooter", "G": "guardian"}
					en.setup(kinds[c], world, self)
					en.position = _feet(x, y)
					if c == "f":
						en.position.y -= 4
					entities.add_child(en)
				"K":
					boss_spawn = _feet(x, y)
				"c":
					crystal_spots.append(Vector2(x * T + 8, y * T + 4))
	# shards, numbered left to right
	shard_cells.sort_custom(func(a, b): return a.x < b.x)
	shard_total = shard_cells.size()
	for i in shard_cells.size():
		var sc: Vector2i = shard_cells[i]
		var rec: Dictionary = Game.stage_record(stage_info["id"])
		var p := Pickup.new()
		p.kind = "shard"
		p.index = i
		p.level = self
		p.position = Vector2(sc.x * T + 8, sc.y * T + 8)
		if rec["shards"][i]:
			p.modulate = Color(1, 1, 1, 0.45)  # already collected in a previous run
		entities.add_child(p)
	# bridges: group connected bridge cells, link each switch to the nearest group
	var groups := []
	var seen := {}
	for c0 in bridge_cells:
		if seen.has(c0):
			continue
		var group := []
		var stack := [c0]
		while not stack.is_empty():
			var cc: Vector2i = stack.pop_back()
			if seen.has(cc) or not bridge_cells.has(cc):
				continue
			seen[cc] = true
			group.append(cc)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				stack.append(cc + d)
		group.sort_custom(func(a, b): return a.x < b.x)
		groups.append(group)
	for sw in switches:
		var best := -1
		var best_d := 1e9
		for i in groups.size():
			var d := Vector2(groups[i][0]).distance_to(Vector2(sw))
			if d < best_d:
				best_d = d
				best = i
		var bs := BridgeSwitch.new()
		bs.level = self
		bs.position = _feet(sw.x, sw.y)
		if best >= 0:
			bs.cells = groups[best]
		entities.add_child(bs)
	# tips
	for t in tips:
		var tip := TipSign.new()
		tip.text = t[2]
		tip.level = self
		tip.position = Vector2(t[0] * T + 8, t[1] * T + 8)
		entities.add_child(tip)


func _spawn_torch(pos: Vector2) -> void:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = FX.frames("res://assets/sprites/props/w3_torch.png", 16, 16, {"burn": [[0, 1], 6, true]})
	s.play("burn")
	s.frame = _rng.randi() % 2
	s.position = pos
	s.z_index = -2
	entities.add_child(s)
	var l := PointLight2D.new()
	l.texture = load("res://assets/sprites/light.png")
	l.color = Color(1.0, 0.7, 0.35)
	l.texture_scale = 2.0
	l.energy = 1.0
	l.position = Vector2(0, -2)
	s.add_child(l)
	var tw := l.create_tween().set_loops()
	tw.tween_property(l, "energy", 0.8, 0.2 + _rng.randf() * 0.2)
	tw.tween_property(l, "energy", 1.1, 0.2 + _rng.randf() * 0.2)


func _spawn_props() -> void:
	if is_boss or not PROPS.has(world):
		return
	var list: Array = PROPS[world]
	var last_x := -10
	for x in range(2, w - 2):
		for y in range(1, h):
			if cell(x, y) != "#" or _is_ground(x, y - 1):
				continue
			var above := cell(x, y - 1)
			if above != " ":
				break
			if x - last_x < 3 or _rng.randf() > 0.16:
				break
			# keep props away from gameplay objects
			var clear := true
			for dx in range(-1, 3):
				for dy in range(1, 4):
					var cc := cell(x + dx, y - dy)
					if cc != " " and cc != "o":
						clear = false
			if not clear:
				break
			var name: String = list[_rng.randi() % list.size()]
			if name == "w1_fence":
				var run := _fence_run(x, y)
				if run < 3:
					break
				_place_fence(x, y, run)
				last_x = x + run
				break
			var tex: Texture2D = load("res://assets/sprites/props/%s.png" % name)
			if tex.get_width() > 16 and (cell(x + 1, y) != "#" or _is_ground(x + 1, y - 1)):
				break
			var s := Sprite2D.new()
			s.texture = tex
			s.centered = false
			s.position = Vector2(x * T, y * T - tex.get_height())
			s.z_index = -3
			if name == "w2_neonsign" or name == "w4_beacon":
				var tw := s.create_tween().set_loops()
				tw.tween_property(s, "modulate", Color(1.4, 1.4, 1.4), 0.6)
				tw.tween_property(s, "modulate", Color.WHITE, 0.6)
			add_child(s)
			last_x = x
			break


## How many tiles (up to 6) a fence can run along flat, empty ground from x.
func _fence_run(x: int, y: int) -> int:
	var n := 0
	while n < 6 and x + n < w - 2:
		var xx := x + n
		if cell(xx, y) != "#" or _is_ground(xx, y - 1):
			break
		var ok := true
		for dy in range(1, 4):
			var cc := cell(xx, y - dy)
			if cc != " " and cc != "o":
				ok = false
		if not ok:
			break
		n += 1
	return n


## A continuous fence: tileable segments closed by an end post.
func _place_fence(x: int, y: int, run: int) -> void:
	for i in run:
		var s := Sprite2D.new()
		s.texture = load("res://assets/sprites/props/%s.png" % ("w1_fence" if i < run - 1 else "w1_fence_end"))
		s.centered = false
		s.position = Vector2((x + i) * T, y * T - 16)
		s.z_index = -3
		s.name = "Fence%d_%d" % [x, i]
		add_child(s)


func _spawn_player() -> void:
	player = Player.new()
	player.level = self
	player.position = start_pos
	player.gravity_scale = float(meta.get("gravity", "1.0"))
	entities.add_child(player)
	checkpoint_pos = start_pos
	player.camera.limit_left = 0
	player.camera.limit_right = w * T
	player.camera.limit_top = 0
	player.camera.limit_bottom = h * T
	if is_boss:
		player.camera.look_ahead = false
	player.hp_changed.connect(func(_a, _b): hud.refresh())
	player.died.connect(_on_player_died)
	# interaction prompt
	_prompt = Node2D.new()
	_prompt.z_index = 60
	_prompt.visible = false
	add_child(_prompt)
	var pc := PanelContainer.new()
	pc.theme_type_variation = "ToastPanel"
	_prompt_label = Label.new()
	_prompt_label.add_theme_font_size_override("font_size", 11)
	pc.add_child(_prompt_label)
	_prompt.add_child(pc)


func _build_ui() -> void:
	hud = HUD.new()
	hud.level = self
	add_child(hud)
	qlayer = CanvasLayer.new()
	qlayer.layer = 20
	qlayer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(qlayer)
	overlay_layer = CanvasLayer.new()
	overlay_layer.layer = 30
	overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay_layer)
	hud.refresh()
	var touch := TouchControls.new()
	touch.blocked = func() -> bool: return busy or finished or paused_menu != null or player == null or player.dead
	touch.use_ready = func() -> bool: return _focus != null
	add_child(touch)


func _ambient() -> void:
	var p := CPUParticles2D.new()
	p.texture = FX.px_tex()
	p.amount = 28
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(360, 200)
	p.position = Vector2(0, 0)
	p.z_index = 15
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.6
	match world:
		1:
			p.color = Color(1, 0.75, 0.85, 0.8)
			p.gravity = Vector2(-6, 14)
			p.initial_velocity_min = 5
			p.initial_velocity_max = 15
		2:
			p.color = Color(0.2, 0.95, 1.0, 0.8)
			p.gravity = Vector2(0, -10)
		3:
			p.color = Color(1.0, 0.6, 0.25, 0.9) if not dark else Color(0.6, 1.0, 0.9, 0.7)
			p.gravity = Vector2(4, -12)
		4:
			p.color = Color(1, 1, 1, 0.7)
			p.gravity = Vector2(-18, 0)
		_:
			p.color = Color(1, 0.85, 0.3, 0.8)
			p.gravity = Vector2(0, -16)
	player.camera.add_child(p)


func _intro() -> void:
	var title := "%s  %s" % [stage_info["id"], stage_info["name"].to_upper()]
	var sub: String = Game.WORLDS[world]["name"] + "  -  " + Game.WORLDS[world]["tense_name"]
	if is_boss:
		_start_boss()
		return
	hud.banner(title, sub, Game.WORLDS[world]["color"].lightened(0.3))
	# first visit to a world: show the tense card
	if world <= 4 and not world in Game.data["worlds_seen"]:
		Game.data["worlds_seen"].append(world)
		Game.save_game()
		await get_tree().create_timer(0.6).timeout
		await show_tense_card()


func show_tense_card() -> void:
	busy = true
	get_tree().paused = true
	var card := TenseCard.new()
	card.tense = tense
	overlay_layer.add_child(card)
	await card.closed
	get_tree().paused = false
	player.lock_jump_briefly()
	busy = false


# =================================================================== loop
func _physics_process(delta: float) -> void:
	if player == null or finished:
		return
	if not busy:
		elapsed += delta
	# falling into a pit
	if not player.dead and player.global_position.y > h * T + 24:
		_fell_in_pit()
	_update_interaction()


func _update_interaction() -> void:
	if busy or player.dead or player.controls_locked:
		_prompt.visible = false
		_focus = null
		return
	var best: Node = null
	var best_d := 1e9
	for n in get_tree().get_nodes_in_group("interactable"):
		if not n.can_interact():
			continue
		var d: Vector2 = n.interact_pos() - player.global_position
		if absf(d.x) < 30 and absf(d.y) < 34 and d.length() < best_d:
			best = n
			best_d = d.length()
	_focus = best
	if best:
		_prompt.visible = true
		_prompt_label.text = "[%s] " % Game.key_name("interact") + best.prompt_text()
		var pc: Control = _prompt.get_child(0)
		_prompt.global_position = best.interact_pos() + Vector2(-pc.size.x / 2.0, -42 + sin(elapsed * 5.0) * 1.5)
		if Input.is_action_just_pressed("interact"):
			best.interact(player)
	else:
		_prompt.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not busy and not finished and paused_menu == null:
		get_viewport().set_input_as_handled()
		open_pause()


func open_pause() -> void:
	get_tree().paused = true
	Audio.sfx("pause")
	paused_menu = PauseMenu.new()
	paused_menu.level = self
	overlay_layer.add_child(paused_menu)
	paused_menu.tree_exited.connect(func(): paused_menu = null)


func shake(amount: float, time := 0.3) -> void:
	if player and player.camera:
		player.camera.shake(amount, time)


func shard_saved(i: int) -> bool:
	return bool(Game.stage_record(stage_info["id"])["shards"][i])


# =================================================================== pickups
func on_pickup(p: Pickup) -> void:
	match p.kind:
		"coin":
			Game.add_coins(1)
			coins_run += 1
			Audio.sfx("coin", 0.05)
			FX.sparkle(entities, p.global_position, Color("ffd23f"))
			hud.bump_coins()
		"heart":
			player.heal(1)
			Audio.sfx("heart")
			FX.float_text(entities, p.global_position, "+1 HEART", Color("ff5d73"))
		"shard":
			shards_run[p.index] = true
			Audio.sfx("shard")
			FX.burst(entities, p.global_position, Color("5effd8"), 20, 110, 0.7, 60)
			FX.float_text(entities, p.global_position + Vector2(0, -8), "TIME SHARD!", Color("5effd8"), 13)
			_award_xp(20, p.global_position)
	hud.refresh()


func magnet_coins(pos: Vector2) -> void:
	for c in get_tree().get_nodes_in_group("coins"):
		if c.magnet_target == null and not c.collected and c.global_position.distance_squared_to(pos) < 64.0 * 64.0:
			c.magnet_target = player


func on_checkpoint(cp: Node, announce: bool) -> void:
	if current_checkpoint and current_checkpoint != cp and is_instance_valid(current_checkpoint):
		current_checkpoint.deactivate()
	current_checkpoint = cp
	checkpoint_pos = cp.global_position
	if announce:
		FX.float_text(entities, cp.global_position + Vector2(0, -40), "CHECKPOINT", Color("5effd8"))
		if player.hp < player.max_hp:
			player.heal(1)


func on_enemy_defeated(e: Enemy, guardian: bool) -> void:
	Game.record_enemy(guardian)
	_award_xp(15 if guardian else 5, e.global_position)


func _award_xp(n: int, pos: Vector2) -> void:
	xp_run += n
	Game.add_xp(n)
	FX.float_text(entities, pos + Vector2(0, -14), "+%d XP" % n, Color("5effa0"), 11)
	hud.refresh()


func spawn_projectile(pos: Vector2, vel: Vector2, tex := "bolt", opts := {}) -> Projectile:
	var p := Projectile.new()
	p.tex_name = tex
	p.velocity = vel
	p.level = self
	p.position = pos
	p.fall_accel = opts.get("gravity", 0.0)
	p.life = opts.get("life", 5.0)
	p.pierce_walls = opts.get("pierce", false)
	p.homing = opts.get("homing", 0.0)
	p.spin = opts.get("spin", 0.0)
	entities.add_child(p)
	return p


# =================================================================== questions
## Shows a question and returns true when answered correctly.
func ask(title: String, q_tense := "", lo := -1, hi := -1, time := 0.0, xp_reward := -1) -> bool:
	busy = true
	_prompt.visible = false
	var t := tense if q_tense == "" else q_tense
	var q := Questions.get_question(t, dmin if lo < 0 else lo, dmax if hi < 0 else hi)
	var xp := xp_reward if xp_reward >= 0 else 10 + 5 * int(q.get("difficulty", 1))
	var panel := QuestionPanel.new()
	qlayer.add_child(panel)
	get_tree().paused = true
	var ok: bool = await panel.run(q, {"title": title, "time": time, "xp": xp})
	if not is_inside_tree():
		return ok
	get_tree().paused = false
	Game.record_answer(ok, panel.answer_time if ok else 99.0, time > 0.0)
	if ok:
		correct_run += 1
		_award_xp(xp + (5 if Game.streak >= 3 else 0), player.global_position)
	else:
		wrong_run += 1
	player.lock_jump_briefly()
	busy = false
	hud.refresh()
	return ok


func gate_challenge(gate: GrammarGate) -> void:
	if busy:
		return
	gate.busy = true
	var ok := await ask("TIMED GATE" if gate.timed else "GRAMMAR GATE", "", -1, -1, timer_seconds if gate.timed else 0.0)
	gate.busy = false
	if ok:
		gate.open()
		shake(3.0, 0.3)
	else:
		FX.float_text(entities, gate.global_position + Vector2(0, -60), "Try again!", Color("ff5d73"))


func bridge_challenge(sw: BridgeSwitch) -> void:
	if busy:
		return
	sw.busy = true
	var ok := await ask("BRIDGE CRYSTAL")
	sw.busy = false
	if not ok:
		FX.float_text(entities, sw.global_position + Vector2(0, -40), "Try again!", Color("ff5d73"))
		return
	sw.activate()
	Audio.sfx("bridge")
	var body := StaticBody2D.new()
	body.collision_layer = 1
	add_child(body)
	for i in sw.cells.size():
		var c: Vector2i = sw.cells[i]
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(T, T)
		cs.shape = sh
		cs.position = Vector2(c.x * T + 8, c.y * T + 8)
		body.add_child(cs)
		get_tree().create_timer(i * 0.05).timeout.connect(func():
			if is_inside_tree():
				_bridge_layer.set_cell(c, 0, Vector2i(6, 2))
				FX.sparkle(entities, Vector2(c.x * T + 8, c.y * T + 8), Color("ffd23f")))


func chest_challenge(chest: QuestionChest) -> void:
	if busy:
		return
	chest.busy = true
	var ok := await ask("BONUS CHEST", "", maxi(1, dmin), mini(3, dmax + 1))
	chest.busy = false
	chest.open(ok)
	if ok:
		Audio.sfx("chest")
		Game.add_coins(15)
		coins_run += 15
		FX.burst(entities, chest.global_position + Vector2(0, -10), Color("ffd23f"), 24, 130, 0.8)
		FX.float_text(entities, chest.global_position + Vector2(0, -30), "+15 COINS", Color("ffd23f"), 13)
	else:
		FX.float_text(entities, chest.global_position + Vector2(0, -30), "The chest is empty...", Color("a9a3d1"))
	hud.refresh()


func scroll_challenge(scroll: GoldenScroll) -> void:
	if busy:
		await get_tree().create_timer(0.3).timeout
	busy = true
	hud.banner("BONUS CHALLENGE!", "3 timed questions - win coins and a hint token", Color("ffd23f"), 1.6)
	Audio.sfx("achievement")
	await get_tree().create_timer(1.2).timeout
	var good := 0
	for i in 3:
		var ok := await ask("GOLDEN SCROLL %d/3" % (i + 1), "", dmin, mini(3, dmax + 1), 15.0)
		busy = true
		if ok:
			good += 1
			Game.add_coins(10)
			coins_run += 10
	busy = false
	if good == 3:
		Game.data["hint_tokens"] = int(Game.data["hint_tokens"]) + 1
		Game.unlock("scroll")
		hud.banner("PERFECT SCROLL!", "+30 coins and +1 hint token", Color("5effa0"), 1.8)
	else:
		hud.banner("SCROLL COMPLETE", "%d / 3 correct  (+%d coins)" % [good, good * 10], Color("ffd23f"), 1.8)
	hud.refresh()


func guardian_challenge(e: Enemy) -> void:
	if busy or not e.can_challenge() or player.invuln > 0.0:
		return
	busy = true
	var ok := await ask("GRAMMAR GUARDIAN", "", maxi(dmin, 2), 3)
	if not is_instance_valid(e):
		return
	if ok:
		e.defeat()
		on_enemy_defeated(e, true)
		shake(4.0, 0.3)
	else:
		e.guard_cooldown()
		player.hurt(e.global_position.x)


# =================================================================== death / respawn
func _fell_in_pit() -> void:
	player.hp -= 1
	player.hurt_this_stage = true
	Audio.sfx("hurt")
	if player.hp <= 0:
		player.die()
		return
	player.hp_changed.emit(player.hp, player.max_hp)
	Transition.flash(Color(0, 0, 0, 0.8), 0.3)
	player.global_position = checkpoint_pos
	player.velocity = Vector2.ZERO
	player.invuln = 1.2
	player.camera.reset_smoothing()


func _on_player_died() -> void:
	shake(6.0, 0.4)
	await get_tree().create_timer(1.1).timeout
	if not is_inside_tree():
		return
	lives -= 1
	hud.refresh()
	if lives <= 0:
		_game_over()
		return
	Transition.flash(Color(0.05, 0.03, 0.12, 1.0), 0.5)
	player.respawn(checkpoint_pos)
	if boss and is_instance_valid(boss):
		boss.on_player_respawn()
	hud.refresh()
	hud.banner("LIVES LEFT: %d" % lives, "", Color("ff5d73"), 1.0)


func _game_over() -> void:
	finished = true
	Audio.play_jingle("jingle_gameover")
	var o := StageOverlay.new()
	o.level = self
	o.mode = "gameover"
	overlay_layer.add_child(o)
	get_tree().paused = true


# =================================================================== completion
func on_exit_reached(_e: Node) -> void:
	if finished:
		return
	complete_stage()


func complete_stage() -> void:
	finished = true
	player.celebrate()
	_prompt.visible = false
	Audio.sfx("portal")
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree():
		return
	Audio.play_jingle("jingle_victory" if is_boss else "jingle_clear")
	for i in 3:
		if shards_run[i]:
			Game.collect_shard(stage_info["id"], i)
	var bonus := 150 if is_boss else 50
	Game.add_xp(bonus)
	xp_run += bonus
	if is_boss:
		Game.add_coins(100)
		coins_run += 100
	Game.complete_stage(stage_index, elapsed, wrong_run == 0 and correct_run > 0)
	var o := StageOverlay.new()
	o.level = self
	o.mode = "clear"
	overlay_layer.add_child(o)
	get_tree().paused = true


func next_scene_after_clear() -> void:
	get_tree().paused = false
	if stage_info["id"] == "5-1":
		Transition.change_scene("res://scenes/ending.tscn")
	elif is_boss:
		Game.data["pending_story"] = "world_%d" % world
		Transition.change_scene("res://scenes/story.tscn")
	else:
		var home := Game.home_due_after(String(stage_info["id"]))
		if home > 0:
			# first time through: Tempo goes home and checks the group chat
			Game.home_world = home
			Transition.change_scene("res://scenes/home.tscn")
			return
		Transition.change_scene("res://scenes/world_map.tscn")


func restart() -> void:
	get_tree().paused = false
	Transition.change_scene("res://scenes/level.tscn")


func to_map() -> void:
	get_tree().paused = false
	Transition.change_scene("res://scenes/world_map.tscn")


# =================================================================== bosses
func _start_boss() -> void:
	var scripts := {
		"routine": BossRoutine, "glitch": BossGlitch, "king": BossKing, "will": BossWill, "paradox": BossParadox,
	}
	var cls = scripts.get(meta.get("boss", "routine"), BossRoutine)
	boss = cls.new()
	boss.level = self
	boss.position = boss_spawn
	entities.add_child(boss)
	player.controls_locked = true
	await get_tree().create_timer(0.8).timeout
	hud.banner(boss.display_name, boss.subtitle, Color("ff5d73"), 2.2)
	Audio.sfx("boss_roar")
	shake(6.0, 0.8)
	boss.intro()
	await get_tree().create_timer(2.6).timeout
	if not is_inside_tree():
		return
	await show_boss_guide()
	if not is_inside_tree():
		return
	player.controls_locked = false
	hud.show_boss(boss.display_name, boss.max_hits)
	boss.start()


## The "How to win" card: explains the crystal loop before every boss fight.
func show_boss_guide() -> void:
	busy = true
	get_tree().paused = true
	var g := BossGuide.new()
	g.boss_name = boss.display_name
	g.hits = boss.max_hits
	g.tip = boss.tip
	overlay_layer.add_child(g)
	await g.closed
	if not is_inside_tree():
		return
	get_tree().paused = false
	player.lock_jump_briefly()
	busy = false


func spawn_crystal() -> void:
	if get_tree().get_nodes_in_group("boss_crystal").size() > 0 or crystal_spots.is_empty():
		return
	var spots := crystal_spots.duplicate()
	spots.shuffle()
	var best: Vector2 = spots[0]
	# prefer a spot away from the boss but reachable
	for s in spots:
		if boss and s.distance_to(boss.global_position) > 90:
			best = s
			break
	var c := BossCrystal.new()
	c.level = self
	c.position = best
	entities.add_child(c)


func boss_crystal_touched(c: BossCrystal) -> void:
	if busy or boss == null or not is_instance_valid(boss) or boss.defeated:
		return
	c.collect()
	var lo: int = boss.question_difficulty().x
	var hi: int = boss.question_difficulty().y
	var ok := await ask("BOSS CHALLENGE", boss.question_tense(), lo, hi, boss.question_time(), 20 + 5 * hi)
	if not is_instance_valid(boss):
		return
	# after every answer: clear the screen and give a short safe moment
	boss.on_player_respawn()
	if not player.dead:
		player.invuln = maxf(player.invuln, 1.2)
	if ok:
		boss.take_hit()
		hud.set_boss(boss.max_hits - boss.hits)
		if not player.dead and player.hp < player.max_hp and not boss.defeated:
			player.heal(1)
			FX.float_text(entities, player.global_position + Vector2(0, -28), "+1 HEART", Color("ff5d73"), 11)
	else:
		boss.enrage()
		hud.boss_hint("Wrong answer! The boss got a bit faster.", Color("ff8a9a"))


func on_boss_defeated() -> void:
	hud.hide_boss()
	hud.boss_hint("")
	if not player.hurt_this_stage:
		Game.unlock("flawless")
	var ach := {"routine": "boss1", "glitch": "boss2", "king": "boss3", "will": "boss4", "paradox": "final"}
	Game.unlock(ach.get(meta.get("boss", ""), "boss1"))
	Game.data["stats"]["bosses"] = int(Game.data["stats"]["bosses"]) + 1
	if meta.get("boss", "") == "paradox":
		Game.data["game_completed"] = true
		if not "shadow" in Game.data["skins"]:
			Game.data["skins"].append("shadow")
	for p in get_tree().get_nodes_in_group("boss_projectile"):
		p.queue_free()
	await get_tree().create_timer(1.0).timeout
	var banner_text := "TIMELINE RESTORED!" if world == 5 else "WORLD RESTORED!"
	hud.banner(banner_text, Game.WORLDS[world]["tense_name"] + " mastered!", Color("5effa0"), 2.0)
	await get_tree().create_timer(2.2).timeout
	if is_inside_tree():
		complete_stage()
