class_name TouchControls
extends CanvasLayer
## On-screen buttons for phones and tablets: a left / right / down pad on the
## left, JUMP and USE on the right and a pause button at the top.
## The buttons send the same input actions as the keyboard, so the player,
## the level and the house work with them unchanged. Several fingers can be
## used at once, and a thumb can slide between left and right.
## They are only shown while Game.touch_mode is on.

## Returns true while the buttons must stay hidden (a question or a chat is open).
var blocked: Callable = func() -> bool: return false
## Returns true when there is something to USE nearby (the USE button glows).
var use_ready: Callable = func() -> bool: return false
## The action the pause button sends.
var pause_action := "pause"
## Text on the pause button instead of the pause sign (the house shows "EXIT").
var pause_label := ""
## Which buttons this screen uses (the house has no JUMP or down button).
var buttons := ["left", "right", "down", "jump", "use", "pause"]

const PAD_CENTER := Vector2(80, 300)
const PAD_AREA := Rect2(0, 214, 210, 146)
const JUMP_CENTER := Vector2(592, 304)
const JUMP_R := 30.0
const JUMP_AREA := Rect2(552, 236, 88, 124)
const USE_CENTER := Vector2(522, 326)
const USE_R := 21.0
const USE_AREA := Rect2(484, 284, 66, 76)
const PAUSE_RECT := Rect2(304, 5, 32, 22)
const PAUSE_AREA := Rect2(286, 0, 68, 40)

var _canvas: Node2D
var _fingers := {}          # touch index -> zone name ("left", "jump", ...)
var _held := {}             # action -> number of fingers holding it
var _shown := false
var _t := 0.0


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Node2D.new()
	_canvas.draw.connect(_draw_buttons)
	add_child(_canvas)
	_canvas.visible = false


func _exit_tree() -> void:
	release_all()


func _process(delta: float) -> void:
	_t += delta
	var show := Game.touch_mode and not get_tree().paused and not bool(blocked.call()) and not Transition.busy
	if show != _shown:
		_shown = show
		_canvas.visible = show
		if not show:
			release_all()
	if _shown:
		_canvas.queue_redraw()


func _action(zone: String) -> String:
	match zone:
		"left": return "move_left"
		"right": return "move_right"
		"down": return "move_down"
		"jump": return "jump"
		"use": return "interact"
		"pause": return pause_action
	return ""


func _zone_at(p: Vector2) -> String:
	var zone := ""
	if PAUSE_AREA.has_point(p):
		zone = "pause"
	elif JUMP_AREA.has_point(p) or p.distance_to(JUMP_CENTER) <= JUMP_R + 8.0:
		zone = "jump"
	elif USE_AREA.has_point(p):
		zone = "use"
	elif PAD_AREA.has_point(p):
		zone = _pad_zone(p, "")
	return zone if zone in buttons else ""


## Which part of the pad a finger is on. Pointing down below the middle is
## "down", otherwise the side of the middle decides left or right.
func _pad_zone(p: Vector2, current: String) -> String:
	var d := p - PAD_CENTER
	if d.y > 14.0 and absf(d.x) < d.y + 6.0 and "down" in buttons:
		return "down"
	if absf(d.x) < 6.0 and current != "":
		return current
	return "left" if d.x < 0.0 else "right"


func _input(event: InputEvent) -> void:
	if not _shown:
		return
	if event is InputEventScreenTouch:
		var p := _local(event.position)
		if event.pressed:
			var zone := _zone_at(p)
			if zone == "":
				return
			_set_finger(event.index, zone)
			get_viewport().set_input_as_handled()
		elif _fingers.has(event.index):
			_set_finger(event.index, "")
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		var cur: String = _fingers[event.index]
		if cur in ["left", "right", "down"]:
			var z := _pad_zone(_local(event.position), cur)
			if z in buttons:
				_set_finger(event.index, z)
		get_viewport().set_input_as_handled()


func _local(pos: Vector2) -> Vector2:
	return _canvas.get_global_transform_with_canvas().affine_inverse() * pos


func _set_finger(index: int, zone: String) -> void:
	var old: String = _fingers.get(index, "")
	if old == zone:
		return
	if old != "":
		_release(_action(old))
	if zone == "":
		_fingers.erase(index)
	else:
		_fingers[index] = zone
		_press(_action(zone))


func _press(action: String) -> void:
	_held[action] = int(_held.get(action, 0)) + 1
	if _held[action] == 1:
		_send(action, true)


func _release(action: String) -> void:
	if not _held.has(action):
		return
	_held[action] = int(_held[action]) - 1
	if _held[action] <= 0:
		_held.erase(action)
		_send(action, false)


func _send(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event.call_deferred(ev)


## Lets go of every button (used when the buttons hide or the scene changes).
func release_all() -> void:
	for action in _held.keys():
		_send(action, false)
		# also clear the state right away, in case the scene is leaving
		Input.action_release(action)
	_held.clear()
	_fingers.clear()


func is_held(zone: String) -> bool:
	return zone in _fingers.values()


# ------------------------------------------------------------------ drawing
func _draw_buttons() -> void:
	var c := _canvas
	# pad
	_pad_button(c, Rect2(PAD_CENTER + Vector2(-70, -26), Vector2(52, 52)), "left")
	_pad_button(c, Rect2(PAD_CENTER + Vector2(18, -26), Vector2(52, 52)), "right")
	if "down" in buttons:
		_pad_button(c, Rect2(PAD_CENTER + Vector2(-20, 30), Vector2(40, 26)), "down")
	if "jump" in buttons:
		_draw_jump(c)
	if "use" in buttons:
		_draw_use(c)
	if "pause" in buttons:
		_draw_pause(c)


func _draw_jump(c: Node2D) -> void:
	var jp := is_held("jump")
	c.draw_circle(JUMP_CENTER, JUMP_R, Color(1, 0.82, 0.25, 0.42 if jp else 0.20))
	c.draw_arc(JUMP_CENTER, JUMP_R, 0.0, TAU, 40, Color(1, 0.86, 0.35, 0.9), 2.0)
	_text(c, "JUMP", JUMP_CENTER, 11, Color(1, 0.95, 0.8))


func _draw_use(c: Node2D) -> void:
	var ready := bool(use_ready.call())
	var up := is_held("use")
	var glow := 0.5 + 0.5 * sin(_t * 6.0)
	var fill := Color(0.45, 0.95, 0.7, 0.40) if up else Color(0.45, 0.95, 0.7, 0.14 + (0.16 * glow if ready else 0.0))
	c.draw_circle(USE_CENTER, USE_R, fill)
	c.draw_arc(USE_CENTER, USE_R, 0.0, TAU, 32, Color(0.6, 1.0, 0.8, 0.95 if ready else 0.55), 2.0)
	_text(c, "USE", USE_CENTER, 10, Color(0.9, 1.0, 0.95, 1.0 if ready else 0.7))


func _draw_pause(c: Node2D) -> void:
	var pp := is_held("pause")
	c.draw_rect(PAUSE_RECT, Color(0.08, 0.06, 0.18, 0.55 if pp else 0.35))
	c.draw_rect(PAUSE_RECT, Color(1, 1, 1, 0.6), false, 1.0)
	var mid := PAUSE_RECT.get_center()
	if pause_label != "":
		_text(c, pause_label, mid, 8, Color(1, 1, 1, 0.95))
		return
	c.draw_rect(Rect2(mid + Vector2(-5, -6), Vector2(3, 12)), Color(1, 1, 1, 0.9))
	c.draw_rect(Rect2(mid + Vector2(2, -6), Vector2(3, 12)), Color(1, 1, 1, 0.9))


func _pad_button(c: Node2D, r: Rect2, zone: String) -> void:
	var on := is_held(zone)
	c.draw_rect(r, Color(1, 1, 1, 0.30 if on else 0.12))
	c.draw_rect(r, Color(1, 1, 1, 0.55), false, 2.0)
	var m := r.get_center()
	var s := 9.0 if zone != "down" else 7.0
	var pts: PackedVector2Array
	match zone:
		"left": pts = [m + Vector2(-s, 0), m + Vector2(s * 0.7, -s), m + Vector2(s * 0.7, s)]
		"right": pts = [m + Vector2(s, 0), m + Vector2(-s * 0.7, -s), m + Vector2(-s * 0.7, s)]
		_: pts = [m + Vector2(0, s), m + Vector2(-s, -s * 0.7), m + Vector2(s, -s * 0.7)]
	c.draw_colored_polygon(pts, Color(1, 1, 1, 0.95 if on else 0.8))


func _text(c: Node2D, s: String, center: Vector2, size: int, col: Color) -> void:
	var f := UITheme.bold()
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var asc := f.get_ascent(size)
	var desc := f.get_descent(size)
	c.draw_string(f, center + Vector2(-w / 2.0, (asc - desc) / 2.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
