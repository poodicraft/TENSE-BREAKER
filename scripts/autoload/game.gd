extends Node
## Global game state: progression, save/load, achievements, settings.

signal coins_changed(value: int)
signal xp_changed(xp: int, level: int)
signal leveled_up(level: int)
signal achievement_unlocked(id: String)
signal settings_changed
## The on-screen touch buttons turn on with the first finger on the screen
## and off again when a key or a gamepad button is pressed.
signal touch_mode_changed(on: bool)

const SAVE_PATH := "user://tense_breaker_save.json"
const SAVE_VERSION := 1

const WORLDS := {
	1: {"name": "The Daily World", "tense": "present_simple", "tense_name": "Present Simple", "color": Color("3f8cff"), "music": "world1"},
	2: {"name": "The Now Zone", "tense": "present_progressive", "tense_name": "Present Progressive", "color": Color("ff2bd6"), "music": "world2"},
	3: {"name": "The Lost Kingdom", "tense": "past_simple", "tense_name": "Past Simple", "color": Color("ffb347"), "music": "world3"},
	4: {"name": "Tomorrow's World", "tense": "future_simple", "tense_name": "Future Simple", "color": Color("b46cff"), "music": "world4"},
	5: {"name": "The Timeline Core", "tense": "mixed", "tense_name": "All Four Tenses", "color": Color("ffd23f"), "music": "final_boss"},
}

const STAGES := [
	{"id": "1-1", "world": 1, "file": "w1_1", "name": "Morning Street", "boss": false},
	{"id": "1-2", "world": 1, "file": "w1_2", "name": "School Rush", "boss": false},
	{"id": "1-3", "world": 1, "file": "w1_boss", "name": "Mr. Routine", "boss": true},
	{"id": "2-1", "world": 2, "file": "w2_1", "name": "Neon Avenue", "boss": false},
	{"id": "2-2", "world": 2, "file": "w2_2", "name": "Live Circuit", "boss": false},
	{"id": "2-3", "world": 2, "file": "w2_boss", "name": "Glitch the Livestreamer", "boss": true},
	{"id": "3-1", "world": 3, "file": "w3_1", "name": "Crumbling Ramparts", "boss": false},
	{"id": "3-2", "world": 3, "file": "w3_2", "name": "Caves of Memory", "boss": false},
	{"id": "3-3", "world": 3, "file": "w3_boss", "name": "King Yesterday", "boss": true},
	{"id": "4-1", "world": 4, "file": "w4_1", "name": "Orbital Station", "boss": false},
	{"id": "4-2", "world": 4, "file": "w4_2", "name": "Meteor Belt", "boss": false},
	{"id": "4-3", "world": 4, "file": "w4_boss", "name": "Commander Will", "boss": true},
	{"id": "5-1", "world": 5, "file": "final", "name": "PARADOX", "boss": true},
]

## Tempo's house in every world: the group chat unlocks after this stage.
const HOME_UNLOCK := {1: "1-2", 2: "2-2", 3: "3-2", 4: "4-2", 5: "4-3"}
## ...and leads on to this stage.
const HOME_NEXT := {1: "1-3", 2: "2-3", 3: "3-3", 4: "4-3", 5: "5-1"}

const SKINS := {
	"tempo": {"name": "Tempo", "price": 0, "desc": "The classic Time Keeper look."},
	"crimson": {"name": "Crimson", "price": 150, "desc": "Bold and red."},
	"forest": {"name": "Forest", "price": 150, "desc": "Green like a park in spring."},
	"neon": {"name": "Neon", "price": 300, "desc": "Straight from the Now Zone."},
	"royal": {"name": "Royal", "price": 500, "desc": "Fit for the Lost Kingdom."},
	"astronaut": {"name": "Astronaut", "price": 0, "unlock_level": 8, "desc": "Unlocks at player level 8."},
	"shadow": {"name": "Shadow", "price": 0, "unlock_final": true, "desc": "Unlocks after defeating PARADOX."},
}
const SKIN_ORDER := ["tempo", "crimson", "forest", "neon", "royal", "astronaut", "shadow"]

const UPGRADES := {
	"heart": {"name": "Extra Heart", "desc": "+1 maximum heart.", "prices": [150, 300, 500]},
	"double_jump": {"name": "Double Jump", "desc": "Jump again in mid-air.", "prices": [400]},
	"magnet": {"name": "Coin Magnet", "desc": "Coins fly to you.", "prices": [200]},
	"time": {"name": "Time Crystal", "desc": "+5 seconds on timed questions.", "prices": [250]},
	"life": {"name": "Extra Life", "desc": "Start every stage with 1 more life.", "prices": [350]},
	"hints": {"name": "Hint Tokens x3", "desc": "Remove two wrong answers.", "prices": [60], "repeat": true},
}
const UPGRADE_ORDER := ["heart", "double_jump", "magnet", "time", "life", "hints"]

const ACHIEVEMENTS := {
	"first_steps": ["First Steps", "Complete your first stage."],
	"rookie": ["Grammar Rookie", "Answer 10 questions correctly."],
	"scholar": ["Grammar Scholar", "Answer 50 questions correctly."],
	"master": ["Tense Master", "Answer 100 questions correctly."],
	"streak5": ["On Fire", "Answer 5 questions in a row correctly."],
	"streak10": ["Unstoppable", "Answer 10 questions in a row correctly."],
	"speed": ["Quick Thinker", "Answer a timed question in under 5 seconds."],
	"stomper": ["Stomper", "Defeat 50 enemies."],
	"guardian": ["Guardian Breaker", "Defeat 10 grammar guardians."],
	"collector": ["Coin Collector", "Collect 500 coins in total."],
	"shard_world": ["Shard Hunter", "Find all time shards in one world."],
	"all_shards": ["Keeper of Time", "Find every time shard in the game."],
	"scroll": ["Scroll Scholar", "Complete a Golden Scroll challenge perfectly."],
	"boss1": ["Routine Breaker", "Defeat Mr. Routine."],
	"boss2": ["Signal Lost", "Defeat Glitch the Livestreamer."],
	"boss3": ["Long Live the Past", "Defeat King Yesterday."],
	"boss4": ["Future Secured", "Defeat Commander Will."],
	"final": ["Timeline Restored", "Defeat PARADOX, the Tense Breaker."],
	"flawless": ["Untouchable", "Defeat a boss without taking damage."],
	"shopper": ["New Look", "Wear a new skin."],
	"level10": ["Rising Star", "Reach player level 10."],
	"perfect_stage": ["Perfect Grammar", "Finish a stage without a wrong answer."],
	"chatty": ["Group Chat", "Finish a group chat with your friends at home."],
	"chat_star": ["Chat Star", "Finish a group chat with every reply right the first time."],
	"best_friends": ["Best Friends", "Finish the group chat in every world."],
}
const ACHIEVEMENT_ORDER := ["first_steps", "rookie", "scholar", "master", "streak5", "streak10", "speed",
	"stomper", "guardian", "collector", "shard_world", "all_shards", "scroll", "boss1", "boss2", "boss3",
	"boss4", "final", "flawless", "shopper", "level10", "perfect_stage", "chatty", "chat_star", "best_friends"]

var data: Dictionary = {}
var current_stage_index: int = 0
var streak: int = 0
var theme_res: Theme
## Which world's house the home scene shows.
var home_world := 1
var _web_fs_grace := 0.0
var IS_WEB := OS.has_feature("web")
var touch_mode := false

## Where Shop / Achievements / Settings screens return to.
var return_scene := "res://scenes/main_menu.tscn"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	theme_res = UITheme.build()
	get_tree().root.theme = theme_res
	# Controls inside CanvasLayers / Node2Ds don't inherit the window theme,
	# so the game theme is also merged into the engine's default theme.
	ThemeDB.get_default_theme().merge_with(theme_res)
	ThemeDB.get_default_theme().default_font = theme_res.default_font
	ThemeDB.get_default_theme().default_font_size = theme_res.default_font_size
	data = _default_data()
	load_game()
	apply_settings()
	touch_mode = _starts_in_touch_mode()


# ------------------------------------------------------------------ input
func _setup_input() -> void:
	var map := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_down": [KEY_S, KEY_DOWN],
		"move_up": [KEY_W, KEY_UP],
		"jump": [KEY_SPACE, KEY_W, KEY_UP, KEY_Z, KEY_K],
		"interact": [KEY_E, KEY_F, KEY_ENTER, KEY_KP_ENTER],
		"pause": [KEY_ESCAPE, KEY_P],
		"answer_1": [KEY_1, KEY_KP_1],
		"answer_2": [KEY_2, KEY_KP_2],
		"answer_3": [KEY_3, KEY_KP_3],
		"answer_4": [KEY_4, KEY_KP_4],
		"hint": [KEY_H],
	}
	for action in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.3)
		for k in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	var pad := {
		"jump": [JOY_BUTTON_A], "interact": [JOY_BUTTON_X, JOY_BUTTON_Y], "pause": [JOY_BUTTON_START],
		"move_left": [JOY_BUTTON_DPAD_LEFT], "move_right": [JOY_BUTTON_DPAD_RIGHT],
		"move_down": [JOY_BUTTON_DPAD_DOWN], "move_up": [JOY_BUTTON_DPAD_UP],
	}
	for action in pad:
		for b in pad[action]:
			var jb := InputEventJoypadButton.new()
			jb.button_index = b
			InputMap.action_add_event(action, jb)
	for pair in [["move_left", -1.0], ["move_right", 1.0]]:
		var jm := InputEventJoypadMotion.new()
		jm.axis = JOY_AXIS_LEFT_X
		jm.axis_value = pair[1]
		InputMap.action_add_event(pair[0], jm)


# ------------------------------------------------------------------ data
func _default_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"started": false,
		"intro_seen": false,
		"coins": 0,
		"xp": 0,
		"level": 1,
		"upgrades": {"heart": 0, "double_jump": 0, "magnet": 0, "time": 0, "life": 0},
		"hint_tokens": 3,
		"skins": ["tempo"],
		"skin": "tempo",
		"stages": {},
		"homes": {},
		"worlds_seen": [],
		"achievements": {},
		"stats": {"correct": 0, "wrong": 0, "enemies": 0, "guardians": 0, "coins_total": 0,
			"deaths": 0, "best_streak": 0, "bosses": 0, "play_time": 0.0},
		"game_completed": false,
		"settings": {"master": 0.8, "music": 0.7, "sfx": 0.8, "fullscreen": false, "shake": true,
			"relaxed_timer": false},
	}


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) and data.get("started", false)


func new_game() -> void:
	var settings: Dictionary = data.get("settings", {}).duplicate(true)
	data = _default_data()
	data["settings"] = settings
	data["started"] = true
	streak = 0
	save_game()


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Could not write save file: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Save file damaged - starting fresh.")
		return
	data = _merge(_default_data(), parsed)
	# JSON turns ints into floats - normalise the important ones
	for k in ["coins", "xp", "level", "hint_tokens"]:
		data[k] = int(data[k])
	for k in data["upgrades"]:
		data["upgrades"][k] = int(data["upgrades"][k])


func _merge(base: Dictionary, over: Dictionary) -> Dictionary:
	var out := base.duplicate(true)
	for k in over:
		if out.has(k) and typeof(out[k]) == TYPE_DICTIONARY and typeof(over[k]) == TYPE_DICTIONARY:
			out[k] = _merge(out[k], over[k])
		else:
			out[k] = over[k]
	return out


# ------------------------------------------------------------------ settings
func setting(key: String):
	return data["settings"].get(key)


func set_setting(key: String, value) -> void:
	data["settings"][key] = value
	apply_settings()
	save_game()
	settings_changed.emit()


func apply_settings() -> void:
	var s: Dictionary = data["settings"]
	Audio.set_volumes(float(s["master"]), float(s["music"]), float(s["sfx"]))
	var want_fs: bool = bool(s["fullscreen"])
	if want_fs != is_fullscreen() and DisplayServer.get_name() != "headless":
		_web_fs_grace = 1.5
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if want_fs else DisplayServer.WINDOW_MODE_WINDOWED)


func is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


## Browser version: the page can leave fullscreen by itself (Esc, the page's own
## button, a refused request), so the setting follows the real window state.
func _sync_web_fullscreen(delta: float) -> void:
	_web_fs_grace -= delta
	if _web_fs_grace > 0.0:
		return
	var fs := is_fullscreen()
	if fs != bool(data["settings"]["fullscreen"]):
		data["settings"]["fullscreen"] = fs
		save_game()
		settings_changed.emit()


## Main menu "Quit". In the browser the page shows its own goodbye screen.
func quit_game() -> void:
	if data.get("started", false):
		save_game()
	if IS_WEB:
		if is_fullscreen():
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		JavaScriptBridge.eval("window.tbQuit && window.tbQuit()", true)
	else:
		get_tree().quit()


# ------------------------------------------------------------------ stages
func stage(i: int) -> Dictionary:
	return STAGES[clampi(i, 0, STAGES.size() - 1)]


func stage_index(id: String) -> int:
	for i in STAGES.size():
		if STAGES[i]["id"] == id:
			return i
	return 0


func stage_record(id: String) -> Dictionary:
	if not data["stages"].has(id):
		data["stages"][id] = {"done": false, "shards": [false, false, false], "best_time": 0.0, "perfect": false}
	return data["stages"][id]


func is_stage_done(i: int) -> bool:
	return stage_record(STAGES[i]["id"]).get("done", false)


func is_stage_unlocked(i: int) -> bool:
	if i == 0:
		return true
	return is_stage_done(i - 1)


func furthest_unlocked() -> int:
	var best := 0
	for i in STAGES.size():
		if is_stage_unlocked(i):
			best = i
	return best


func world_shards(world: int) -> Vector2i:
	var got := 0
	var total := 0
	for s in STAGES:
		if s["world"] == world and not s["boss"]:
			total += 3
			for b in stage_record(s["id"])["shards"]:
				if b:
					got += 1
	return Vector2i(got, total)


func total_shards() -> Vector2i:
	var got := 0
	var total := 0
	for w in [1, 2, 3, 4]:
		var v := world_shards(w)
		got += v.x
		total += v.y
	return Vector2i(got, total)


func complete_stage(i: int, time: float, perfect: bool) -> void:
	var rec := stage_record(STAGES[i]["id"])
	rec["done"] = true
	if rec["best_time"] <= 0.0 or time < rec["best_time"]:
		rec["best_time"] = time
	if perfect:
		rec["perfect"] = true
		unlock("perfect_stage")
	unlock("first_steps")
	var w: int = STAGES[i]["world"]
	if w <= 4:
		var ws := world_shards(w)
		if ws.x >= ws.y and ws.y > 0:
			unlock("shard_world")
	var ts := total_shards()
	if ts.x >= ts.y:
		unlock("all_shards")
	save_game()


func collect_shard(stage_id: String, idx: int) -> void:
	var rec := stage_record(stage_id)
	if idx >= 0 and idx < 3:
		rec["shards"][idx] = true


# ------------------------------------------------------------------ home / group chats
func home_record(world: int) -> Dictionary:
	var key := str(world)
	if not data["homes"].has(key):
		data["homes"][key] = {"done": false, "perfect": false, "best": 0}
	return data["homes"][key]


func is_home_unlocked(world: int) -> bool:
	if not HOME_UNLOCK.has(world):
		return false
	return is_stage_done(stage_index(HOME_UNLOCK[world]))


func is_home_done(world: int) -> bool:
	return bool(home_record(world).get("done", false))


## Called when a group chat ends. Returns {"xp", "coins", "first"}.
func complete_home(world: int, first_try: int, total: int) -> Dictionary:
	var rec := home_record(world)
	var first := not bool(rec.get("done", false))
	var perfect := total > 0 and first_try >= total
	rec["done"] = true
	rec["best"] = max(int(rec.get("best", 0)), first_try)
	if perfect:
		rec["perfect"] = true
	var coins := 30 if first else 0
	var bonus := 20 if first else 5
	if coins > 0:
		add_coins(coins)
	add_xp(bonus)
	unlock("chatty")
	if perfect:
		unlock("chat_star")
	var all_done := true
	for w in HOME_UNLOCK:
		if not is_home_done(w):
			all_done = false
	if all_done:
		unlock("best_friends")
	save_game()
	# xp from the replies themselves (10 each) was already given while chatting
	return {"xp": bonus + first_try * 10, "coins": coins, "first": first}


## True when the game should take the player home right after `stage_id`.
func home_due_after(stage_id: String) -> int:
	var si := stage_index(stage_id)
	if si < 0 or not is_stage_done(si):
		return 0
	for w in HOME_UNLOCK:
		if HOME_UNLOCK[w] == stage_id and not is_home_done(w):
			return w
	return 0


# ------------------------------------------------------------------ economy
func add_coins(n: int) -> void:
	data["coins"] = max(0, int(data["coins"]) + n)
	if n > 0:
		data["stats"]["coins_total"] = int(data["stats"]["coins_total"]) + n
		if data["stats"]["coins_total"] >= 500:
			unlock("collector")
	coins_changed.emit(data["coins"])


func spend(n: int) -> bool:
	if int(data["coins"]) < n:
		return false
	data["coins"] = int(data["coins"]) - n
	coins_changed.emit(data["coins"])
	save_game()
	return true


func xp_to_next(level: int) -> int:
	return 100 + (level - 1) * 50


func add_xp(n: int) -> void:
	data["xp"] = int(data["xp"]) + n
	var leveled := false
	while int(data["xp"]) >= xp_to_next(int(data["level"])) and int(data["level"]) < 50:
		data["xp"] = int(data["xp"]) - xp_to_next(int(data["level"]))
		data["level"] = int(data["level"]) + 1
		leveled = true
	if leveled:
		Audio.sfx("levelup")
		leveled_up.emit(int(data["level"]))
		add_coins(25)
		if int(data["level"]) >= 10:
			unlock("level10")
		if int(data["level"]) >= 8 and not "astronaut" in data["skins"]:
			data["skins"].append("astronaut")
			Transition.toast("New skin unlocked: Astronaut!", Color("ff8a2e"))
	xp_changed.emit(int(data["xp"]), int(data["level"]))


func upgrade_level(id: String) -> int:
	return int(data["upgrades"].get(id, 0))


func upgrade_price(id: String) -> int:
	var u: Dictionary = UPGRADES[id]
	var lvl := 0 if u.get("repeat", false) else upgrade_level(id)
	if lvl >= u["prices"].size():
		return -1
	return u["prices"][lvl]


func buy_upgrade(id: String) -> bool:
	var price := upgrade_price(id)
	if price < 0 or not spend(price):
		return false
	if id == "hints":
		data["hint_tokens"] = int(data["hint_tokens"]) + 3
	else:
		data["upgrades"][id] = upgrade_level(id) + 1
	save_game()
	return true


func max_hearts() -> int:
	return 3 + upgrade_level("heart")


func start_lives() -> int:
	return 3 + upgrade_level("life")


func skin_unlocked(id: String) -> bool:
	return id in data["skins"]


func buy_skin(id: String) -> bool:
	if skin_unlocked(id):
		return true
	var s: Dictionary = SKINS[id]
	if s.get("unlock_level", 0) > 0 or s.get("unlock_final", false):
		return false
	if not spend(int(s["price"])):
		return false
	data["skins"].append(id)
	save_game()
	return true


func set_skin(id: String) -> void:
	if skin_unlocked(id):
		data["skin"] = id
		if id != "tempo":
			unlock("shopper")
		save_game()


# ------------------------------------------------------------------ answers
func record_answer(correct: bool, seconds: float, timed: bool) -> void:
	var st: Dictionary = data["stats"]
	if correct:
		st["correct"] = int(st["correct"]) + 1
		streak += 1
		st["best_streak"] = max(int(st["best_streak"]), streak)
		var c := int(st["correct"])
		if c >= 10:
			unlock("rookie")
		if c >= 50:
			unlock("scholar")
		if c >= 100:
			unlock("master")
		if streak >= 5:
			unlock("streak5")
		if streak >= 10:
			unlock("streak10")
		if timed and seconds < 5.0:
			unlock("speed")
	else:
		st["wrong"] = int(st["wrong"]) + 1
		streak = 0


func record_enemy(guardian: bool = false) -> void:
	var st: Dictionary = data["stats"]
	st["enemies"] = int(st["enemies"]) + 1
	if st["enemies"] >= 50:
		unlock("stomper")
	if guardian:
		st["guardians"] = int(st["guardians"]) + 1
		if st["guardians"] >= 10:
			unlock("guardian")


# ------------------------------------------------------------------ achievements
func is_unlocked(id: String) -> bool:
	return data["achievements"].has(id)


func unlock(id: String) -> void:
	if is_unlocked(id) or not ACHIEVEMENTS.has(id):
		return
	data["achievements"][id] = Time.get_datetime_string_from_system()
	achievement_unlocked.emit(id)
	Audio.sfx("achievement")
	Transition.toast("Achievement: " + ACHIEVEMENTS[id][0], Color("ffd23f"), "trophy")
	save_game()


## Phones and tablets in the browser start with the touch buttons shown.
func _starts_in_touch_mode() -> bool:
	if not IS_WEB or not DisplayServer.is_touchscreen_available():
		return false
	return bool(JavaScriptBridge.eval("window.matchMedia && window.matchMedia('(pointer: coarse)').matches", true))


func set_touch_mode(on: bool) -> void:
	if on != touch_mode:
		touch_mode = on
		touch_mode_changed.emit(on)


## The key (or touch button) for an action, for prompts like "[E] Open".
func key_name(action: String) -> String:
	if touch_mode:
		return {"interact": "USE", "jump": "JUMP", "pause": "II"}.get(action, action.to_upper())
	return {"interact": "E", "jump": "Space", "pause": "Esc", "hint": "H"}.get(action, action.to_upper())


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			set_touch_mode(true)
	elif touch_mode and event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventJoypadButton):
		# (the browser page sends Esc itself when a phone leaves fullscreen)
		if not (event is InputEventKey and event.physical_keycode == KEY_ESCAPE):
			set_touch_mode(false)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
		set_setting("fullscreen", not (is_fullscreen() if IS_WEB else bool(setting("fullscreen"))))
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and data.get("started", false):
		save_game()


func _process(delta: float) -> void:
	if IS_WEB:
		_sync_web_fullscreen(delta)
	if data.get("started", false) and not get_tree().paused:
		data["stats"]["play_time"] = float(data["stats"]["play_time"]) + delta
