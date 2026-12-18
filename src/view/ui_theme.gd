class_name UITheme
## The interface look, "Slate & Gilt": dark translucent slate panels with a hairline border,
## warm off-white text, gold headings and accents. Inter for every word of body text so small
## sizes stay readable; Cinzel capitals for headings and the logo. Built in code so there are
## no theme files; only the fonts live on disk.

# Text on slate
const INK := Color("ebe6d8")
const INK_DIM := Color("a09a8c")
const RUBRIC := Color("e3bd62")         # gold headings and accents
const GILT := Color("e7c67a")
const GOOD := Color("86cf72")
const BAD := Color("ef7a66")
# Slate
const IRON := Color("0d0f12")
const IRON_FACE := Color("262b33")
const IRON_EDGE := Color("444b57")
const PARCH_TEXT := Color("ebe6d8")     # lettering on buttons
const PARCH_DIM := Color("a09a8c")
const PARCHMENT := Color("1b1e24")      # tooltips and pop-up lists
const PANEL := Color(0.075, 0.085, 0.105, 0.94)
const PANEL_EDGE := Color("3a404a")
const ACCENT := Color("d2a94f")         # the selected tab, a pressed toggle
const ON_ACCENT := Color("16181c")

## The same colours as BBCode hex, for rich text on slate.
const BB_INK := "#ebe6d8"
const BB_MUTED := "#a09a8c"
const BB_RUBRIC := "#e3bd62"
const BB_GOLD := "#e3bd62"
const BB_GOOD := "#86cf72"
const BB_BAD := "#ef7a66"
const BB_TRACK := "#3a404a"
const BB_HP := "#6cc24a"
const BB_HP_FOE := "#ef7a66"
const BB_XP := "#5b9fe0"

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

## Cinzel capitals, for the logo and headings.
static func logo_font() -> Font:
	return _font("Cinzel-Bold.woff2")

static func title_font() -> Font:
	return _font("Cinzel-Bold.woff2")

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
	return box(Color("0f1114"), PANEL_EDGE, 1, 6, 0, margin)


## A dark translucent slate card with a hairline border and a soft drop shadow.
static func parchment_panel(margin := 13) -> StyleBoxFlat:
	# Wide margins mean a dialog over the game (menus, the pack, the field book): those are solid,
	# so the HUD behind never shows through the words. HUD panels stay a touch see-through.
	var s := box(Color(PANEL, 1.0) if margin >= 18 else PANEL, PANEL_EDGE, 1, 8, 8, margin + 2)
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_offset = Vector2(0, 2)
	return s

static var _seal_tex: ImageTexture

## A gold coin for the treasury.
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
				var col := Color("8a6a1e").lerp(Color("f0d27a"), shade)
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

	t.set_stylebox("normal", "Button", bevel(IRON_FACE, Color("3d4450")))
	t.set_stylebox("hover", "Button", bevel(Color("323946"), GILT.darkened(0.3)))
	t.set_stylebox("pressed", "Button", bevel(ACCENT, GILT))
	t.set_stylebox("hover_pressed", "Button", bevel(ACCENT.lightened(0.12), GILT))
	t.set_stylebox("disabled", "Button", bevel(Color("1a1d22"), Color("272b32")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", caps_font())
	t.set_color("font_color", "Button", PARCH_TEXT)
	t.set_color("font_hover_color", "Button", Color("ffffff"))
	t.set_color("font_pressed_color", "Button", ON_ACCENT)
	t.set_color("font_hover_pressed_color", "Button", ON_ACCENT)
	t.set_color("font_focus_color", "Button", PARCH_TEXT)
	t.set_color("font_disabled_color", "Button", Color("5c6068"))

	var tip := box(PARCHMENT, IRON_EDGE, 1, 6, 6, 9)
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
	t.set_stylebox("panel", "PopupMenu", box(PARCHMENT, IRON_EDGE, 1, 6, 6, 6))
	t.set_stylebox("hover", "PopupMenu", box(Color(ACCENT, 0.9), Color(0, 0, 0, 0), 0, 4, 0, 4))
	t.set_font("font", "PopupMenu", body_font())
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", ON_ACCENT)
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

	t.set_stylebox("slider", "HSlider", box(Color("3a404a"), Color("3a404a"), 0, 2, 0, 2))
	t.set_stylebox("grabber_area", "HSlider", box(ACCENT, ACCENT, 0, 2, 0, 2))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(GILT, GILT, 0, 2, 0, 2))
	t.set_stylebox("separator", "HSeparator", box(Color(INK_DIM, 0.6), Color(INK_DIM, 0.6), 0, 0, 0, 0))
	t.set_constant("separation", "HSeparator", 10)
	t.set_stylebox("separator", "VSeparator", box(Color(INK_DIM, 0.6), Color(INK_DIM, 0.6), 0, 0, 0, 0))

	# The margin is what gives a scroll bar its width: without one it has none and a list that
	# scrolls looks like a list that was cut off.
	var track := box(Color(INK_DIM, 0.25), Color(0, 0, 0, 0), 0, 3, 0, 4)
	var grab := box(Color("59616e"), Color(0, 0, 0, 0), 0, 3, 0, 4)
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
					var col := IRON if d > 6.8 else (ACCENT if hot else IRON_FACE)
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
