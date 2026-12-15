class_name BossGuide
extends Control
## "How to win" card shown before every boss fight, so the rules are clear.

signal closed

var boss_name := "BOSS"
var hits := 4
var tip := ""
var _btn: Button


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.08, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)
	var top := UITheme.label("BOSS BATTLE", 10, UITheme.COL_MUTED)
	top.add_theme_font_override("font", UITheme.bold())
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(top)
	vb.add_child(UITheme.title("HOW TO WIN", 16, UITheme.COL_GOLD))

	var box := PanelContainer.new()
	box.theme_type_variation = "DarkPanel"
	vb.add_child(box)
	var steps := VBoxContainer.new()
	steps.add_theme_constant_override("separation", 4)
	box.add_child(steps)
	_step(steps, "1", "After each attack, %s rests and a glowing CRYSTAL appears." % boss_name, true)
	_step(steps, "2", "Touch the crystal and answer the question.", false)
	_step(steps, "3", "Right answer = 1 hit on the boss and +1 heart for you. Wrong answer = the boss gets a bit faster.", false)
	_step(steps, "4", "Hit the boss %d times to win!" % hits, false)

	if tip != "":
		var t := UITheme.label("Dodge tip: " + tip, 12, Color("ff8a9a"))
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(500, 0)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(t)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hb)
	_btn = UITheme.button("FIGHT!", 140)
	_btn.name = "FightButton"
	_btn.pressed.connect(_close)
	hb.add_child(_btn)
	_btn.grab_focus()
	panel.pivot_offset = Vector2(260, 130)
	panel.scale = Vector2(0.8, 0.8)
	create_tween().tween_property(panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)


func _step(parent: Control, num: String, text: String, crystal: bool) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	parent.add_child(hb)
	var n := UITheme.label(num, 13, UITheme.COL_GOLD)
	n.add_theme_font_override("font", UITheme.bold())
	n.custom_minimum_size = Vector2(14, 0)
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(n)
	var l := UITheme.label(text, 13)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(440 if crystal else 470, 0)
	hb.add_child(l)
	if crystal:
		var icon := TextureRect.new()
		icon.texture = FX.region("res://assets/sprites/boss_crystal.png", Rect2(0, 0, 16, 20))
		icon.custom_minimum_size = Vector2(24, 30)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hb.add_child(icon)


func _close() -> void:
	if _btn.disabled:
		return
	_btn.disabled = true
	Audio.sfx("confirm")
	closed.emit()
	queue_free()
