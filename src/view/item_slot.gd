class_name ItemSlot
extends Control
## One square of a hero's pack: an iron-framed slot with a small drawn picture of what's in
## it (a weapon by type, a gear piece by family, a potion, a seal, coins), tinted by tier and
## edged by rarity. Weapons show their wear along the bottom. Draws only; InventoryPanel
## decides what goes where.

signal picked(slot: ItemSlot)

const TIER_METAL := {"iron": "8b857d", "steel": "9fb4c8", "silver": "eef1f5", "keen": "b9d08a", "legendary": "f0b13c"}
const RARITY_EDGE := {"common": "5d5750", "rare": "3f7fc0", "legendary": "e0862a", "promo": "a85cc0"}
const TOME_COVER := {"anima": "a8321e", "light": "d9b54a", "dark": "5a3a8a"}
const WOOD := Color("7a5230")
const CLOTH := Color("8a6a4a")

## What the slot holds: an item key, "potion", "gold", or "" for nothing.
var item := ""
## The faint picture an empty slot shows: a weapon type, a gear family, "pack" or "".
var ghost := ""
## 0..1 wear left for a weapon, or -1 for no bar.
var wear := -1.0
var count := 0           # a number in the corner (gold), 0 for none
var selected := false:
	set(v):
		selected = v
		queue_redraw()

func _init(px := 76) -> void:
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE

func _ready() -> void:
	mouse_entered.connect(func(): picked.emit(self))

func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
		picked.emit(self)
		accept_event()

func fill(p_item: String, p_wear := -1.0, p_count := 0) -> void:
	item = p_item
	wear = p_wear
	count = p_count
	queue_redraw()

## The picture for an item: a weapon's type, a gear piece's family, or the kind itself.
static func glyph_of(key: String) -> String:
	if Defs.WEAPONS.has(key):
		return String(Defs.WEAPONS[key]["type"])
	if Defs.GEAR.has(key):
		return String(Defs.GEAR[key]["family"])
	if Defs.PROMO_ITEMS.has(key):
		return "seal"
	return key

static func tier_of(key: String) -> String:
	var d: Dictionary = Defs.WEAPONS.get(key, Defs.GEAR.get(key, {}))
	return String(d.get("tier", ""))

func _p(x: float, y: float) -> Vector2:
	return Vector2(x, y) * size

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	# A cell cut into the stone: black at the lip, shadowed along the top and left.
	draw_rect(r, Color("050404"))
	draw_rect(r.grow(-3), Color("1a1715"))
	draw_rect(Rect2(3, 3, size.x - 6, 4), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(3, 3, 4, size.y - 6), Color(0, 0, 0, 0.45))
	var edge := Color(RARITY_EDGE["common"])
	if item != "" and item != "potion" and item != "gold":
		edge = Color(String(RARITY_EDGE.get(World.item_rarity(item), RARITY_EDGE["common"])))
	if selected:
		edge = UITheme.GILT
	draw_rect(r.grow(-1.5), edge, false, 3.0)
	if item == "":
		if ghost != "":
			_ghosting = true
			_glyph(ghost, Color.WHITE, Color.WHITE, Color.WHITE)
			_ghosting = false
		return
	var metal := Color(String(TIER_METAL.get(tier_of(item), "cfc6b4")))
	var g := glyph_of(item)
	var accent := Color(String(TOME_COVER.get(g, "7a120c")))
	if Defs.LEGENDARY_GEAR.has(item):
		accent = Color(String(Defs.LEGENDARY_GEAR[item]["color"]))
	_glyph(g, metal, accent, WOOD)
	if wear >= 0.0:
		var bar := Rect2(_p(0.12, 0.88), _p(0.76, 0.05))
		draw_rect(bar, Color("0d0c0b"))
		var col := UITheme.BAD if wear < 0.2 else (Color("c9a13a") if wear < 0.5 else Color("5fa04a"))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(wear, 0.0, 1.0), bar.size.y)), col)
	if count > 0:
		var f := get_theme_default_font()
		var s := str(count)
		var fs := 15
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(f, Vector2(size.x - w - 7, size.y - 8), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color.BLACK)
		draw_string(f, Vector2(size.x - w - 7, size.y - 8), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.GILT)

var _ghosting := false

## The colour to draw with: the one asked for, or a faint wash for an empty slot's picture.
func _g(c: Color) -> Color:
	return Color(1, 1, 1, 0.05) if _ghosting else c

func _poly(pts: Array, c: Color) -> void:
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		out.append(p * size)
	draw_colored_polygon(out, _g(c))

func _line(a: Vector2, b: Vector2, c: Color, w: float) -> void:
	draw_line(a * size, b * size, _g(c), w * size.x, true)

func _dot(at: Vector2, rad: float, c: Color) -> void:
	draw_circle(at * size, rad * size.x, _g(c))

func _glyph(g: String, metal: Color, accent: Color, wood: Color) -> void:
	var dark := metal.darkened(0.35)
	match g:
		"sword":
			_line(Vector2(0.34, 0.66), Vector2(0.8, 0.2), metal, 0.085)
			_line(Vector2(0.36, 0.64), Vector2(0.78, 0.22), dark, 0.02)
			_line(Vector2(0.24, 0.56), Vector2(0.44, 0.76), accent, 0.06)
			_line(Vector2(0.2, 0.8), Vector2(0.33, 0.67), wood, 0.06)
			_dot(Vector2(0.19, 0.81), 0.045, accent)
		"lance":
			_line(Vector2(0.16, 0.84), Vector2(0.7, 0.3), wood, 0.05)
			_poly([Vector2(0.86, 0.14), Vector2(0.74, 0.38), Vector2(0.62, 0.26)], metal)
			_line(Vector2(0.56, 0.36), Vector2(0.64, 0.44), accent, 0.05)
		"axe":
			_line(Vector2(0.26, 0.86), Vector2(0.66, 0.16), wood, 0.06)
			_poly([Vector2(0.5, 0.42), Vector2(0.62, 0.2), Vector2(0.86, 0.22), Vector2(0.9, 0.5), Vector2(0.72, 0.6)], metal)
			_poly([Vector2(0.78, 0.26), Vector2(0.86, 0.22), Vector2(0.9, 0.5), Vector2(0.8, 0.54)], dark)
		"bow":
			draw_arc(_p(0.36, 0.5), 0.36 * size.x, -1.15, 1.15, 20, _g(wood), 0.06 * size.x, true)
			_line(Vector2(0.51, 0.17), Vector2(0.51, 0.83), Color("d8d0c0"), 0.015)
			_line(Vector2(0.2, 0.5), Vector2(0.82, 0.5), wood.lightened(0.2), 0.03)
			_poly([Vector2(0.9, 0.5), Vector2(0.78, 0.43), Vector2(0.78, 0.57)], metal)
		"anima", "light", "dark":
			_poly([Vector2(0.22, 0.2), Vector2(0.78, 0.2), Vector2(0.78, 0.8), Vector2(0.22, 0.8)], accent)
			_poly([Vector2(0.22, 0.2), Vector2(0.3, 0.2), Vector2(0.3, 0.8), Vector2(0.22, 0.8)], accent.darkened(0.4))
			_poly([Vector2(0.74, 0.24), Vector2(0.8, 0.24), Vector2(0.8, 0.84), Vector2(0.28, 0.84), Vector2(0.28, 0.8), Vector2(0.74, 0.8)], Color("e9dcbc"))
			_dot(Vector2(0.54, 0.48), 0.11, metal)
			_dot(Vector2(0.54, 0.48), 0.06, accent.darkened(0.2))
		"staff":
			_line(Vector2(0.5, 0.9), Vector2(0.5, 0.34), wood, 0.055)
			_dot(Vector2(0.5, 0.24), 0.13, metal)
			_dot(Vector2(0.5, 0.24), 0.075, Color("8fd8c8"))
			_line(Vector2(0.4, 0.38), Vector2(0.6, 0.38), accent, 0.04)
		"armor":
			_poly([Vector2(0.24, 0.2), Vector2(0.4, 0.16), Vector2(0.5, 0.24), Vector2(0.6, 0.16), Vector2(0.76, 0.2), Vector2(0.8, 0.44), Vector2(0.7, 0.5), Vector2(0.7, 0.84), Vector2(0.3, 0.84), Vector2(0.3, 0.5), Vector2(0.2, 0.44)], metal)
			_line(Vector2(0.5, 0.26), Vector2(0.5, 0.84), dark, 0.025)
			_line(Vector2(0.3, 0.68), Vector2(0.7, 0.68), dark, 0.025)
		"garb":
			_poly([Vector2(0.14, 0.3), Vector2(0.38, 0.16), Vector2(0.5, 0.26), Vector2(0.62, 0.16), Vector2(0.86, 0.3), Vector2(0.78, 0.46), Vector2(0.68, 0.4), Vector2(0.7, 0.84), Vector2(0.3, 0.84), Vector2(0.32, 0.4), Vector2(0.22, 0.46)], CLOTH.lerp(metal, 0.35))
			_line(Vector2(0.3, 0.62), Vector2(0.7, 0.62), wood.darkened(0.2), 0.045)
			_dot(Vector2(0.5, 0.62), 0.04, metal)
		"robe":
			_poly([Vector2(0.12, 0.44), Vector2(0.38, 0.14), Vector2(0.62, 0.14), Vector2(0.88, 0.44), Vector2(0.76, 0.52), Vector2(0.66, 0.4), Vector2(0.78, 0.88), Vector2(0.22, 0.88), Vector2(0.34, 0.4), Vector2(0.24, 0.52)], accent.lerp(CLOTH, 0.5))
			_line(Vector2(0.5, 0.2), Vector2(0.5, 0.88), metal, 0.04)
			_poly([Vector2(0.4, 0.14), Vector2(0.6, 0.14), Vector2(0.5, 0.3)], Color("1b1917"))
		"helm":
			draw_arc(_p(0.5, 0.5), 0.28 * size.x, PI, TAU, 20, _g(metal), 0.01, true)
			var dome := PackedVector2Array()
			for i in 21:
				var a := PI + PI * i / 20.0
				dome.append(_p(0.5, 0.5) + Vector2(cos(a), sin(a)) * 0.3 * size.x)
			draw_colored_polygon(dome, _g(metal))
			_poly([Vector2(0.2, 0.5), Vector2(0.8, 0.5), Vector2(0.8, 0.8), Vector2(0.62, 0.8), Vector2(0.56, 0.62), Vector2(0.44, 0.62), Vector2(0.38, 0.8), Vector2(0.2, 0.8)], metal)
			_line(Vector2(0.26, 0.54), Vector2(0.74, 0.54), dark, 0.035)
			_line(Vector2(0.5, 0.2), Vector2(0.5, 0.5), dark, 0.03)
		"hood":
			_poly([Vector2(0.5, 0.12), Vector2(0.76, 0.34), Vector2(0.84, 0.84), Vector2(0.16, 0.84), Vector2(0.24, 0.34)], CLOTH.lerp(metal, 0.3))
			_poly([Vector2(0.5, 0.3), Vector2(0.66, 0.46), Vector2(0.64, 0.72), Vector2(0.36, 0.72), Vector2(0.34, 0.46)], Color("1b1917"))
		"shield":
			_poly([Vector2(0.2, 0.18), Vector2(0.8, 0.18), Vector2(0.8, 0.52), Vector2(0.5, 0.88), Vector2(0.2, 0.52)], metal)
			_poly([Vector2(0.28, 0.25), Vector2(0.72, 0.25), Vector2(0.72, 0.5), Vector2(0.5, 0.77), Vector2(0.28, 0.5)], accent)
			_line(Vector2(0.5, 0.25), Vector2(0.5, 0.77), metal, 0.04)
			_line(Vector2(0.28, 0.44), Vector2(0.72, 0.44), metal, 0.04)
		"quiver":
			_poly([Vector2(0.3, 0.36), Vector2(0.6, 0.3), Vector2(0.7, 0.84), Vector2(0.44, 0.9)], wood)
			_line(Vector2(0.3, 0.42), Vector2(0.62, 0.36), metal, 0.04)
			for i in 3:
				var x := 0.36 + i * 0.09
				_line(Vector2(x, 0.34 - i * 0.015), Vector2(x - 0.04, 0.14), Color("d8d0c0"), 0.02)
				_poly([Vector2(x - 0.09, 0.2), Vector2(x - 0.04, 0.08), Vector2(x + 0.02, 0.19)], accent)
		"barding":
			# A horse's faceplate (a chanfron), seen from the front.
			_poly([Vector2(0.3, 0.14), Vector2(0.4, 0.26), Vector2(0.6, 0.26), Vector2(0.7, 0.14), Vector2(0.72, 0.46), Vector2(0.6, 0.88), Vector2(0.4, 0.88), Vector2(0.28, 0.46)], metal)
			_dot(Vector2(0.38, 0.44), 0.05, Color("1b1917"))
			_dot(Vector2(0.62, 0.44), 0.05, Color("1b1917"))
			_line(Vector2(0.5, 0.3), Vector2(0.5, 0.84), dark, 0.03)
			_dot(Vector2(0.5, 0.3), 0.045, accent)
		"scarves":
			for i in 2:
				var pts := PackedVector2Array()
				for j in 13:
					var t := j / 12.0
					pts.append(_p(0.14 + t * 0.72, 0.36 + i * 0.26 + sin(t * TAU + i * 1.6) * 0.1))
				draw_polyline(pts, _g(accent.lerp(metal, 0.5 * i)), 0.09 * size.x, true)
		"seal":
			_poly([Vector2(0.36, 0.5), Vector2(0.3, 0.9), Vector2(0.42, 0.8), Vector2(0.5, 0.92), Vector2(0.52, 0.5)], Color("3f5a9a"))
			_dot(Vector2(0.5, 0.42), 0.27, Color("a85cc0"))
			_dot(Vector2(0.5, 0.42), 0.19, Color("7a2a8a"))
			var star := PackedVector2Array()
			for i in 10:
				var a := -PI / 2.0 + i * PI / 5.0
				star.append(_p(0.5, 0.42) + Vector2(cos(a), sin(a)) * (0.15 if i % 2 == 0 else 0.065) * size.x)
			draw_colored_polygon(star, _g(UITheme.GILT))
		"potion":
			_poly([Vector2(0.43, 0.2), Vector2(0.57, 0.2), Vector2(0.57, 0.42), Vector2(0.43, 0.42)], Color("b9c9c9"))
			_dot(Vector2(0.5, 0.62), 0.22, Color("b9c9c9"))
			_dot(Vector2(0.5, 0.62), 0.18, Color("b3261a"))
			_poly([Vector2(0.33, 0.56), Vector2(0.67, 0.56), Vector2(0.64, 0.5), Vector2(0.36, 0.5)], Color("b9c9c9"))
			_dot(Vector2(0.43, 0.66), 0.04, Color("e88a7a"))
			_poly([Vector2(0.41, 0.12), Vector2(0.59, 0.12), Vector2(0.57, 0.22), Vector2(0.43, 0.22)], wood)
		"gold":
			for c: Vector2 in [Vector2(0.36, 0.66), Vector2(0.62, 0.68), Vector2(0.48, 0.46)]:
				_dot(c, 0.17, Color("8a5a00"))
				_dot(c + Vector2(0, -0.02), 0.15, Color("e7c67a"))
				_dot(c + Vector2(0, -0.02), 0.09, Color("c9a13a"))
		"pack":
			_poly([Vector2(0.26, 0.34), Vector2(0.74, 0.34), Vector2(0.8, 0.84), Vector2(0.2, 0.84)], metal)
			_poly([Vector2(0.24, 0.3), Vector2(0.76, 0.3), Vector2(0.74, 0.52), Vector2(0.26, 0.52)], accent)
			draw_arc(_p(0.5, 0.3), 0.14 * size.x, PI, TAU, 12, _g(metal), 0.04 * size.x, true)
		_:
			_dot(Vector2(0.5, 0.5), 0.2, metal)
