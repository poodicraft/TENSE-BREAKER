extends Control
## Final victory sequence after PARADOX is defeated.

const LINES := [
	"PARADOX shatters into a thousand tiny verbs...",
	"...and every verb flies home to its proper time.",
	"Habits are habits again. 'Now' means now.",
	"Yesterday stays in the past, and tomorrow is full of promises.",
	"The Timeline is whole again - thanks to you, Time Keeper!",
]

var _bd: Backdrop
var _hero: AnimatedSprite2D
var _label: Label
var _stats: VBoxContainer
var _button: Button
var _t := 0.0
var _keys := ["vortex", "w1", "w2", "w3", "w4"]
var _ki := 0
var _cycle := 0.0


func _ready() -> void:
	Audio.play_music("ending")
	_bd = Backdrop.new()
	_bd.key = "vortex"
	_bd.dim = 0.2
	_bd.speed = 20.0
	add_child(_bd)
	var title := UITheme.title("TIMELINE RESTORED!", 20)
	title.position = Vector2(0, 24)
	title.size = Vector2(640, 30)
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_outline_color", Color("1a1423"))
	add_child(title)
	_hero = AnimatedSprite2D.new()
	_hero.sprite_frames = FX.frames("res://assets/sprites/player_%s.png" % Game.data.get("skin", "tempo"), 16, 20,
		{"victory": [[10, 0], 2, true]})
	_hero.play("victory")
	_hero.scale = Vector2(4, 4)
	_hero.z_index = 1
	_hero.position = Vector2(320, 118)
	add_child(_hero)
	for i in 4:
		var s := Sprite2D.new()
		s.texture = FX.region("res://assets/sprites/shard.png", Rect2(i * 16, 0, 16, 16))
		s.name = "Orbit%d" % i
		s.scale = Vector2(2, 2)
		add_child(s)
	_label = UITheme.label("", 16)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.position = Vector2(20, 166)
	_label.size = Vector2(600, 24)
	_label.add_theme_constant_override("outline_size", 5)
	_label.add_theme_color_override("font_outline_color", Color("1a1423"))
	add_child(_label)
	_stats = VBoxContainer.new()
	_stats.position = Vector2(170, 194)
	_stats.size = Vector2(300, 100)
	_stats.add_theme_constant_override("separation", 0)
	_stats.modulate.a = 0.0
	add_child(_stats)
	var st: Dictionary = Game.data["stats"]
	var c := int(st["correct"])
	var w := int(st["wrong"])
	var acc := 0 if c + w == 0 else int(round(100.0 * c / (c + w)))
	var pt := int(st["play_time"])
	var ts := Game.total_shards()
	for pair in [["Correct answers", "%d  (%d%% accuracy)" % [c, acc]], ["Time Shards", "%d / %d" % [ts.x, ts.y]],
			["Player level", str(int(Game.data["level"]))], ["Play time", "%d:%02d:%02d" % [pt / 3600, (pt / 60) % 60, pt % 60]],
			["Achievements", "%d / %d" % [Game.data["achievements"].size(), Game.ACHIEVEMENT_ORDER.size()]]]:
		var hb := HBoxContainer.new()
		var a := UITheme.label(pair[0], 13, UITheme.COL_MUTED)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(a)
		hb.add_child(UITheme.label(pair[1], 13, UITheme.COL_GOLD))
		_stats.add_child(hb)
	var unlocked := UITheme.label("New skin unlocked: Shadow!   World Select is open for replays.", 12, UITheme.COL_GOOD)
	unlocked.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats.add_child(unlocked)
	_button = UITheme.button("Credits", 140)
	_button.position = Vector2(250, 322)
	_button.visible = false
	_button.pressed.connect(func(): Transition.change_scene("res://scenes/credits.tscn"))
	add_child(_button)
	_sequence()


func _sequence() -> void:
	for l in LINES:
		_label.text = l
		_label.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_label, "modulate:a", 1.0, 0.5)
		await get_tree().create_timer(3.0).timeout
	_label.text = "Thank you for playing TENSE BREAKER!"
	_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	create_tween().tween_property(_stats, "modulate:a", 1.0, 0.8)
	Audio.sfx("achievement")
	_button.visible = true
	_button.grab_focus()


func _process(delta: float) -> void:
	_t += delta
	for i in 4:
		var s := get_node("Orbit%d" % i) as Sprite2D
		var a := _t * 1.5 + i * TAU / 4.0
		s.position = Vector2(320, 104) + Vector2(cos(a) * 60.0, sin(a) * 20.0)
		s.z_index = 2 if sin(a) > 0 else 0
	_hero.position.y = 118 + sin(_t * 3.0) * 3.0
	_cycle += delta
	if _cycle > 3.5:
		_cycle = 0.0
		_ki = (_ki + 1) % _keys.size()
		_bd.set_world(_keys[_ki])
	if randf() < delta * 6.0:
		FX.burst(self, Vector2(randf_range(40, 600), randf_range(20, 160)),
			Color.from_hsv(randf(), 0.6, 1.0), 10, 80.0)


func _unhandled_input(event: InputEvent) -> void:
	if _button.visible and event.is_action_pressed("ui_cancel"):
		Transition.change_scene("res://scenes/credits.tscn")
