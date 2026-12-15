class_name UITheme
## The interface look: dark carved-wood panels with gold trim, bevelled buttons,
## parchment-coloured text. Built in code so there are no theme files to manage.

const GOLD := Color("d9b25f")
const GOLD_DIM := Color("8a6d36")
const INK := Color("f3e7c9")
const INK_DIM := Color("b9a98a")
const WOOD := Color("231a12")
const WOOD_LIGHT := Color("3a2b1d")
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
	t.set_stylebox("panel", "PanelContainer", box(Color(WOOD, 0.96), GOLD_DIM, 2, 6, 6, 10))
	t.set_stylebox("panel", "Panel", box(Color(WOOD, 0.96), GOLD_DIM, 2, 6, 6, 10))

	t.set_stylebox("normal", "Button", bevel(WOOD_LIGHT, Color("6b5233"), Color("0d0905")))
	t.set_stylebox("hover", "Button", bevel(Color("4a3825"), GOLD, Color("0d0905")))
	t.set_stylebox("pressed", "Button", bevel(Color("5b4322"), GOLD, Color("0d0905")))
	t.set_stylebox("hover_pressed", "Button", bevel(Color("6b5028"), GOLD, Color("0d0905")))
	t.set_stylebox("disabled", "Button", bevel(Color("1c1610"), Color("3a2e20"), Color("0d0905")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", Color("fff6dc"))
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_hover_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color("6e6250"))

	t.set_stylebox("panel", "TooltipPanel", box(Color("1a130d", 0.97), GOLD, 1, 4, 4, 8))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", 14)

	t.set_stylebox("slider", "HSlider", box(Color("120d08"), GOLD_DIM, 1, 3, 0, 3))
	t.set_stylebox("grabber_area", "HSlider", box(GOLD_DIM, GOLD_DIM, 0, 3, 0, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(GOLD, GOLD, 0, 3, 0, 3))
	t.set_stylebox("separator", "HSeparator", box(GOLD_DIM, GOLD_DIM, 0, 0, 0, 0))
	t.set_constant("separation", "HSeparator", 10)
	return t
