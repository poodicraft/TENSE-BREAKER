extends Node


func _ready() -> void:
	var r: Node = load("res://tests/shots.gd").new()
	get_tree().root.add_child.call_deferred(r)
