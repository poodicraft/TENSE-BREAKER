class_name Backdrop
extends Control
## Scrolling parallax background for menu screens. Draws the generated
## world backgrounds and slowly pans them; can crossfade between worlds.

const KEYS := ["w1", "w2", "w3", "w4", "vortex"]

var key := "w1"
var speed := 14.0
var dim := 0.25
var _layers: Array = []
var _old_layers: Array = []
var _fade := 1.0
var _t := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_layers = _load(key)


static func _load(k: String) -> Array:
	if k == "vortex":
		return [load("res://assets/backgrounds/vortex.png")]
	var out := []
	for i in 3:
		out.append(load("res://assets/backgrounds/%s_%d.png" % [k, i]))
	return out


func set_world(k: String, instant := false) -> void:
	if k == key and not _layers.is_empty():
		return
	key = k
	_old_layers = _layers
	_layers = _load(k)
	_fade = 1.0 if instant else 0.0


func _process(delta: float) -> void:
	_t += delta
	if _fade < 1.0:
		_fade = minf(1.0, _fade + delta * 1.6)
	queue_redraw()


func _draw_set(layers: Array, alpha: float) -> void:
	var factors := [0.15, 0.45, 1.0]
	var sz := size
	for i in layers.size():
		var tex: Texture2D = layers[i]
		if tex == null:
			continue
		var w := sz.y * tex.get_width() / float(tex.get_height())
		var f: float = factors[i] if layers.size() > 1 else 0.3
		var off := fmod(_t * speed * f, w)
		var x := -off
		while x < sz.x:
			draw_texture_rect(tex, Rect2(x, 0, w, sz.y), false, Color(1, 1, 1, alpha))
			x += w


func _draw() -> void:
	if _fade < 1.0 and not _old_layers.is_empty():
		_draw_set(_old_layers, 1.0)
	_draw_set(_layers, _fade)
	if dim > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.02, 0.1, dim))
