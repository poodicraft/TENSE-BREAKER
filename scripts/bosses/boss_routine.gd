class_name BossRoutine
extends Boss
## World 1 boss - MR. ROUTINE, a giant grumpy alarm clock who loves habits.


func _setup() -> void:
	display_name = "Mr. Routine"
	subtitle = "The Alarm Clock of Endless Habits"
	sheet = "res://assets/sprites/boss_routine.png"
	max_hits = 4
	tip = "He jumps at you and sends shockwaves along the floor. Jump over them, or stand on a platform!"
	question_seconds = 30.0
	attacks = ["slam", "rings", "gears"]


func _process(delta: float) -> void:
	super._process(delta)
	if not defeated and not stunned and sprite.animation == "idle":
		sprite.rotation = sin(_t * 6.0) * 0.04
	else:
		sprite.rotation = 0.0
