class_name Pickup
extends Area2D
## Coins, time shards and hearts.

var kind := "coin"
var index := 0          # shard index (0..2)
var level: Node
var collected := false
var magnet_target: Node2D = null
var _sprite: AnimatedSprite2D
var _base_y := 0.0
var _t := 0.0


func _ready() -> void:
	collision_layer = 1 << 5
	collision_mask = 0
	monitoring = false
	set_meta("kind", "pickup")
	set_meta("ref", self)
	_sprite = AnimatedSprite2D.new()
	match kind:
		"coin":
			_sprite.sprite_frames = FX.frames("res://assets/sprites/coin.png", 16, 16, {"spin": [[0, 1, 2, 3], 8, true]})
		"shard":
			_sprite.sprite_frames = FX.frames("res://assets/sprites/shard.png", 16, 16, {"spin": [[0, 1, 2, 3], 6, true]})
			var glow := Sprite2D.new()
			glow.texture = load("res://assets/sprites/glow.png")
			glow.modulate = Color(0.5, 1, 0.9, 0.5)
			add_child(glow)
		"heart":
			_sprite.sprite_frames = FX.frames("res://assets/sprites/heart.png", 16, 16, {"spin": [[0, 1], 3, true]})
	_sprite.play("spin")
	_sprite.frame = randi() % 4 if kind == "coin" else 0
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 6.0 if kind == "coin" else 7.0
	cs.shape = sh
	add_child(cs)
	_base_y = position.y
	_t = position.x * 0.05


func _process(delta: float) -> void:
	if collected:
		return
	_t += delta
	if magnet_target and is_instance_valid(magnet_target):
		var tgt := magnet_target.global_position + Vector2(0, -9)
		global_position = global_position.move_toward(tgt, 260.0 * delta)
		if global_position.distance_to(tgt) < 6:
			touched(magnet_target)
	elif kind != "coin":
		position.y = _base_y + sin(_t * 3.0) * 2.0


func touched(_by: Node) -> void:
	if collected:
		return
	collected = true
	set_deferred("monitorable", false)
	if level:
		level.on_pickup(self)
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y - 10, 0.15)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.15)
	tw.tween_callback(queue_free)
