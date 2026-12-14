class_name CrumbleBlock
extends StaticBody2D
## Cracked block: shakes when stood on, falls, then reappears.

var world := 1
var level: Node
var _sprite: Sprite2D
var _shape: CollisionShape2D
var _sensor: Area2D
var _state := 0   # 0 solid, 1 shaking, 2 gone
var _t := 0.0


func _ready() -> void:
	collision_layer = 1
	_shape = CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(16, 16)
	_shape.shape = sh
	_shape.position = Vector2(8, 8)
	add_child(_shape)
	_sprite = Sprite2D.new()
	_sprite.texture = FX.region("res://assets/tiles/tiles_w%d.png" % clampi(world, 1, 4), Rect2(5 * 16, 32, 16, 16))
	_sprite.centered = false
	add_child(_sprite)
	_sensor = Area2D.new()
	_sensor.collision_layer = 0
	_sensor.collision_mask = 1 << 2
	var ss := CollisionShape2D.new()
	var s2 := RectangleShape2D.new()
	s2.size = Vector2(14, 4)
	ss.shape = s2
	ss.position = Vector2(8, -2)
	_sensor.add_child(ss)
	add_child(_sensor)
	_sensor.body_entered.connect(func(b): if _state == 0 and b is Player: _start_shake())


func _start_shake() -> void:
	_state = 1
	_t = 0.45
	Audio.sfx("crumble", 0.1, -6.0)


func _physics_process(delta: float) -> void:
	match _state:
		1:
			_t -= delta
			_sprite.position = Vector2(randf_range(-1, 1), randf_range(-1, 1))
			if _t <= 0.0:
				_state = 2
				_t = 3.0
				_shape.set_deferred("disabled", true)
				FX.burst(get_parent(), global_position + Vector2(8, 8), Color("8c8478"), 10, 60, 0.6, 400)
				var tw := create_tween()
				tw.tween_property(_sprite, "position:y", 40.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.parallel().tween_property(_sprite, "modulate:a", 0.0, 0.4)
		2:
			_t -= delta
			if _t <= 0.0:
				_state = 0
				_shape.set_deferred("disabled", false)
				_sprite.position = Vector2.ZERO
				var tw := create_tween()
				tw.tween_property(_sprite, "modulate:a", 1.0, 0.3)
