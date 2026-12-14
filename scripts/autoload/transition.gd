extends CanvasLayer
## Screen transitions (pixel-diamond wipe) and toast notifications.

const SHADER := """
shader_type canvas_item;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float cell = 24.0;
uniform vec4 tint : source_color = vec4(0.05, 0.03, 0.12, 1.0);
void fragment() {
	vec2 px = FRAGCOORD.xy;
	vec2 c = fract(px / cell) - 0.5;
	float d = abs(c.x) + abs(c.y);
	float sweep = (px.x / max(1.0, 1.0 / SCREEN_PIXEL_SIZE.x)) * 0.5;
	float t = progress * 1.6 - sweep;
	COLOR = tint;
	COLOR.a = step(d, t);
}
"""

var _rect: ColorRect
var _mat: ShaderMaterial
var busy := false
var _toast_box: VBoxContainer


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_rect.material = _mat
	_mat.set_shader_parameter("progress", 0.0)
	add_child(_rect)
	_toast_box = VBoxContainer.new()
	_toast_box.position = Vector2(640 - 236, 6)
	_toast_box.size = Vector2(230, 10)
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.add_theme_constant_override("separation", 4)
	add_child(_toast_box)


func _set_progress(v: float) -> void:
	_mat.set_shader_parameter("progress", v)


func change_scene(path: String) -> void:
	if busy:
		return
	busy = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_method(_set_progress, 0.0, 1.0, 0.35)
	await tw.finished
	get_tree().paused = false
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Could not load scene %s (error %d)" % [path, err])
	await get_tree().process_frame
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_method(_set_progress, 1.0, 0.0, 0.35)
	await tw2.finished
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	busy = false


func flash(color := Color(1, 1, 1, 0.8), time := 0.25) -> void:
	var r := ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(r)
	move_child(r, 0)
	var tw := create_tween()
	tw.tween_property(r, "modulate:a", 0.0, time)
	tw.tween_callback(r.queue_free)


func toast(text: String, color := Color.WHITE, icon := "") -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.theme_type_variation = "ToastPanel"
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	panel.add_child(hb)
	if icon != "":
		var tr := TextureRect.new()
		tr.texture = load("res://assets/ui/icon_%s.png" % icon)
		tr.custom_minimum_size = Vector2(16, 16)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		hb.add_child(tr)
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", 12)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(190, 0)
	hb.add_child(l)
	_toast_box.add_child(panel)
	panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.6)
	tw.tween_property(panel, "modulate:a", 0.0, 0.4)
	tw.tween_callback(panel.queue_free)
