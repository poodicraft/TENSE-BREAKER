extends Control
## Story cutscenes told as illustrated dialogue pages. The page set comes
## from Game.data["pending_story"]: "intro" or "world_1".."world_4".

const BOSS := {
	"routine": ["res://assets/sprites/boss_routine.png", Vector2i(64, 64)],
	"glitch": ["res://assets/sprites/boss_glitch.png", Vector2i(64, 64)],
	"king": ["res://assets/sprites/boss_king.png", Vector2i(64, 72)],
	"will": ["res://assets/sprites/boss_will.png", Vector2i(80, 64)],
	"paradox": ["res://assets/sprites/boss_paradox.png", Vector2i(64, 80)],
}

const STORIES := {
	"intro": {"bg": "vortex", "pages": [
		["shard", "The Timeline", "Somewhere between yesterday and tomorrow lies the Timeline - the place where every sentence keeps its proper time."],
		["paradox", "PARADOX", "Ha! I shattered the Timeline! Now nobody knows when anything happens. 'I goed!' 'She will goes!' Beautiful chaos!"],
		["paradox", "PARADOX", "The four Guardians of Time now serve me: Mr. Routine, Glitch, King Yesterday and Commander Will. Nobody can stop me!"],
		["player", "Tempo", "Not so fast! I'm Tempo, the last Time Keeper. I will fix every broken tense - one sentence at a time!"],
		["shard", "How to play", "Answer grammar challenges to open gates, build bridges and defeat guardians. Every correct answer is a hit against a boss!"],
		["shard", "How to play", "Find 3 Time Shards in every stage, collect coins for the shop and level up. Read the Tense Tips - they really help!"],
	]},
	"world_1": {"bg": "w1", "pages": [
		["routine", "Mr. Routine", "Ding... ding... My routine is back! Every morning I wake up, I brush my teeth and I go to work. Thank you, Time Keeper!"],
		["player", "Tempo", "The Present Simple is safe again: habits, routines and facts. Next stop - the Now Zone!"],
		["shard", "The Now Zone", "In the Now Zone everything is happening right now. Am, is, are + -ing... the city is waiting for you!"],
	]},
	"world_2": {"bg": "w2", "pages": [
		["glitch", "Glitch", "Signal... lost... I'm not streaming anymore. I'm finally resting. Wow, it is raining outside right now. I never noticed!"],
		["player", "Tempo", "The Present Progressive is back online! Hey - that portal is pulling me into the past..."],
		["shard", "The Lost Kingdom", "Long ago, a proud king ruled these castles. Watch the irregular verbs - they hide in every corner!"],
	]},
	"world_3": {"bg": "w3", "pages": [
		["king", "King Yesterday", "I ruled. I fought. I lost. Yes... I remember every word now. The past is the past, young Time Keeper."],
		["player", "Tempo", "The Past Simple is restored! Only one guardian is left - in the far future."],
		["shard", "Tomorrow's World", "Rockets, robots and floating cities. Commander Will says he will win... will he?"],
	]},
	"world_4": {"bg": "w4", "pages": [
		["will", "Commander Will", "I will stop the invasion. I won't attack again. I promise! ... And I think you will need this: the last Time Shard."],
		["player", "Tempo", "All four tenses are back! Now the Timeline Core is cracking... PARADOX is waiting there."],
		["paradox", "PARADOX", "Come, little Time Keeper. In my Core, present, past and future collide. Let's see if you really know them ALL!"],
	]},
}

var _pages: Array = []
var _story := "intro"
var _i := -1
var _portrait: TextureRect
var _name: Label
var _text: Label
var _more: Label
var _visible_chars := 0.0
var _t := 0.0
var _finishing := false


func _ready() -> void:
	_story = String(Game.data.get("pending_story", "intro"))
	if not STORIES.has(_story):
		_story = "intro"
	var info: Dictionary = STORIES[_story]
	_pages = info["pages"]
	Audio.play_music("ending" if _story != "intro" else "menu")
	var bd := Backdrop.new()
	bd.key = info["bg"]
	bd.dim = 0.3
	bd.speed = 10.0
	add_child(bd)
	var frame := PanelContainer.new()
	frame.position = Vector2(30, 206)
	frame.size = Vector2(580, 120)
	add_child(frame)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	frame.add_child(hb)
	var pbox := PanelContainer.new()
	pbox.theme_type_variation = "DarkPanel"
	pbox.custom_minimum_size = Vector2(96, 96)
	hb.add_child(pbox)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.custom_minimum_size = Vector2(84, 84)
	pbox.add_child(_portrait)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	_name = UITheme.label("", 16, UITheme.COL_GOLD)
	vb.add_child(_name)
	_text = UITheme.label("", 15)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(440, 64)
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_text)
	_more = UITheme.label("", 11, UITheme.COL_MUTED)
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(_more)
	var skip := UITheme.button("Skip", 80)
	skip.position = Vector2(552, 8)
	skip.focus_mode = Control.FOCUS_NONE
	skip.pressed.connect(_finish)
	add_child(skip)
	var head := UITheme.title("PROLOGUE" if _story == "intro" else "WORLD %s CLEARED!" % _story.substr(6), 16)
	head.position = Vector2(0, 26)
	head.size = Vector2(640, 24)
	head.add_theme_constant_override("outline_size", 6)
	head.add_theme_color_override("font_outline_color", Color("1a1423"))
	add_child(head)
	_next()


func _portrait_tex(key: String) -> Texture2D:
	match key:
		"player":
			return FX.region("res://assets/sprites/player_%s.png" % Game.data.get("skin", "tempo"), Rect2(10 * 16, 0, 16, 20))
		"shard":
			return FX.region("res://assets/sprites/shard.png", Rect2(0, 0, 16, 16))
	if BOSS.has(key):
		var b: Array = BOSS[key]
		var defeated := _story != "intro" and key != "paradox"
		var fr := 3 if defeated else 0
		return FX.region(b[0], Rect2(fr * b[1].x, 0, b[1].x, b[1].y))
	return null


func _next() -> void:
	_i += 1
	if _i >= _pages.size():
		_finish()
		return
	var p: Array = _pages[_i]
	_portrait.texture = _portrait_tex(p[0])
	_name.text = p[1]
	_text.text = p[2]
	_visible_chars = 0.0
	_text.visible_characters = 0
	_portrait.pivot_offset = Vector2(42, 42)
	_portrait.scale = Vector2(0.6, 0.6)
	create_tween().tween_property(_portrait, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_more.text = ("Tap: " if Game.touch_mode else "Space / Enter: ") + ("next" if _i < _pages.size() - 1 else "continue")


func _process(delta: float) -> void:
	_t += delta
	var total := _text.get_total_character_count()
	if _visible_chars < total:
		var before := int(_visible_chars)
		_visible_chars += delta * 45.0
		_text.visible_characters = int(_visible_chars)
		if int(_visible_chars) / 3 != before / 3:
			Audio.sfx("type", 0.15, -10.0)
	_more.modulate.a = 0.5 + 0.5 * sin(_t * 5.0)


func _advance() -> void:
	var total := _text.get_total_character_count()
	if _visible_chars < total:
		_visible_chars = total
		_text.visible_characters = -1
	else:
		Audio.sfx("select")
		_next()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("jump") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_advance()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _finishing:
		return
	_finishing = true
	Game.data.erase("pending_story")
	if _story == "intro":
		Game.data["intro_seen"] = true
		Game.current_stage_index = 0
	else:
		var w := int(_story.substr(6))
		for i in Game.STAGES.size():
			if int(Game.STAGES[i]["world"]) == w + 1:
				Game.current_stage_index = i
				break
	Game.save_game()
	if _story == "world_4" and Game.home_due_after("4-3") == 5:
		# before the final battle Tempo checks in with friends at home
		Game.home_world = 5
		Transition.change_scene("res://scenes/home.tscn")
		return
	Transition.change_scene("res://scenes/world_map.tscn")
