class_name BossGlitch
extends Boss
## World 2 boss - GLITCH THE LIVESTREAMER, a TV robot that is always "live now".


func _setup() -> void:
	display_name = "Glitch the Livestreamer"
	subtitle = "Always streaming. Always happening right now!"
	sheet = "res://assets/sprites/boss_glitch.png"
	max_hits = 5
	tip = "Watch for the laser line and the falling pixels. When he dashes along the floor, jump up onto a platform!"
	floating = true
	question_seconds = 28.0
	attacks = ["laser", "rain", "dash", "minions"]


func intro() -> void:
	position.y = FLOOR_Y - 150
	modulate.a = 0.0
	var tw := create_tween()
	for i in 5:
		tw.tween_property(self, "modulate:a", 1.0, 0.08)
		tw.tween_property(self, "modulate:a", 0.2, 0.08)
	tw.tween_property(self, "modulate:a", 1.0, 0.1)
	Audio.sfx("teleport")


func _process(delta: float) -> void:
	super._process(delta)
	# glitch effect: occasional horizontal jitter
	if not defeated and randf() < 0.02:
		sprite.position.x = randf_range(-3, 3)
	elif randf() < 0.2:
		sprite.position.x = 0.0
