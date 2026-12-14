extends Node
## Auto-play bot: drives the real player physics through every normal stage
## (holding right, jumping over gaps/walls/enemies, answering challenges)
## and reports how far it got. Run:
##   godot --headless --fixed-fps 60 res://tests/bot_main.tscn

var lvl: Node
var jump_frames := 0
var stuck_t := 0.0
var best_x := 0.0
var assists := 0
var report := []
var _int_cd := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	var game: Node = get_node("/root/Game")
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	for i in game.STAGES.size():
		var st: Dictionary = game.STAGES[i]
		if st["boss"] or (only != "" and st["id"] != only):
			continue
		game.new_game()
		game.data["worlds_seen"] = [1, 2, 3, 4]
		game.current_stage_index = i
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/level.tscn")
		await get_tree().process_frame
		await get_tree().process_frame
		lvl = get_tree().current_scene
		assists = 0
		best_x = 0.0
		stuck_t = 0.0
		var t := 0.0
		var deaths := 0
		var was_dead := false
		while t < 240.0 and not lvl.finished:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			_auto_answer()
			if lvl.player.dead and not was_dead:
				deaths += 1
				print("  died at tile ", int(lvl.player.global_position.x / 16), ",", int(lvl.player.global_position.y / 16))
			was_dead = lvl.player.dead
			lvl.lives = 99
			_drive(1.0 / 60.0)
		print("  end pos tile ", int(lvl.player.global_position.x / 16), ",", int(lvl.player.global_position.y / 16), " busy=", lvl.busy, " focus=", lvl._focus)
		for a in ["move_right", "jump", "interact", "move_left"]:
			Input.action_release(a)
		var line := "%s %-22s finished=%s time=%5.1fs deaths=%d assists=%d shards=%s coins=%d" % [st["id"], st["name"],
			str(lvl.finished), t, deaths, assists, str(lvl.shards_run), lvl.coins_run]
		print(line)
		report.append(line)
		await get_tree().create_timer(0.5, true, false, true).timeout
	get_tree().quit()


func _auto_answer() -> void:
	for c in lvl.qlayer.get_children():
		if c is QuestionPanel and not c._buttons.is_empty():
			if not c._done and c._input_delay <= 0.0:
				c._choose(int(c.q["correct"]))
			elif c._done and c._input_delay <= 0.0 and c._continue and not c._continue.disabled:
				c._on_continue()
	for c in lvl.overlay_layer.get_children():
		if c is TenseCard:
			c._close()


func _solid(x: int, y: int) -> bool:
	var c: String = lvl.cell(x, y)
	if c in ["#", "=", "x", "D", "T"]:
		return true
	if c == "b":
		return lvl._bridge_layer.get_cell_source_id(Vector2i(x, y)) != -1
	return false


func _movers_ahead(px: float, py: float, reach: float) -> Array:
	var out := []
	for m in get_tree().get_nodes_in_group("mover"):
		var mx: float = m.global_position.x
		var my: float = m.global_position.y
		if mx + 48.0 > px + 6.0 and mx < px + reach and my > py - 60.0 and my < py + 50.0:
			out.append(m)
	return out


func _on_mover(px: float, py: float) -> bool:
	for m in get_tree().get_nodes_in_group("mover"):
		if px > m.global_position.x - 6.0 and px < m.global_position.x + 54.0 and absf(m.global_position.y - py) < 5.0:
			return true
	return false


func _laser_blocks(px: float) -> bool:
	for l in get_tree().get_nodes_in_group("laser"):
		var dx: float = l.global_position.x + 8.0 - px
		if dx > -6.0 and dx < 36.0:
			var cycle: float = l.on_time + l.off_time
			var k := fmod(l._t, cycle)
			if k < l.on_time or cycle - k < 0.8:
				return true
	return false


func _drive(dt: float) -> void:
	var p: Node = lvl.player
	if p.dead or lvl.busy or p.controls_locked:
		Input.action_release("jump")
		return
	Input.action_press("move_right")
	var px: float = p.global_position.x
	var py: float = p.global_position.y
	var cx := int(floor((px + 10.0) / 16.0))
	var fy := int(floor((py - 1.0) / 16.0))
	# progress / stuck tracking
	if px < best_x - 64.0:
		best_x = px
	if px > best_x + 4.0:
		best_x = px
		stuck_t = 0.0
	else:
		stuck_t += dt
	_int_cd -= dt
	# give up on a spot after a while: nudge forward (counted as an assist)
	if stuck_t > 6.0:
		stuck_t = 0.0
		assists += 1
		print("  stuck at tile ", int(px / 16), ",", int(py / 16))
		p.global_position = p.global_position + Vector2(48, -40)
		p.velocity = Vector2.ZERO
		return
	if lvl._focus != null and _int_cd <= 0.0:
		_int_cd = 0.5
		lvl._focus.interact(p)
		return
	var want_jump := false
	if _laser_blocks(px):
		Input.action_release("move_right")
		return
	if p.is_on_floor():
		# wall ahead
		if _solid(cx, fy) or _solid(cx, fy - 1):
			want_jump = true
		# gap ahead: nothing to stand on for several rows below
		var gap := true
		for k in range(0, 2):
			for dy in range(1, 5):
				if _solid(cx + k, fy + dy):
					gap = false
		var riding := _on_mover(px, py)
		if gap or riding:
			var ground_near := false
			for k in range(1, 6):
				for dy in range(-3, 3):
					if _solid(cx + k, fy + dy) and not _solid(cx + k, fy + dy - 1):
						ground_near = true
			var movers := _movers_ahead(px, py, 220.0)
			var landing := false
			for m in movers:
				if m.global_position.x < px + 70.0 and m.global_position.x + 48.0 > px + 24.0 and not (riding and absf(m.global_position.y - py) < 5.0):
					landing = true
			if ground_near or landing:
				want_jump = gap or riding and ground_near
			elif not movers.is_empty() or riding:
				Input.action_release("move_right")
			else:
				want_jump = gap
		# spikes ahead
		for k in range(0, 3):
			if lvl.cell(cx + k, fy) == "^" or lvl.cell(cx + k, fy + 1) == "^":
				want_jump = true
		# enemies ahead
		for e in get_tree().get_nodes_in_group("enemy"):
			if not is_instance_valid(e) or not e.alive:
				continue
			var d: Vector2 = e.global_position - p.global_position
			if d.x > 0 and d.x < 56 and absf(d.y) < 40:
				want_jump = true
	if want_jump and jump_frames <= 0:
		jump_frames = 16
	if jump_frames > 0:
		Input.action_press("jump")
		jump_frames -= 1
	else:
		Input.action_release("jump")
