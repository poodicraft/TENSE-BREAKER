class_name Boss
extends Node2D
## Base class for all bosses. A fight is a simple, readable loop:
##   1. the boss does ONE attack (always announced by a warning flash),
##   2. then it rests for a few seconds and a Grammar Crystal appears,
##   3. touching the crystal asks a question: a right answer hits the boss.
## Wrong answers make the boss a little faster (capped, never unfair).

const FLOOR_Y := 320.0
const ARENA_L := 24.0
const ARENA_R := 616.0

var level: Node
var display_name := "BOSS"
var subtitle := ""
var sheet := "res://assets/sprites/boss_routine.png"
var frame_size := Vector2i(64, 64)
var max_hits := 4
var hits := 0
var rage := 0.0
var defeated := false
var stunned := false
var floating := false
var attacks: Array[String] = []
var question_seconds := 28.0
## One short sentence on how to dodge this boss (shown on the How-to-win card).
var tip := ""
var resting := false

var sprite: AnimatedSprite2D
var body_area: Area2D
var _t := 0.0
var _last_attack := ""
var _base_y := 0.0
var _running := false


func _ready() -> void:
	add_to_group("boss")
	_setup()
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = FX.frames(sheet, frame_size.x, frame_size.y, {
		"idle": [[0, 1], 3, true], "attack": [[2], 1, false], "hurt": [[3], 1, false]})
	sprite.position = Vector2(0, -frame_size.y / 2.0)
	sprite.play("idle")
	add_child(sprite)
	var shadow := Sprite2D.new()
	shadow.texture = load("res://assets/sprites/glow.png")
	shadow.modulate = Color(0, 0, 0, 0.35)
	shadow.scale = Vector2(2.0, 0.4)
	shadow.name = "Shadow"
	shadow.show_behind_parent = true
	add_child(shadow)
	body_area = Area2D.new()
	body_area.collision_layer = 1 << 4
	body_area.monitoring = false
	body_area.set_meta("kind", "boss")
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(frame_size) * Vector2(0.62, 0.7)
	cs.shape = sh
	cs.position = Vector2(0, -frame_size.y * 0.45)
	body_area.add_child(cs)
	add_child(body_area)
	_post_setup()


## Override: per-boss configuration (called before the sprite is built).
func _setup() -> void:
	pass


## Override: extra nodes after the sprite exists.
func _post_setup() -> void:
	pass


func _process(delta: float) -> void:
	_t += delta
	var shadow := get_node_or_null("Shadow")
	if shadow:
		shadow.global_position = Vector2(global_position.x, FLOOR_Y - 2)
		var hgt := clampf((FLOOR_Y - global_position.y) / 200.0, 0.0, 1.0)
		shadow.modulate.a = 0.35 * (1.0 - hgt * 0.7)
	if floating and not defeated and not stunned:
		sprite.position.y = -frame_size.y / 2.0 + sin(_t * 2.5) * 3.0
	if level and is_instance_valid(level.player) and not defeated:
		sprite.flip_h = level.player.global_position.x < global_position.x if _faces_player() else false


func _faces_player() -> bool:
	return true


func intro() -> void:
	var target := position
	position.y = -80
	var tw := create_tween()
	tw.tween_property(self, "position", target, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		level.shake(6.0, 0.4)
		Audio.sfx("slam"))


func start() -> void:
	_base_y = position.y
	if not _running:
		_running = true
		_loop()


func _loop() -> void:
	# open with a free crystal so the player learns the loop right away
	await _rest()
	while _alive():
		while stunned and _alive():
			await wait(0.1)
		if not _alive():
			return
		var choice := _pick_attack()
		sprite.play("attack")
		_hint("attack")
		await run_attack(choice)
		if not _alive():
			return
		sprite.play("idle")
		await _rest()


## Seconds the boss rests after each attack (a little shorter as it weakens).
func rest_time() -> float:
	return 5.0 - 1.2 * float(hits) / float(max_hits)


## The calm window: a crystal appears and the boss stops attacking until the
## crystal is used (and the question answered) or the rest time runs out.
func _rest() -> void:
	if not _alive():
		return
	resting = true
	_clear_attacks()
	level.spawn_crystal()
	_hint("rest")
	var t := 0.0
	var limit := rest_time()
	while _alive() and t < limit and not stunned:
		await wait(0.1)
		t += 0.1
	while stunned and _alive():
		await wait(0.1)
	resting = false
	if _alive():
		await wait(0.5)


## Leftover bullets fade away when the boss rests, so the calm is real.
func _clear_attacks() -> void:
	for p in get_tree().get_nodes_in_group("boss_projectile"):
		if is_instance_valid(p) and p is Node2D:
			FX.burst(level.entities, p.global_position, Color(1, 1, 1, 0.8), 4, 40, 0.25, 0)
			p.queue_free()
	for m in get_tree().get_nodes_in_group("boss_minion"):
		if is_instance_valid(m) and m.alive:
			m.defeat()


func _hint(state: String) -> void:
	if level == null or level.hud == null:
		return
	match state:
		"rest":
			level.hud.boss_hint("The boss is resting! Touch the CRYSTAL and answer!", Color("ffd23f"))
		"attack":
			level.hud.boss_hint("Dodge! Red flashes show where the attack will land.", Color("ff8a9a"))


func _pick_attack() -> String:
	var options := attacks.duplicate()
	if options.size() > 1:
		options.erase(_last_attack)
	var c: String = options.pick_random()
	_last_attack = c
	return c


## Override to add boss-specific attacks; base offers the shared library.
func run_attack(name: String) -> void:
	match name:
		"slam": await atk_slam()
		"rings": await atk_rings()
		"gears": await atk_gears()
		"laser": await atk_laser_sweep()
		"rain": await atk_pixel_rain()
		"dash": await atk_dash()
		"minions": await atk_minions()
		"fireballs": await atk_fireball_fan()
		"swords": await atk_sword_rain()
		"pillars": await atk_bone_pillars()
		"missiles": await atk_missiles()
		"bombs": await atk_bombs()
		"meteors": await atk_meteors()
		"drop": await atk_drop_slam()
		_: await wait(0.5)


# ------------------------------------------------------------------ helpers
func _alive() -> bool:
	return not defeated and is_inside_tree()


func wait(t: float) -> void:
	if not is_inside_tree():
		return
	await get_tree().create_timer(maxf(0.01, t), false).timeout


func tempo() -> float:
	return 1.0 + 0.2 * float(hits) / float(max_hits) + rage


func tm(t: float) -> float:
	return t / tempo()


func player_pos() -> Vector2:
	if level and is_instance_valid(level.player):
		return level.player.global_position
	return Vector2(320, FLOOR_Y)


func proj(pos: Vector2, vel: Vector2, tex: String, opts := {}) -> Projectile:
	var p: Projectile = level.spawn_projectile(pos, vel, tex, opts)
	p.add_to_group("boss_projectile")
	return p


func warn_rect(rect: Rect2, time: float, color := Color(1, 0.2, 0.3)) -> void:
	var r := ColorRect.new()
	r.position = rect.position
	r.size = rect.size
	r.color = Color(color, 0.0)
	r.z_index = 4
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	level.entities.add_child(r)
	var tw := r.create_tween().set_loops(int(ceil(time / 0.2)))
	tw.tween_property(r, "color:a", 0.45, 0.1)
	tw.tween_property(r, "color:a", 0.1, 0.1)
	get_tree().create_timer(time, false).timeout.connect(r.queue_free)
	Audio.sfx("warning", 0.0, -8.0)


func hazard_rect(rect: Rect2, time: float, color := Color(1, 0.4, 0.8), visual := true) -> Area2D:
	var a := Area2D.new()
	a.collision_layer = 1 << 4
	a.monitoring = false
	a.set_meta("kind", "hazard")
	a.position = rect.position
	a.add_to_group("boss_projectile")
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = rect.size
	cs.shape = sh
	cs.position = rect.size / 2.0
	a.add_child(cs)
	if visual:
		var r := ColorRect.new()
		r.size = rect.size
		r.color = color
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		a.add_child(r)
		var core := ColorRect.new()
		core.size = Vector2(rect.size.x, rect.size.y * 0.4) if rect.size.x > rect.size.y else Vector2(rect.size.x * 0.4, rect.size.y)
		core.position = (rect.size - core.size) / 2.0
		core.color = Color(1, 1, 1, 0.9)
		core.mouse_filter = Control.MOUSE_FILTER_IGNORE
		a.add_child(core)
	a.z_index = 6
	level.entities.add_child(a)
	get_tree().create_timer(time, false).timeout.connect(a.queue_free)
	return a


func explode_at(pos: Vector2, radius := 22.0) -> void:
	FX.burst(level.entities, pos, Color("ffb347"), 18, 120, 0.5, 100, 1.5)
	FX.burst(level.entities, pos, Color("ff3b5c"), 10, 80, 0.4, 0, 1.2)
	Audio.sfx("explosion", 0.1, -4.0)
	hazard_rect(Rect2(pos - Vector2(radius, radius), Vector2(radius, radius) * 2), 0.18, Color(1, 0.7, 0.3, 0.0), false)
	level.shake(3.0, 0.2)


func hover_to(target: Vector2, time: float) -> void:
	var tw := create_tween()
	tw.tween_property(self, "position", target, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


# ------------------------------------------------------------------ attack library
func atk_slam() -> void:
	# hop toward the player, land with shockwaves on both sides
	for i in (2 if hits >= max_hits / 2 else 1):
		var tx := clampf(player_pos().x, ARENA_L + 30, ARENA_R - 30)
		warn_rect(Rect2(tx - 30, FLOOR_Y - 12, 60, 12), tm(0.6))
		await wait(tm(0.6))
		if not _alive():
			return
		var start := position
		var dur := tm(0.8)
		var tw := create_tween()
		tw.tween_method(func(k: float):
			position = Vector2(lerpf(start.x, tx, k), lerpf(start.y, FLOOR_Y, k) - sin(k * PI) * 130.0), 0.0, 1.0, dur)
		await tw.finished
		if not _alive():
			return
		position.y = FLOOR_Y
		level.shake(7.0, 0.35)
		Audio.sfx("slam")
		FX.dust(level.entities, position + Vector2(-16, 0), -1.0)
		FX.dust(level.entities, position + Vector2(16, 0), 1.0)
		for d in [-1, 1]:
			proj(Vector2(position.x + d * 26, FLOOR_Y - 6), Vector2(d * 130.0 * tempo(), 0), "shockwave", {"life": 4.0})
		await wait(tm(0.7))


func atk_rings() -> void:
	Audio.sfx("bell")
	sprite.play("attack")
	# a slow, gappy ring of bells: slip through a gap or hop onto a platform
	await wait(tm(0.6))
	var n := 6 if hits < max_hits / 2 else 8
	for wave in (1 if hits < max_hits / 2 else 2):
		var off := wave * PI / n
		for i in n:
			var a := off + TAU * i / n
			proj(global_position + Vector2(0, -frame_size.y * 0.6), Vector2.from_angle(a) * 62.0 * tempo(), "ring", {"pierce": true, "life": 6.0})
		Audio.sfx("bell", 0.1, -4.0)
		await wait(tm(1.0))


func atk_gears() -> void:
	for i in (2 if hits < max_hits / 2 else 3):
		var to := player_pos() - global_position
		var vx := clampf(to.x * 1.1, -200, 200) + randf_range(-30, 30)
		proj(global_position + Vector2(0, -frame_size.y * 0.7), Vector2(vx, -260), "gear", {"gravity": 420.0, "spin": 10.0, "life": 4.0})
		Audio.sfx("shoot")
		await wait(tm(0.6))


func atk_laser_sweep() -> void:
	var side := -1 if player_pos().x > 320 else 1
	await hover_to(Vector2(320 + side * 250, player_pos().y - 20), tm(0.6))
	if not _alive():
		return
	var y := clampf(player_pos().y - 10, 120, FLOOR_Y - 12)
	warn_rect(Rect2(ARENA_L, y - 6, ARENA_R - ARENA_L, 12), tm(0.9))
	await wait(tm(0.9))
	if not _alive():
		return
	Audio.sfx("laser")
	level.shake(4.0, 0.4)
	hazard_rect(Rect2(ARENA_L, y - 5, ARENA_R - ARENA_L, 10), 0.5, Color(1.0, 0.17, 0.84, 0.85))
	await wait(0.6)
	await hover_to(Vector2(320 + side * 180, _base_y), tm(0.5))


func atk_pixel_rain() -> void:
	var cols := []
	var px := player_pos().x
	cols.append(px)
	for i in 3 + int(rage * 4):
		cols.append(randf_range(ARENA_L + 16, ARENA_R - 16))
	for x in cols:
		warn_rect(Rect2(x - 8, 32, 16, FLOOR_Y - 32), tm(0.8), Color(0.2, 0.95, 1.0))
	await wait(tm(0.8))
	for x in cols:
		proj(Vector2(x, 24), Vector2(0, 240 * tempo()), "glitch_block", {"life": 3.0})
	Audio.sfx("shoot")
	await wait(0.6)


func atk_dash() -> void:
	var side := -1 if position.x > 320 else 1
	await hover_to(Vector2(320 - side * 270, FLOOR_Y - 18), tm(0.6))
	if not _alive():
		return
	warn_rect(Rect2(ARENA_L, FLOOR_Y - 42, ARENA_R - ARENA_L, 40), tm(0.7))
	await wait(tm(0.7))
	Audio.sfx("laser")
	var tw := create_tween()
	tw.tween_property(self, "position:x", 320 + side * 270, tm(0.7)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	level.shake(4.0, 0.3)
	await hover_to(Vector2(position.x, _base_y), tm(0.5))


func atk_minions() -> void:
	var alive_minions := get_tree().get_nodes_in_group("boss_minion").size()
	if alive_minions >= 2:
		await atk_pixel_rain()
		return
	Audio.sfx("teleport")
	for i in 2:
		var e := Enemy.new()
		e.setup("flyer", level.world if level.world <= 4 else 2, level)
		e.position = global_position + Vector2(-30 + i * 60, -20)
		e.add_to_group("boss_minion")
		level.entities.add_child(e)
		FX.burst(level.entities, e.position, Color("2ef2ff"), 10, 60, 0.4, 0)
		get_tree().create_timer(9.0, false).timeout.connect(e.defeat)
	await wait(tm(0.8))


func atk_fireball_fan() -> void:
	# teleport, then shoot a fan of fireballs at the player
	await teleport_random()
	if not _alive():
		return
	for volley in 2:
		var to := (player_pos() + Vector2(0, -8) - global_position + Vector2(0, frame_size.y * 0.5)).normalized()
		var n := 3 if hits < max_hits / 2 else 5
		for i in n:
			var a := to.angle() + (i - (n - 1) / 2.0) * 0.22
			proj(global_position + Vector2(0, -frame_size.y * 0.5), Vector2.from_angle(a) * 120.0 * tempo(), "fireball", {"life": 5.0})
		Audio.sfx("shoot")
		await wait(tm(0.6))


func teleport_random() -> void:
	Audio.sfx("teleport")
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	await tw.finished
	if not _alive():
		return
	body_area.set_deferred("monitorable", false)
	var px := player_pos().x
	var x := randf_range(ARENA_L + 60, ARENA_R - 60)
	if absf(x - px) < 120:
		x = clampf(px + (160 if px < 320 else -160), ARENA_L + 60, ARENA_R - 60)
	position = Vector2(x, randf_range(120, 170))
	_base_y = position.y
	FX.burst(level.entities, position + Vector2(0, -30), Color("b46cff"), 14, 80, 0.4, 0)
	var tw2 := create_tween()
	tw2.tween_property(self, "modulate:a", 1.0, 0.25)
	await tw2.finished
	body_area.set_deferred("monitorable", true)


func atk_sword_rain() -> void:
	var px := player_pos().x
	var xs := []
	var n := 4 + int(rage * 4) + (2 if hits >= max_hits / 2 else 0)
	for i in n:
		xs.append(clampf(px + (i - n / 2) * 34 + randf_range(-6, 6), ARENA_L + 8, ARENA_R - 8))
	xs.shuffle()
	for x in xs:
		warn_rect(Rect2(x - 4, 32, 8, FLOOR_Y - 32), tm(0.7), Color(1, 0.85, 0.3))
	await wait(tm(0.7))
	for i in xs.size():
		proj(Vector2(xs[i], 20), Vector2(0, 260 * tempo()), "sword", {"life": 3.0})
		if i % 2 == 0:
			Audio.sfx("shoot", 0.2, -6.0)
		await wait(0.06)
	await wait(0.5)


func atk_bone_pillars() -> void:
	var xs := [player_pos().x]
	for i in 2 + (1 if hits >= max_hits / 2 else 0):
		xs.append(randf_range(ARENA_L + 20, ARENA_R - 20))
	for x in xs:
		warn_rect(Rect2(x - 10, FLOOR_Y - 10, 20, 10), tm(0.8), Color(1, 0.3, 0.2))
	await wait(tm(0.8))
	if not _alive():
		return
	Audio.sfx("slam")
	level.shake(5.0, 0.3)
	for x in xs:
		var s := Sprite2D.new()
		s.texture = load("res://assets/sprites/bone_pillar.png")
		s.position = Vector2(x, FLOOR_Y + 24)
		s.z_index = 5
		level.entities.add_child(s)
		var tw := s.create_tween()
		tw.tween_property(s, "position:y", FLOOR_Y - 24, 0.12)
		tw.tween_interval(0.9)
		tw.tween_property(s, "position:y", FLOOR_Y + 30, 0.3)
		tw.tween_callback(s.queue_free)
		hazard_rect(Rect2(x - 7, FLOOR_Y - 46, 14, 46), 1.0, Color(1, 1, 1, 0.0), false)
	await wait(1.2)


func atk_missiles() -> void:
	for i in 2 + (1 if hits >= max_hits / 2 else 0):
		var dir := Vector2(randf_range(-1, 1), -1).normalized()
		proj(global_position + Vector2(0, -20), dir * 100.0, "missile", {"homing": 0.9 + rage * 0.5, "life": 3.4})
		Audio.sfx("shoot")
		await wait(tm(0.5))
	await wait(tm(0.6))


func atk_bombs() -> void:
	var dirx := 1 if position.x < 320 else -1
	var start_x := position.x
	var end_x := 320 + dirx * 240
	var n := 5
	for i in n:
		var x := lerpf(start_x, end_x, float(i + 1) / n)
		await hover_to(Vector2(x, position.y), tm(0.25))
		if not _alive():
			return
		var b := proj(global_position + Vector2(0, -6), Vector2(0, 40), "bomb", {"gravity": 380.0, "life": 0.9 + randf() * 0.2, "pierce": true})
		b.on_hit = func(pos: Vector2):
			if _alive():
				explode_at(Vector2(pos.x, minf(pos.y, FLOOR_Y - 10)), 24)
	await wait(tm(0.8))


func atk_meteors() -> void:
	var n := 5 + int(rage * 4)
	for i in n:
		var tx := randf_range(ARENA_L + 20, ARENA_R - 20)
		if i == 0:
			tx = player_pos().x
		warn_rect(Rect2(tx - 10, FLOOR_Y - 8, 20, 8), 0.6 + 1.6 / tempo(), Color(1, 0.6, 0.2))
		var from := Vector2(tx + 140, -20)
		var v := (Vector2(tx, FLOOR_Y) - from).normalized() * 230.0 * tempo()
		get_tree().create_timer(0.35, false).timeout.connect(func():
			if _alive():
				proj(from, v, "meteor", {"life": 3.0}))
		await wait(tm(0.32))
	Audio.sfx("explosion", 0.1, -8.0)
	await wait(1.0)


func atk_drop_slam() -> void:
	# float above the player and crash down
	await hover_to(Vector2(clampf(player_pos().x, ARENA_L + 40, ARENA_R - 40), 90), tm(0.6))
	if not _alive():
		return
	warn_rect(Rect2(position.x - 24, FLOOR_Y - 12, 48, 12), tm(0.5))
	await wait(tm(0.5))
	var tw := create_tween()
	tw.tween_property(self, "position:y", FLOOR_Y, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	level.shake(7.0, 0.35)
	Audio.sfx("slam")
	for d in [-1, 1]:
		proj(Vector2(position.x + d * 26, FLOOR_Y - 6), Vector2(d * 160.0 * tempo(), 0), "shockwave", {"life": 4.0})
	await wait(tm(0.5))
	await hover_to(Vector2(position.x, _base_y), tm(0.6))


# ------------------------------------------------------------------ questions & damage
func question_tense() -> String:
	return level.tense


func question_difficulty() -> Vector2i:
	var lo: int = level.dmin
	var hi: int = level.dmax
	if hits >= max_hits / 2:
		lo = mini(hi, lo + 1)
	return Vector2i(lo, hi)


func question_time() -> float:
	return question_seconds


func take_hit() -> void:
	hits += 1
	stunned = true
	sprite.play("hurt")
	Audio.sfx("boss_hit")
	level.shake(8.0, 0.4)
	Transition.flash(Color(1, 1, 1, 0.5), 0.2)
	FX.burst(level.entities, global_position + Vector2(0, -frame_size.y * 0.5), Color("ffd23f"), 30, 160, 0.7, 100, 1.4)
	FX.float_text(level.entities, global_position + Vector2(0, -frame_size.y - 10), "CRITICAL HIT!", Color("ffd23f"), 14)
	var tw := create_tween()
	for i in 4:
		tw.tween_property(sprite, "modulate", Color(3, 3, 3), 0.06)
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.06)
	rage = maxf(0.0, rage - 0.1)
	for m in get_tree().get_nodes_in_group("boss_minion"):
		if is_instance_valid(m) and m.alive:
			m.defeat()
	if hits >= max_hits:
		_die()
		return
	_on_hit()
	await wait(1.8)
	stunned = false
	if _alive():
		sprite.play("idle")


## Override for phase changes.
func _on_hit() -> void:
	pass


func enrage() -> void:
	rage = minf(rage + 0.08, 0.24)
	Audio.sfx("boss_roar", 0.0, -4.0)
	FX.float_text(level.entities, global_position + Vector2(0, -frame_size.y - 10), "ENRAGED!", Color("ff5d73"), 13)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color(1.8, 0.5, 0.5), 0.15)
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.5)


func on_player_respawn() -> void:
	for p in get_tree().get_nodes_in_group("boss_projectile"):
		if is_instance_valid(p):
			p.queue_free()


func _die() -> void:
	defeated = true
	stunned = true
	body_area.set_deferred("monitorable", false)
	on_player_respawn()
	sprite.play("hurt")
	Audio.stop_music(0.5)
	for i in 8:
		var off := Vector2(randf_range(-28, 28), randf_range(-frame_size.y, 0))
		FX.burst(level.entities, global_position + off, [Color("ffd23f"), Color("ff3b5c"), Color("ffffff")][i % 3], 16, 120, 0.6, 80, 1.5)
		Audio.sfx("explosion", 0.2)
		level.shake(6.0, 0.2)
		sprite.position.x = randf_range(-3, 3)
		await get_tree().create_timer(0.18).timeout
		if not is_inside_tree():
			return
	Transition.flash(Color(1, 1, 1, 0.9), 0.6)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.3, 0.2), 0.3)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.3)
	FX.burst(level.entities, global_position + Vector2(0, -30), Color("5effd8"), 40, 200, 1.0, 50, 1.5)
	level.on_boss_defeated()
