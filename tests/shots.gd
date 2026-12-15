extends Node
## Screenshot tour for visual checks. Run under a display:
##   xvfb-run godot res://tests/shots_main.tscn -- <out_dir> [what]

var out := "user://shots"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred(args[1] if args.size() > 1 else "all")


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out + "/" + name + ".png")
	print("shot ", name)


func wait(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func scene(p: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(p)
	await wait(0.6)


func _run(what: String) -> void:
	var game: Node = get_node("/root/Game")
	game.new_game()
	game.add_coins(640)
	game.data["worlds_seen"] = [1, 2, 3, 4]
	if what in ["all", "menus"]:
		await scene("res://scenes/main_menu.tscn")
		await wait(0.5)
		await shot("menu")
		await scene("res://scenes/world_map.tscn")
		await shot("map")
		for s in 6:
			game.complete_stage(s, 100.0, false)
		await scene("res://scenes/world_map.tscn")
		await shot("map2")
		get_tree().current_scene._show_world(5, false)
		await wait(1.0)
		await shot("map_final")
		await scene("res://scenes/shop.tscn")
		await shot("shop")
		get_tree().current_scene._switch("skin")
		await wait(0.2)
		await shot("shop_skins")
		await scene("res://scenes/achievements.tscn")
		await shot("achievements")
		game.data["pending_story"] = "intro"
		await scene("res://scenes/story.tscn")
		await wait(2.5)
		await shot("story")
		await scene("res://scenes/credits.tscn")
		await wait(3.0)
		await shot("credits")
		await scene("res://scenes/ending.tscn")
		await wait(16.5)
		await shot("ending")
		get_tree().current_scene.add_child(GrammarGuide.new())
		await wait(0.3)
		await shot("guide")
	if what in ["all", "levels"]:
		for i in game.STAGES.size():
			game.current_stage_index = i
			await scene("res://scenes/level.tscn")
			var lvl: Node = get_tree().current_scene
			await wait(4.5 if lvl.is_boss else 1.2)
			await shot("level_%s" % game.STAGES[i]["id"])
			if not lvl.is_boss:
				# jump the player forward to see more of the stage
				lvl.player.global_position.x += 900
				lvl.player.camera.reset_smoothing()
				await wait(0.8)
				await shot("level_%s_b" % game.STAGES[i]["id"])
	if what in ["all", "ui"]:
		game.current_stage_index = 0
		await scene("res://scenes/level.tscn")
		var lvl: Node = get_tree().current_scene
		await wait(1.0)
		lvl.ask("GRAMMAR GATE", "", 1, 2, 20.0)
		await wait(0.6)
		await shot("question")
		var p = lvl.qlayer.get_child(lvl.qlayer.get_child_count() - 1)
		p._choose((int(p.q["correct"]) + 1) % 4)
		await wait(0.5)
		await shot("question_wrong")
		p._input_delay = 0
		p._on_continue()
		await wait(1.0)
		lvl.open_pause()
		await wait(0.3)
		await shot("pause")
		get_tree().paused = false
		lvl.paused_menu.queue_free()
		lvl.show_tense_card()
		await wait(0.4)
		await shot("tensecard")
		for c in lvl.overlay_layer.get_children():
			if c is TenseCard:
				c._close()
		await wait(0.3)
		lvl.correct_run = 5
		lvl.shards_run = [true, false, true]
		lvl.complete_stage()
		await wait(3.5)
		await shot("clear")
		# game over screen
		await scene("res://scenes/level.tscn")
		lvl = get_tree().current_scene
		await wait(0.8)
		lvl._game_over()
		await wait(1.0)
		await shot("gameover")
		# boss fight mid-battle
		game.current_stage_index = 5
		await scene("res://scenes/level.tscn")
		lvl = get_tree().current_scene
		await wait(6.0)
		await shot("boss_fight")
		var cr := get_tree().get_nodes_in_group("boss_crystal")
		if cr.size() > 0:
			lvl.boss_crystal_touched(cr[0])
			await wait(0.7)
			await shot("boss_question")
	if what == "bosses":
		for i in game.STAGES.size():
			if not game.STAGES[i]["boss"]:
				continue
			var sid: String = game.STAGES[i]["id"]
			game.current_stage_index = i
			await scene("res://scenes/level.tscn")
			var lvl: Node = get_tree().current_scene
			await wait(4.2)
			await shot("boss_%s_guide" % sid)
			for g in lvl.overlay_layer.get_children():
				if g is BossGuide:
					g._close()
			await wait(1.5)
			await shot("boss_%s_rest" % sid)
			lvl.player.invuln = 99.0
			await wait(lvl.boss.rest_time() + 1.2)
			await shot("boss_%s_attack" % sid)
			await wait(1.0)
			await shot("boss_%s_attack2" % sid)
	if what == "touch":
		get_node("/root/Transition")._toast_box.visible = false
		game.set_touch_mode(true)
		await scene("res://scenes/main_menu.tscn")
		await wait(0.5)
		await shot("touch_menu")
		game.current_stage_index = 0
		await scene("res://scenes/level.tscn")
		var tl: Node = get_tree().current_scene
		await wait(1.5)
		await shot("touch_level")
		var tc: TouchControls = tl.get_node(^".").find_children("*", "TouchControls", true, false)[0]
		tc._fingers = {1: "right", 2: "jump"}
		tl.player.global_position.x = 53 * 16 + 8
		tl.player.camera.reset_smoothing()
		await wait(0.8)
		await shot("touch_level_gate")
		tc._fingers = {}
		tl.ask("GRAMMAR GATE", "", 1, 2, 20.0)
		await wait(0.8)
		await shot("touch_question")
		get_tree().paused = false
		game.current_stage_index = 2
		await scene("res://scenes/level.tscn")
		await wait(4.5)
		await shot("touch_boss")
		game.home_world = 1
		await scene("res://scenes/home.tscn")
		var th: Node = get_tree().current_scene
		await wait(2.2)
		th._player.position.x = th.PC_X
		await wait(0.3)
		await shot("touch_home")
		th._open_chat()
		await wait(1.2)
		for guard in 200:
			if not th._chat._choice.is_empty():
				break
			th._chat._skip = true
			await wait(0.05)
		await wait(0.3)
		await shot("touch_chat")
		await scene("res://scenes/credits.tscn")
		await wait(1.0)
		await shot("touch_credits")
		game.data["pending_story"] = "intro"
		await scene("res://scenes/story.tscn")
		await wait(2.0)
		await shot("touch_story")
		await scene("res://scenes/main_menu.tscn")
		get_tree().current_scene.add_child(SettingsPanel.new())
		await wait(0.4)
		await shot("touch_settings")
		get_tree().quit()
		return
	if what == "home":
		get_node("/root/Transition")._toast_box.visible = false
		for w in [1, 3, 5]:
			game.home_world = w
			await scene("res://scenes/home.tscn")
			var h: Node = get_tree().current_scene
			await wait(2.2)
			await shot("home_room_%d" % w)
			h._player.position.x = h.PC_X
			await wait(0.3)
			await shot("home_prompt_%d" % w)
			h._open_chat()
			await wait(1.2)
			var ch: Node = h._chat
			var n := 0
			while is_instance_valid(ch) and not ch._done:
				if not ch._choice.is_empty():
					n += 1
					await wait(0.3)
					if n == 1 or n == 4:
						await shot("home_chat_%d_q%d" % [w, n])
					if n == 2:
						for i in ch._opts.size():
							if ch._opts[i] != ch._choice["answer"]:
								ch._pick(i)
								break
						await wait(0.5)
						await shot("home_chat_%d_wrong" % w)
					ch._pick(ch._opts.find(ch._choice["answer"]))
					await wait(0.2)
				else:
					ch._skip = true
					await wait(0.05)
			await wait(1.4)
			await shot("home_chat_%d_done" % w)
		game.new_game()
		game.data["worlds_seen"] = [1, 2, 3, 4]
		for s2 in 2:
			game.complete_stage(s2, 100.0, false)
		await scene("res://scenes/world_map.tscn")
		var wm: Node = get_tree().current_scene
		wm._home_btn.grab_focus()
		await wait(0.6)
		await shot("home_map_1")
		game.complete_home(1, 6, 6)
		for s2 in game.STAGES.size():
			game.complete_stage(s2, 100.0, false)
		await scene("res://scenes/world_map.tscn")
		wm = get_tree().current_scene
		wm._show_world(5, false)
		await wait(1.0)
		wm._home_btn.grab_focus()
		await wait(0.6)
		await shot("home_map_5")
		wm._show_world(1, false)
		await wait(1.0)
		await shot("home_map_1_done")
		get_tree().quit()
		return
	if what == "qtypes":
		# one screenshot per Wh- / Yes-No question type, at the hardest prompt length
		var qs: Node = get_node("/root/Questions")
		var full: Dictionary = qs.by_tense.duplicate(true)
		game.current_stage_index = 0
		await scene("res://scenes/level.tscn")
		var lq: Node = get_tree().current_scene
		get_node("/root/Transition")._toast_box.visible = false
		await wait(1.0)
		var k := 0
		for typ in ["wh_question", "yn_question", "ask", "order"]:
			for t in full:
				qs.by_tense[t] = full[t].filter(func(q): return q["type"] == typ)
			for n in 2:
				lq.ask("GRAMMAR GATE", "", 1, 3, 20.0)
				await wait(0.6)
				var pq = lq.qlayer.get_child(lq.qlayer.get_child_count() - 1)
				await shot("qtype_%s_%d" % [typ, n])
				if n == 1:
					pq._choose((int(pq.q["correct"]) + 1) % 4)
					await wait(0.4)
					await shot("qtype_%s_wrong" % typ)
				else:
					pq._choose(int(pq.q["correct"]))
				await wait(0.3)
				pq._input_delay = 0
				pq._on_continue()
				await wait(0.8)
				k += 1
		qs.by_tense = full
		get_tree().quit()
		return
	if what == "site":
		get_node("/root/Transition")._toast_box.visible = false
		game.new_game()
		game.data["worlds_seen"] = [1, 2, 3, 4]
		await scene("res://scenes/main_menu.tscn")
		await wait(1.0)
		await shot("site_menu")
		for sid in ["1-1", "2-1", "3-1", "4-1", "3-2"]:
			game.current_stage_index = game.stage_index(sid)
			await scene("res://scenes/level.tscn")
			var lvl: Node = get_tree().current_scene
			await wait(3.8)
			lvl.player.global_position.x += 260
			lvl.player.camera.reset_smoothing()
			await wait(0.6)
			await shot("site_level_" + sid)
		for sid in ["1-3", "3-3", "5-1"]:
			game.current_stage_index = game.stage_index(sid)
			await scene("res://scenes/level.tscn")
			await wait(7.0)
			await shot("site_boss_" + sid)
		game.current_stage_index = 0
		await scene("res://scenes/level.tscn")
		var l2: Node = get_tree().current_scene
		await wait(3.5)
		l2.ask("GRAMMAR GATE", "", 2, 2, 20.0)
		await wait(0.8)
		await shot("site_question")
		get_tree().paused = false
		for s2 in 4:
			game.complete_stage(s2, 100.0, false)
		await scene("res://scenes/world_map.tscn")
		get_tree().current_scene._show_world(2, false)
		await wait(1.2)
		await shot("site_map")
		game.add_coins(300)
		await scene("res://scenes/shop.tscn")
		get_tree().current_scene._switch("skin")
		await wait(0.3)
		await shot("site_shop")
	if what == "portal":
		game.current_stage_index = 0
		await scene("res://scenes/level.tscn")
		var lvl: Node = get_tree().current_scene
		await wait(1.0)
		for n in lvl.entities.get_children():
			if n is ExitPortal:
				print("portal at ", n.global_position)
				lvl.player.global_position = n.global_position + Vector2(-90, -2)
				lvl.player.camera.reset_smoothing()
		await wait(0.8)
		await shot("portal")
	if what == "entities":
		var targets := {"1-2": ["ExitPortal", "Checkpoint", "QuestionChest", "GoldenScroll", "BridgeSwitch", "GrammarGate", "Spring"],
			"2-1": ["Laser", "MovingPlatform", "Enemy"], "3-1": ["CrumbleBlock", "Enemy"], "4-1": ["Enemy", "GrammarGate"]}
		for sid in targets:
			game.current_stage_index = game.stage_index(sid)
			await scene("res://scenes/level.tscn")
			var lvl: Node = get_tree().current_scene
			await wait(1.0)
			for cls_name in targets[sid]:
				var found: Node = null
				for n in lvl.entities.get_children():
					var sc: Script = n.get_script()
					if sc and sc.get_global_name() == cls_name:
						if cls_name == "Enemy" and n.kind != "guardian":
							continue
						found = n
						break
				if found == null:
					print("no ", cls_name)
					continue
				lvl.player.global_position = found.global_position + Vector2(-40, -4)
				lvl.player.velocity = Vector2.ZERO
				lvl.player.camera.reset_smoothing()
				await wait(0.6)
				await shot("ent_%s_%s" % [sid, cls_name])
	get_tree().quit()
