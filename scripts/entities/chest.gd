class_name QuestionChest
extends Node2D
## Optional bonus: answer correctly for coins and XP.

var level: Node
var opened := false
var busy := false
var _sprite: AnimatedSprite2D


func _ready() -> void:
	add_to_group("interactable")
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = FX.frames("res://assets/sprites/chest.png", 16, 16, {
		"closed": [[0], 1, false], "open": [[1], 1, false]})
	_sprite.position = Vector2(0, -6)
	_sprite.play("closed")
	add_child(_sprite)


func _process(_d: float) -> void:
	if not opened:
		_sprite.position.y = -6 + (sin(Time.get_ticks_msec() * 0.004) * 0.5)


func can_interact() -> bool:
	return not opened and not busy


func interact_pos() -> Vector2:
	return global_position + Vector2(0, -8)


func prompt_text() -> String:
	return "BONUS CHEST"


func interact(_p: Node) -> void:
	if level:
		level.chest_challenge(self)


func open(success: bool) -> void:
	opened = true
	remove_from_group("interactable")
	_sprite.play("open")
	if not success:
		_sprite.modulate = Color(0.5, 0.5, 0.6)
