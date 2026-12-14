extends Control
## Achievements list plus player statistics.

var _scroll: ScrollContainer


func _ready() -> void:
	Audio.play_music("map")
	var bd := Backdrop.new()
	bd.key = "w3"
	bd.dim = 0.6
	add_child(bd)
	var got: int = Game.data["achievements"].size()
	var title := UITheme.title("ACHIEVEMENTS  %d/%d" % [got, Game.ACHIEVEMENT_ORDER.size()], 14)
	title.position = Vector2(0, 10)
	title.size = Vector2(640, 20)
	add_child(title)
	# stats column
	var stats := PanelContainer.new()
	stats.position = Vector2(16, 36)
	stats.size = Vector2(186, 280)
	add_child(stats)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	stats.add_child(sv)
	sv.add_child(UITheme.label("STATISTICS", 14, UITheme.COL_GOLD))
	var st: Dictionary = Game.data["stats"]
	var c := int(st["correct"])
	var w := int(st["wrong"])
	var acc := 0 if c + w == 0 else int(round(100.0 * c / (c + w)))
	var pt := int(st["play_time"])
	var ts := Game.total_shards()
	var lines := [
		["Player level", str(int(Game.data["level"]))],
		["Correct answers", str(c)],
		["Wrong answers", str(w)],
		["Accuracy", "%d%%" % acc],
		["Best streak", str(int(st["best_streak"]))],
		["Enemies defeated", str(int(st["enemies"]))],
		["Guardians", str(int(st["guardians"]))],
		["Bosses defeated", str(int(st["bosses"]))],
		["Coins earned", str(int(st["coins_total"]))],
		["Time Shards", "%d/%d" % [ts.x, ts.y]],
		["Falls / knockouts", str(int(st["deaths"]))],
		["Play time", "%d:%02d:%02d" % [pt / 3600, (pt / 60) % 60, pt % 60]],
	]
	for l in lines:
		var hb := HBoxContainer.new()
		var a := UITheme.label(l[0], 12, UITheme.COL_MUTED)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(a)
		hb.add_child(UITheme.label(l[1], 12, UITheme.COL_TEXT))
		sv.add_child(hb)
	# achievements list
	var panel := PanelContainer.new()
	panel.position = Vector2(210, 36)
	panel.size = Vector2(414, 280)
	add_child(panel)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	_scroll.add_child(list)
	for id in Game.ACHIEVEMENT_ORDER:
		var a: Array = Game.ACHIEVEMENTS[id]
		var unlocked := Game.is_unlocked(id)
		var row := PanelContainer.new()
		row.theme_type_variation = "DarkPanel"
		list.add_child(row)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		row.add_child(hb)
		var ic := TextureRect.new()
		ic.texture = load("res://assets/ui/icon_%s.png" % ("trophy" if unlocked else "lock"))
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		ic.custom_minimum_size = Vector2(20, 20)
		hb.add_child(ic)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", -3)
		hb.add_child(vb)
		vb.add_child(UITheme.label(a[0], 14, UITheme.COL_GOLD if unlocked else UITheme.COL_MUTED))
		vb.add_child(UITheme.label(a[1], 11, UITheme.COL_TEXT if unlocked else Color(0.6, 0.58, 0.7)))
	var back := UITheme.button("Back", 120)
	back.position = Vector2(260, 326)
	back.pressed.connect(_leave)
	add_child(back)
	back.grab_focus.call_deferred()


func _process(delta: float) -> void:
	var dir := Input.get_axis("move_up", "move_down")
	if dir != 0.0:
		_scroll.scroll_vertical += int(dir * 240.0 * delta)


func _leave() -> void:
	Audio.sfx("back")
	Transition.change_scene(Game.return_scene)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()
