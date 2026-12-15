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
	else:
		_test_scripts()
		_test_questions()
		_test_save(game)
		await _test_screens(game)
		await _test_home(game)
		await _test_levels(game)
		await _test_touch(game)
		await _test_challenges(game)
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
