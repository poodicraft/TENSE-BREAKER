class_name Checkpoint
extends Area2D
## Time beacon: becomes the respawn point when touched.

var level: Node
var active := false
var _sprite: AnimatedSprite2D
var _light: PointLight2D


func _ready() -> void:
	collision_layer = 1 << 5
	monitoring = false
	set_meta("kind", "checkpoint")
	set_meta("ref", self)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = FX.frames("res://assets/sprites/checkpoint.png", 16, 32, {
		"off": [[0], 1, false], "on": [[1, 2], 4, true]})
	_sprite.position = Vector2(0, -16)
	_sprite.play("off")
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(16, 32)
	cs.shape = sh
	cs.position = Vector2(0, -16)
	add_child(cs)


func touched(_p: Node) -> void:
	if active:
		return
	activate(true)


func activate(announce: bool) -> void:
	active = true
	_sprite.play("on")
	if level:
		level.on_checkpoint(self, announce)
	if announce:
		Audio.sfx("checkpoint")
		FX.burst(get_parent(), global_position + Vector2(0, -26), Color("5effd8"), 16, 90, 0.6, 50)
		_sprite.scale = Vector2(1.4, 0.7)
		create_tween().tween_property(_sprite, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)
	if level and level.dark:
		_light = PointLight2D.new()
		_light.texture = load("res://assets/sprites/light.png")
		_light.color = Color("5effd8")
		_light.texture_scale = 1.4
		_light.energy = 0.9
		_light.position = Vector2(0, -26)
		add_child(_light)


func deactivate() -> void:
	active = false
	_sprite.play("off")
	if _light:
		_light.queue_free()
		_light = null
