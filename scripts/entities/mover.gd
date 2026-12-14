class_name MovingPlatform
extends AnimatableBody2D
## Three-tile platform that moves back and forth along a track.

var world := 1
var travel := Vector2.ZERO
var period := 4.0
var _start := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	add_to_group("mover")
	collision_layer = 1 << 1
	collision_mask = 0
	sync_to_physics = true
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(48, 6)
	cs.shape = sh
	cs.position = Vector2(24, 3)
	cs.one_way_collision = true
	add_child(cs)
	var tex := "res://assets/tiles/tiles_w%d.png" % clampi(world, 1, 4)
	for i in 3:
		var s := Sprite2D.new()
		var part := 0 if i == 0 else (2 if i == 2 else 1)
		s.texture = FX.region(tex, Rect2(part * 16, 32, 16, 16))
		s.centered = false
		s.position = Vector2(i * 16, 0)
		add_child(s)
	_start = position
	period = maxf(2.5, travel.length() / 40.0)


func _physics_process(delta: float) -> void:
	_t += delta
	var k := (1.0 - cos(_t / period * TAU)) * 0.5
	position = _start + travel * k
