extends Node
## Automated test suite. Run with:
##   godot --headless res://tests/test_main.tscn
## Exits with the number of failed checks as the process exit code.
## (Created by test_main.gd as a child of the root so it survives scene changes.)

var failures := 0
var passes := 0
var _backup := ""
var _had_save := false
var answer_mode := "correct"     # auto-answer behaviour for question panels
var answered := 0


func check(cond: bool, what: String) -> void:
	if cond:
		passes += 1
	else:
		failures += 1
		printerr("FAIL: " + what)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


var current_scene: Node:
	get: return get_tree().current_scene
var paused: bool:
	get: return get_tree().paused
	set(v): get_tree().paused = v
var root: Window:
	get: return get_tree().root


func change_scene_to_file(p: String) -> void:
	get_tree().change_scene_to_file(p)


func get_nodes_in_group(g: String) -> Array:
	return get_tree().get_nodes_in_group(g)


func quit(code: int) -> void:
	get_tree().quit(code)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func seconds(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func _process(_delta: float) -> void:
	_auto_answer()


func _auto_answer() -> void:
	for p in _panels(root):
		if p._buttons.is_empty():
			continue
		if not p._done and p._input_delay <= 0.0:
			var idx: int = int(p.q["correct"])
			if answer_mode == "wrong":
				idx = (idx + 1) % p._buttons.size()
			p._choose(idx)
			answered += 1
		elif p._done and p._input_delay <= 0.0 and p._continue and not p._continue.disabled:
			p._on_continue()


func _panels(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if c is QuestionPanel:
			out.append(c)
		else:
			out.append_array(_panels(c))
	return out


func _find(n: Node, cls) -> Array:
	var out := []
	for c in n.get_children():
		if is_instance_of(c, cls):
			out.append(c)
		out.append_array(_find(c, cls))
	return out


func _run() -> void:
	print("=== TENSE BREAKER TESTS ===")
	var game: Node = root.get_node("Game")
	_had_save = FileAccess.file_exists(game.SAVE_PATH)
	if _had_save:
		_backup = FileAccess.get_file_as_string(game.SAVE_PATH)
	await frames(2)
	# "-- touch" runs only the touch control tests
	if "touch" in OS.get_cmdline_user_args():
		await _test_touch(game)
	elif "arenas" in OS.get_cmdline_user_args():
		await _test_arena_bot(game)
		await _test_boss_survival(game)
	elif "jumpcheck" in OS.get_cmdline_user_args():
		await _measure_jumps(game)
	elif "routes" in OS.get_cmdline_user_args():
		await _test_routes(game)
	elif "survival" in OS.get_cmdline_user_args():
		await _test_boss_survival(game)
	else:
		_test_scripts()
		_test_questions()
		_test_save(game)
		await _test_screens(game)
		await _test_home(game)
		await _test_levels(game)
		await _test_touch(game)
		await _test_challenges(game)
		await _test_routes(game)
		await _test_arena_bot(game)
		await _test_boss_survival(game)
		await _test_bosses(game)
		await _test_death(game)
	# restore save
	if _had_save:
		var f := FileAccess.open(game.SAVE_PATH, FileAccess.WRITE)
		f.store_string(_backup)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(game.SAVE_PATH))
	print("=== RESULT: %d passed, %d failed ===" % [passes, failures])
	paused = false
	quit(failures)


# ------------------------------------------------------------------ scripts
func _test_scripts() -> void:
	var files := _list("res://scripts", ".gd")
	check(files.size() > 30, "found scripts")
	for f in files:
		var s: Script = load(f)
		check(s != null and s.can_instantiate(), "script compiles: " + f)
	print("scripts: %d checked" % files.size())


## Lists resources under dir; works in the editor and in exported builds
## (where scripts are stored compiled and remapped).
func _list(dir: String, ext: String) -> Array:
	var out := []
	for f in ResourceLoader.list_directory(dir):
		if f.ends_with("/"):
			out.append_array(_list(dir + "/" + f.trim_suffix("/"), ext))
		elif f.ends_with(ext):
			out.append(dir + "/" + f)
	return out


# ------------------------------------------------------------------ questions
func _test_questions() -> void:
	var qs: Node = root.get_node("Questions")
	var tenses := ["present_simple", "present_progressive", "past_simple", "future_simple"]
	var total := 0
	for t in tenses:
		var n := 0
		var types := {}
		for q in qs.by_tense.get(t, []):
			n += 1
			types[q["type"]] = true
		total += n
		check(n >= 30, "at least 30 questions for " + t + " (got %d)" % n)
		check(types.size() >= 5, "question variety for " + t)
		for wt in ["wh_question", "yn_question", "ask", "order"]:
			check(types.has(wt), "%s has %s questions" % [t, wt])
		for q in qs.by_tense.get(t, []):
			if q["type"] in ["wh_question", "yn_question"]:
				check("___" in q["prompt"] and "\n" in q["prompt"], "Wh / Yes-No prompt has a gap and a reply: " + q["id"])
			if q["type"] in ["ask", "order"]:
				check(String(q["answer"]).ends_with("?"), "answer is a question: " + q["id"])
		var seen := {}
		var positions := {}
		for i in 40:
			var q: Dictionary = qs.get_question(t, 1, 3)
			check(q["options"].size() == 4, "4 options")
			check(q["options"][q["correct"]] == q["answer"], "correct index points to answer: " + q["id"])
			positions[q["correct"]] = true
			seen[q["id"]] = true
		check(seen.size() >= 35, "few repeats in 40 draws for %s (%d unique)" % [t, seen.size()])
		check(positions.size() >= 3, "answer positions are randomized")
	var mixed: Dictionary = qs.get_question("mixed", 2, 3)
	check(not mixed.is_empty(), "mixed question")
	print("questions: %d total" % total)


# ------------------------------------------------------------------ save
func _test_save(game: Node) -> void:
	game.new_game()
	game.add_coins(123)
	game.add_xp(130)
	game.collect_shard("1-1", 1)
	game.add_coins(52)
	game.save_game()
	game.data = game._default_data()
	game.load_game()
	check(int(game.data["coins"]) == 123 + 25 + 52, "coins persisted (level-up bonus included): %d" % int(game.data["coins"]))
	check(int(game.data["level"]) == 2, "level persisted")
	check(game.stage_record("1-1")["shards"][1] == true, "shard persisted")
	check(game.has_save(), "has_save")
	check(game.buy_upgrade("heart"), "buy heart upgrade")
	check(game.max_hearts() == 4, "max hearts after upgrade")
	check(not game.buy_upgrade("double_jump"), "cannot afford double jump")
	check(game.buy_skin("crimson") == false, "cannot afford crimson skin (coins left %d)" % int(game.data["coins"]))
	game.add_coins(1000)
	check(game.buy_skin("crimson"), "buy crimson")
	game.set_skin("crimson")
	check(game.is_unlocked("shopper"), "shopper achievement")
	check(not game.is_stage_unlocked(1), "1-2 locked initially")
	game.complete_stage(0, 60.0, true)
	check(game.is_stage_unlocked(1), "1-2 unlocked after 1-1")
	print("save: ok")


# ------------------------------------------------------------------ home + group chat
func _test_home(game: Node) -> void:
	var qs: Node = root.get_node("Questions")
	# --- chat data
	check(qs.chats.size() == 5, "5 group chats (got %d)" % qs.chats.size())
	var friends: Dictionary = qs.chat_friends
	check(friends.size() == 4, "4 friends")
	var tenses := ["present_simple", "present_progressive", "past_simple", "future_simple"]
	for w in [1, 2, 3, 4, 5]:
		var c: Dictionary = qs.chats.get(str(w), {})
		check(not c.is_empty(), "chat for world %d" % w)
		if c.is_empty():
			continue
		if w <= 4:
			check(c["tense"] == game.WORLDS[w]["tense"], "chat %d uses the world's tense" % w)
		var n := 0
		var mixed_tenses := {}
		for st in c["steps"]:
			if st.has("from"):
				check(friends.has(st["from"]), "chat %d sender exists: %s" % [w, st["from"]])
				check(String(st["text"]).length() > 0, "chat %d message text" % w)
			elif st.has("choice"):
				n += 1
				var ch: Dictionary = st["choice"]
				check(ch["wrong"].size() == 2, "chat %d choice has 2 wrong replies" % w)
				check(not (ch["answer"] in ch["wrong"]), "chat %d answer is not a wrong reply" % w)
				check(ch["wrong"][0] != ch["wrong"][1], "chat %d wrong replies differ" % w)
				check(String(ch["explain"]).length() > 10, "chat %d choice explains the rule" % w)
				check(String(ch["situation"]).length() > 5, "chat %d choice has a situation" % w)
				check(ch["tense"] in tenses, "chat %d choice tense tag" % w)
				mixed_tenses[ch["tense"]] = true
			else:
				check(st.has("system"), "chat %d step kind" % w)
		check(n == 6, "chat %d has 6 replies (got %d)" % [w, n])
		if w == 5:
			check(mixed_tenses.size() == 4, "final chat mixes all 4 tenses")
	# --- unlock / rewards logic
	game.new_game()
	check(not game.is_home_unlocked(1), "home 1 locked at start")
	check(game.home_due_after("1-2") == 0, "no home visit before 1-2 is cleared")
	game.complete_stage(game.stage_index("1-1"), 60.0, false)
	game.complete_stage(game.stage_index("1-2"), 60.0, false)
	check(game.is_home_unlocked(1), "home 1 unlocked after 1-2")
	check(not game.is_home_unlocked(2), "home 2 still locked")
	check(game.home_due_after("1-2") == 1, "home visit due after 1-2")
	check(game.home_due_after("1-1") == 0, "no home visit after 1-1")
	var coins := int(game.data["coins"])
	var xp_before := int(game.data["xp"]) + int(game.data["level"]) * 100000
	var r: Dictionary = game.complete_home(1, 6, 6)
	check(r["first"] and int(r["coins"]) == 30 and int(r["xp"]) == 80, "first chat rewards %s" % str(r))
	check(int(game.data["coins"]) >= coins + 30, "chat coins paid")
	check(int(game.data["xp"]) + int(game.data["level"]) * 100000 > xp_before, "chat xp paid")
	check(game.is_home_done(1) and game.home_record(1)["perfect"], "home 1 done and perfect")
	check(game.is_unlocked("chatty") and game.is_unlocked("chat_star"), "chat achievements")
	check(game.home_due_after("1-2") == 0, "no second automatic visit")
	var r2: Dictionary = game.complete_home(1, 2, 6)
	check(not r2["first"] and int(r2["coins"]) == 0, "replay gives no coins")
	check(game.home_record(1)["best"] == 6 and game.home_record(1)["perfect"], "replay keeps best result")
	for w in [2, 3, 4, 5]:
		game.complete_home(w, 3, 6)
	check(game.is_unlocked("best_friends"), "best friends after all 5 chats")
	# --- old save without "homes"
	game.new_game()
	game.data.erase("homes")
	game.save_game()
	game.load_game()
	check(game.data.has("homes") and not game.is_home_done(1), "old saves get an empty homes record")
	# --- the house scene and a full chat
	game.new_game()
	for id in ["1-1", "1-2", "2-1", "2-2"]:
		game.complete_stage(game.stage_index(id), 60.0, false)
	game.home_world = 2
	paused = false
	change_scene_to_file("res://scenes/home.tscn")
	await seconds(2.5)
	var h := current_scene
	check(h != null and h.scene_file_path.ends_with("home.tscn"), "home scene loads")
	check(h._state == "walk", "player walked in (state %s)" % h._state)
	var x0: float = h._player.position.x
	Input.action_press("move_right")
	await seconds(0.4)
	Input.action_release("move_right")
	check(h._player.position.x > x0 + 20, "player walks in the house")
	h._player.position.x = h.PC_X
	await frames(3)
	check(h._prompt.text.contains("TimeTalk"), "prompt near the computer")
	h._open_chat()
	await seconds(0.8)
	var chat: Node = h._chat
	check(chat is ChatApp, "chat app opens")
	var picks := 0
	var wrong_done := false
	var guard := 0
	while is_instance_valid(chat) and not chat._done and guard < 3000:
		guard += 1
		if not chat._choice.is_empty():
			await frames(2)
			if not wrong_done:
				var wi := -1
				for i in chat._opts.size():
					if chat._opts[i] != chat._choice["answer"]:
						wi = i
				chat._pick(wi)
				wrong_done = true
				await frames(2)
				check(not chat._choice.is_empty(), "wrong reply keeps the question open")
				check(chat._buttons[wi].disabled, "wrong reply is crossed out")
			chat._pick(chat._opts.find(chat._choice["answer"]))
			picks += 1
		else:
			chat._skip = true
		await frames(1)
	check(picks == 6, "answered 6 chat replies (got %d)" % picks)
	check(is_instance_valid(chat) and chat._done, "chat finishes")
	await seconds(1.0)
	check(game.is_home_done(2), "home 2 recorded done")
	check(chat._first_try == 5 and chat._total == 6, "first-try count %d/%d" % [chat._first_try, chat._total])
	check(not game.home_record(2)["perfect"], "a wrong reply means no perfect chat")
	chat.finished.emit({"completed": true, "first_try": 5, "total": 6})
	await seconds(3.0)
	check(current_scene != null and current_scene.scene_file_path.ends_with("world_map.tscn"), "leaving the house returns to the map")
	check(game.current_stage_index == game.stage_index("2-3"), "map points at the boss after the chat")
	var wm := current_scene
	check(wm._home_btn != null, "map shows the house")
	wm._home_btn.grab_focus()
	await frames(3)
	check(wm._home_sel and not wm._play.disabled, "house can be selected on the map")
	wm._show_world(3, false)
	await frames(3)
	check(wm._home_btn != null, "world 3 map has a house")
	wm._home_btn.grab_focus()
	await frames(3)
	check(wm._play.disabled, "world 3 house is locked")
	# routing: story after world 4 goes to the final chat
	game.new_game()
	for i in game.STAGES.size():
		if String(game.STAGES[i]["id"]) != "5-1":
			game.complete_stage(i, 60.0, false)
	check(game.home_due_after("4-3") == 5, "final chat due after the world 4 boss")
	print("home: ok")


# ------------------------------------------------------------------ screens
func _test_screens(game: Node) -> void:
	game.new_game()
	game.add_coins(900)
	var scenes := ["main_menu", "world_map", "shop", "achievements", "credits", "ending"]
	for s in scenes:
		paused = false
		change_scene_to_file("res://scenes/%s.tscn" % s)
		await frames(30)
		check(current_scene != null and current_scene.scene_file_path.ends_with(s + ".tscn"), "scene loads: " + s)
	for story in ["intro", "world_1", "world_2", "world_3", "world_4"]:
		game.data["pending_story"] = story
		change_scene_to_file("res://scenes/story.tscn")
		await frames(20)
		check(current_scene != null and current_scene._pages.size() > 0, "story pages: " + story)
		# advance through all pages
		for i in 20:
			if current_scene == null or not current_scene.scene_file_path.ends_with("story.tscn"):
				break
			current_scene._advance()
			current_scene._advance()
			await frames(2)
		await seconds(1.2)
		check(current_scene != null and current_scene.scene_file_path.ends_with("world_map.tscn"), "story %s leads to map" % story)
	# shop interactions
	change_scene_to_file("res://scenes/shop.tscn")
	await frames(10)
	var shop := current_scene
	shop._switch("skin")
	await frames(5)
	shop._switch("up")
	await frames(5)
	var before := int(game.data["coins"])
	game.buy_upgrade("magnet")
	check(int(game.data["coins"]) == before - 200, "magnet bought")
	shop._rebuild()
	await frames(5)
	# world map: switch worlds and settings
	change_scene_to_file("res://scenes/world_map.tscn")
	await frames(10)
	var wm := current_scene
	for w in [2, 3, 4, 5, 1]:
		wm._show_world(w, false)
		await frames(3)
	wm._open_guide()
	await frames(5)
	var guides := _find(root, GrammarGuide)
	check(guides.size() == 1, "grammar guide opens")
	for g in guides:
		for t in GrammarGuide.ORDER:
			g._show(t)
			await frames(1)
		g._close()
	await frames(3)
	wm._open_settings()
	await frames(5)
	var sp := _find(root, SettingsPanel)
	check(sp.size() == 1, "settings opens")
	for p in sp:
		p._close()
	await frames(3)
	print("screens: ok")


# ------------------------------------------------------------------ levels
func _load_stage(game: Node, i: int) -> Node:
	game.current_stage_index = i
	paused = false
	change_scene_to_file("res://scenes/level.tscn")
	await frames(3)
	return current_scene


func _test_levels(game: Node) -> void:
	game.new_game()
	game.data["worlds_seen"] = [1, 2, 3, 4]
	for i in game.STAGES.size():
		var st: Dictionary = game.STAGES[i]
		var lvl := await _load_stage(game, i)
		check(lvl is Level, "level node for " + st["id"])
		if not (lvl is Level):
			continue
		await seconds(1.0)
		check(lvl.player != null, "player exists " + st["id"])
		if st["boss"]:
			check(lvl.boss != null, "boss spawned " + st["id"])
			continue
		check(lvl.player.is_on_floor(), "player lands on floor " + st["id"])
		for e in get_nodes_in_group("enemy"):
			e.queue_free()
		await frames(2)
		var x0: float = lvl.player.global_position.x
		Input.action_press("move_right")
		await seconds(0.6)
		Input.action_release("move_right")
		check(lvl.player.global_position.x > x0 + 30, "player runs right " + st["id"])
		Input.action_press("jump")
		var left_floor := false
		for f in 20:
			await get_tree().physics_frame
			if not lvl.player.is_on_floor():
				left_floor = true
				break
		Input.action_release("jump")
		await frames(10)
		check(left_floor, "player jumps " + st["id"])
		check(lvl.shard_total == 3, "3 shards in " + st["id"])
		# complete
		lvl.complete_stage()
		await seconds(2.5)
		check(_find(root, StageOverlay).size() == 1, "clear overlay " + st["id"])
		check(game.is_stage_done(i), "stage recorded done " + st["id"])
	# tense card on first visit
	game.data["worlds_seen"] = []
	var l2 := await _load_stage(game, 0)
	await seconds(1.0)
	var cards := _find(root, TenseCard)
	check(cards.size() == 1, "tense card on first visit")
	check(paused, "game paused under tense card")
	for c in cards:
		c._close()
	await frames(5)
	check(not paused, "unpaused after card")
	# pause menu
	l2.open_pause()
	await frames(5)
	check(_find(root, PauseMenu).size() == 1, "pause menu opens")
	for p in _find(root, PauseMenu):
		p._on_resume()
	await frames(5)
	check(not paused, "resume unpauses")
	print("levels: ok")


# ------------------------------------------------------------------ touch controls
func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = root.get_final_transform() * pos
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _drag(index: int, pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = root.get_final_transform() * pos
	Input.parse_input_event(ev)


func _test_touch(game: Node) -> void:
	game.new_game()
	game.data["worlds_seen"] = [1, 2, 3, 4]
	game.set_touch_mode(false)
	var lvl := await _load_stage(game, 0)
	await seconds(1.0)
	var tcs := _find(root, TouchControls)
	check(tcs.size() == 1, "level has touch controls")
	if tcs.is_empty():
		return
	var tc: TouchControls = tcs[0]
	check(not tc._canvas.visible, "touch buttons hidden without touch")
	# the first touch turns them on
	_touch(0, Vector2(320, 150), true)
	_touch(0, Vector2(320, 150), false)
	await frames(3)
	check(game.touch_mode, "a touch turns on touch mode")
	check(tc._canvas.visible, "touch buttons shown after a touch")
	for e in get_nodes_in_group("enemy"):
		e.queue_free()
	await frames(2)
	# run right with the right arrow
	var right := TouchControls.PAD_CENTER + Vector2(44, 0)
	var left := TouchControls.PAD_CENTER + Vector2(-44, 0)
	var x0: float = lvl.player.global_position.x
	_touch(1, right, true)
	await seconds(0.6)
	check(Input.is_action_pressed("move_right"), "right button holds move_right")
	_touch(1, right, false)
	await frames(3)
	check(not Input.is_action_pressed("move_right"), "right button lets go")
	check(lvl.player.global_position.x > x0 + 30, "touch: player runs right")
	# jump
	await seconds(0.5)
	_touch(2, TouchControls.JUMP_CENTER, true)
	var left_floor := false
	for f in 30:
		await get_tree().physics_frame
		if not lvl.player.is_on_floor():
			left_floor = true
			break
	_touch(2, TouchControls.JUMP_CENTER, false)
	check(left_floor, "touch: JUMP jumps")
	await seconds(0.8)
	# two fingers at once, and a thumb sliding from left to right
	_touch(1, left, true)
	_touch(2, TouchControls.JUMP_CENTER, true)
	await frames(3)
	check(Input.is_action_pressed("move_left") and Input.is_action_pressed("jump"), "two fingers: left and jump together")
	_drag(1, right)
	await frames(3)
	check(Input.is_action_pressed("move_right") and not Input.is_action_pressed("move_left"), "sliding thumb switches to right")
	_drag(1, TouchControls.PAD_CENTER + Vector2(0, 40))
	await frames(3)
	check(Input.is_action_pressed("move_down") and not Input.is_action_pressed("move_right"), "sliding down presses down")
	_touch(2, TouchControls.JUMP_CENTER, false)
	_touch(1, right, false)
	await frames(3)
	check(not Input.is_action_pressed("move_down") and not Input.is_action_pressed("jump"), "all touch buttons released")
	# pause while a finger is still on the right arrow
	_touch(1, right, true)
	await frames(3)
	_touch(3, TouchControls.PAUSE_RECT.get_center(), true)
	_touch(3, TouchControls.PAUSE_RECT.get_center(), false)
	await frames(4)
	check(lvl.paused_menu != null and paused, "pause button pauses")
	check(not tc._canvas.visible, "touch buttons hide in the pause menu")
	check(not Input.is_action_pressed("move_right"), "held buttons are released on pause")
	_touch(1, right, false)
	for pm in _find(root, PauseMenu):
		pm._on_resume()
	await frames(4)
	check(tc._canvas.visible, "touch buttons back after resume")
	# a question hides the buttons
	lvl.busy = true
	await frames(2)
	check(not tc._canvas.visible, "touch buttons hide during a question")
	lvl.busy = false
	await frames(2)
	check(lvl._prompt_label.text == "" or lvl._prompt_label.text.begins_with("[USE]") or not lvl._prompt.visible, "prompt names the USE button")
	# a key press goes back to keyboard mode
	var k := InputEventKey.new()
	k.physical_keycode = KEY_A
	k.pressed = true
	Input.parse_input_event(k)
	k = k.duplicate()
	k.pressed = false
	Input.parse_input_event(k)
	await frames(3)
	check(not game.touch_mode and not tc._canvas.visible, "a key press hides the touch buttons")
	game.set_touch_mode(true)
	check(game.key_name("interact") == "USE", "touch key name")
	# the house: no JUMP button, USE at the computer opens the chat
	game.new_game()
	for id in ["1-1", "1-2"]:
		game.complete_stage(game.stage_index(id), 60.0, false)
	game.home_world = 1
	paused = false
	change_scene_to_file("res://scenes/home.tscn")
	await seconds(2.5)
	var h := current_scene
	var htc := _find(h, TouchControls)
	check(htc.size() == 1 and not ("jump" in htc[0].buttons), "house touch buttons without JUMP")
	if htc.size() == 1:
		check(htc[0]._canvas.visible, "house touch buttons shown")
		var hx0: float = h._player.position.x
		_touch(1, TouchControls.PAD_CENTER + Vector2(44, 0), true)
		await seconds(0.4)
		_touch(1, TouchControls.PAD_CENTER + Vector2(44, 0), false)
		check(h._player.position.x > hx0 + 20, "touch: walk in the house")
		h._player.position.x = h.PC_X
		await frames(3)
		check(h._prompt.text == "USE: Open TimeTalk", "house prompt names USE (%s)" % h._prompt.text)
		_touch(2, TouchControls.USE_CENTER, true)
		_touch(2, TouchControls.USE_CENTER, false)
		await seconds(0.8)
		check(h._chat is ChatApp, "USE opens the chat")
		check(not htc[0]._canvas.visible, "touch buttons hide in the chat")
		check(h._chat._hint_label == null or h._chat._hint_label.mouse_filter == Control.MOUSE_FILTER_STOP, "chat hint is tappable")
	game.set_touch_mode(false)
	check(game.key_name("interact") == "E", "keyboard key name")
	print("touch: ok")


# ------------------------------------------------------------------ challenges
func _test_challenges(game: Node) -> void:
	game.new_game()
	game.data["worlds_seen"] = [1, 2, 3, 4]
	var gates_tested := 0
	var bridges_tested := 0
	var chests_tested := 0
	var scrolls_tested := 0
	var guardians_tested := 0
	for i in game.STAGES.size():
		if game.STAGES[i]["boss"]:
			continue
		var lvl := await _load_stage(game, i)
		await seconds(0.5)
		for g in _find(lvl, GrammarGate):
			answer_mode = "wrong"
			lvl.gate_challenge(g)
			await seconds(2.0)
			check(not g.opened, "gate stays closed on wrong answer")
			answer_mode = "correct"
			lvl.gate_challenge(g)
			await seconds(2.5)
			check(g.opened, "gate opens on right answer")
			gates_tested += 1
		for s in _find(lvl, BridgeSwitch):
			lvl.bridge_challenge(s)
			await seconds(2.5)
			check(s.used, "bridge switch used")
			bridges_tested += 1
		for c in _find(lvl, QuestionChest):
			var coins := int(game.data["coins"])
			lvl.chest_challenge(c)
			await seconds(2.5)
			check(c.opened and int(game.data["coins"]) >= coins + 15, "chest pays out")
			chests_tested += 1
		for s in _find(lvl, GoldenScroll):
			s.touched(lvl.player)
			await seconds(10.0)
			check(not lvl.busy, "scroll challenge finishes")
			scrolls_tested += 1
		for e in _find(lvl, Enemy):
			if e.kind == "guardian":
				lvl.player.invuln = 0.0
				lvl.guardian_challenge(e)
				await seconds(2.5)
				check(not is_instance_valid(e) or not e.alive, "guardian defeated")
				guardians_tested += 1
				break
	check(gates_tested > 3, "gates tested %d" % gates_tested)
	check(bridges_tested > 0, "bridges tested %d" % bridges_tested)
	check(chests_tested > 0, "chests tested %d" % chests_tested)
	check(scrolls_tested > 0, "scrolls tested %d" % scrolls_tested)
	check(guardians_tested > 0, "guardians tested %d" % guardians_tested)
	print("challenges: gates %d bridges %d chests %d scrolls %d guardians %d" % [gates_tested, bridges_tested, chests_tested, scrolls_tested, guardians_tested])


# ------------------------------------------------------------------ bosses
func _test_bosses(game: Node) -> void:
	game.new_game()
	game.data["worlds_seen"] = [1, 2, 3, 4]
	answer_mode = "correct"
	Engine.time_scale = 2.0
	for i in game.STAGES.size():
		if not game.STAGES[i]["boss"]:
			continue
		var lvl := await _load_stage(game, i)
		await seconds(5.0)
		var boss: Node = lvl.boss
		check(boss != null and boss._running, "boss running " + game.STAGES[i]["id"])
		var guard := 0
		while is_instance_valid(boss) and not boss.defeated and guard < 120:
			guard += 1
			lvl.lives = 9
			lvl.player.hp = lvl.player.max_hp
			var crystals := get_nodes_in_group("boss_crystal")
			if crystals.size() > 0 and not lvl.busy:
				lvl.boss_crystal_touched(crystals[0])
			await seconds(0.5)
		check(is_instance_valid(boss) and boss.defeated, "boss defeated " + game.STAGES[i]["id"] + " after %d steps" % guard)
		await seconds(6.0)
		check(_find(root, StageOverlay).size() == 1, "boss clear overlay " + game.STAGES[i]["id"])
		check(game.is_stage_done(i), "boss stage done")
	Engine.time_scale = 1.0
	check(game.data["game_completed"], "game completed flag")
	check(game.skin_unlocked("shadow"), "shadow skin unlocked")
	print("bosses: ok")


func _all_text(n: Node) -> String:
	var out := ""
	if n is Label or n is Button:
		out += n.text + "\n"
	for c in n.get_children():
		out += _all_text(c)
	return out


# ------------------------------------------------------------------ arena bot
## A bot with real (simulated keyboard) input climbs to EVERY crystal spot of
## every boss arena and wins the fight by answering. The boss is made harmless
## here: this proves the arenas are reachable and the fight loop completes.
func _test_arena_bot(game: Node) -> void:
	game.new_game()
	game.data["worlds_seen"] = [1, 2, 3, 4]
	answer_mode = "correct"
	for i in game.STAGES.size():
		if not game.STAGES[i]["boss"]:
			continue
		var sid: String = game.STAGES[i]["id"]
		var lvl := await _load_stage(game, i)
		var spots: Array = lvl.crystal_spots.duplicate()
		lvl.crystal_spots = [spots[0]]
		var guard := 0
		while (lvl.boss == null or not lvl.boss._running) and guard < 200:
			guard += 1
			await seconds(0.1)
		var boss: Node = lvl.boss
		if boss == null:
			check(false, "arena boss exists " + sid)
			continue
		boss.attacks.clear()
		boss.attacks.append("none")
		boss.body_area.set_deferred("monitorable", false)
		boss.max_hits = spots.size()
		var surfaces := _surfaces(lvl)
		var reached := 0
		for k in spots.size():
			var c: Node = null
			guard = 0
			while c == null and guard < 200:
				guard += 1
				var cs := get_nodes_in_group("boss_crystal")
				if cs.size() > 0 and not lvl.busy:
					c = cs[0]
				else:
					await seconds(0.1)
			if c == null:
				check(false, "crystal %d appears %s" % [k, sid])
				break
			check(c.position == spots[k], "crystal placed on spot %d" % k)
			# the boss keeps attacking and spawns the next crystal right after a
			# hit, so point it at the next spot now
			lvl.crystal_spots = [spots[(k + 1) % spots.size()]]
			var hits_before: int = boss.hits
			lvl.lives = 9
			lvl.player.hp = lvl.player.max_hp
			var ok := await _bot_reach(lvl, surfaces, spots[k])
			guard = 0
			while boss.hits == hits_before and guard < 60:
				guard += 1
				await seconds(0.1)
			check(ok and boss.hits == hits_before + 1, "bot reaches crystal %s (%d,%d) in %s" % [str(k), int(spots[k].x), int(spots[k].y), sid])
			if boss.hits == hits_before + 1:
				reached += 1
			_release_all()
			await seconds(0.4)
		check(reached == spots.size(), "all %d crystal spots reachable in %s" % [spots.size(), sid])
		guard = 0
		while is_instance_valid(boss) and not boss.defeated and guard < 50:
			guard += 1
			await seconds(0.1)
		check(is_instance_valid(boss) and boss.defeated, "bot beats the boss in " + sid)
		await seconds(8.0)
	_release_all()
	print("arena bot: ok")


## Real fights, real attacks: a bot that NEVER dodges only walks/jumps to each
## crystal and answers. If even this bot wins with the normal 3 lives, every
## boss is clearly beatable for a player who also dodges.
func _test_boss_survival(game: Node) -> void:
	game.new_game()
	game.data["worlds_seen"] = [1, 2, 3, 4]
	answer_mode = "correct"
	for i in game.STAGES.size():
		if not game.STAGES[i]["boss"]:
			continue
		var sid: String = game.STAGES[i]["id"]
		var lvl := await _load_stage(game, i)
		var guard := 0
		while (lvl.boss == null or not lvl.boss._running) and guard < 200:
			guard += 1
			await seconds(0.1)
		var boss: Node = lvl.boss
		var surfaces := _surfaces(lvl)
		var lives0: int = lvl.lives
		var t0 := Time.get_ticks_msec()
		while is_instance_valid(boss) and not boss.defeated and not lvl.finished \
				and Time.get_ticks_msec() - t0 < 240000:
			var cs := get_nodes_in_group("boss_crystal")
			if cs.size() > 0 and not lvl.busy and not lvl.player.dead and not lvl.player.controls_locked:
				await _bot_reach(lvl, surfaces, cs[0].position)
				_release_all()
			await seconds(0.1)
		_release_all()
		var won: bool = is_instance_valid(boss) and boss.defeated
		print("survival %s: won=%s lives lost=%d time=%.0fs" % [sid, str(won), lives0 - lvl.lives, (Time.get_ticks_msec() - t0) / 1000.0])
		check(won, "non-dodging bot beats the boss with 3 lives in " + sid)
		if won:
			await seconds(8.0)
	paused = false
	print("boss survival: ok")


## Measures the real jump: max rise (px) with jump held, at normal and low
## gravity, and the longest flat gap distance from a running start.
func _measure_jumps(game: Node) -> void:
	game.new_game()
	game.data["worlds_seen"] = [1, 2, 3, 4]
	for grav in [1.0, 0.8]:
		var lvl := await _load_stage(game, 0)
		await seconds(1.0)
		for e in get_nodes_in_group("enemy"):
			e.queue_free()
		var p: Node = lvl.player
		p.gravity_scale = grav
		await _settle(p)
		var y0: float = p.global_position.y
		var best := 0.0
		Input.action_press("jump")
		for f in 90:
			await get_tree().physics_frame
			best = maxf(best, y0 - p.global_position.y)
		Input.action_release("jump")
		await _settle(p)
		# flat distance: run at full speed, jump, measure x until back at y0
		Input.action_press("move_right")
		await seconds(0.6)
		var x0: float = p.global_position.x
		y0 = p.global_position.y
		Input.action_press("jump")
		var air := 0.0
		for f in 120:
			await get_tree().physics_frame
			air = p.global_position.x - x0
			if f > 5 and p.global_position.y >= y0:
				break
		_release_all()
		print("JUMP gravity=%.1f max_rise=%.2f flat_distance=%.1f" % [grav, best, air])
	print("jumpcheck: ok")


# ------------------------------------------------------------------ level routes
## Performs, with the real player and real physics, every jump on the route
## to each level's exit, Time Shards and Golden Scroll (the list comes from
## tools/gen_levels.py). Enemies, gates and pick-ups are removed first so
## only the level's shape is tested.
func _test_routes(game: Node) -> void:
	var routes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/level_routes.json"))
	check(routes.size() == 8, "routes for all normal levels")
	game.new_game()
	game.data["worlds_seen"] = [1, 2, 3, 4]
	for i in game.STAGES.size():
		var st: Dictionary = game.STAGES[i]
		if st["boss"] or not routes.has(st["file"]):
			continue
		var lvl := await _load_stage(game, i)
		await seconds(0.8)
		for sw in _find(lvl, BridgeSwitch):
			lvl.raise_bridge(sw)
		for c in lvl.entities.get_children():
			if c != lvl.player and not (c is Spring) and not (c is MovingPlatform) and not (c is CrumbleBlock):
				c.queue_free()
		await frames(3)
		var failed := []
		for e in routes[st["file"]]:
			var ok := await _route_jump(lvl, int(e[0]), int(e[1]), int(e[2]), int(e[3]), bool(e[4]))
			if not ok:
				failed.append("(%d,%d)->(%d,%d)" % [e[0], e[1], e[2], e[3]])
		print("route %s: %d jumps, failed %s" % [st["file"], routes[st["file"]].size(), str(failed)])
		check(failed.is_empty(), "every route jump works in " + st["file"])
	_release_all()
	print("routes: ok")


func _standable(lvl: Node, x: int, y: int) -> bool:
	if y + 1 >= lvl.h:
		return false
	var c: String = lvl.cell(x, y)
	return not (c in ["#", "x", "b", "^"]) and lvl.cell(x, y + 1) in ["#", "=", "x", "b", "J"]


## The run of standable cells on row y around x: [first, last].
func _run_at(lvl: Node, x: int, y: int) -> Vector2i:
	var a := x
	var b := x
	while _standable(lvl, a - 1, y):
		a -= 1
	while _standable(lvl, b + 1, y):
		b += 1
	return Vector2i(a, b)


## A jump may land somewhere safe on the way (on top of a block, or on a
## platform over spikes); the bot then carries on from there, as a player
## would, for up to three hops.
func _route_jump(lvl: Node, sx: int, sy: int, tx: int, ty: int, spring: bool) -> bool:
	var seen := {}
	for hop in 3:
		seen[Vector2i(sx, sy)] = true
		_route_best = Vector2i(-1, -1)
		if await _route_hop(lvl, sx, sy, tx, ty, spring and hop == 0, seen):
			return true
		if _route_best.x < 0:
			return false
		sx = _route_best.x
		sy = _route_best.y
	return false


var _route_best := Vector2i(-1, -1)


## Tries several ways to get from one ledge to another. Also remembers the
## safe spot closest to the target that a failed try landed on.
func _route_hop(lvl: Node, sx: int, sy: int, tx: int, ty: int, spring: bool, seen: Dictionary) -> bool:
	var src := _run_at(lvl, sx, sy)
	var dst := _run_at(lvl, tx, ty)
	var land := clampf(tx * 16 + 8.0, dst.x * 16 + 8.0, dst.y * 16 + 8.0)
	var tries := []  # [start_x, jump_at_x (or NAN = at once), steer_always, jump]
	if spring:
		for steer in [false, true]:
			for hold in [true, false]:
				tries.append([sx * 16 + 8.0, NAN, steer, hold, true])
	else:
		if dst.x > src.y:
			for run in [4, 1, 7]:
				tries.append([maxf(src.x * 16 + 8.0, (src.y + 1 - run) * 16 + 8.0), (src.y + 1) * 16 - 3.0, true, true, false])
			tries.append([src.y * 16 + 8.0, NAN, true, ty >= sy, false])
		elif dst.y < src.x:
			for run in [4, 1, 7]:
				tries.append([minf(src.y * 16 + 8.0, (src.x + run) * 16 - 8.0), src.x * 16 + 3.0, true, true, false])
			tries.append([src.x * 16 + 8.0, NAN, true, ty >= sy, false])
		tries.append([clampf(land, src.x * 16 + 8.0, src.y * 16 + 8.0), NAN, false, true, false])
		for side in [dst.x - 1, dst.y + 1, dst.x - 2, dst.y + 2]:
			if side >= src.x and side <= src.y:
				tries.append([side * 16 + 8.0, NAN, true, true, false])
		tries.append([sx * 16 + 8.0, NAN, true, true, false])
		# walk off either end of the ledge and steer down
		tries.append([src.y * 16 - 8.0, (src.y + 1) * 16 + 6.0, true, false, false])
		tries.append([src.x * 16 + 24.0, src.x * 16 - 6.0, true, false, false])
	var p: Node = lvl.player
	var best_d := 1e9
	for t in tries:
		if await _route_try(lvl, sy, ty, dst, land, t):
			return true
		var c := Vector2i(int(floor(p.global_position.x / 16.0)), int(round(p.global_position.y / 16.0)) - 1)
		var d := absf(c.x - tx) + absf(c.y - ty) * 2.0
		if p.is_on_floor() and _standable(lvl, c.x, c.y) and not seen.has(c) and d < best_d and abs(c.y - ty) <= 6:
			best_d = d
			_route_best = c
	return false


func _route_try(lvl: Node, sy: int, ty: int, dst: Vector2i, land: float, t: Array) -> bool:
	var p: Node = lvl.player
	_release_all()
	for cb in _find(lvl, CrumbleBlock):
		cb._state = 0
		cb._shape.disabled = false
		cb._sprite.position = Vector2.ZERO
		cb._sprite.modulate.a = 1.0
	p.hp = 99
	p.invuln = 99.0
	p.velocity = Vector2.ZERO
	p.global_position = Vector2(t[0], (sy + 1) * 16 - (8.0 if t[4] else 1.0))
	if not t[4]:
		await _settle(p)
		p.global_position.x = t[0]
	var jump_at: float = t[1]
	var dir := 0.0
	if not is_nan(jump_at):
		dir = signf(jump_at - t[0])
	var jumped := is_nan(jump_at)
	var top := (ty + 1) * 16.0
	var air := 0
	for f in 3:
		await get_tree().physics_frame
	if jumped and t[3] and not t[4]:
		Input.action_press("jump")
	if t[4] and t[3]:
		Input.action_press("jump")
	var held := 0
	for f in 240:
		var x: float = p.global_position.x
		if not jumped:
			Input.action_press("move_right" if dir > 0 else "move_left")
			if (dir > 0 and x >= jump_at) or (dir < 0 and x <= jump_at):
				jumped = true
				if t[3]:
					Input.action_press("jump")
		else:
			held += 1
			if held > 30 and not t[4]:
				Input.action_release("jump")
			var above: bool = p.global_position.y < top - 1.0
			var dx := land - x
			if (t[2] or above) and absf(dx) > 3.0:
				Input.action_press("move_right" if dx > 0 else "move_left")
				Input.action_release("move_left" if dx > 0 else "move_right")
			else:
				Input.action_release("move_left")
				Input.action_release("move_right")
		await get_tree().physics_frame
		if not p.is_on_floor():
			air += 1
		elif air > 4:
			break
	_release_all()
	await _settle(p)
	var cx := int(floor(p.global_position.x / 16.0))
	var row := int(round(p.global_position.y / 16.0)) - 1
	return row == ty and cx >= dst.x - 1 and cx <= dst.y + 1


func _release_all() -> void:
	for a in ["move_left", "move_right", "jump", "move_down"]:
		Input.action_release(a)


## Standable surfaces: runs of solid or one-way cells with free space above.
## Each is {row, x0, x1} in cells (x1 inclusive).
func _surfaces(lvl: Node) -> Array:
	var out := []
	for y in range(1, lvl.h):
		var x := 1
		while x < lvl.w - 1:
			var c: String = lvl.cell(x, y)
			if (c == "#" or c == "=") and lvl.cell(x, y - 1) != "#" and lvl.cell(x, y - 1) != "=":
				var x0 := x
				while x < lvl.w - 1 and (lvl.cell(x, y) == "#" or lvl.cell(x, y) == "=") and lvl.cell(x, y - 1) != "#":
					x += 1
				out.append({"row": y, "x0": x0, "x1": x - 1})
			else:
				x += 1
	return out


func _surface_at(surfaces: Array, pos: Vector2) -> int:
	var cx := int(floor(pos.x / 16.0))
	var row := int(round(pos.y / 16.0))
	for i in surfaces.size():
		var s: Dictionary = surfaces[i]
		if s["row"] == row and cx >= s["x0"] - 1 and cx <= s["x1"] + 1:
			return i
	return -1


func _bot_reach(lvl: Node, surfaces: Array, target: Vector2) -> bool:
	var p: Node = lvl.player
	var goal := _surface_at(surfaces, Vector2(target.x, target.y + 12))
	if goal < 0:
		return false
	for step in 12:
		await _settle(p)
		var cur := _surface_at(surfaces, p.global_position)
		if cur == goal:
			await _walk_to(p, target.x, 0.0, 0.0)
			return true
		var path := _climb_path(surfaces, cur, goal)
		if path.size() < 2:
			# drop down to the floor first: walk off the nearer end
			var s: Dictionary = surfaces[cur] if cur >= 0 else {}
			if s.is_empty():
				return false
			var left: float = s["x0"] * 16 - 12.0
			var right: float = (s["x1"] + 1) * 16 + 12.0
			var gx := left if absf(p.global_position.x - left) < absf(p.global_position.x - right) else right
			if gx < 24 or gx > lvl.w * 16 - 24:
				gx = right if gx == left else left
			await _walk_to(p, gx, 0.0, 0.0)
			continue
		await _climb(p, surfaces[path[0]], surfaces[path[1]], target.x)
	return false


## Shortest chain of surfaces from a to b where each step is a jump up of at
## most 3 tiles to a platform at most 3 tiles away sideways.
func _climb_path(surfaces: Array, a: int, b: int) -> Array:
	if a < 0 or b < 0:
		return []
	var prev := {a: -1}
	var queue := [a]
	while not queue.is_empty():
		var u: int = queue.pop_front()
		if u == b:
			break
		for v in surfaces.size():
			if prev.has(v):
				continue
			var su: Dictionary = surfaces[u]
			var sv: Dictionary = surfaces[v]
			var rise: int = su["row"] - sv["row"]
			var gap: int = maxi(sv["x0"] - su["x1"], su["x0"] - sv["x1"]) - 1
			if rise >= 1 and rise <= 3 and gap <= 3:
				prev[v] = u
				queue.append(v)
	if not prev.has(b):
		return []
	var path := [b]
	while prev[path[0]] != -1:
		path.push_front(prev[path[0]])
	return path


func _settle(p: Node) -> void:
	for f in 120:
		if p.is_on_floor() and absf(p.velocity.y) < 1.0:
			return
		await get_tree().physics_frame


func _walk_to(p: Node, x: float, _a: float, _b: float) -> void:
	for f in 400:
		var dx: float = x - p.global_position.x
		if absf(dx) < 4.0:
			break
		Input.action_press("move_right" if dx > 0 else "move_left")
		Input.action_release("move_left" if dx > 0 else "move_right")
		await get_tree().physics_frame
	Input.action_release("move_left")
	Input.action_release("move_right")
	for f in 20:
		if absf(p.velocity.x) < 2.0:
			break
		await get_tree().physics_frame


## Jump from surface a up onto surface b, steering toward the target x.
func _climb(p: Node, a: Dictionary, b: Dictionary, tx: float) -> void:
	var b_l: float = b["x0"] * 16 + 10.0
	var b_r: float = (b["x1"] + 1) * 16 - 10.0
	var land_x := clampf(tx, b_l, b_r)
	var o0 := maxi(a["x0"], b["x0"])
	var o1 := mini(a["x1"], b["x1"])
	var takeoff: float
	var straight := o1 >= o0
	if straight:
		takeoff = clampf(land_x, o0 * 16 + 8.0, (o1 + 1) * 16 - 8.0)
	elif b["x0"] > a["x1"]:
		takeoff = (a["x1"] + 1) * 16 - 6.0
	else:
		takeoff = a["x0"] * 16 + 6.0
	await _walk_to(p, takeoff, 0.0, 0.0)
	await _settle(p)
	var top: float = b["row"] * 16
	Input.action_release("jump")
	for f in 3:
		await get_tree().physics_frame
	Input.action_press("jump")
	var t := 0
	for f in 120:
		t += 1
		if t == 28:
			Input.action_release("jump")
		var above: bool = p.global_position.y < top - 1.0
		var dx: float = land_x - p.global_position.x
		var steer := (not straight) or above
		if steer and absf(dx) > 3.0:
			Input.action_press("move_right" if dx > 0 else "move_left")
			Input.action_release("move_left" if dx > 0 else "move_right")
		else:
			Input.action_release("move_left")
			Input.action_release("move_right")
		await get_tree().physics_frame
		if t > 6 and p.is_on_floor():
			break
	_release_all()


# ------------------------------------------------------------------ death
func _test_death(game: Node) -> void:
	game.new_game()
	game.data["worlds_seen"] = [1, 2, 3, 4]
	var lvl := await _load_stage(game, 0)
	await seconds(0.5)
	var lives0: int = lvl.lives
	lvl.player.invuln = 0.0
	for k in 3:
		lvl.player.invuln = 0.0
		lvl.player.hurt(lvl.player.global_position.x - 10)
		await frames(2)
	check(lvl.player.dead, "player dies after 3 hits")
	await seconds(2.0)
	check(lvl.lives == lives0 - 1, "life lost")
	check(not lvl.player.dead, "player respawned")
	lvl.lives = 1
	lvl.player.invuln = 0.0
	for k in 3:
		lvl.player.invuln = 0.0
		lvl.player.hurt(lvl.player.global_position.x - 10)
		await frames(2)
	await seconds(2.0)
	check(_find(root, StageOverlay).size() == 1, "game over overlay")
	print("death: ok")
