class_name UITheme
## The interface look: riveted dark iron with silver filigree and gold trim, glowing
## crystal readouts, parchment-coloured text. Built in code so there are no theme files.

const GOLD := Color("f2c14e")
const GOLD_DIM := Color("8f9ab0")      # silver trim
const SILVER := Color("c9d2e3")
const CRYSTAL := Color("5fdcff")
const INK := Color("f6ecd2")
const INK_DIM := Color("b8b4a6")
const WOOD := Color("161b26")          # dark blued iron
const WOOD_LIGHT := Color("283043")
const GOOD := Color("9ae6b4")
const BAD := Color("fc8181")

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

## A button face: lighter top edge and darker bottom edge read as a bevel.
static func bevel(bg: Color, top: Color, bottom: Color, margin := 6) -> StyleBoxFlat:
	var s := box(bg, top, 2, 3, 0, margin)
	s.border_width_bottom = 3
	s.border_color = top
	s.expand_margin_bottom = 0
	s.border_blend = true
	s.bg_color = bg
	# StyleBoxFlat has one border colour; fake the darker bottom with a shadow offset.
	s.shadow_color = bottom
	s.shadow_size = 1
	s.shadow_offset = Vector2(0, 2)
	return s

static var _iron_tex: ImageTexture

## A riveted iron plate: dark blued metal, a silver rim with an inner gold line,
## rivets in the corners and a little filigree curl beside each one. Nine-sliced.
static func iron_panel(margin := 12) -> StyleBoxTexture:
	if _iron_tex == null:
		var n := 48
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var c := WOOD.lerp(Color("222a3a"), float(y) / n * 0.8)
				var edge := mini(mini(x, y), mini(n - 1 - x, n - 1 - y))
				if edge <= 1:
					c = SILVER.darkened(0.15 if edge == 0 else 0.0)
				elif edge == 2:
					c = Color("4a5368")
				elif edge == 4:
					c = Color(GOLD, 0.85)
				img.set_pixel(x, y, c)
		for corner: Vector2i in [Vector2i(8, 8), Vector2i(n - 9, 8), Vector2i(8, n - 9), Vector2i(n - 9, n - 9)]:
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var d := Vector2(dx, dy).length()
					if d <= 2.2:
						img.set_pixel(corner.x + dx, corner.y + dy, SILVER.lightened(0.3) if dx + dy < 0 else Color("6c768c"))
			# filigree: a short silver curl running along each edge from the rivet
			var sx := 1 if corner.x < n / 2 else -1
			var sy := 1 if corner.y < n / 2 else -1
			for i in range(3, 9):
				img.set_pixel(corner.x + sx * i, corner.y - sy * int(1.5 * sin(i * 0.9)), Color(SILVER, 0.7))
				img.set_pixel(corner.x - sx * int(1.5 * sin(i * 0.9)), corner.y + sy * i, Color(SILVER, 0.7))
		_iron_tex = ImageTexture.create_from_image(img)
	var s := StyleBoxTexture.new()
	s.texture = _iron_tex
	s.set_texture_margin_all(14)
	s.set_content_margin_all(margin)
	return s

## A glowing crystal readout, for the treasury and portraits.
static func crystal_box(margin := 6) -> StyleBoxFlat:
	var s := box(Color("071b2a"), CRYSTAL.darkened(0.15), 2, 6, 0, margin)
	s.shadow_color = Color(CRYSTAL, 0.35)
	s.shadow_size = 6
	return s

static func title_font(size_px := 18) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.variation_embolden = 0.9
	f.spacing_glyph = 1
	return f

static func make() -> Theme:
	var t := Theme.new()
	t.default_font_size = 15
	t.set_color("font_color", "Label", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_stylebox("panel", "PanelContainer", iron_panel())
	t.set_stylebox("panel", "Panel", iron_panel())

	t.set_stylebox("normal", "Button", bevel(WOOD_LIGHT, Color("7d879c"), Color("07090e")))
	t.set_stylebox("hover", "Button", bevel(Color("36405a"), GOLD, Color("07090e")))
	t.set_stylebox("pressed", "Button", bevel(Color("1f3f66"), CRYSTAL, Color("07090e")))
	t.set_stylebox("hover_pressed", "Button", bevel(Color("265080"), CRYSTAL, Color("07090e")))
	t.set_stylebox("disabled", "Button", bevel(Color("141821"), Color("2e3445"), Color("07090e")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", Color("fff6dc"))
	t.set_color("font_pressed_color", "Button", Color("e6fbff"))
	t.set_color("font_hover_pressed_color", "Button", Color("e6fbff"))
	t.set_color("font_disabled_color", "Button", Color("5e6472"))

	t.set_stylebox("panel", "TooltipPanel", box(Color("10141d", 0.97), SILVER, 1, 4, 4, 8))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", 14)

	t.set_stylebox("slider", "HSlider", box(Color("071b2a"), GOLD_DIM, 1, 3, 0, 3))
	t.set_stylebox("grabber_area", "HSlider", box(GOLD_DIM, GOLD_DIM, 0, 3, 0, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(GOLD, GOLD, 0, 3, 0, 3))
	t.set_stylebox("separator", "HSeparator", box(GOLD_DIM, GOLD_DIM, 0, 0, 0, 0))
	t.set_constant("separation", "HSeparator", 10)
	return t
