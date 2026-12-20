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

## A sunken black recess in a bronze lip, for portraits, the minimap and picture slots.
static func iron_frame(margin := 4) -> StyleBoxTexture:
	if not _tex.has("recess"):
		_tex["recess"] = ImageTexture.create_from_image(_recess_image())
	var s := StyleBoxTexture.new()
	s.texture = _tex["recess"]
	s.set_texture_margin_all(8)
	s.set_content_margin_all(maxi(margin, 2) + 3)
	return s

# ---------------------------------------------------------------- rendered textures
# Every surface below is modelled as a height map with a colour and a "how metallic" value
# per pixel, then lit once by a lamp at the top left: diffuse light, a specular glint and
# darkening in the hollows. That is what gives the stone and bronze their pre-rendered look.

static var _tex := {}
const _N := 192
const _RIM := 13      # bronze frame width in the texture
const _PLATE := 26    # corner plate size
const _LIGHT := Vector3(-0.48, -0.62, 0.62)

## A surface being modelled: heights in pixels, colours, and 0 (stone) to 1 (polished metal).
class Surface:
	var w: int
	var h: int
	var height: PackedFloat32Array
	var colour: PackedColorArray
	var metal: PackedFloat32Array
	func _init(p_w: int, p_h: int) -> void:
		w = p_w
		h = p_h
		height.resize(w * h)
		colour.resize(w * h)
		metal.resize(w * h)
	func put(x: int, y: int, z: float, c: Color, m: float) -> void:
		var i := y * w + x
		height[i] = z
		colour[i] = c
		metal[i] = m
	## Height with the edges repeated (clamp) or wrapped inside the box x0..x1 (for the tiled middle).
	func z(x: int, y: int) -> float:
		return height[clampi(y, 0, h - 1) * w + clampi(x, 0, w - 1)]

## Lights a surface. `outline` paints the outermost pixel black, as a drawn edge.
static func _render(s: Surface, outline := true, wrap_from := -1, wrap_size := 0) -> Image:
	var img := Image.create(s.w, s.h, false, Image.FORMAT_RGBA8)
	var light := _LIGHT.normalized()
	var half := (light + Vector3(0, 0, 1)).normalized()
	var ring: Array[Vector2i] = [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(-2, -2),
		Vector2i(6, 0), Vector2i(-6, 0), Vector2i(0, 6), Vector2i(0, -6)]
	for y in s.h:
		for x in s.w:
			var i := y * s.w + x
			if s.colour[i].a <= 0.0:
				continue
			if outline and (x == 0 or y == 0 or x == s.w - 1 or y == s.h - 1):
				img.set_pixel(x, y, Color.BLACK)
				continue
			var here := s.height[i]
			var n := Vector3(s.z(x - 1, y) - s.z(x + 1, y), s.z(x, y - 1) - s.z(x, y + 1), 2.0).normalized()
			var diffuse := maxf(n.dot(light), 0.0)
			# Hollows are darker: how far the ground around stands above this spot.
			var above := 0.0
			for o in ring:
				above += maxf(s.z(x + o.x, y + o.y) - here, 0.0)
			var occlusion := clampf(1.0 - above / ring.size() * 0.22, 0.35, 1.0)
			# A soft shadow thrown down and to the right by anything taller up-light.
			var shade := 1.0
			for step in [2, 4, 6]:
				var up := s.z(x - step, y - step) - here
				if up > step * 0.9:
					shade = minf(shade, 0.62)
			var m := s.metal[i]
			var base := s.colour[i]
			var lit := base * (0.26 + 1.0 * diffuse) * occlusion * shade
			var glint := pow(maxf(n.dot(half), 0.0), lerpf(10.0, 46.0, m)) * lerpf(0.06, 0.85, m) * shade
			var shine := Color.WHITE.lerp(base.lightened(0.55), m)
			img.set_pixel(x, y, Color(minf(lit.r + shine.r * glint, 1.0), minf(lit.g + shine.g * glint, 1.0), minf(lit.b + shine.b * glint, 1.0), base.a))
	return img

static func _noises(noise_seed: int) -> Array[FastNoiseLite]:
	var rough := FastNoiseLite.new()
	rough.seed = noise_seed
	rough.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	rough.frequency = 0.03
	rough.fractal_octaves = 4
	var grain := FastNoiseLite.new()
	grain.seed = noise_seed + 1
	grain.noise_type = FastNoiseLite.TYPE_SIMPLEX
	grain.frequency = 0.16
	grain.fractal_octaves = 2
	var crack := FastNoiseLite.new()
	crack.seed = noise_seed + 2
	crack.noise_type = FastNoiseLite.TYPE_SIMPLEX
	crack.frequency = 0.02
	crack.fractal_octaves = 2
	return [rough, grain, crack]

## Three wrapping noise values at a pixel (broad mottling, grain, veins), each -1..1. Sampled on
## a torus so a texture `period` pixels across meets itself at the seam and can be tiled.
static func _wrapped(x: int, y: int, period: int, ns: Array[FastNoiseLite]) -> Vector3:
	var u := float(x) / period * TAU
	var v := float(y) / period * TAU
	var r := period / TAU
	var a := Vector3(cos(u) * r, sin(u) * r, cos(v) * r)
	var b := sin(v) * r
	return Vector3(ns[0].get_noise_3d(a.x + b, a.y, a.z - b), ns[1].get_noise_3d(a.x, a.y - b, a.z + b), ns[2].get_noise_3d(a.x - b, a.y + b, a.z))

## Rough-hewn stone: lumpy, pitted, with a few chiselled veins.
static func _put_stone(s: Surface, x: int, y: int, base: float, n: Vector3, dark: Color, light: Color) -> void:
	var z := base + n.x * 2.2 + n.y * 0.9
	var c := dark.lerp(light, clampf(n.x * 0.5 + 0.5 + n.y * 0.15, 0.0, 1.0))
	var k := absf(n.z)
	if k < 0.045:
		var deep := 1.0 - k / 0.045
		z -= 1.3 * deep
		c = c.darkened(0.2 * deep)
	s.put(x, y, z, c, 0.0)

## Cast bronze, tarnished: darker and greener in the hollows of the casting.
static func _bronze(n: Vector3) -> Color:
	var c := Color("8a6c38").lerp(Color("5d4a2a"), clampf(n.x * 0.5 + 0.5, 0.0, 1.0))
	var patina := clampf(-n.y * 1.6 - 0.25, 0.0, 0.55)
	return c.lerp(Color("3d4a3a"), patina)

## The frame's cross-section, from the outside edge inwards: a broad rounded moulding, a
## narrow groove, then a small bead next to the stone.
static func _moulding(e: float) -> float:
	if e < 8.5:
		return 3.0 + 5.0 * sin(PI * clampf(e / 8.5, 0.0, 1.0))
	if e < 10.0:
		return 2.2
	return 2.2 + 2.6 * sin(PI * clampf((e - 10.0) / 3.0, 0.0, 1.0))

## Carved dark stone set back inside a cast bronze frame, with a jewelled plate at each corner.
## Nine-sliced and tiled, so the frame and plates stay crisp at any panel size.
static func parchment_panel(margin := 13) -> StyleBoxTexture:
	if not _tex.has("panel"):
		_tex["panel"] = ImageTexture.create_from_image(_panel_image())
	var s := StyleBoxTexture.new()
	s.texture = _tex["panel"]
	s.set_texture_margin_all(_PLATE + 6)
	s.set_content_margin_all(margin + 7)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return s

static func _panel_image() -> Image:
	var ns := _noises(11)
	var s := Surface.new(_N, _N)
	var inner := _N - 2 * (_PLATE + 6)   # the tiled middle
	var mid := (_PLATE - 1) * 0.5
	for y in _N:
		for x in _N:
			var n := _wrapped(x, y, inner, ns)
			var edge := mini(mini(x, y), mini(_N - 1 - x, _N - 1 - y))
			if edge < _RIM:
				s.put(x, y, _moulding(edge) + n.y * 0.35, _bronze(n), 0.75)
			else:
				_put_stone(s, x, y, 0.0, n, Color("1e1a16"), Color("40372f"))
			# Corner plates: a raised square with chamfered sides and a domed red jewel.
			var px := x if x < _PLATE else (_N - 1 - x if x >= _N - _PLATE else -1)
			var py := y if y < _PLATE else (_N - 1 - y if y >= _N - _PLATE else -1)
			if px < 0 or py < 0:
				continue
			var pe := mini(mini(px, py), mini(_PLATE - 1 - px, _PLATE - 1 - py))
			var z := 9.0 + minf(pe, 3.0) * 1.1 + n.y * 0.3
			var c := _bronze(n).lightened(0.06)
			var metal := 0.8
			var r := Vector2(px - mid, py - mid).length()
			if r <= 7.0:
				z -= 1.6 * sin(PI * clampf((7.0 - r) / 1.6, 0.0, 1.0))   # a seat cut for the jewel
			if r <= 5.4:
				z += sqrt(maxf(5.4 * 5.4 - r * r, 0.0)) * 0.95
				c = Color("a3170f")
				metal = 1.0
			s.put(x, y, z, c, metal)
	return _render(s)

## A stone slab button face. `state` is "normal", "hover", "pressed" or "disabled".
static func slab(state: String, margin := 6) -> StyleBoxTexture:
	var key := "slab_" + state
	if not _tex.has(key):
		_tex[key] = ImageTexture.create_from_image(_slab_image(state))
	var s := StyleBoxTexture.new()
	s.texture = _tex[key]
	s.set_texture_margin_all(7)
	s.set_content_margin_all(margin + 1)
	s.content_margin_left = margin + 6
	s.content_margin_right = margin + 6
	return s

static func _slab_image(state: String) -> Image:
	var w := 160
	var h := 48
	var ns := _noises(31)
	var dark := Color("3a332d")
	var light := Color("5e5449")
	match state:
		"hover":
			dark = Color("4c443b")
			light = Color("7d7163")
		"pressed":
			dark = Color("5a110b")
			light = Color("8f2018")
		"disabled":
			dark = Color("211e1b")
			light = Color("38332e")
	var sunk := state == "pressed"
	var s := Surface.new(w, h)
	for y in h:
		for x in w:
			var n := _wrapped(x, y, 256, ns)
			var e := mini(mini(x, y), mini(w - 1 - x, h - 1 - y))
			if e < 2:
				s.put(x, y, 3.0, _bronze(n).darkened(0.25 if state == "disabled" else 0.0), 0.7)   # a thin bronze lip
				continue
			# A chamfered block standing proud of its bed, or pushed into it when pressed.
			var ramp := clampf((e - 2) / 4.0, 0.0, 1.0)
			# Smoother than the wall behind it, and unveined, so the lettering stays easy to read.
			_put_stone(s, x, y, (1.0 - ramp) * 3.5 if sunk else ramp * 4.5, Vector3(n.x * 0.35, n.y * 0.5, 1.0), dark, light)
	return _render(s)

static func _recess_image() -> Image:
	var w := 48
	var ns := _noises(51)
	var s := Surface.new(w, w)
	for y in w:
		for x in w:
			var n := _wrapped(x, y, 64, ns)
			var e := mini(mini(x, y), mini(w - 1 - x, w - 1 - y))
			if e < 4:
				s.put(x, y, 4.0 + 2.0 * sin(PI * e / 4.0), _bronze(n), 0.75)
			else:
				s.put(x, y, maxf(4.0 - (e - 4) * 2.0, 0.0), Color("0b0a09"), 0.0)
	return _render(s)

static var _seal_tex: ImageTexture

## A gold coin for the treasury: a raised rim around a crowned boss.
static func wax_seal() -> Texture2D:
	if _seal_tex == null:
		var n := 44
		var s := Surface.new(n, n)
		var c := Vector2(n - 1, n - 1) * 0.5
		var ns := _noises(71)
		for y in n:
			for x in n:
				var p := Vector2(x, y) - c
				var r := p.length()
				if r > 20.5:
					s.put(x, y, 0.0, Color(0, 0, 0, 0), 0.0)
					continue
				var z := 3.0 + 2.5 * sin(PI * clampf((20.5 - r) / 4.5, 0.0, 1.0))   # the rim
				if r < 16.0:
					z = 3.0
				# A little crown: three points over a band.
				if absf(p.x) < 9.0 and p.y > 2.0 and p.y < 7.0:
					z += 1.8
				elif absf(p.x) < 9.0 and p.y <= 2.0 and p.y > -7.0 + absf(fposmod(p.x + 9.0, 6.0) - 3.0) * 2.6:
					z += 1.8
				var gold := Color("c89a2e").lerp(Color("8f6a1c"), clampf(ns[1].get_noise_2d(x * 3.0, y * 3.0) * 0.5 + 0.5, 0.0, 1.0))
				s.put(x, y, z, Color.BLACK if r > 19.6 else gold, 1.0)
		_seal_tex = ImageTexture.create_from_image(_render(s, false))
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

## A domed bronze knob for sliders, with a red jewel when hot.
static func _knob_icon(hot: bool) -> Texture2D:
	var key := "knob%s" % hot
	if not _icons.has(key):
		var n := 20
		var s := Surface.new(n, n)
		var c := Vector2(n - 1, n - 1) * 0.5
		for y in n:
			for x in n:
				var r := Vector2(x, y).distance_to(c)
				if r > 9.5:
					s.put(x, y, 0.0, Color(0, 0, 0, 0), 0.0)
				elif r > 8.6:
					s.put(x, y, 0.0, Color.BLACK, 0.0)
				elif r > 4.0:
					s.put(x, y, sqrt(maxf(81.0 - r * r, 0.0)) * 0.5, Color("8a6c38"), 0.8)
				else:
					s.put(x, y, 3.6 + sqrt(maxf(16.0 - r * r, 0.0)) * 0.8, Color("d0281c") if hot else Color("7a120c"), 1.0)
		_icons[key] = ImageTexture.create_from_image(_render(s, false))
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
