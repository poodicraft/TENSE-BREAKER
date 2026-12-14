class_name Projectile
extends Area2D
## Enemy / boss projectile. Damages the player, breaks on walls.

var velocity := Vector2.ZERO
var fall_accel := 0.0
var life := 5.0
var tex_name := "bolt"
var pierce_walls := false
var homing := 0.0
var level: Node
var spin := 0.0
var on_hit: Callable
var _sprite: AnimatedSprite2D
var _dead := false

const SIZES := {"bolt": Vector2i(8, 8), "fireball": Vector2i(8, 8), "plasma": Vector2i(8, 8), "gear": Vector2i(16, 16),
	"ring": Vector2i(12, 12), "shockwave": Vector2i(16, 10), "glitch_block": Vector2i(16, 16), "sword": Vector2i(8, 24),
	"missile": Vector2i(16, 8), "bomb": Vector2i(12, 12), "meteor": Vector2i(16, 16)}
const FRAMES := {"bolt": 2, "fireball": 2, "plasma": 2, "bomb": 2}


func _ready() -> void:
	collision_layer = 1 << 4
	collision_mask = 1
	monitorable = true
	monitoring = true
	set_meta("kind", "projectile")
	set_meta("ref", self)
	var sz: Vector2i = SIZES.get(tex_name, Vector2i(8, 8))
	var n: int = FRAMES.get(tex_name, 1)
	_sprite = AnimatedSprite2D.new()
	var idx := []
	for i in n:
		idx.append(i)
	_sprite.sprite_frames = FX.frames("res://assets/sprites/%s.png" % tex_name, sz.x, sz.y, {"fly": [idx, 10, true]})
	_sprite.play("fly")
	add_child(_sprite)
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/sprites/glow.png")
	glow.scale = Vector2(0.6, 0.6) * (sz.x / 8.0)
	glow.modulate = Color(1, 1, 1, 0.35)
	glow.show_behind_parent = true
	add_child(glow)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(sz) * 0.7
	cs.shape = sh
	add_child(cs)
	body_entered.connect(_on_body)
	z_index = 8


func _physics_process(delta: float) -> void:
	if _dead:
		return
	life -= delta
	if life <= 0.0:
		hit()
		return
	if homing > 0.0 and level and is_instance_valid(level.player):
		var want: Vector2 = (level.player.global_position + Vector2(0, -8) - global_position).normalized() * velocity.length()
		velocity = velocity.lerp(want, clampf(homing * delta, 0, 1))
	velocity.y += fall_accel * delta
	position += velocity * delta
	if spin != 0.0:
		_sprite.rotation += spin * delta
	elif tex_name in ["missile", "sword"]:
		_sprite.rotation = velocity.angle() - (PI / 2 if tex_name == "sword" else 0.0)
	else:
		_sprite.flip_h = velocity.x < 0


func _on_body(_b: Node) -> void:
	if not pierce_walls:
		hit()


func hit() -> void:
	if _dead:
		return
	_dead = true
	if on_hit.is_valid():
		on_hit.call(global_position)
	set_deferred("monitorable", false)
	set_deferred("monitoring", false)
	FX.burst(get_parent(), global_position, Color(1, 0.9, 0.6), 6, 50, 0.3, 0)
	queue_free()
