class_name GrammarGuide
extends Control
## Grammar reference book: one page per tense with rules, examples,
## signal words and the most common mistakes.

signal closed

const ORDER := ["present_simple", "present_progressive", "past_simple", "future_simple"]
const EXTRA := {
	"present_simple": {
		"examples": ["I walk to school every day.", "My dad works in a bank.", "Water boils at 100 degrees."],
		"mistake": "She play tennis.  ->  She plays tennis.",
	},
	"present_progressive": {
		"examples": ["Look! The baby is sleeping.", "We are watching a film right now.", "I'm not listening at the moment."],
		"mistake": "He playing now.  ->  He is playing now.",
	},
	"past_simple": {
		"examples": ["We visited a castle last summer.", "The king lost his crown yesterday.", "Did you see the dragon? No, I didn't."],
		"mistake": "I didn't went.  ->  I didn't go.",
	},
	"future_simple": {
		"examples": ["I think it will rain tomorrow.", "I'll help you with your bag!", "Robots won't do our homework."],
		"mistake": "She will goes.  ->  She will go.",
	},
}

var start_tense := "present_simple"
var _content: VBoxContainer
var _tabs: Array[Button] = []


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var d := ColorRect.new()
	d.color = Color(0.03, 0.02, 0.08, 0.75)
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(d)
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 14)
	panel.size = Vector2(600, 332)
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	vb.add_child(UITheme.title("GRAMMAR GUIDE", 14))
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 4)
	vb.add_child(tabs)
	for t in ORDER:
		var b := UITheme.button(Questions.tense_name(t), 138)
		var tt: String = t
		b.focus_entered.connect(func(): _show(tt))
		b.pressed.connect(func(): _show(tt))
		tabs.add_child(b)
		_tabs.append(b)
	var box := PanelContainer.new()
	box.theme_type_variation = "DarkPanel"
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(box)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 3)
	box.add_child(_content)
	var back := UITheme.button("Close", 120)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_close)
	vb.add_child(back)
	for b in _tabs:
		b.focus_neighbor_bottom = b.get_path_to(back)
	back.focus_neighbor_top = back.get_path_to(_tabs[0])
	var idx := maxi(0, ORDER.find(start_tense))
	_tabs[idx].grab_focus.call_deferred()
	_show(ORDER[idx])


func _show(tense: String) -> void:
	for c in _content.get_children():
		c.queue_free()
	var info: Dictionary = Questions.tenses.get(tense, {})
	var col := Questions.tense_color(tense).lightened(0.3)
	var head := UITheme.label("%s  -  %s" % [info.get("name", ""), info.get("use", "")], 16, col)
	_content.add_child(head)
	for r in info.get("rules", []):
		_content.add_child(UITheme.label("- " + String(r), 13))
	var ex: Dictionary = EXTRA.get(tense, {})
	_content.add_child(UITheme.label("Examples:", 13, UITheme.COL_GOLD))
	for e in ex.get("examples", []):
		_content.add_child(UITheme.label("   " + String(e), 13, UITheme.COL_TEXT))
	var m := UITheme.label("Watch out:  " + String(ex.get("mistake", "")), 13, UITheme.COL_BAD)
	_content.add_child(m)
	var sig := UITheme.label("Signal words: " + String(info.get("signals", "")), 12, UITheme.COL_MUTED)
	sig.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(sig)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	Audio.sfx("back")
	closed.emit()
	queue_free()
