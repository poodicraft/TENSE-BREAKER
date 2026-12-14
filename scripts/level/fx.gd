class_name FX
extends RefCounted
## Small visual-effect helpers: particles, floating text, sprite frames.

static var _frames_cache := {}
static var _px: Texture2D


static func px_tex() -> Texture2D:
	if _px == null:
		_px = load("res://assets/sprites/px4.png")
	return _px


## Builds (and caches) SpriteFrames from a horizontal sprite sheet.
## anims = {"name": [[frame indices], fps, loop]}
static func frames(path: String, fw: int, fh: int, anims: Dictionary) -> SpriteFrames:
	var key := path + str(anims)
	if _frames_cache.has(key):
		return _frames_cache[key]
	var tex: Texture2D = load(path)
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	for name in anims:
		var a: Array = anims[name]
		sf.add_animation(name)
		sf.set_animation_speed(name, a[1])
		sf.set_animation_loop(name, a[2])
		for i in a[0]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * fw, 0, fw, fh)
			sf.add_frame(name, at)
	_frames_cache[key] = sf
	return sf


static func region(path: String, rect: Rect2) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = load(path)
	at.region = rect
	return at


static func burst(parent: Node, pos: Vector2, color: Color, amount := 12, speed := 90.0, life := 0.5, gravity := 300.0, size := 1.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := CPUParticles2D.new()
	p.texture = px_tex()
	p.position = pos
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 0.95
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, gravity)
	p.scale_amount_min = 0.5 * size
	p.scale_amount_max = 1.0 * size
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	p.z_index = 20
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


static func dust(parent: Node, pos: Vector2, dir := 0.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := CPUParticles2D.new()
	p.texture = px_tex()
	p.position = pos
	p.one_shot = true
	p.amount = 6
	p.lifetime = 0.35
	p.explosiveness = 1.0
	p.direction = Vector2(dir, -0.3) if dir != 0.0 else Vector2.UP
	p.spread = 70.0 if dir != 0.0 else 90.0
	p.initial_velocity_min = 20
	p.initial_velocity_max = 50
	p.gravity = Vector2(0, 40)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 0.8
	p.color = Color(1, 1, 1, 0.7)
	p.z_index = 5
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


static func float_text(parent: Node, pos: Vector2, text: String, color := Color.WHITE, size := 12) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UITheme.bold())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("1a1423"))
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(120, 20)
	l.position = pos - Vector2(60, 10)
	l.z_index = 50
	l.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 22, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.35)
	tw.tween_callback(l.queue_free)


static func sparkle(parent: Node, pos: Vector2, color: Color) -> void:
	burst(parent, pos, color, 8, 60.0, 0.45, 0.0, 0.8)
