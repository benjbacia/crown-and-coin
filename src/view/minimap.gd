class_name Minimap
extends Control
## The map in the corner: terrain, roads, fog, buildings, lairs, landmarks, heroes and monsters,
## plus the camera's view. Click or drag on it to move the camera.
##
## It turns with the camera, so up on the map is always up on the screen: W, A, S and D slide
## the view box straight up, left, down and right, never along a diagonal. A small N on the rim
## shows which way north has got to. The same class draws the large map (Hotkeys.key("map")), which
## also names the regions and landmarks the company has found.

const SIDE := 232.0
const BIG_SIDE := 620.0
const TERRAIN_COLORS := {
	Defs.TERRAIN_GRASS: Color("4e7d2e"), Defs.TERRAIN_FOREST: Color("2a5220"), Defs.TERRAIN_WATER: Color("2b5c99"),
	Defs.TERRAIN_MOUNTAIN: Color("8a8378"), Defs.TERRAIN_ROAD: Color("c9a66b"), Defs.TERRAIN_MARSH: Color("3f5f3c"),
	Defs.TERRAIN_SCORCH: Color("3a3030"),
}
const BIOME_TINTS := {
	"commons": Color("6f9a3a"), "heath": Color("8c9440"), "wood": Color("2f6a2a"), "downs": Color("9aa86a"),
	"fen": Color("3f6f58"), "crags": Color("77705f"), "cinder": Color("4a3a36"),
}
## Blends the terrain picture with the fog. The fog texture is the World's explored bytes as
## they are (0 or 1), so nothing here ever loops over the tiles after the first paint.
const GROUND_SHADER := """
shader_type canvas_item;
uniform sampler2D shroud : filter_linear;
void fragment() {
	float seen = smoothstep(0.1, 0.9, texture(shroud, UV).r * 255.0);
	COLOR = vec4(mix(vec3(0.043, 0.051, 0.078), texture(TEXTURE, UV).rgb, seen), 1.0);
}
"""

var game
var big := false
var side := SIDE
var ground := Control.new()    # the terrain picture, under the fog shader
var marks := Control.new()     # everything drawn over it
var tex: ImageTexture
var shroud_img: Image
var shroud_tex: ImageTexture
var explored_count := -1
var timer := 0.0
var last_yaw := INF

func _init(p_game, p_big := false) -> void:
	game = p_game
	big = p_big
	side = BIG_SIDE if big else SIDE
	custom_minimum_size = Vector2(side, side)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "" if big else "Map. Click or drag to move the camera. It turns with the view, so up is always up. %s opens the large map." % Hotkeys.name_of(Hotkeys.key("map"))
	var w: World = game.world
	var bytes := PackedByteArray()
	bytes.resize(World.W * World.H * 3)
	var tints: Array[Color] = []
	for reg: Dictionary in w.regions:
		tints.append(BIOME_TINTS.get(reg["biome"], Color("4e7d2e")))
	var zoned := w.region.size() == World.W * World.H and not tints.is_empty()
	for i in World.W * World.H:
		var k := w.terrain[i]
		var c: Color = TERRAIN_COLORS.get(k, TERRAIN_COLORS[Defs.TERRAIN_GRASS])
		# Open ground takes a little of its region's colour, so the regions read at a glance.
		if zoned and (k == Defs.TERRAIN_GRASS or k == Defs.TERRAIN_FOREST):
			c = c.lerp(tints[w.region[i]], 0.45 if k == Defs.TERRAIN_GRASS else 0.2)
		bytes[i * 3] = c.r8
		bytes[i * 3 + 1] = c.g8
		bytes[i * 3 + 2] = c.b8
	tex = ImageTexture.create_from_image(Image.create_from_data(World.W, World.H, false, Image.FORMAT_RGB8, bytes))
	shroud_img = Image.create_from_data(World.W, World.H, false, Image.FORMAT_L8, w.explored)
	shroud_tex = ImageTexture.create_from_image(shroud_img)
	var sh := Shader.new()
	sh.code = GROUND_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("shroud", shroud_tex)
	ground.material = mat
	for layer: Control in [ground, marks]:
		layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	ground.draw.connect(_draw_ground)
	marks.draw.connect(_draw_marks)

## Tiles to pixels: the map turned by the camera's yaw about its middle, so the camera's
## "forward" points up and its "right" points right, whatever the yaw.
func xform() -> Transform2D:
	var yaw := deg_to_rad(float(game.cam_yaw))
	var k := side / Vector2(World.W, World.H).length() * 0.99
	var x_axis := Vector2(cos(yaw), sin(yaw)) * k
	var y_axis := Vector2(-sin(yaw), cos(yaw)) * k
	var mid := Vector2(World.W, World.H) * 0.5
	return Transform2D(x_axis, y_axis, size * 0.5 - (x_axis * mid.x + y_axis * mid.y))

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var w: World = game.world
	if w.explored_count != explored_count:
		explored_count = w.explored_count
		shroud_img.set_data(World.W, World.H, false, Image.FORMAT_L8, w.explored)
		shroud_tex.update(shroud_img)
	if not is_equal_approx(float(game.cam_yaw), last_yaw):
		last_yaw = float(game.cam_yaw)
		ground.queue_redraw()
	timer -= delta
	if timer <= 0.0:
		timer = 0.066
		marks.queue_redraw()

func _draw_ground() -> void:
	ground.draw_set_transform_matrix(xform())
	ground.draw_texture_rect(tex, Rect2(0, 0, World.W, World.H), false)

func _dot(at: Vector2, half: float, c: Color, rim := Color(0, 0, 0, 0)) -> void:
	if rim.a > 0.0:
		marks.draw_rect(Rect2(at - Vector2(half + 1, half + 1), Vector2(half + 1, half + 1) * 2.0), rim)
	marks.draw_rect(Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0), c)

func _diamond(at: Vector2, r: float, c: Color) -> void:
	marks.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), c)

func _draw_marks() -> void:
	var w: World = game.world
	var xf := xform()
	var s := 1.6 if big else 1.0
	var font := get_theme_default_font()
	if big:
		# Region names over the country they belong to, once a hero has set foot there.
		for reg: Dictionary in w.regions:
			if not reg["found"]:
				continue
			var label: String = reg["name"]
			label = label.substr(0, 1).to_upper() + label.substr(1)
			var at: Vector2 = xf * (reg["centre"] as Vector2)
			var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var note := "  (quiet)" if reg["quiet"] else ""
			marks.draw_string_outline(font, at - Vector2(tw * 0.5, -22), label + note, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.7))
			marks.draw_string(font, at - Vector2(tw * 0.5, -22), label + note, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.96, 0.82, 0.9))
	for l: Dictionary in w.landmarks:
		if not l["found"]:
			continue
		var at: Vector2 = xf * (l["pos"] as Vector2)
		_diamond(at, 3.5 * s, Color(0, 0, 0, 0.7))
		_diamond(at, 2.5 * s, Color("f1e6c8"))
		if big:
			marks.draw_string_outline(font, at + Vector2(7, 4), l["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0, 0, 0, 0.7))
			marks.draw_string(font, at + Vector2(7, 4), l["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("f1e6c8"))
	for u in w.units.values():
		if not u.alive or not game.is_visible_unit(u):
			continue
		var at: Vector2 = xf * (u.pos as Vector2)
		if u is Building:
			var village: bool = u.type_id == "village"
			if village and not w.is_explored(Vector2i(u.pos)):
				continue
			_dot(at, (2.5 if u.id == w.castle_id else 1.8) * s, (Color("9fd0ff") if village else Color("5aa0ff")) if u.built else Color("2c4f80"), Color(0, 0, 0, 0.6))
		elif u is Lair and (u.id == w.hold_id or w.vault_ids.has(u.id)):
			_dot(at, 3.5 * s, Color("ff2a1a"), Color("1a0d0d"))
		elif u is Lair:
			_dot(at, 2.0 * s, Color("e03a2f"), Color(0, 0, 0, 0.6))
		elif u is Monster and w.is_boss(u):
			_dot(at, 2.0 * s, Color("ffd23f"))
		elif u is Monster:
			_dot(at, 1.2 * s, Color("ff6b5b"))
		elif u is Hero or u is Monarch:
			_dot(at, 1.5 * s, Color("ffe066") if u is Hero else Color.WHITE, Color(0, 0, 0, 0.5))
		elif u is Caravan:
			_dot(at, 1.2 * s, Color.WHITE)
		elif u is Treasure and not u.opened:
			_dot(at, 1.0 * s, Color("ffd23f") if u.type_id == "chest" else Color("c9c3b8"))
		elif u is TaxCollector:
			_dot(at, 1.0 * s, Color("f2c14e"))
	# Camera footprint: where the corners of the screen meet the ground.
	var vp_size: Vector2 = game.get_viewport().get_visible_rect().size
	var pts := PackedVector2Array()
	for c in [Vector2(0, 0), Vector2(vp_size.x, 0), vp_size, Vector2(0, vp_size.y), Vector2(0, 0)]:
		var g: Vector2 = game._mouse_ground(c)
		pts.append(xf * g)
	marks.draw_polyline(pts, Color(1, 1, 1, 0.9), 1.5)
	# Open side missions: a white diamond, seen through the fog. The Captain was told where to look.
	for m: Dictionary in Missions.active(game.world):
		var mp: Vector2 = m["pos"]
		if mp.x < 0.0:
			continue
		var mc := xf * mp
		var d := PackedVector2Array([mc + Vector2(0, -5), mc + Vector2(5, 0), mc + Vector2(0, 5), mc + Vector2(-5, 0)])
		marks.draw_colored_polygon(d, Color("f4ecd8"))
		d.append(d[0])
		marks.draw_polyline(d, Color("7a120c"), 1.5)
	# Which way is north, now that the map turns.
	var north := (xf.basis_xform(Vector2(0, -1))).normalized()
	var rim := size * 0.5 + north * (side * 0.5 - 11.0)
	marks.draw_circle(rim, 8.0, Color(0, 0, 0, 0.55))
	marks.draw_string(font, rim + Vector2(-4.5, 4.5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("f1e6c8"))
	marks.draw_rect(Rect2(Vector2.ZERO, size), UITheme.IRON_EDGE, false, 1.0)

func _gui_input(event: InputEvent) -> void:
	var press: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var drag: bool = event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	if press or drag:
		var p: Vector2 = xform().affine_inverse() * (event.position as Vector2)
		game.focus(Vector2(clampf(p.x, 0.0, World.W - 0.01), clampf(p.y, 0.0, World.H - 0.01)))
		accept_event()
