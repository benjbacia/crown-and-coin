class_name Minimap
extends Control
## The radar in the corner: terrain, fog, buildings, lairs, heroes and monsters,
## plus the camera's view. Click or drag on it to move the camera.

const SCALE := 1.5
var game
var img: Image
var tex: ImageTexture
var timer := 0.0

func _init(p_game) -> void:
	game = p_game
	custom_minimum_size = Vector2(World.W, World.H) * SCALE
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Map. Click or drag to move the camera."
	img = Image.create(World.W, World.H, false, Image.FORMAT_RGB8)
	tex = ImageTexture.create_from_image(img)

func _process(delta: float) -> void:
	timer -= delta
	if timer <= 0.0:
		timer = 0.25
		_repaint()
	queue_redraw()

func _repaint() -> void:
	var w: World = game.world
	for y in World.H:
		for x in World.W:
			var t := Vector2i(x, y)
			var c := Color("0b0d14")
			if w.is_explored(t):
				match w.terrain_at(t):
					Defs.TERRAIN_GRASS: c = Color("4e7d2e")
					Defs.TERRAIN_FOREST: c = Color("2f5a1e")
					Defs.TERRAIN_WATER: c = Color("2b5c99")
					Defs.TERRAIN_MOUNTAIN: c = Color("8a8378")
			img.set_pixel(x, y, c)
	for u in w.units.values():
		if not u.alive or not game.is_visible_unit(u):
			continue
		var p := Vector2i(u.pos)
		if u is Building:
			for dy in range(u.tile.y, u.tile.y + u.size):
				for dx in range(u.tile.x, u.tile.x + u.size):
					_px(dx, dy, Color("5aa0ff") if u.built else Color("2c4f80"))
		elif u is Lair and (u.id == w.hold_id or w.vault_ids.has(u.id)):
			for dy in range(-2, 2):
				for dx in range(-2, 2):
					_px(p.x + dx, p.y + dy, Color("1a0d0d") if dx in [-2, 1] or dy in [-2, 1] else Color("ff2a1a"))
		elif u is Lair:
			for d in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
				_px(p.x + d.x, p.y + d.y, Color("e03a2f"))
		elif u is Monster and w.is_boss(u):
			for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				_px(p.x + d.x, p.y + d.y, Color("ffd23f"))
		elif u is Monster:
			for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				_px(p.x + d.x, p.y + d.y, Color("ff6b5b"))
		elif u is Hero:
			for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				_px(p.x + d.x, p.y + d.y, Color("ffe066"))
		elif u is Caravan:
			_px(p.x, p.y, Color("ffffff"))
		elif u is Treasure and not u.opened:
			_px(p.x, p.y, Color("ffd23f") if u.type_id == "chest" else Color("c9c3b8"))
		elif u is TaxCollector and not u.inside:
			_px(p.x, p.y, Color("f2c14e"))
	tex.update(img)

func _px(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < World.W and y < World.H:
		img.set_pixel(x, y, c)

func _draw() -> void:
	draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false)
	# Camera footprint: where the corners of the screen meet the ground.
	var vp_size: Vector2 = game.get_viewport().get_visible_rect().size
	var pts := PackedVector2Array()
	for c in [Vector2(0, 0), Vector2(vp_size.x, 0), vp_size, Vector2(0, vp_size.y), Vector2(0, 0)]:
		var g: Vector2 = game._mouse_ground(c)
		pts.append(g * size / Vector2(World.W, World.H))
	draw_polyline(pts, Color(1, 1, 1, 0.8), 1.0)
	# Open side missions: a white diamond, seen through the fog. The Captain was told where to look.
	for m: Dictionary in Missions.active(game.world):
		var mp: Vector2 = m["pos"]
		if mp.x < 0.0:
			continue
		var c := mp * size / Vector2(World.W, World.H)
		var d := PackedVector2Array([c + Vector2(0, -5), c + Vector2(5, 0), c + Vector2(0, 5), c + Vector2(-5, 0)])
		draw_colored_polygon(d, Color("f4ecd8"))
		d.append(d[0])
		draw_polyline(d, Color("7a120c"), 1.5)
	draw_rect(Rect2(Vector2.ZERO, size), UITheme.IRON_EDGE, false, 1.0)

func _gui_input(event: InputEvent) -> void:
	var press: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var drag: bool = event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	if press or drag:
		var p: Vector2 = event.position / size * Vector2(World.W, World.H)
		game.focus(p)
		accept_event()
