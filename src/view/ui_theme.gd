class_name UITheme
## The interface look, "Iron & Parchment", in a flat modern cut: warm paper cards with a thin
## border and soft shadow, dark slate buttons with rounded corners, and Inter for every
## word so small text stays readable. Blackletter is kept for the logo only.
## Built in code so there are no theme files; only the fonts live on disk.

# Ink on parchment
const INK := Color("2b1d10")
const INK_DIM := Color("6b5232")
const RUBRIC := Color("7a120c")         # oxblood headings and accents
const GILT := Color("e7c67a")           # gold lettering on dark iron
const GOOD := Color("2f6b2a")
const BAD := Color("a3160d")
# Iron
const IRON := Color("141313")
const IRON_FACE := Color("262422")
const IRON_EDGE := Color("5d5750")
const PARCH_TEXT := Color("e9dcbc")     # lettering on iron
const PARCH_DIM := Color("a89a83")
const PARCHMENT := Color("dcc89c")

## The same colours as BBCode hex, for rich text on parchment.
const BB_INK := "#2b1d10"
const BB_MUTED := "#6b5232"
const BB_RUBRIC := "#7a120c"
const BB_GOLD := "#8a5a00"
const BB_GOOD := "#2f6b2a"
const BB_BAD := "#a3160d"
const BB_TRACK := "#bfa77a"
const BB_HP := "#3d7a2a"
const BB_HP_FOE := "#a3160d"
const BB_XP := "#2c5a8a"

const FONT_DIR := "res://assets/fonts/"
const BASE_FONT_SIZE := 15
const TOOLTIP_FONT_SIZE := 14

static var _fonts := {}

static func _font(file: String) -> Font:
	if not _fonts.has(file):
		var f: FontFile = load(FONT_DIR + file)
		# The period faces lack a few symbols (bars, arrows, notes); borrow those from the default font.
		f.fallbacks = [ThemeDB.fallback_font]
		_fonts[file] = f
	return _fonts[file]

## Blackletter, for the logo only.
static func logo_font() -> Font:
	return _font("UnifrakturCook-Bold.woff2")

## Semibold, for headings, buttons and labels.
static func title_font() -> Font:
	return _font("Inter-SemiBold.woff2")

static func caps_font() -> Font:
	return _font("Inter-SemiBold.woff2")

static func body_font() -> Font:
	return _font("Inter-Regular.woff2")

static func italic_font() -> Font:
	return _font("Inter-Italic.woff2")

static func box(bg: Color, border: Color, width := 2, radius := 4, shadow := 0, margin := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	if shadow > 0:
		s.shadow_color = Color(0, 0, 0, 0.55)
		s.shadow_size = shadow
	return s

## A flat slate button face with rounded corners and a hairline edge.
static func bevel(bg: Color, edge: Color, margin := 6) -> StyleBoxFlat:
	var s := box(bg, edge, 1, 6, 0, margin)
	s.content_margin_left = margin + 4
	s.content_margin_right = margin + 4
	return s

## A sunken iron frame, for portraits, the minimap and picture slots.
static func iron_frame(margin := 4) -> StyleBoxFlat:
	return box(Color("1d1c1b"), IRON_EDGE, 1, 6, 0, margin)


## A flat warm-paper card with a thin border and a soft drop shadow.
static func parchment_panel(margin := 13) -> StyleBoxFlat:
	var s := box(Color("e6d7b4"), Color("8c7448"), 1, 10, 10, margin + 2)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_offset = Vector2(0, 3)
	return s

static var _seal_tex: ImageTexture

## A red wax seal, pressed with a ring, for the treasury.
static func wax_seal() -> Texture2D:
	if _seal_tex == null:
		var n := 44
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var c := Vector2(n, n) * 0.5
		var noise := FastNoiseLite.new()
		noise.frequency = 0.35
		for y in n:
			for x in n:
				var p := Vector2(x, y) - c
				var r := p.length()
				var wobble := 19.5 + noise.get_noise_1d(p.angle() * 4.0) * 1.8
				if r > wobble:
					continue
				var shade := clampf(0.5 - (p.x + p.y) / 60.0, 0.0, 1.0)
				var col := Color("6e0c07").lerp(Color("c2281c"), shade)
				if absf(r - 13.0) < 1.2:
					col = col.darkened(0.35)
				elif absf(r - 11.8) < 0.8:
					col = col.lightened(0.2)
				elif r < 6.0:
					col = col.darkened(0.15)
				img.set_pixel(x, y, col)
		_seal_tex = ImageTexture.create_from_image(img)
	return _seal_tex

static func make() -> Theme:
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = roundi(BASE_FONT_SIZE * Settings.text_scale())
	t.set_color("font_color", "Label", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_font("bold_font", "RichTextLabel", title_font())
	t.set_font("italics_font", "RichTextLabel", italic_font())
	t.set_stylebox("panel", "PanelContainer", parchment_panel())
	t.set_stylebox("panel", "Panel", parchment_panel())

	t.set_stylebox("normal", "Button", bevel(Color("2c2a28"), Color("4a4540")))
	t.set_stylebox("hover", "Button", bevel(Color("3a3633"), GILT.darkened(0.35)))
	t.set_stylebox("pressed", "Button", bevel(Color("6e0f0a"), GILT.darkened(0.1)))
	t.set_stylebox("hover_pressed", "Button", bevel(Color("8a1a12"), GILT))
	t.set_stylebox("disabled", "Button", bevel(Color("1a1918"), Color("2f2c29")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", caps_font())
	t.set_color("font_color", "Button", PARCH_TEXT)
	t.set_color("font_hover_color", "Button", Color("fff3d6"))
	t.set_color("font_pressed_color", "Button", Color("f7e2b5"))
	t.set_color("font_hover_pressed_color", "Button", Color("fff3d6"))
	t.set_color("font_focus_color", "Button", PARCH_TEXT)
	t.set_color("font_disabled_color", "Button", Color("6a635a"))

	var tip := box(PARCHMENT, Color("8c7448"), 1, 6, 6, 9)
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font("font", "TooltipLabel", body_font())
	t.set_font_size("font_size", "TooltipLabel", roundi(TOOLTIP_FONT_SIZE * Settings.text_scale()))

	# Drop-downs: an iron button that opens a parchment list.
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		t.set_stylebox(st, "OptionButton", t.get_stylebox(st, "Button"))
	t.set_font("font", "OptionButton", caps_font())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		t.set_color(c, "OptionButton", t.get_color(c, "Button"))
	t.set_icon("arrow", "OptionButton", _arrow_icon())
	t.set_stylebox("panel", "PopupMenu", box(PARCHMENT, Color("8c7448"), 1, 6, 6, 6))
	t.set_stylebox("hover", "PopupMenu", box(Color(RUBRIC, 0.85), Color(0, 0, 0, 0), 0, 4, 0, 4))
	t.set_font("font", "PopupMenu", body_font())
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", Color("fff3d6"))
	t.set_icon("radio_checked", "PopupMenu", _check_icon(true, true))
	t.set_icon("radio_unchecked", "PopupMenu", _check_icon(false, true))

	# Tick boxes: a little iron square with a gilt tick, on parchment.
	t.set_icon("checked", "CheckBox", _check_icon(true))
	t.set_icon("unchecked", "CheckBox", _check_icon(false))
	t.set_color("font_color", "CheckBox", INK)
	t.set_color("font_hover_color", "CheckBox", RUBRIC)
	t.set_color("font_pressed_color", "CheckBox", INK)
	t.set_color("font_hover_pressed_color", "CheckBox", RUBRIC)
	t.set_color("font_focus_color", "CheckBox", INK)
	t.set_constant("h_separation", "CheckBox", 8)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		t.set_stylebox(st, "CheckBox", StyleBoxEmpty.new())
	t.set_icon("grabber", "HSlider", _knob_icon(false))
	t.set_icon("grabber_highlight", "HSlider", _knob_icon(true))

	t.set_stylebox("slider", "HSlider", box(Color("2b1d10"), Color("2b1d10"), 0, 1, 0, 2))
	t.set_stylebox("grabber_area", "HSlider", box(RUBRIC, RUBRIC, 0, 1, 0, 2))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(BAD, BAD, 0, 1, 0, 2))
	t.set_stylebox("separator", "HSeparator", box(Color(INK_DIM, 0.6), Color(INK_DIM, 0.6), 0, 0, 0, 0))
	t.set_constant("separation", "HSeparator", 10)
	t.set_stylebox("separator", "VSeparator", box(Color(INK_DIM, 0.6), Color(INK_DIM, 0.6), 0, 0, 0, 0))

	# The margin is what gives a scroll bar its width: without one it has none and a list that
	# scrolls looks like a list that was cut off.
	var track := box(Color(INK_DIM, 0.25), Color(0, 0, 0, 0), 0, 3, 0, 4)
	var grab := box(Color("3b2a16"), Color(0, 0, 0, 0), 0, 3, 0, 4)
	for sb in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", sb, track)
		t.set_stylebox("grabber", sb, grab)
		t.set_stylebox("grabber_highlight", sb, box(RUBRIC, Color(0, 0, 0, 0), 0, 3, 0, 4))
		t.set_stylebox("grabber_pressed", sb, box(RUBRIC, Color(0, 0, 0, 0), 0, 3, 0, 4))
	return t

static var _icons := {}

## A small iron box, ticked in gilt when on.
static func _check_icon(on: bool, small := false) -> Texture2D:
	var key := "check%s%s" % [on, small]
	if not _icons.has(key):
		var n := 14 if small else 20
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		img.fill(IRON)
		for y in range(2, n - 2):
			for x in range(2, n - 2):
				img.set_pixel(x, y, IRON_FACE if y > 2 else IRON_EDGE)
		if on:
			var pts := [Vector2(0.22, 0.52), Vector2(0.42, 0.74), Vector2(0.8, 0.26)]
			for i in 2:
				var a: Vector2 = pts[i] * n
				var b: Vector2 = pts[i + 1] * n
				for step in 40:
					var p := a.lerp(b, step / 39.0)
					for dy in range(-1, 2):
						for dx in range(-1, 2):
							var q := Vector2i(int(p.x) + dx, int(p.y) + dy)
							if q.x >= 0 and q.y >= 0 and q.x < n and q.y < n:
								img.set_pixel(q.x, q.y, GILT)
		_icons[key] = ImageTexture.create_from_image(img)
	return _icons[key]

## A riveted iron knob for sliders.
static func _knob_icon(hot: bool) -> Texture2D:
	var key := "knob%s" % hot
	if not _icons.has(key):
		var n := 18
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var c := Vector2(n, n) * 0.5 - Vector2(0.5, 0.5)
		for y in n:
			for x in n:
				var d := Vector2(x, y).distance_to(c)
				if d <= 8.5:
					var col := IRON if d > 6.8 else (RUBRIC.lightened(0.15) if hot else IRON_FACE)
					if d <= 2.4:
						col = GILT
					img.set_pixel(x, y, col)
		_icons[key] = ImageTexture.create_from_image(img)
	return _icons[key]

## A small downward arrow in parchment, for drop-downs.
static func _arrow_icon() -> Texture2D:
	if not _icons.has("arrow"):
		var img := Image.create(12, 8, false, Image.FORMAT_RGBA8)
		for y in 7:
			for x in range(y, 12 - y):
				img.set_pixel(x, y, GILT)
		_icons["arrow"] = ImageTexture.create_from_image(img)
	return _icons["arrow"]
