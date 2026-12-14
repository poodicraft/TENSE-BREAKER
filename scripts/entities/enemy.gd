class_name Enemy
extends CharacterBody2D
## All regular enemies. Behaviour depends on `kind`:
##   walker  - patrols and turns at walls/ledges
##   flyer   - floats in a wave; bats in World 3 swoop at the player
##   jumper  - hops toward the player
##   shooter - stationary turret that fires at the player
##   guardian- armoured; can only be beaten with a grammar challenge

var kind := "walker"
var world := 1
var level: Node
var alive := true
var stompable := true
var stomp_height := 14.0
var speed := 36.0
var dir := -1

var sprite: AnimatedSprite2D
var hitbox: Area2D
var _t := 0.0
var _origin := Vector2.ZERO
var _timer := 0.0
var _swoop := 0.0
var _cooldown := 0.0
var _marker: Node2D

const SPRITES := {
	1: {"walker": "w1_walker", "flyer": "w1_flyer", "jumper": "w1_jumper", "shooter": "w2_shooter", "guardian": "w1_guardian"},
	2: {"walker": "w2_walker", "flyer": "w2_flyer", "jumper": "w4_jumper", "shooter": "w2_shooter", "guardian": "w2_guardian"},
	3: {"walker": "w3_walker", "flyer": "w3_flyer", "jumper": "w4_jumper", "shooter": "w3_shooter", "guardian": "w3_guardian"},
	4: {"walker": "w4_walker", "flyer": "w4_flyer", "jumper": "w4_jumper", "shooter": "w4_shooter", "guardian": "w4_guardian"},
	5: {"walker": "w2_walker", "flyer": "w2_flyer", "jumper": "w4_jumper", "shooter": "w4_shooter", "guardian": "w4_guardian"},
}


func setup(p_kind: String, p_world: int, p_level: Node) -> void:
	kind = p_kind
	world = p_world
	level = p_level


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 1 << 3
	collision_mask = 1 | (1 << 1)
	var w := clampi(world, 1, 5)
	var tex_name: String = SPRITES[w][kind]
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = FX.frames("res://assets/sprites/%s.png" % tex_name, 16, 16, {
		"move": [[0, 1], 5 if kind != "flyer" else 8, true]})
	sprite.position = Vector2(0, -8)
	sprite.play("move")
	add_child(sprite)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(12, 13)
	cs.shape = shape
	cs.position = Vector2(0, -6.5)
	add_child(cs)

	hitbox = Area2D.new()
	hitbox.collision_layer = 1 << 4
	hitbox.collision_mask = 0
	hitbox.monitoring = false
	hitbox.set_meta("kind", "guardian" if kind == "guardian" else "enemy")
	hitbox.set_meta("ref", self)
	var hs := CollisionShape2D.new()
	var hshape := RectangleShape2D.new()
	hshape.size = Vector2(13, 13)
	hs.shape = hshape
	hs.position = Vector2(0, -7)
	hitbox.add_child(hs)
	add_child(hitbox)

	speed = [0, 34.0, 44.0, 42.0, 50.0, 50.0][w]
	_origin = global_position
	_t = randf() * TAU
	_timer = randf_range(0.5, 1.5)
	match kind:
		"flyer":
			collision_mask = 0
		"shooter":
			pass
		"guardian":
			stompable = false
			speed = 14.0
			_add_marker()


func _add_marker() -> void:
	_marker = Node2D.new()
	_marker.position = Vector2(0, -26)
	add_child(_marker)
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/sprites/glow.png")
	glow.modulate = Color(1, 0.85, 0.2, 0.5)
	glow.scale = Vector2(0.7, 0.7)
	_marker.add_child(glow)
	var q := Label.new()
	q.text = "?"
	q.add_theme_font_override("font", UITheme.title_font())
	q.add_theme_font_size_override("font_size", 8)
	q.add_theme_color_override("font_color", Color("ffd23f"))
	q.add_theme_color_override("font_outline_color", Color("1a1423"))
	q.add_theme_constant_override("outline_size", 3)
	q.position = Vector2(-4, -6)
	_marker.add_child(q)
	var aura := Sprite2D.new()
	aura.texture = load("res://assets/sprites/glow.png")
	aura.modulate = Color(1, 0.8, 0.2, 0.35)
	aura.position = Vector2(0, -8)
	aura.scale = Vector2(1.1, 1.1)
	aura.show_behind_parent = true
	add_child(aura)
	move_child(aura, 0)


func _physics_process(delta: float) -> void:
	if not alive:
		return
	_t += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	match kind:
		"walker", "guardian":
			_walk(delta)
		"flyer":
			_fly(delta)
		"jumper":
			_jump(delta)
		"shooter":
			_shoot(delta)
	if _marker:
		_marker.position.y = -26 + sin(_t * 3.0) * 2.0


func _player() -> Node2D:
	return level.player if level and is_instance_valid(level.player) else null


func _walk(delta: float) -> void:
	velocity.y = minf(velocity.y + 900.0 * delta, 400.0)
	velocity.x = dir * speed
	move_and_slide()
	if is_on_floor():
		var ahead := global_position + Vector2(dir * 9, 4)
		if is_on_wall() or not _solid_at(ahead):
			dir = -dir
	sprite.flip_h = dir < 0


func _solid_at(p: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	q.collision_mask = 1 | (1 << 1)
	return not get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()


func _fly(delta: float) -> void:
	var pl := _player()
	if world == 3 and pl:
		# bats swoop at the player when close
		var d := pl.global_position - global_position
		if _swoop <= 0.0 and absf(d.x) < 90 and d.y > 0 and d.y < 120 and _cooldown <= 0.0:
			_swoop = 1.2
			_cooldown = 3.0
		if _swoop > 0.0:
			_swoop -= delta
			var target := pl.global_position + Vector2(0, -8) if _swoop > 0.6 else _origin
			global_position = global_position.move_toward(target, 110.0 * delta)
			sprite.flip_h = d.x < 0
			return
	var px := _origin.x + sin(_t * 0.9) * 40.0
	var py := _origin.y + sin(_t * 2.4) * 10.0
	var dx := px - global_position.x
	global_position = global_position.lerp(Vector2(px, py), clampf(delta * 4.0, 0, 1))
	sprite.flip_h = dx < 0


func _jump(delta: float) -> void:
	velocity.y = minf(velocity.y + 900.0 * delta, 400.0)
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0, 400 * delta)
		_timer -= delta
		if _timer <= 0.0:
			var pl := _player()
			var toward := dir
			if pl and absf(pl.global_position.x - global_position.x) < 170:
				toward = 1 if pl.global_position.x > global_position.x else -1
			dir = toward
			velocity = Vector2(dir * 70.0, -300.0)
			_timer = randf_range(1.1, 1.7)
			sprite.scale = Vector2(0.8, 1.25)
			create_tween().tween_property(sprite, "scale", Vector2.ONE, 0.25)
	if is_on_wall():
		dir = -dir
		velocity.x = dir * 60.0
	var was_air := not is_on_floor()
	move_and_slide()
	if was_air and is_on_floor():
		sprite.scale = Vector2(1.3, 0.75)
		create_tween().tween_property(sprite, "scale", Vector2.ONE, 0.2)
	sprite.flip_h = dir < 0


func _shoot(delta: float) -> void:
	var pl := _player()
	if pl == null:
		return
	var d := pl.global_position - global_position
	sprite.flip_h = d.x < 0
	_timer -= delta
	if _timer <= 0.0 and absf(d.x) < 230 and absf(d.y) < 140:
		_timer = 2.1 if world < 4 else 1.7
		var v := Vector2(signf(d.x) * 120.0, 0.0)
		var tex := "bolt"
		if world == 3:
			tex = "fireball"
			v = (pl.global_position + Vector2(0, -8) - global_position).normalized() * 100.0
		elif world >= 4:
			tex = "plasma"
			v = (pl.global_position + Vector2(0, -8) - global_position).normalized() * 125.0
		var muzzle := global_position + Vector2(signf(d.x) * 9.0, -8.0)
		level.spawn_projectile(muzzle, v, tex)
		Audio.sfx("shoot", 0.1, -6.0)
		sprite.scale = Vector2(1.15, 0.9)
		create_tween().tween_property(sprite, "scale", Vector2.ONE, 0.15)


func stomped(by: Node) -> void:
	defeat()
	Audio.sfx("stomp", 0.08)
	if level:
		level.on_enemy_defeated(self, false)


func defeat() -> void:
	if not alive:
		return
	alive = false
	hitbox.set_deferred("monitorable", false)
	collision_layer = 0
	collision_mask = 0
	FX.burst(get_parent(), global_position + Vector2(0, -8), Color("ffffff"), 10, 90, 0.4)
	Audio.sfx("enemy_die", 0.1, -4.0)
	var tw := create_tween()
	tw.tween_property(sprite, "scale", Vector2(1.5, 0.3), 0.12)
	tw.tween_property(sprite, "modulate:a", 0.0, 0.18)
	tw.tween_callback(queue_free)


## Called after a wrong answer: the guardian pushes the player away and waits.
func guard_cooldown() -> void:
	_cooldown = 1.5
	sprite.modulate = Color(1, 0.5, 0.5)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.6)


func can_challenge() -> bool:
	return alive and _cooldown <= 0.0
