class_name UITheme
## The interface look, after Diablo II: dark carved-stone panels in tarnished bronze frames with
## studded corners, stone-slab buttons, pale gold gothic headings and bone-white serif text.
## Built in code so there are no theme files; only the fonts live on disk.

# Text on stone
const INK := Color("ddd3bb")            # bone white
const INK_DIM := Color("9c907a")
const RUBRIC := Color("c9b47a")         # pale gold headings and accents
const GILT := Color("e0cc92")
const GOOD := Color("6fdc5a")
const BAD := Color("e85544")
# Stone and bronze
const IRON := Color("070605")
const IRON_FACE := Color("2a2521")
const IRON_EDGE := Color("6b5632")      # tarnished bronze
const PARCH_TEXT := Color("ddd3bb")     # lettering on buttons
const PARCH_DIM := Color("9c907a")
const PARCHMENT := Color(0.03, 0.025, 0.02, 0.94)   # tooltips and pop-up lists: near-black
const PANEL := Color(0.03, 0.025, 0.02, 0.86)       # speech cards and other floating boxes
const PANEL_EDGE := Color("4a3c24")
const ACCENT := Color("7a1810")         # blood red: the selected tab, a pressed toggle
const ON_ACCENT := Color("f2e4b8")
const BRONZE_LIGHT := Color("b3945a")
const BRONZE := Color("6b5632")
const BRONZE_DARK := Color("2e2413")

## The same colours as BBCode hex, for rich text on stone.
const BB_INK := "#ddd3bb"
const BB_MUTED := "#9c907a"
const BB_RUBRIC := "#c9b47a"
const BB_GOLD := "#c9b47a"
const BB_GOOD := "#6fdc5a"
const BB_BAD := "#e85544"
const BB_TRACK := "#2b2622"
const BB_HP := "#c0261a"
const BB_HP_FOE := "#e85544"
const BB_XP := "#5a6fe0"

const FONT_DIR := "res://assets/fonts/"
const BASE_FONT_SIZE := 17
const TOOLTIP_FONT_SIZE := 16

static var _fonts := {}

static func _font(file: String) -> Font:
	if not _fonts.has(file):
		var f: FontFile = load(FONT_DIR + file)
		# The period faces lack a few symbols (bars, arrows, notes); borrow those from the default font.
		f.fallbacks = [ThemeDB.fallback_font]
		_fonts[file] = f
	return _fonts[file]

## Roman display capitals, for the logo and headings.
static func logo_font() -> Font:
	return _font("Cinzel-Bold.woff2")

static func title_font() -> Font:
	return _font("Cinzel-Bold.woff2")

## Bold small capitals, for buttons and labels.
static func caps_font() -> Font:
	return _font("AlegreyaSC-Bold.woff2")

static func body_font() -> Font:
	return _font("Alegreya-Medium.woff2")

static func italic_font() -> Font:
	return _font("Alegreya-MediumItalic.woff2")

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

## A plain bevelled slab in one colour, for the few buttons that need their own tint.
static func bevel(bg: Color, edge: Color, margin := 6) -> StyleBoxFlat:
	var s := box(bg, edge, 2, 0, 0, margin)
	s.border_blend = true
	s.content_margin_left = margin + 4
	s.content_margin_right = margin + 4
	s.shadow_color = Color(0, 0, 0, 0.7)
	s.shadow_size = 2
	return s

## A sunken black recess in a bronze rim, for portraits, the minimap and picture slots.
static func iron_frame(margin := 4) -> StyleBoxFlat:
	var s := box(Color("0a0908"), BRONZE, 2, 0, 0, margin)
	s.shadow_color = Color(0, 0, 0, 0.9)
	s.shadow_size = 1
	return s

static var _tex := {}
const _N := 192
const _RIM := 9       # bronze frame width in the texture
const _PLATE := 22    # corner plate size

## Carved dark stone in a tarnished bronze frame, with a studded plate at each corner.
## Nine-sliced, so the frame and plates stay crisp at any panel size.
static func parchment_panel(margin := 13) -> StyleBoxTexture:
	if not _tex.has("panel"):
		_tex["panel"] = ImageTexture.create_from_image(_panel_image())
	var s := StyleBoxTexture.new()
	s.texture = _tex["panel"]
	s.set_texture_margin_all(_PLATE + 4)
	s.set_content_margin_all(margin + 4)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return s

static func _noises(noise_seed: int) -> Array[FastNoiseLite]:
	var rough := FastNoiseLite.new()
	rough.seed = noise_seed
	rough.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	rough.frequency = 0.03
	rough.fractal_octaves = 4
	var grain := FastNoiseLite.new()
	grain.seed = noise_seed + 1
	grain.frequency = 0.7
	var crack := FastNoiseLite.new()
	crack.seed = noise_seed + 2
	crack.noise_type = FastNoiseLite.TYPE_SIMPLEX
	crack.frequency = 0.022
	crack.fractal_octaves = 2
	return [rough, grain, crack]

## Mottled stone with fine grain and a few dark veins. `period` makes it wrap, so it tiles.
static func _stone(x: int, y: int, period: int, ns: Array[FastNoiseLite], dark: Color, light: Color) -> Color:
	# Sample on a torus so the left edge meets the right and the top meets the bottom.
	var u := float(x) / period * TAU
	var v := float(y) / period * TAU
	var r := period / TAU
	var a := Vector3(cos(u) * r, sin(u) * r, cos(v) * r)
	var b := sin(v) * r
	var n := ns[0].get_noise_3d(a.x + b, a.y, a.z - b) * 0.5 + 0.5
	var c := dark.lerp(light, n)
	c = c.darkened(clampf(ns[1].get_noise_2d(x, y) * 0.12 + 0.04, 0.0, 1.0))
	var k := absf(ns[2].get_noise_3d(a.x - b, a.y + b, a.z))
	if k < 0.03:
		c = c.darkened(0.45 * (1.0 - k / 0.03))
	return c

## Whether a pixel on a bevel `edge` pixels in from the outside of a w x h box faces the light
## (the top and left sides do).
static func _lit(x: int, y: int, w: int, h: int, edge: int) -> bool:
	if y == edge and x < w - 1 - edge:
		return true
	return x == edge and y < h - 1 - edge

## A bevelled bronze band: lit from the top left, dark underneath, black lines either side.
static func _rim_colour(edge: int, lit: bool, n: float) -> Color:
	var c := BRONZE
	match edge:
		0: return Color.BLACK
		1: c = BRONZE_LIGHT if lit else BRONZE_DARK
		2: c = BRONZE.lightened(0.15) if lit else BRONZE.darkened(0.3)
		6: c = BRONZE.darkened(0.35) if lit else BRONZE.lightened(0.12)
		7: c = BRONZE_DARK if lit else BRONZE_LIGHT.darkened(0.2)
		8: return Color.BLACK
	return c.darkened(clampf(n * 0.3, 0.0, 0.4))

static func _panel_image() -> Image:
	var ns := _noises(11)
	var img := Image.create(_N, _N, false, Image.FORMAT_RGBA8)
	var inner := _N - 2 * (_PLATE + 4)   # the tiled middle
	for y in _N:
		for x in _N:
			var edge := mini(mini(x, y), mini(_N - 1 - x, _N - 1 - y))
			if edge < _RIM:
				img.set_pixel(x, y, _rim_colour(edge, _lit(x, y, _N, _N, edge), ns[1].get_noise_2d(x * 0.5, y * 0.5) * 0.5 + 0.5))
				continue
			var c := _stone(x, y, inner, ns, Color("171310"), Color("3f362e"))
			# the frame casts a shadow onto the stone
			if edge < _RIM + 6:
				c = c.darkened(0.6 * (1.0 - float(edge - _RIM) / 6.0))
			img.set_pixel(x, y, c)
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(_N - _PLATE, 0), Vector2i(0, _N - _PLATE), Vector2i(_N - _PLATE, _N - _PLATE)]:
		_plate(img, corner)
	return img

## A square bronze plate over a corner of the frame, with a dark red stud in the middle.
## `at` is the plate's top-left pixel.
static func _plate(img: Image, at: Vector2i) -> void:
	var mid := (_PLATE - 1) * 0.5
	for py in _PLATE:
		for px in _PLATE:
			var e := mini(mini(px, py), mini(_PLATE - 1 - px, _PLATE - 1 - py))
			var c := BRONZE.darkened(0.1)
			if e == 0:
				c = Color.BLACK
			elif e == 1:
				c = BRONZE_LIGHT if _lit(px, py, _PLATE, _PLATE, 1) else BRONZE_DARK
			elif e == 2:
				c = BRONZE.lightened(0.1) if _lit(px, py, _PLATE, _PLATE, 2) else BRONZE.darkened(0.35)
			var d := Vector2(px - mid, py - mid)
			var r := d.length()
			if r <= 5.4:
				c = Color.BLACK
			if r <= 4.4:
				c = Color("4a0a06").lerp(Color("d23a2c"), clampf(0.5 - (d.x + d.y) / 8.0, 0.0, 1.0))
			if (d - Vector2(-1.5, -1.5)).length() <= 0.9:
				c = Color("ffc0b0")
			img.set_pixel(at.x + px, at.y + py, c)

## A stone slab button face. `state` is "normal", "hover", "pressed" or "disabled".
static func slab(state: String, margin := 6) -> StyleBoxTexture:
	var key := "slab_" + state
	if not _tex.has(key):
		_tex[key] = ImageTexture.create_from_image(_slab_image(state))
	var s := StyleBoxTexture.new()
	s.texture = _tex[key]
	s.set_texture_margin_all(5)
	s.set_content_margin_all(margin)
	s.content_margin_left = margin + 5
	s.content_margin_right = margin + 5
	return s

static func _slab_image(state: String) -> Image:
	var w := 128
	var h := 48
	var ns := _noises(31)
	var dark := Color("2c2722")
	var light := Color("554c42")
	var rim := BRONZE
	match state:
		"hover":
			dark = Color("3a332c")
			light = Color("6e6357")
			rim = GILT.darkened(0.15)
		"pressed":
			dark = Color("3a0b07")
			light = Color("86201a")
			rim = BRONZE_LIGHT
		"disabled":
			dark = Color("1a1715")
			light = Color("2a2623")
			rim = BRONZE_DARK
	var sunk := state == "pressed"
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var e := mini(mini(x, y), mini(w - 1 - x, h - 1 - y))
			var c := _stone(x, y, 256, ns, dark, light)
			c = c.darkened(0.3 * float(y) / h)   # lit from above
			if e == 0:
				c = Color.BLACK
			elif e == 1:
				c = rim
			elif e == 2:
				c = c.lightened(0.3) if _lit(x, y, w, h, 2) != sunk else c.darkened(0.55)
			elif e == 3:
				c = c.lightened(0.1) if _lit(x, y, w, h, 3) != sunk else c.darkened(0.25)
			img.set_pixel(x, y, c)
	return img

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
	t.set_font("bold_font", "RichTextLabel", caps_font())
	t.set_font("italics_font", "RichTextLabel", italic_font())
	t.set_stylebox("panel", "PanelContainer", parchment_panel())
	t.set_stylebox("panel", "Panel", parchment_panel())

	t.set_stylebox("normal", "Button", slab("normal"))
	t.set_stylebox("hover", "Button", slab("hover"))
	t.set_stylebox("pressed", "Button", slab("pressed"))
	t.set_stylebox("hover_pressed", "Button", slab("pressed"))
	t.set_stylebox("disabled", "Button", slab("disabled"))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", caps_font())
	t.set_color("font_color", "Button", RUBRIC)
	t.set_color("font_outline_color", "Button", Color(0, 0, 0, 0.9))
	t.set_constant("outline_size", "Button", 3)
	t.set_color("font_hover_color", "Button", GILT)
	t.set_color("font_pressed_color", "Button", ON_ACCENT)
	t.set_color("font_hover_pressed_color", "Button", ON_ACCENT)
	t.set_color("font_focus_color", "Button", RUBRIC)
	t.set_color("font_disabled_color", "Button", Color("5a5248"))

	var tip := box(PARCHMENT, PANEL_EDGE, 1, 0, 6, 9)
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
	t.set_stylebox("panel", "PopupMenu", box(PARCHMENT, BRONZE, 1, 0, 6, 6))
	t.set_stylebox("hover", "PopupMenu", box(Color(ACCENT, 0.9), Color(0, 0, 0, 0), 0, 0, 0, 4))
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

	t.set_stylebox("slider", "HSlider", box(Color("0a0908"), BRONZE_DARK, 1, 0, 0, 3))
	t.set_stylebox("grabber_area", "HSlider", box(Color("a0241a"), BRONZE_DARK, 1, 0, 0, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(Color("c0301f"), BRONZE_DARK, 1, 0, 0, 3))
	t.set_stylebox("separator", "HSeparator", box(Color(BRONZE, 0.8), Color(BRONZE, 0.8), 0, 0, 0, 0))
	t.set_constant("separation", "HSeparator", 10)
	t.set_stylebox("separator", "VSeparator", box(Color(BRONZE, 0.8), Color(BRONZE, 0.8), 0, 0, 0, 0))

	# The margin is what gives a scroll bar its width: without one it has none and a list that
	# scrolls looks like a list that was cut off.
	var track := box(Color("0a0908"), BRONZE_DARK, 1, 0, 0, 5)
	var grab := box(BRONZE, BRONZE_LIGHT, 1, 0, 0, 5)
	for sb in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", sb, track)
		t.set_stylebox("grabber", sb, grab)
		t.set_stylebox("grabber_highlight", sb, box(BRONZE_LIGHT, GILT, 1, 0, 0, 5))
		t.set_stylebox("grabber_pressed", sb, box(BRONZE_LIGHT, GILT, 1, 0, 0, 5))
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
					var col := IRON if d > 6.8 else (Color("a0241a") if hot else IRON_FACE)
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
