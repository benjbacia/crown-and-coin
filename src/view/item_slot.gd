class_name ItemSlot
extends Control
## One square of a hero's pack: a cell cut into the stone with a small rendered picture of what's in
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
## The item as it looks on the hero who owns it (from Icons.item_icon), when there is one.
## Without it the slot draws its own plain picture of the item's kind.
var picture: Texture2D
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

func fill(p_item: String, p_wear := -1.0, p_count := 0, p_picture: Texture2D = null) -> void:
	item = p_item
	picture = p_picture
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

func _draw() -> void:
	var edge := Color(RARITY_EDGE["common"])
	if item != "" and item != "potion" and item != "gold":
		edge = Color(String(RARITY_EDGE.get(World.item_rarity(item), RARITY_EDGE["common"])))
	if selected:
		edge = UITheme.GILT
	var px := int(size.x)
	draw_texture_rect(cell(edge, px), Rect2(Vector2.ZERO, size), false)
	if item == "":
		if ghost != "":
			draw_texture_rect(icon(ghost, Color("8a8580"), Color("8a8580"), px), Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, 0.16))
		return
	var metal := Color(String(TIER_METAL.get(tier_of(item), "cfc6b4")))
	var g := glyph_of(item)
	var accent := Color(String(TOME_COVER.get(g, "7a120c")))
	if Defs.LEGENDARY_GEAR.has(item):
		accent = Color(String(Defs.LEGENDARY_GEAR[item]["color"]))
	if picture != null:
		# A soft shadow on the cell floor, then the piece itself, rendered from the hero's own model.
		var inset := Rect2(Vector2(4, 4), size - Vector2(8, 8))
		draw_texture_rect(picture, Rect2(inset.position + Vector2(3, 3), inset.size), false, Color(0, 0, 0, 0.45))
		draw_texture_rect(picture, inset, false)
	else:
		draw_texture_rect(icon(g, metal, accent, px), Rect2(Vector2.ZERO, size), false)
	if wear >= 0.0:
		var bar := Rect2(Vector2(0.14, 0.86) * size, Vector2(0.72, 0.05) * size)
		draw_rect(bar.grow(1), Color.BLACK)
		var col := Color("c0261a") if wear < 0.2 else (Color("c9a13a") if wear < 0.5 else Color("5fa04a"))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(wear, 0.0, 1.0), bar.size.y)), col)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(wear, 0.0, 1.0), 1)), col.lightened(0.4))
	if count > 0:
		var f := get_theme_default_font()
		var s := str(count)
		var fs := 15
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(f, Vector2(size.x - w - 7, size.y - 8), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color.BLACK)
		draw_string(f, Vector2(size.x - w - 7, size.y - 8), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.GILT)

# ---------------------------------------------------------------- rendered pictures
# Each picture is built from a few solid shapes (rods, plates, domes) laid into a height map,
# then lit by UITheme's lamp, so items look like small rendered objects with highlights and
# shadows, the same as the stone and bronze around them. Pictures are made once and kept.

static var _cache := {}
static var _s: UITheme.Surface
static var _px := 76.0
static var _shape := 0                      # which shape is being laid: later shapes sit on earlier ones
static var _stamp: PackedInt32Array
static var _under: PackedFloat32Array
static var _metal_now := Color.WHITE

## A cell cut into the stone, rimmed with a thin band of metal in the rarity's colour.
static func cell(edge: Color, px: int) -> Texture2D:
	var key := "cell:%s:%d" % [edge.to_html(false), px]
	if not _cache.has(key):
		var s := UITheme.Surface.new(px, px)
		var noise := FastNoiseLite.new()
		noise.seed = 5
		noise.frequency = 0.09
		for y in px:
			for x in px:
				var e := mini(mini(x, y), mini(px - 1 - x, px - 1 - y))
				if e < 4:
					s.put(x, y, 5.0 + 1.6 * sin(PI * e / 4.0), edge.darkened(0.15), 0.85)
				else:
					# the walls slope down to a rough floor
					var n := noise.get_noise_2d(x, y)
					s.put(x, y, maxf(5.0 - (e - 4) * 1.7, 0.0) + n * 0.5, Color("1c1916").lerp(Color("2b2622"), n * 0.5 + 0.5), 0.0)
		_cache[key] = ImageTexture.create_from_image(UITheme._render(s))
	return _cache[key]

## A small domed stud in a tier's metal.
static func stud(metal: Color) -> Texture2D:
	var key := "stud:" + metal.to_html(false)
	if not _cache.has(key):
		var n := 13
		var s := UITheme.Surface.new(n, n)
		for y in n:
			for x in n:
				var r := Vector2(x - 6, y - 6).length()
				if r > 6.2:
					s.put(x, y, 0.0, Color(0, 0, 0, 0), 0.0)
				elif r > 5.0:
					s.put(x, y, 0.0, Color.BLACK, 0.0)
				else:
					s.put(x, y, sqrt(25.0 - r * r) * 0.8, metal.darkened(0.15), 1.0)
		_cache[key] = ImageTexture.create_from_image(UITheme._render(s, false))
	return _cache[key]

## The lit picture of an item kind in its metal and accent colours.
static func icon(g: String, metal: Color, accent: Color, px: int) -> Texture2D:
	var key := "icon:%s:%s:%s:%d" % [g, metal.to_html(false), accent.to_html(false), px]
	if not _cache.has(key):
		_s = UITheme.Surface.new(px, px)
		for i in px * px:
			_s.colour[i] = Color(0, 0, 0, 0)
		_px = float(px)
		_shape = 0
		_stamp = PackedInt32Array()
		_stamp.resize(px * px)
		_under = PackedFloat32Array()
		_under.resize(px * px)
		_metal_now = metal
		# Bright metals are toned down a little so the lamp has room to put a highlight on them.
		_metal_now = metal.darkened(0.2)
		_glyph(g, _metal_now, accent, WOOD)
		var img := UITheme._render(_s, false)
		_shadow(img)
		_cache[key] = ImageTexture.create_from_image(img)
		_s = null
	return _cache[key]

## A soft dark shadow under the object, down and to the right, onto the cell floor.
static func _shadow(img: Image) -> void:
	var w := img.get_width()
	var src := img.duplicate() as Image
	for y in w:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			var cover := 0.0
			for o: Vector2i in [Vector2i(2, 2), Vector2i(3, 3), Vector2i(4, 4), Vector2i(3, 5), Vector2i(5, 3)]:
				var sx := x - o.x
				var sy := y - o.y
				if sx >= 0 and sy >= 0 and src.get_pixel(sx, sy).a > 0.0:
					cover += 0.2
			if cover > 0.0:
				img.set_pixel(x, y, Color(0, 0, 0, cover * 0.7))

## How shiny a colour should be: the item's metal is polished, wood and cloth are dull.
static func _shine(c: Color) -> float:
	if c.is_equal_approx(_metal_now) or c.is_equal_approx(_metal_now.darkened(0.35)):
		return 0.9
	if c.is_equal_approx(WOOD) or c.is_equal_approx(CLOTH):
		return 0.08
	return 0.45

static func _lay(x: int, y: int, z: float, c: Color) -> void:
	if x < 0 or y < 0 or x >= _s.w or y >= _s.h:
		return
	var i := y * _s.w + x
	# A new shape rests on whatever is already there, so a star sits on its seal and keeps the
	# seal's curve; within one shape (the pieces of an arc) the tallest piece wins.
	if _stamp[i] != _shape:
		_stamp[i] = _shape
		_under[i] = _s.height[i] if _s.colour[i].a > 0.0 else 0.0
	elif _s.height[i] >= _under[i] + z:
		return
	_s.put(x, y, _under[i] + z, c, _shine(c))

## A flat plate with chamfered edges.
static func _poly(pts: Array, c: Color) -> void:
	_shape += 1
	var poly := PackedVector2Array()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector2 in pts:
		poly.append(p * _px)
		lo = lo.min(p * _px)
		hi = hi.max(p * _px)
	for y in range(int(lo.y), int(hi.y) + 2):
		for x in range(int(lo.x), int(hi.x) + 2):
			var q := Vector2(x + 0.5, y + 0.5)
			if not Geometry2D.is_point_in_polygon(q, poly):
				continue
			var d := INF
			for i in poly.size():
				d = minf(d, q.distance_to(Geometry2D.get_closest_point_to_segment(q, poly[i], poly[(i + 1) % poly.size()])))
			_lay(x, y, 0.8 + minf(d, 3.0) * 0.9, c)

## A round rod between two points; `w` is its width as a share of the picture.
static func _line(a: Vector2, b: Vector2, c: Color, w: float, same_shape := false) -> void:
	if not same_shape:
		_shape += 1
	var r := maxf(w * _px * 0.5, 0.8)
	var pa := a * _px
	var pb := b * _px
	var lo := pa.min(pb) - Vector2(r, r)
	var hi := pa.max(pb) + Vector2(r, r)
	for y in range(int(lo.y), int(hi.y) + 2):
		for x in range(int(lo.x), int(hi.x) + 2):
			var q := Vector2(x + 0.5, y + 0.5)
			var d := q.distance_to(Geometry2D.get_closest_point_to_segment(q, pa, pb))
			if d <= r:
				_lay(x, y, 0.8 + sqrt(r * r - d * d) * 0.9, c)

## A dome.
static func _dot(at: Vector2, rad: float, c: Color) -> void:
	_shape += 1
	var r := rad * _px
	var p := at * _px
	for y in range(int(p.y - r), int(p.y + r) + 2):
		for x in range(int(p.x - r), int(p.x + r) + 2):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(p)
			if d <= r:
				_lay(x, y, 0.8 + sqrt(r * r - d * d) * 0.6, c)

## A curved rod: part of a circle, as short straight rods.
static func _arc(centre: Vector2, radius: float, from: float, to: float, c: Color, w: float) -> void:
	var prev := centre + Vector2(cos(from), sin(from)) * radius
	_shape += 1
	for i in range(1, 17):
		var a := lerpf(from, to, i / 16.0)
		var next := centre + Vector2(cos(a), sin(a)) * radius
		_line(prev, next, c, w, true)
		prev = next

static func _glyph(g: String, metal: Color, accent: Color, wood: Color) -> void:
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
			_arc(Vector2(0.36, 0.5), 0.36, -1.15, 1.15, wood, 0.06)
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
			var dome: Array = []
			for i in 21:
				var a := PI + PI * i / 20.0
				dome.append(Vector2(0.5, 0.5) + Vector2(cos(a), sin(a)) * 0.3)
			_poly(dome, metal)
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
				_shape += 1
				for j in 12:
					var t0 := j / 12.0
					var t1 := (j + 1) / 12.0
					_line(Vector2(0.14 + t0 * 0.72, 0.36 + i * 0.26 + sin(t0 * TAU + i * 1.6) * 0.1), Vector2(0.14 + t1 * 0.72, 0.36 + i * 0.26 + sin(t1 * TAU + i * 1.6) * 0.1), accent.lerp(metal, 0.5 * i), 0.09, true)
		"seal":
			_poly([Vector2(0.36, 0.5), Vector2(0.3, 0.9), Vector2(0.42, 0.8), Vector2(0.5, 0.92), Vector2(0.52, 0.5)], Color("3f5a9a"))
			_dot(Vector2(0.5, 0.42), 0.27, Color("a85cc0"))
			_dot(Vector2(0.5, 0.42), 0.19, Color("7a2a8a"))
			var star: Array = []
			for i in 10:
				var a := -PI / 2.0 + i * PI / 5.0
				star.append(Vector2(0.5, 0.42) + Vector2(cos(a), sin(a)) * (0.15 if i % 2 == 0 else 0.065))
			_poly(star, UITheme.GILT)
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
		"bounty_attack", "bounty_explore", "bounty_defend", "bounty_escort", "bounty_rescue", "bounty_keepout":
			# A banner in the bounty's colour, hung from a rod, with its device in metal.
			_poly([Vector2(0.2, 0.2), Vector2(0.8, 0.2), Vector2(0.8, 0.86), Vector2(0.5, 0.72), Vector2(0.2, 0.86)], accent)
			_line(Vector2(0.12, 0.18), Vector2(0.88, 0.18), wood, 0.07)
			_dot(Vector2(0.11, 0.18), 0.055, metal)
			_dot(Vector2(0.89, 0.18), 0.055, metal)
			var o := Vector2(0.5, 0.47)
			match g:
				"bounty_attack":
					for sx: float in [-1.0, 1.0]:
						_line(o + Vector2(sx * 0.17, 0.16), o + Vector2(-sx * 0.17, -0.18), metal, 0.055)
						_line(o + Vector2(sx * 0.2, 0.05), o + Vector2(sx * 0.07, 0.17), dark, 0.04)
				"bounty_explore":
					var star: Array = []
					for i in 8:
						var a := -PI / 2.0 + i * PI / 4.0
						star.append(o + Vector2(cos(a), sin(a)) * (0.21 if i % 2 == 0 else 0.06))
					_poly(star, metal)
					_dot(o, 0.045, dark)
				"bounty_defend":
					_poly([o + Vector2(-0.16, -0.17), o + Vector2(0.16, -0.17), o + Vector2(0.16, 0.02), o + Vector2(0, 0.2), o + Vector2(-0.16, 0.02)], metal)
					_dot(o + Vector2(0, -0.02), 0.055, dark)
				"bounty_escort":
					_arc(o, 0.16, 0.0, TAU, metal, 0.05)
					for i in 4:
						var a := i * PI / 4.0
						_line(o - Vector2(cos(a), sin(a)) * 0.15, o + Vector2(cos(a), sin(a)) * 0.15, dark, 0.03)
					_dot(o, 0.05, metal)
				"bounty_rescue":
					_poly([o + Vector2(-0.06, -0.19), o + Vector2(0.06, -0.19), o + Vector2(0.06, 0.19), o + Vector2(-0.06, 0.19)], metal)
					_poly([o + Vector2(-0.18, -0.06), o + Vector2(0.18, -0.06), o + Vector2(0.18, 0.06), o + Vector2(-0.18, 0.06)], metal)
				"bounty_keepout":
					_dot(o + Vector2(0, -0.05), 0.15, metal)
					_poly([o + Vector2(-0.08, 0.04), o + Vector2(0.08, 0.04), o + Vector2(0.07, 0.17), o + Vector2(-0.07, 0.17)], metal)
					_dot(o + Vector2(-0.06, -0.04), 0.04, Color("1b1917"))
					_dot(o + Vector2(0.06, -0.04), 0.04, Color("1b1917"))
		"pack":
			_poly([Vector2(0.26, 0.34), Vector2(0.74, 0.34), Vector2(0.8, 0.84), Vector2(0.2, 0.84)], metal)
			_poly([Vector2(0.24, 0.3), Vector2(0.76, 0.3), Vector2(0.74, 0.52), Vector2(0.26, 0.52)], accent)
			_arc(Vector2(0.5, 0.3), 0.14, PI, TAU, metal, 0.04)
		_:
			_dot(Vector2(0.5, 0.5), 0.2, metal)
