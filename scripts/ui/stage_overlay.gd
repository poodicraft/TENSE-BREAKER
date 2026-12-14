class_name StageOverlay
extends Control
## Stage clear (victory) and game over screens.

var level: Node
var mode := "clear"


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.08, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	create_tween().tween_property(dim, "color:a", 0.75, 0.4)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	if mode == "clear":
		var t := "BOSS DEFEATED!" if level.is_boss else "STAGE CLEAR!"
		vb.add_child(UITheme.title(t, 16, UITheme.COL_GOOD))
		var sub := UITheme.label("%s  %s" % [level.stage_info["id"], level.stage_info["name"]], 14, UITheme.COL_MUTED)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(sub)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 30)
		vb.add_child(grid)
		var total: int = level.correct_run + level.wrong_run
		var shards := 0
		for i in 3:
			if level.shards_run[i] or level.shard_saved(i):
				shards += 1
		var rows := [
			["Time", "%d:%02d" % [int(level.elapsed) / 60, int(level.elapsed) % 60]],
			["Coins collected", str(level.coins_run)],
			["Grammar answers", "%d / %d correct" % [level.correct_run, total] if total > 0 else "-"],
			["XP earned", "+%d" % level.xp_run],
		]
		if level.shard_total > 0:
			rows.insert(2, ["Time shards", "%d / 3" % shards])
		for r in rows:
			grid.add_child(UITheme.label(r[0], 14, UITheme.COL_MUTED))
			var v := UITheme.label(r[1], 14, UITheme.COL_GOLD)
			v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(v)
		if total > 0:
			var stars := int(round(3.0 * level.correct_run / total))
			var sr := HBoxContainer.new()
			sr.alignment = BoxContainer.ALIGNMENT_CENTER
			vb.add_child(sr)
			for i in 3:
				var tr := TextureRect.new()
				tr.texture = load("res://assets/ui/icon_star.png")
				tr.modulate = Color.WHITE if i < stars else Color(0.25, 0.22, 0.35)
				tr.pivot_offset = Vector2(8, 8)
				sr.add_child(tr)
				if i < stars:
					tr.scale = Vector2.ZERO
					var tw := tr.create_tween()
					tw.tween_interval(0.4 + i * 0.25)
					tw.tween_callback(func(): Audio.sfx("coin"))
					tw.tween_property(tr, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
			if level.wrong_run == 0:
				var p := UITheme.label("Perfect grammar!", 13, UITheme.COL_GOOD)
				p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				vb.add_child(p)
		var cont := UITheme.button("Continue", 150)
		cont.pressed.connect(func():
			Audio.sfx("confirm")
			level.next_scene_after_clear())
		buttons.add_child(cont)
		vb.add_child(buttons)
		cont.grab_focus()
		_confetti()
	else:
		vb.add_child(UITheme.title("GAME OVER", 16, UITheme.COL_BAD))
		var msg := UITheme.label("Time ran out for Tempo... but every Time Keeper gets another try!", 14)
		msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		msg.custom_minimum_size = Vector2(320, 0)
		vb.add_child(msg)
		var tip := UITheme.label("Tip: buy Extra Hearts and Extra Lives in the shop.", 12, UITheme.COL_MUTED)
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(tip)
		var retry := UITheme.button("Retry Stage", 140)
		retry.pressed.connect(func():
			Audio.sfx("confirm")
			level.restart())
		var map := UITheme.button("World Map", 140)
		map.pressed.connect(func():
			Audio.sfx("confirm")
			level.to_map())
		buttons.add_child(retry)
		buttons.add_child(map)
		vb.add_child(buttons)
		retry.grab_focus()
	panel.pivot_offset = Vector2(180, 100)
	panel.scale = Vector2(0.6, 0.6)
	panel.modulate.a = 0
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(panel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw2.tween_property(panel, "modulate:a", 1.0, 0.25)


func _confetti() -> void:
	var p := CPUParticles2D.new()
	p.texture = FX.px_tex()
	p.amount = 80
	p.lifetime = 3.0
	p.one_shot = true
	p.explosiveness = 0.8
	p.position = Vector2(320, -10)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(320, 4)
	p.direction = Vector2.DOWN
	p.initial_velocity_min = 30
	p.initial_velocity_max = 90
	p.gravity = Vector2(0, 60)
	p.angular_velocity_min = -200
	p.angular_velocity_max = 200
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	g.colors = PackedColorArray([Color("ffd23f"), Color("ff2bd6"), Color("3f8cff"), Color("5effa0"), Color("b46cff")])
	p.color_initial_ramp = g
	add_child(p)
	p.emitting = true
