class_name Player
extends CharacterBody2D
## Tempo, the apprentice Time Keeper. Platformer movement with coyote time,
## jump buffering, variable jump height and an optional double jump.

signal hp_changed(hp: int, max_hp: int)
signal died

const RUN_SPEED := 138.0
const ACCEL := 1100.0
const DECEL := 1500.0
const AIR_ACCEL := 850.0
const GRAVITY := 950.0
const MAX_FALL := 420.0
const JUMP_VELOCITY := -350.0
const DOUBLE_JUMP_VELOCITY := -310.0
const JUMP_CUT := 0.45
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.13
const INVULN_TIME := 1.3

var level: Node = null
var gravity_scale := 1.0
var hp := 3
var max_hp := 3
var facing := 1
var controls_locked := false
var dead := false
var invuln := 0.0
var has_double_jump := false
var hurt_this_stage := false

var _coyote := 0.0
var _buffer := 0.0
var _can_double := false
var _was_on_floor := true
var _drop_timer := 0.0
var _jump_lock := 0.0
var _knock := 0.0
var _blink_t := 0.0
var _magnet := false

var sprite: AnimatedSprite2D
var sensor: Area2D
var camera: GameCamera
var light: PointLight2D


func _ready() -> void:
	collision_layer = 1 << 2          # layer 3: player
	collision_mask = 1 | (1 << 1)     # world + one-way
	floor_snap_length = 4.0
	floor_max_angle = deg_to_rad(50)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10, 17)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = Vector2(0, -8.5)
	add_child(cs)

	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = FX.frames("res://assets/sprites/player_%s.png" % Game.data["skin"], 16, 20, {
		"idle": [[0, 0, 0, 1, 1, 1, 0, 0, 2, 0, 1, 1], 6, true],
		"run": [[3, 4, 5, 6], 12, true],
		"jump": [[7], 1, false],
		"fall": [[8], 1, false],
		"hurt": [[9], 1, false],
		"victory": [[10, 7], 4, true],
	})
	sprite.position = Vector2(0, -10)
	sprite.play("idle")
	add_child(sprite)

	sensor = Area2D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = (1 << 4) | (1 << 5)  # hazards + pickups
	sensor.monitorable = false
	var ss := RectangleShape2D.new()
	ss.size = Vector2(10, 16)
	var scs := CollisionShape2D.new()
	scs.shape = ss
	scs.position = Vector2(0, -8)
	sensor.add_child(scs)
	add_child(sensor)

	camera = GameCamera.new()
	camera.position = Vector2(0, -24)
	add_child(camera)

	max_hp = Game.max_hearts()
	hp = max_hp
	has_double_jump = Game.upgrade_level("double_jump") > 0
	_magnet = Game.upgrade_level("magnet") > 0


func enable_light(color := Color(1.0, 0.9, 0.75)) -> void:
	light = PointLight2D.new()
	light.texture = load("res://assets/sprites/light.png")
	light.texture_scale = 2.2
	light.color = color
	light.energy = 1.1
	light.position = Vector2(0, -10)
	add_child(light)


func _physics_process(delta: float) -> void:
	if dead:
		velocity.y = minf(velocity.y + GRAVITY * gravity_scale * delta, MAX_FALL)
		move_and_slide()
		return
	invuln = maxf(0.0, invuln - delta)
	_knock = maxf(0.0, _knock - delta)
	_jump_lock = maxf(0.0, _jump_lock - delta)
	if _drop_timer > 0.0:
		_drop_timer -= delta
		if _drop_timer <= 0.0:
			set_collision_mask_value(2, true)

	var on_floor := is_on_floor()
	if on_floor:
		_coyote = COYOTE_TIME
		_can_double = true
	else:
		_coyote -= delta

	var dir := 0.0
	if not controls_locked:
		dir = Input.get_axis("move_left", "move_right")
		if Input.is_action_just_pressed("jump") and _jump_lock <= 0.0:
			_buffer = JUMP_BUFFER
	if _buffer > 0.0:
		_buffer -= delta

	# horizontal movement
	if _knock <= 0.0:
		var target := dir * RUN_SPEED
		var a := ACCEL if on_floor else AIR_ACCEL
		if is_zero_approx(dir):
			a = DECEL if on_floor else AIR_ACCEL * 0.6
		velocity.x = move_toward(velocity.x, target, a * delta)
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1

	# gravity
	var g := GRAVITY * gravity_scale
	if velocity.y > 0.0:
		g *= 1.15
	velocity.y = minf(velocity.y + g * delta, MAX_FALL)

	# jumping
	if _buffer > 0.0 and not controls_locked:
		if Input.is_action_pressed("move_down") and on_floor:
			_drop_through()
			_buffer = 0.0
		elif _coyote > 0.0:
			_do_jump(JUMP_VELOCITY)
		elif has_double_jump and _can_double:
			_can_double = false
			_do_jump(DOUBLE_JUMP_VELOCITY, true)
	if Input.is_action_just_released("jump") and velocity.y < 0.0 and not controls_locked:
		velocity.y *= JUMP_CUT

	move_and_slide()

	# landing
	if is_on_floor() and not _was_on_floor:
		FX.dust(get_parent(), global_position)
		_squash(Vector2(1.25, 0.8))
	_was_on_floor = is_on_floor()

	_check_areas()
	_animate(dir)
	if _magnet and level:
		level.magnet_coins(global_position)


func _do_jump(v: float, double := false) -> void:
	velocity.y = v * (1.0 if gravity_scale >= 1.0 else 0.92)
	_buffer = 0.0
	_coyote = 0.0
	Audio.sfx("double_jump" if double else "jump", 0.06)
	FX.dust(get_parent(), global_position)
	_squash(Vector2(0.75, 1.3))
	if double:
		FX.burst(get_parent(), global_position, Color("b6fbff"), 8, 60, 0.3, 0)


func _drop_through() -> void:
	set_collision_mask_value(2, false)
	_drop_timer = 0.22
	position.y += 1


func bounce(strength := -300.0) -> void:
	var v := strength
	if Input.is_action_pressed("jump"):
		v *= 1.3
	velocity.y = v
	_can_double = true


func spring(strength := -560.0) -> void:
	velocity.y = strength
	_can_double = true
	_squash(Vector2(0.7, 1.4))


func _squash(s: Vector2) -> void:
	sprite.scale = s
	var tw := create_tween()
	tw.tween_property(sprite, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _animate(dir: float) -> void:
	sprite.flip_h = facing < 0
	if _knock > 0.0:
		sprite.play("hurt")
	elif not is_on_floor():
		sprite.play("jump" if velocity.y < 0.0 else "fall")
	elif absf(velocity.x) > 10.0 and dir != 0.0:
		sprite.play("run")
	else:
		sprite.play("idle")
	if invuln > 0.0:
		_blink_t += get_physics_process_delta_time()
		sprite.modulate.a = 0.35 if fmod(_blink_t, 0.14) < 0.07 else 1.0
	else:
		sprite.modulate.a = 1.0


func _check_areas() -> void:
	for area in sensor.get_overlapping_areas():
		if not is_instance_valid(area) or not area.has_meta("kind"):
			continue
		var kind: String = area.get_meta("kind")
		var ref = area.get_meta("ref") if area.has_meta("ref") else null
		match kind:
			"enemy":
				if ref and ref.alive:
					var top: float = ref.global_position.y - ref.stomp_height
					if velocity.y > 10.0 and global_position.y < top + 7.0 and ref.stompable:
						ref.stomped(self)
						bounce()
					else:
						hurt(ref.global_position.x)
			"guardian":
				if ref and ref.alive and level:
					level.guardian_challenge(ref)
			"hazard", "projectile", "boss":
				hurt(area.global_position.x)
				if kind == "projectile" and ref and is_instance_valid(ref):
					ref.hit()
			"pickup", "checkpoint", "exit", "spring", "crystal", "scroll":
				if ref and is_instance_valid(ref):
					ref.touched(self)


func hurt(from_x: float, amount := 1) -> void:
	if invuln > 0.0 or dead or controls_locked:
		return
	hp -= amount
	hurt_this_stage = true
	hp_changed.emit(hp, max_hp)
	Audio.sfx("hurt")
	if camera:
		camera.shake(4.0, 0.25)
	FX.burst(get_parent(), global_position + Vector2(0, -10), Color("ff3b5c"), 10, 80, 0.4)
	if hp <= 0:
		die()
		return
	invuln = INVULN_TIME
	_knock = 0.25
	var away := 1.0 if global_position.x >= from_x else -1.0
	velocity = Vector2(away * 160.0, -220.0)


func heal(n := 1) -> void:
	hp = mini(max_hp, hp + n)
	hp_changed.emit(hp, max_hp)


func die() -> void:
	if dead:
		return
	dead = true
	hp = 0
	hp_changed.emit(hp, max_hp)
	sprite.play("hurt")
	velocity = Vector2(0, -260)
	set_collision_mask_value(1, false)
	set_collision_mask_value(2, false)
	Game.data["stats"]["deaths"] = int(Game.data["stats"]["deaths"]) + 1
	died.emit()


func respawn(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	dead = false
	hp = max_hp
	invuln = 1.5
	set_collision_mask_value(1, true)
	set_collision_mask_value(2, true)
	hp_changed.emit(hp, max_hp)
	sprite.play("idle")
	if camera:
		camera.reset_smoothing()


func lock_jump_briefly() -> void:
	_jump_lock = 0.2
	_buffer = 0.0


func celebrate() -> void:
	controls_locked = true
	velocity.x = 0
	sprite.play("victory")
