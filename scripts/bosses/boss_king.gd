class_name BossKing
extends Boss
## World 3 boss - KING YESTERDAY, a ghost king who lives in the past.


func _setup() -> void:
	display_name = "King Yesterday"
	subtitle = "Ruler of Everything That Already Happened"
	sheet = "res://assets/sprites/boss_king.png"
	frame_size = Vector2i(64, 72)
	max_hits = 5
	tip = "Fireballs fly at you and swords fall from above: keep moving! Bone pillars only hit the floor, so jump onto a platform."
	floating = true
	question_seconds = 26.0
	attacks = ["fireballs", "swords", "pillars"]


func intro() -> void:
	position.y = 150
	modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 1.2)
	Audio.sfx("teleport")
