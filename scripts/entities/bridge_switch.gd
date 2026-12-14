class_name BridgeSwitch
extends Node2D
## Crystal pedestal: answer correctly to materialise the linked bridge blocks.

var level: Node
var cells: Array = []        # Array of Vector2i bridge cells
var used := false
var busy := false
var _sprite: AnimatedSprite2D


func _ready() -> void:
	add_to_group("interactable")
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = FX.frames("res://assets/sprites/bridge_switch.png", 16, 32, {
		"idle": [[0, 1], 3, true], "used": [[2], 1, false]})
	_sprite.position = Vector2(0, -16)
	_sprite.play("idle")
	add_child(_sprite)
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/sprites/glow.png")
	glow.position = Vector2(0, -22)
	glow.modulate = Color(1, 0.85, 0.3, 0.45)
	glow.name = "Glow"
	add_child(glow)
	if level and level.dark:
		var l := PointLight2D.new()
		l.texture = load("res://assets/sprites/light.png")
		l.color = Color("ffd23f")
		l.texture_scale = 1.0
		l.position = Vector2(0, -20)
		add_child(l)


func can_interact() -> bool:
	return not used and not busy


func interact_pos() -> Vector2:
	return global_position + Vector2(0, -12)


func prompt_text() -> String:
	return "BUILD BRIDGE"


func interact(_p: Node) -> void:
	if level:
		level.bridge_challenge(self)


func activate() -> void:
	used = true
	remove_from_group("interactable")
	_sprite.play("used")
	get_node("Glow").visible = false
