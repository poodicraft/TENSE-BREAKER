class_name GameCamera
extends Camera2D
## Smooth-follow camera with trauma-style screen shake and look-ahead.

var _shake := 0.0
var _shake_time := 0.0
var _shake_total := 0.0
var look_ahead := true


func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = 7.0
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS


func shake(amount: float, time := 0.3) -> void:
	if not bool(Game.setting("shake")):
		return
	if amount >= _shake:
		_shake = amount
		_shake_time = time
		_shake_total = time


func _process(delta: float) -> void:
	var target_off := Vector2.ZERO
	var p := get_parent()
	if look_ahead and p is Player:
		target_off.x = p.facing * 28.0
	offset = offset.lerp(target_off, clampf(delta * 2.5, 0.0, 1.0)) if _shake_time <= 0.0 else offset
	if _shake_time > 0.0:
		_shake_time -= delta
		var k := _shake * (_shake_time / maxf(0.001, _shake_total))
		offset = target_off + Vector2(randf_range(-k, k), randf_range(-k, k))
		if _shake_time <= 0.0:
			_shake = 0.0
