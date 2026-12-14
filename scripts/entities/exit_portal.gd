class_name ExitPortal
extends Area2D
## Time Rift at the end of each stage.

var level: Node
var used := false
var _sprite: AnimatedSprite2D


func _ready() -> void:
	collision_layer = 1 << 5
	monitoring = false
	set_meta("kind", "exit")
	set_meta("ref", self)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = FX.frames("res://assets/sprites/portal.png", 32, 48, {"spin": [[0, 1, 2, 3], 8, true]})
	_sprite.position = Vector2(0, -24)
	_sprite.play("spin")
	add_child(_sprite)
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/sprites/glow.png")
	glow.scale = Vector2(2.2, 3.0)
	glow.position = Vector2(0, -24)
	glow.modulate = Color(0.75, 0.5, 1.0, 0.45)
	glow.show_behind_parent = true
	add_child(glow)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(16, 40)
	cs.shape = sh
	cs.position = Vector2(0, -20)
	add_child(cs)
	var p := CPUParticles2D.new()
	p.texture = FX.px_tex()
	p.amount = 16
	p.lifetime = 1.2
	p.position = Vector2(0, -24)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 18.0
	p.gravity = Vector2(0, -20)
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.6
	p.color = Color("e2c4ff")
	add_child(p)
	if level and level.dark:
		var l := PointLight2D.new()
		l.texture = load("res://assets/sprites/light.png")
		l.color = Color("b46cff")
		l.texture_scale = 1.8
		l.position = Vector2(0, -24)
		add_child(l)


func _process(delta: float) -> void:
	_sprite.rotation = sin(Time.get_ticks_msec() * 0.002) * 0.05


func touched(p: Node) -> void:
	if used or level == null:
		return
	used = true
	level.on_exit_reached(self)
