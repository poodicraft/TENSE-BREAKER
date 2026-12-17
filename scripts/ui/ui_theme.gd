class_name UITheme
extends RefCounted
## Builds the shared pixel-art UI theme in code.

## Body text uses Pixel Operator, a classic pixel font (CC0) made for
## games. It is drawn at its own 16 px grid (8 px for the tiny variant) with
## no smoothing, so every letter is made of clean square pixels that scale
## up exactly like the rest of the pixel art.
const FONT_PATH := "res://assets/fonts/PixelOperator.ttf"
const BOLD_FONT_PATH := "res://assets/fonts/PixelOperator-Bold.ttf"
const SMALL_FONT_PATH := "res://assets/fonts/PixelOperator8.ttf"
const TITLE_FONT_PATH := "res://assets/fonts/PressStart2P-Regular.woff2"

const COL_TEXT := Color("f4f0ff")
const COL_MUTED := Color("a9a3d1")
const COL_GOLD := Color("ffd23f")
const COL_GOOD := Color("5effa0")
const COL_BAD := Color("ff5d73")


static var _fonts := {}


## A pixel font locked to its native pixel size: whatever font size a label
## asks for, the letters are rasterized on the font's own grid and scaled
## with the game, so they never turn blurry or lose pixels.
static func _pixel(path: String, grid: int) -> FontFile:
	if not _fonts.has(path):
		var ff: FontFile = load(path)
		ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		ff.hinting = TextServer.HINTING_NONE
		ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		ff.fixed_size = grid
		ff.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_DISABLE
		ff.allow_system_fallback = false
		_fonts[path] = ff
	return _fonts[path]


static func font() -> Font:
	return _pixel(FONT_PATH, 16)


static func bold() -> Font:
	return _pixel(BOLD_FONT_PATH, 16)


## Smaller pixel font for tiny markers (8 px grid).
static func small_font() -> Font:
	return _pixel(SMALL_FONT_PATH, 8)


## Press Start 2P is drawn on an 8 px grid; title sizes are snapped to
## whole multiples of 8 (see title_size) so its pixels stay square.
static func title_font() -> Font:
	if not _fonts.has(TITLE_FONT_PATH):
		var ff: FontFile = load(TITLE_FONT_PATH)
		ff.hinting = TextServer.HINTING_NONE
		ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_fonts[TITLE_FONT_PATH] = ff
	return _fonts[TITLE_FONT_PATH]


## Title sizes snap to whole multiples of the title font's 8 px grid.
static func title_size(size: int) -> int:
	return maxi(8, int(round(size / 8.0)) * 8)


static func tex_box(path: String, margin := 6, content := Vector4(8, 5, 8, 5)) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(path)
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = content.x
	sb.content_margin_top = content.y
	sb.content_margin_right = content.z
	sb.content_margin_bottom = content.w
	return sb


static func flat(bg: Color, border := Color.TRANSPARENT, bw := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(0)
	sb.anti_aliasing = false
	return sb


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 14

	# Labels
	t.set_color("font_color", "Label", COL_TEXT)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.45))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)
	t.set_color("default_color", "RichTextLabel", COL_TEXT)
	t.set_font("bold_font", "RichTextLabel", bold())
	t.set_font("normal_font", "RichTextLabel", font())

	# Buttons
	t.set_stylebox("normal", "Button", tex_box("res://assets/ui/button.png", 5, Vector4(10, 4, 10, 5)))
	t.set_stylebox("hover", "Button", tex_box("res://assets/ui/button_hover.png", 5, Vector4(10, 4, 10, 5)))
	t.set_stylebox("focus", "Button", tex_box("res://assets/ui/button_hover.png", 5, Vector4(10, 4, 10, 5)))
	t.set_stylebox("pressed", "Button", tex_box("res://assets/ui/button_pressed.png", 5, Vector4(10, 5, 10, 4)))
	t.set_stylebox("disabled", "Button", tex_box("res://assets/ui/button_disabled.png", 5, Vector4(10, 4, 10, 5)))
	t.set_color("font_color", "Button", COL_TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color("2b1458"))
	t.set_color("font_hover_pressed_color", "Button", Color("2b1458"))
	t.set_color("font_disabled_color", "Button", Color("6c6890"))
	t.set_color("font_outline_color", "Button", Color("120f28"))
	t.set_constant("outline_size", "Button", 0)
	t.set_font_size("font_size", "Button", 14)

	# Answer buttons (question panel)
	t.set_type_variation("AnswerButton", "Button")
	t.set_font_size("font_size", "AnswerButton", 14)
	t.set_stylebox("normal", "CorrectButton", tex_box("res://assets/ui/button_correct.png", 5, Vector4(10, 4, 10, 5)))
	t.set_type_variation("CorrectButton", "Button")
	for s in ["normal", "hover", "focus", "pressed", "disabled"]:
		t.set_stylebox(s, "CorrectButton", tex_box("res://assets/ui/button_correct.png", 5, Vector4(10, 4, 10, 5)))
		t.set_stylebox(s, "WrongButton", tex_box("res://assets/ui/button_wrong.png", 5, Vector4(10, 4, 10, 5)))
	t.set_type_variation("WrongButton", "Button")
	for v in ["CorrectButton", "WrongButton"]:
		t.set_color("font_disabled_color", v, Color.WHITE)
		t.set_color("font_color", v, Color.WHITE)

	# Panels
	var panel := tex_box("res://assets/ui/panel.png", 6, Vector4(12, 10, 12, 10))
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	t.set_type_variation("DarkPanel", "PanelContainer")
	t.set_stylebox("panel", "DarkPanel", tex_box("res://assets/ui/panel_dark.png", 6, Vector4(8, 6, 8, 6)))
	t.set_type_variation("ToastPanel", "PanelContainer")
	t.set_stylebox("panel", "ToastPanel", tex_box("res://assets/ui/panel.png", 6, Vector4(8, 5, 8, 5)))
	t.set_type_variation("ClearPanel", "PanelContainer")
	t.set_stylebox("panel", "ClearPanel", StyleBoxEmpty.new())

	# Progress bars
	t.set_stylebox("background", "ProgressBar", flat(Color("120f28"), Color("1a1423"), 1))
	t.set_stylebox("fill", "ProgressBar", flat(COL_GOOD, Color("1a1423"), 1))
	t.set_constant("outline_size", "ProgressBar", 0)
	t.set_color("font_color", "ProgressBar", COL_TEXT)
	t.set_font_size("font_size", "ProgressBar", 10)

	# Sliders
	t.set_stylebox("slider", "HSlider", flat(Color("120f28"), Color("8b7fd8"), 1))
	var area := flat(COL_GOLD)
	t.set_stylebox("grabber_area", "HSlider", area)
	t.set_stylebox("grabber_area_highlight", "HSlider", flat(Color("fff099")))
	var grab := _grabber_icon()
	t.set_icon("grabber", "HSlider", grab)
	t.set_icon("grabber_highlight", "HSlider", grab)

	# Check buttons
	t.set_color("font_color", "CheckButton", COL_TEXT)
	t.set_color("font_hover_color", "CheckButton", Color.WHITE)
	t.set_color("font_focus_color", "CheckButton", COL_GOLD)
	t.set_stylebox("focus", "CheckButton", flat(Color(1, 1, 1, 0.08), COL_GOLD, 1))
	t.set_stylebox("focus", "HSlider", flat(Color(1, 1, 1, 0.0), COL_GOLD, 1))

	# Scroll containers
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	t.set_stylebox("scroll", "VScrollBar", flat(Color("120f28")))
	t.set_stylebox("grabber", "VScrollBar", flat(Color("8b7fd8")))
	t.set_stylebox("grabber_highlight", "VScrollBar", flat(COL_GOLD))
	t.set_stylebox("grabber_pressed", "VScrollBar", flat(COL_GOLD))

	# Title label variation
	t.set_type_variation("TitleLabel", "Label")
	t.set_font("font", "TitleLabel", title_font())
	t.set_font_size("font_size", "TitleLabel", 16)
	t.set_color("font_color", "TitleLabel", COL_GOLD)
	t.set_color("font_outline_color", "TitleLabel", Color("1a1423"))
	t.set_constant("outline_size", "TitleLabel", 4)
	t.set_color("font_shadow_color", "TitleLabel", Color("2b1458"))
	t.set_constant("shadow_offset_x", "TitleLabel", 2)
	t.set_constant("shadow_offset_y", "TitleLabel", 2)

	t.set_type_variation("SmallLabel", "Label")
	t.set_font_size("font_size", "SmallLabel", 11)
	t.set_color("font_color", "SmallLabel", COL_MUTED)

	t.set_type_variation("HudLabel", "Label")
	t.set_font("font", "HudLabel", bold())
	t.set_font_size("font_size", "HudLabel", 14)
	t.set_color("font_outline_color", "HudLabel", Color("1a1423"))
	t.set_constant("outline_size", "HudLabel", 4)
	return t


static func _grabber_icon() -> Texture2D:
	var img := Image.create(8, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color("1a1423"))
	img.fill_rect(Rect2i(1, 1, 6, 10), COL_GOLD)
	img.fill_rect(Rect2i(1, 1, 6, 2), Color("fff7c2"))
	return ImageTexture.create_from_image(img)


## Convenience: a label with the title font.
static func title(text: String, size := 16, color := COL_GOLD) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = "TitleLabel"
	l.add_theme_font_size_override("font_size", title_size(size))
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func label(text: String, size := 14, color := COL_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	if size <= 9:
		l.add_theme_font_override("font", small_font())
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String, min_w := 160) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 22)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	b.focus_entered.connect(func(): Audio.sfx("select"))
	return b
