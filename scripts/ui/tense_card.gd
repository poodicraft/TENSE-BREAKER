class_name TenseCard
extends Control
## "Tense Tip" card: explains the rules of a tense before a world starts.

signal closed

var tense := "present_simple"
var _btn: Button


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.08, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(500, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	var info: Dictionary = Questions.tenses.get(tense, {})
	var col := Questions.tense_color(tense)
	var tip := UITheme.label("TENSE TIP", 10, UITheme.COL_MUTED)
	tip.add_theme_font_override("font", UITheme.bold())
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tip)
	vb.add_child(UITheme.title(String(info.get("name", tense)).to_upper(), 16, col.lightened(0.25)))
	var use := UITheme.label(String(info.get("use", "")), 15, UITheme.COL_GOLD)
	use.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(use)
	var box := PanelContainer.new()
	box.theme_type_variation = "DarkPanel"
	vb.add_child(box)
	var rules := VBoxContainer.new()
	box.add_child(rules)
	for r in info.get("rules", []):
		var l := UITheme.label("- " + String(r), 14)
		rules.add_child(l)
	var sig := UITheme.label("Signal words: " + String(info.get("signals", "")), 12, UITheme.COL_MUTED)
	sig.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sig.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sig)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hb)
	_btn = UITheme.button("Let's go!", 140)
	_btn.pressed.connect(_close)
	hb.add_child(_btn)
	_btn.grab_focus()
	panel.pivot_offset = Vector2(250, 120)
	panel.scale = Vector2(0.8, 0.8)
	create_tween().tween_property(panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)


func _close() -> void:
	Audio.sfx("confirm")
	closed.emit()
	queue_free()
