class_name BossCrystal
extends Area2D
## Grammar Crystal: touch it during a boss fight to answer a question.

var level: Node
var _sprite: AnimatedSprite2D
var _taken := false
var _pointer: Node2D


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
	_build_pointer()
	scale = Vector2.ZERO
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK)
	FX.burst(get_parent(), position, Color("ffd23f"), 14, 90, 0.5, 0)
	Audio.sfx("shard", 0.0, -6.0)


## A bouncing arrow and a "TOUCH!" label so the crystal is impossible to miss.
func _build_pointer() -> void:
	_pointer = Node2D.new()
	_pointer.name = "Pointer"
	_pointer.z_index = 20
	add_child(_pointer)
	var outline := Polygon2D.new()
	outline.polygon = PackedVector2Array([Vector2(-7, -5), Vector2(7, -5), Vector2(0, 4)])
	outline.color = Color("1a1423")
	outline.scale = Vector2(1.35, 1.35)
	_pointer.add_child(outline)
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(-6, -5), Vector2(6, -5), Vector2(0, 3)])
	arrow.color = Color("ffd23f")
	_pointer.add_child(arrow)
	var l := Label.new()
	l.text = "TOUCH!"
	l.add_theme_font_override("font", UITheme.bold())
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", Color("ffd23f"))
	l.add_theme_color_override("font_outline_color", Color("1a1423"))
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(60, 14)
	l.position = Vector2(-30, -22)
	_pointer.add_child(l)


func _process(_d: float) -> void:
	var tt := Time.get_ticks_msec()
	_sprite.position.y = sin(tt * 0.005) * 2.0
	if _pointer:
		_pointer.position.y = -22 + absf(sin(tt * 0.006)) * -5.0


func touched(_p: Node) -> void:
	if _taken or level == null:
		return
	level.boss_crystal_touched(self)


func collect() -> void:
	_taken = true
	set_deferred("monitorable", false)
	FX.burst(get_parent(), position, Color("ffd23f"), 20, 120, 0.5, 0)
	queue_free()
