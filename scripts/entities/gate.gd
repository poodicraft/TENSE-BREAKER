class_name GrammarGate
extends StaticBody2D
## A Time Barrier that only opens after a correct answer.
## `timed` gates give the player a limited time to answer.

var level: Node
var timed := false
var height := 48.0          # total barrier height in pixels (door + energy field)
var opened := false
var busy := false
var _door: Sprite2D
var _field: ColorRect
var _shape: CollisionShape2D
var _t := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("interactable")
	_shape = CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(14, height)
	_shape.shape = sh
	_shape.position = Vector2(0, -height / 2.0)
	add_child(_shape)
	var col := Color("ff6a3d") if timed else Color("7f8cff")
	_field = ColorRect.new()
	_field.color = Color(col, 0.35)
	_field.position = Vector2(-5, -height)
	_field.size = Vector2(10, height - 46)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_field)
	for i in 2:
		var edge := ColorRect.new()
		edge.color = Color(col, 0.8)
		edge.position = Vector2(-5 + i * 9, -height)
		edge.size = Vector2(1, height - 46)
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_field.add_child(edge)
		edge.position = Vector2(i * 9, 0)
	_door = Sprite2D.new()
	_door.texture = load("res://assets/sprites/gate_timed.png" if timed else "res://assets/sprites/gate.png")
	_door.position = Vector2(0, -24)
	add_child(_door)
	if level and level.dark:
		var l := PointLight2D.new()
		l.texture = load("res://assets/sprites/light.png")
		l.color = col
		l.texture_scale = 1.0
		l.position = Vector2(0, -24)
		add_child(l)


func _process(delta: float) -> void:
	if opened:
		return
	_t += delta
	_field.modulate.a = 0.6 + sin(_t * 4.0) * 0.25


func can_interact() -> bool:
	return not opened and not busy


func interact_pos() -> Vector2:
	return global_position + Vector2(0, -16)


func prompt_text() -> String:
	return "TIMED GATE" if timed else "GRAMMAR GATE"


func interact(_p: Node) -> void:
	if level:
		level.gate_challenge(self)


func open() -> void:
	opened = true
	_shape.set_deferred("disabled", true)
	remove_from_group("interactable")
	Audio.sfx("door")
	FX.burst(get_parent(), global_position + Vector2(0, -24), Color("ffd23f"), 18, 100, 0.6)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_door, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_door, "modulate:a", 0.0, 0.6)
	tw.tween_property(_field, "modulate:a", 0.0, 0.3)
