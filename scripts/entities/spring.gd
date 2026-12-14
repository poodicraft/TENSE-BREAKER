class_name Spring
extends Area2D

var level: Node
var _sprite: AnimatedSprite2D
var _cool := 0.0


func _ready() -> void:
	collision_layer = 1 << 5
	monitoring = false
	set_meta("kind", "spring")
	set_meta("ref", self)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = FX.frames("res://assets/sprites/spring.png", 16, 16, {
		"idle": [[0], 1, false], "boing": [[1, 1, 0], 10, false]})
	_sprite.position = Vector2(0, -8)
	_sprite.play("idle")
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(14, 6)
	cs.shape = sh
	cs.position = Vector2(0, -4)
	add_child(cs)


func _process(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)


func touched(p: Node) -> void:
	if _cool > 0.0 or not (p is Player) or p.velocity.y < -10.0:
		return
	_cool = 0.3
	var strength := -560.0 if p.gravity_scale >= 1.0 else -470.0
	p.spring(strength)
	_sprite.play("boing")
	Audio.sfx("spring")
