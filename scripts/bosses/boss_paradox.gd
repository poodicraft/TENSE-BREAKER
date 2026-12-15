class_name BossParadox
extends Boss
## Final boss - PARADOX, THE TENSE BREAKER. Fights with all four tenses:
## every two hits it shifts into the next tense, copying a world boss's moves.

const PHASES := [
	{"tense": "present_simple", "name": "PRESENT SIMPLE", "color": Color("3f8cff"), "attacks": ["drop", "rings", "gears"]},
	{"tense": "present_progressive", "name": "PRESENT PROGRESSIVE", "color": Color("ff2bd6"), "attacks": ["laser", "rain", "dash"]},
	{"tense": "past_simple", "name": "PAST SIMPLE", "color": Color("ffb347"), "attacks": ["fireballs", "swords", "pillars"]},
	{"tense": "future_simple", "name": "FUTURE SIMPLE", "color": Color("b46cff"), "attacks": ["missiles", "meteors", "bombs"]},
]

var phase := 0
var _orbit: Array[Sprite2D] = []


func _setup() -> void:
	display_name = "PARADOX"
	subtitle = "The Tense Breaker"
	sheet = "res://assets/sprites/boss_paradox.png"
	frame_size = Vector2i(64, 80)
	max_hits = 8
	tip = "He uses the moves of ALL the other bosses and switches tense every 2 hits. Read each question carefully!"
	floating = true
	question_seconds = 25.0


func _post_setup() -> void:
	for i in 4:
		var s := Sprite2D.new()
		s.texture = load("res://assets/sprites/shard.png")
		s.region_enabled = true
		s.region_rect = Rect2(i * 16, 0, 16, 16)
		add_child(s)
		_orbit.append(s)
	_apply_phase()


func _apply_phase() -> void:
	var p: Dictionary = PHASES[phase]
	attacks.clear()
	for a in p["attacks"]:
		attacks.append(a)
	# the sheet holds idle / attack / hurt frames for each tense colour
	var b := phase * 3
	var anim := sprite.animation
	sprite.sprite_frames = FX.frames(sheet, frame_size.x, frame_size.y, {
		"idle": [[b], 1, true], "attack": [[b + 1], 1, false], "hurt": [[b + 2], 1, false]})
	sprite.play(anim if sprite.sprite_frames.has_animation(anim) else &"idle")
	for i in _orbit.size():
		_orbit[i].modulate = Color(1, 1, 1, 1.0 if i >= phase else 0.25)


func intro() -> void:
	position.y = 150
	scale = Vector2(0.2, 0.2)
	modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2.ONE, 1.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.6)


func _process(delta: float) -> void:
	super._process(delta)
	for i in _orbit.size():
		var a := _t * 1.6 + i * TAU / 4.0
		_orbit[i].position = Vector2(cos(a) * 46.0, -40 + sin(a) * 18.0)
		_orbit[i].z_index = 1 if sin(a) > 0 else -1
	var c: Color = PHASES[phase]["color"]
	if not defeated and not stunned:
		sprite.modulate = Color.WHITE.lerp(c, 0.25 + 0.15 * sin(_t * 3.0))


func question_tense() -> String:
	if hits >= max_hits - 1:
		return "mixed"
	return PHASES[phase]["tense"]


func question_difficulty() -> Vector2i:
	return Vector2i(2 if hits < 4 else 3, 3)


func _on_hit() -> void:
	var new_phase := mini(3, hits / 2)
	if new_phase != phase:
		phase = new_phase
		_apply_phase()
		var p: Dictionary = PHASES[phase]
		level.hud.banner("TENSE SHIFT!", "Paradox switches to the " + String(p["name"]).capitalize() + "!", p["color"], 1.6)
		Audio.sfx("teleport")
		Transition.flash(Color(p["color"], 0.5), 0.4)
		level.tense = p["tense"]
	elif hits == max_hits - 1:
		level.hud.banner("FINAL SHIFT!", "All four tenses at once!", Color("ffd23f"), 1.6)
