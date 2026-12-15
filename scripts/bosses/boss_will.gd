class_name BossWill
extends Boss
## World 4 boss - COMMANDER WILL, an alien who predicts (and promises) your doom.


func _setup() -> void:
	display_name = "Commander Will"
	subtitle = "He WILL conquer tomorrow... unless you stop him!"
	sheet = "res://assets/sprites/boss_will.png"
	frame_size = Vector2i(80, 64)
	max_hits = 6
	tip = "Missiles follow you, so keep running! Bombs and meteors land where the orange flashes are. You jump higher here."
	floating = true
	question_seconds = 25.0
	attacks = ["missiles", "bombs", "meteors", "laser"]


func _faces_player() -> bool:
	return false


func intro() -> void:
	var target := Vector2(position.x, 130)
	position = Vector2(700, 60)
	var tw := create_tween()
	tw.tween_property(self, "position", target, 1.4).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	super._process(delta)
	if not defeated:
		sprite.rotation = sin(_t * 1.7) * 0.05
