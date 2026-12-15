class_name TipSign
extends Node2D
## A small sign that shows a hint when the player comes close.

var text := ""
var level: Node
var _bubble: PanelContainer
var _icon: Label
var _base_x := 0.0


func _ready() -> void:
	_icon = Label.new()
	_icon.text = "!"
	_icon.add_theme_font_override("font", UITheme.title_font())
	_icon.add_theme_font_size_override("font_size", 8)
	_icon.add_theme_color_override("font_color", Color("ffd23f"))
	_icon.add_theme_color_override("font_outline_color", Color("1a1423"))
	_icon.add_theme_constant_override("outline_size", 3)
	_icon.position = Vector2(-3, -12)
	add_child(_icon)
	_bubble = PanelContainer.new()
	_bubble.theme_type_variation = "ToastPanel"
	var l := Label.new()
	# "keyboard text|touch text": the second part is shown with touch controls
	var parts := text.split("|")
	l.text = parts[1] if Game.touch_mode and parts.size() > 1 else parts[0]
	l.add_theme_font_size_override("font_size", 11)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(150, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble.add_child(l)
	_bubble.modulate.a = 0.0
	_bubble.z_index = 40
	add_child(_bubble)
	await get_tree().process_frame
	# keep the bubble inside the level on the left/right edges
	var bx := -_bubble.size.x / 2.0
	bx = maxf(bx, 4.0 - global_position.x)
	if level and "w" in level:
		bx = minf(bx, level.w * 16 - 4.0 - global_position.x - _bubble.size.x)
	_bubble.position = Vector2(bx, -_bubble.size.y - 16)
	_base_x = bx


func _process(_d: float) -> void:
	_icon.position.y = -12 + sin(Time.get_ticks_msec() * 0.005) * 2.0
	if level == null or not is_instance_valid(level.player):
		return
	var d: Vector2 = level.player.global_position - global_position
	var near := absf(d.x) < 70 and absf(d.y) < 80
	var target := 1.0 if near else 0.0
	_bubble.modulate.a = move_toward(_bubble.modulate.a, target, _d * 5.0)
	if _bubble.modulate.a > 0.0:
		# keep the whole bubble on screen, even when the camera is scrolled
		var ct := get_viewport().get_canvas_transform()
		var left := -ct.origin.x / ct.get_scale().x
		var right := left + get_viewport().get_visible_rect().size.x / ct.get_scale().x
		var bx := maxf(_base_x, left + 4.0 - global_position.x)
		bx = minf(bx, right - 4.0 - global_position.x - _bubble.size.x)
		_bubble.position.x = bx
	_icon.visible = not near
