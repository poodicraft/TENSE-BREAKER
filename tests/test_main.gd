extends Node
## Boot scene for the test suite: attaches the runner to the root window.


func _ready() -> void:
	var r: Node = load("res://tests/run_tests.gd").new()
	r.name = "TestRunner"
	get_tree().root.add_child.call_deferred(r)
