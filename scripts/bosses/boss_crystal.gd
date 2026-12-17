class_name BossCrystal
extends Area2D
## Grammar Crystal: touch it during a boss fight to answer a question.

var level: Node
var _sprite: AnimatedSprite2D
var _taken := false


func _ready() -> void:
	add_to_group("boss_crystal")
	collision_layer = 1 << 5
	monitoring = false
	set_meta("kind", "crystal")
	set_meta("ref", self)
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/sprites/glow.png")
	glow.modulate = Color(1, 0.9, 0.3, 0.6)
	glow.scale = Vector2(1.4, 1.4)
	add_child(glow)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = FX.frames("res://assets/sprites/boss_crystal.png", 16, 20, {"spin": [[0, 1, 2, 3], 6, true]})
	_sprite.play("spin")
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 9
	cs.shape = sh
	add_child(cs)
	scale = Vector2.ZERO
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK)
	FX.burst(get_parent(), position, Color("ffd23f"), 14, 90, 0.5, 0)
	Audio.sfx("shard", 0.0, -6.0)


func _process(_d: float) -> void:
	_sprite.position.y = sin(Time.get_ticks_msec() * 0.005) * 2.0


func touched(_p: Node) -> void:
	if _taken or level == null:
		return
	level.boss_crystal_touched(self)


func collect() -> void:
	_taken = true
	set_deferred("monitorable", false)
	FX.burst(get_parent(), position, Color("ffd23f"), 20, 120, 0.5, 0)
	queue_free()
