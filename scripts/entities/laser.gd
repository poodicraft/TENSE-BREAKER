class_name Laser
extends Area2D
## Vertical beam from an emitter in the ceiling. Blinks on and off.

var length := 64.0
var world := 2
var phase := 0.0
var on_time := 1.4
var off_time := 1.6
var _beam: TextureRect
var _shape: CollisionShape2D
var _on := false
var _t := 0.0
var _warn := false


func _ready() -> void:
	add_to_group("laser")
	collision_layer = 1 << 4
	monitoring = false
	set_meta("kind", "hazard")
	var em := Sprite2D.new()
	em.texture = load("res://assets/sprites/laser_emitter.png")
	em.centered = false
	em.position = Vector2(0, 0)
	add_child(em)
	_beam = TextureRect.new()
	_beam.texture = load("res://assets/sprites/beam.png")
	_beam.stretch_mode = TextureRect.STRETCH_TILE
	_beam.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_beam.position = Vector2(4, 12)
	_beam.size = Vector2(8, length - 12)
	_beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if world == 4:
		_beam.modulate = Color(0.5, 0.9, 1.4)
	add_child(_beam)
	_shape = CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(6, length - 12)
	_shape.shape = sh
	_shape.position = Vector2(8, 12 + (length - 12) / 2.0)
	add_child(_shape)
	_t = phase
	_set_on(false)


func _set_on(v: bool) -> void:
	_on = v
	_beam.visible = v
	_shape.set_deferred("disabled", not v)
	set_deferred("monitorable", v)


func _physics_process(delta: float) -> void:
	_t += delta
	var cycle := on_time + off_time
	var k := fmod(_t, cycle)
	var want := k < on_time
	if want != _on:
		_set_on(want)
	# warning flicker just before switching on
	if not _on and k > cycle - 0.35:
		_beam.visible = int(k * 20) % 2 == 0
		_beam.modulate.a = 0.35
	elif _on:
		_beam.modulate.a = 1.0
		_beam.position.x = 4 + randf_range(-0.5, 0.5)
