class_name GoldenScroll
extends Area2D
## Special item: picking it up starts a 3-question bonus challenge.

var level: Node
var taken := false
var _sprite: AnimatedSprite2D


func _ready() -> void:
	collision_layer = 1 << 5
	monitoring = false
	set_meta("kind", "scroll")
	set_meta("ref", self)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = FX.frames("res://assets/sprites/scroll.png", 16, 16, {"float": [[0, 1], 3, true]})
	_sprite.position = Vector2(0, -10)
	_sprite.play("float")
	add_child(_sprite)
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/sprites/glow.png")
	glow.position = Vector2(0, -10)
	glow.modulate = Color(1, 0.9, 0.4, 0.55)
	glow.show_behind_parent = true
	add_child(glow)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(14, 16)
	cs.shape = sh
	cs.position = Vector2(0, -10)
	add_child(cs)


func touched(_p: Node) -> void:
	if taken:
		return
	taken = true
	set_deferred("monitorable", false)
	visible = false
	if level:
		level.scroll_challenge(self)
