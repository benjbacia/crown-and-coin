extends Node2D
## The game screen: draws the World and turns clicks into royal decisions.
## All game rules live in src/sim; this file only shows them and calls the World's public API.

const TILE := 16

var world: World
var speed := 1.0
var accum := 0.0
var mode := ""            # "", "build:<type>", "flag:<type>"
var selected_id := 0
var selected_flag_id := 0
var terrain_tex: ImageTexture
var fog_img: Image
var fog_tex: ImageTexture
var fog_refresh := 0.0
var toast := ""
var toast_timer := 0.0

var camera: Camera2D
var night_tint: CanvasModulate
var dragging := false
var drag_origin := Vector2.ZERO

# UI
var ui: CanvasLayer
var top_label: Label
var tax_slider: HSlider
var tax_label: Label
var info: RichTextLabel
var action_box: HBoxContainer
var roster_box: VBoxContainer
var log_label: RichTextLabel
var hint_label: Label
var speed_buttons := {}
var game_over_label: Label
var font: Font
var bot: Bot = null          # --demo: let the scripted monarch play
var screenshot_path := ""    # --screenshot=path: save a frame and quit (used for docs/CI)
var screenshot_timer := 1.5

func _ready() -> void:
	font = ThemeDB.fallback_font
	world = World.new()
	var seed := randi() % 100000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			seed = int(a.substr(7))
	world.setup(seed)
	for a in OS.get_cmdline_user_args():
		if a == "--demo":
			bot = Bot.new(world)
		elif a.begins_with("--advance="):
			var secs := float(a.substr(10))
			var t := 0.0
			while t < secs:
				if bot: bot.tick(World.STEP)
				world.tick(World.STEP)
				t += World.STEP
		elif a.begins_with("--screenshot="):
			screenshot_path = a.substr(13)
	terrain_tex = Sprites.terrain_texture(world, TILE)
	fog_img = Image.create(World.W, World.H, false, Image.FORMAT_RGBA8)
	fog_tex = ImageTexture.create_from_image(fog_img)
	_refresh_fog()

	night_tint = CanvasModulate.new()
	add_child(night_tint)
	camera = Camera2D.new()
	camera.zoom = Vector2(2, 2)
	if OS.get_cmdline_user_args().has("--close"): camera.zoom = Vector2(4, 4)
	camera.position = world.castle().pos * TILE
	add_child(camera)
	_build_ui()
	if OS.get_cmdline_user_args().has("--follow") and not world.heroes().is_empty():
		var h: Hero = world.heroes()[0]
		selected_id = h.id
		camera.position = h.pos * TILE

# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	accum += delta * speed
	var steps := 0
	while accum >= World.STEP and steps < 60:
		if bot: bot.tick(World.STEP)
		world.tick(World.STEP)
		accum -= World.STEP
		steps += 1
	if steps >= 60:
		accum = 0.0
	fog_refresh -= delta
	if fog_refresh <= 0.0:
		fog_refresh = 0.4
		_refresh_fog()
	toast_timer -= delta
	_pan_camera(delta)
	_update_night()
	_update_ui()
	queue_redraw()
	if screenshot_path != "":
		screenshot_timer -= delta
		if screenshot_timer <= 0.0:
			get_viewport().get_texture().get_image().save_png(screenshot_path)
			get_tree().quit()

func _pan_camera(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): dir.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): dir.y += 1
	camera.position += dir * 500.0 * delta / camera.zoom.x
	camera.position = camera.position.clamp(Vector2.ZERO, Vector2(World.W, World.H) * TILE)

func _update_night() -> void:
	var t := world.time_of_day()
	# 0 = dawn. Darkest around 0.9-1.0 and before 0.1.
	var dark := 0.0
	if t > 0.7:
		dark = clampf((t - 0.7) / 0.1, 0.0, 1.0)
	elif t < 0.12:
		dark = clampf(1.0 - (t - 0.02) / 0.1, 0.0, 1.0)
	night_tint.color = Color.WHITE.lerp(Color(0.45, 0.5, 0.8), dark)

func _refresh_fog() -> void:
	for y in World.H:
		for x in World.W:
			var e := world.is_explored(Vector2i(x, y))
			fog_img.set_pixel(x, y, Color(0.05, 0.05, 0.1, 0.0 if e else 0.92))
	fog_tex.update(fog_img)

# ---------------------------------------------------------------- drawing

func _draw() -> void:
	draw_texture_rect(terrain_tex, Rect2(Vector2.ZERO, Vector2(World.W, World.H) * TILE), false)
	for u in world.units.values():
		if u is Lair:
			_draw_lair(u)
	for u in world.units.values():
		if u is Building:
			_draw_building(u)
	for u in world.units.values():
		if not u.alive:
			continue
		if u is Monster and world.is_explored(Vector2i(u.pos)):
			_draw_sprite(u, u.type_id)
		elif u is Caravan:
			_draw_sprite(u, "caravan")
		elif u is Hero and u.inside_id == 0:
			_draw_hero(u)
	for f in world.active_flags():
		_draw_flag(f)
	draw_texture_rect(fog_tex, Rect2(Vector2.ZERO, Vector2(World.W, World.H) * TILE), false)
	# Barks go over the fog so you can hear heroes in the dark.
	for h in world.heroes():
		if h.bark_timer > 0.0 and h.inside_id == 0:
			_draw_bubble(h.pos * TILE + Vector2(0, -16), h.bark)
	_draw_selection()
	_draw_ghost()

func _draw_sprite(u: Unit, key: String) -> void:
	var tex := Sprites.get_tex(key)
	var p := u.pos * TILE - Vector2(tex.get_width(), tex.get_height()) / 2.0
	draw_texture(tex, p.round())
	if u.hp < u.max_hp:
		_draw_hp(u.pos * TILE + Vector2(0, -9), 12, u.hp_ratio())

func _draw_hero(h: Hero) -> void:
	_draw_sprite(h, h.type_id)
	if h.goal == "flee":
		draw_string(font, h.pos * TILE + Vector2(5, -6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.YELLOW)

func _draw_hp(p: Vector2, width: float, ratio: float) -> void:
	draw_rect(Rect2(p - Vector2(width / 2, 0), Vector2(width, 2)), Color(0, 0, 0, 0.7))
	var c := Color("48bb78") if ratio > 0.5 else (Color("ecc94b") if ratio > 0.25 else Color("f56565"))
	draw_rect(Rect2(p - Vector2(width / 2, 0), Vector2(width * ratio, 2)), c)

func _draw_building(b: Building) -> void:
	var r := Rect2(Vector2(b.tile) * TILE, Vector2(b.size, b.size) * TILE)
	var wall := Color("c9b79c")
	var roof := Color("9b2c2c")
	match b.type_id:
		"castle": wall = Color("a0aec0"); roof = Color("2b6cb0")
		"village": wall = Color("d6bc8a"); roof = Color("975a16")
		"fencing_hall": roof = Color("2b6cb0")
		"cavalry_stable": roof = Color("2f855a")
		"fighters_guild": roof = Color("c53030")
		"market": roof = Color("d69e2e")
		"tavern": roof = Color("9c4221")
		"guard_tower": wall = Color("a0aec0"); roof = Color("4a5568")
	var a := 1.0 if b.built else 0.45
	wall.a = a
	roof.a = a
	if b.type_id == "village":
		for off in [Vector2(2, 14), Vector2(16, 6), Vector2(14, 20)]:
			var o: Vector2 = r.position + off
			draw_rect(Rect2(o, Vector2(10, 8)), wall)
			draw_colored_polygon(PackedVector2Array([o + Vector2(-2, 0), o + Vector2(5, -6), o + Vector2(12, 0)]), roof)
			draw_rect(Rect2(o + Vector2(4, 4), Vector2(2, 4)), Color("3c2a14"))
	elif b.type_id == "castle":
		draw_rect(r.grow(-3), wall)
		for i in 5:
			draw_rect(Rect2(r.position + Vector2(3 + i * 9, 0), Vector2(5, 4)), wall)
		for c in [r.position + Vector2(0, 0), r.position + Vector2(r.size.x - 10, 0)]:
			draw_rect(Rect2(c + Vector2(0, -6), Vector2(10, r.size.y + 6)), wall.darkened(0.1))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-1, -6), c + Vector2(5, -14), c + Vector2(11, -6)]), roof)
		draw_rect(Rect2(r.get_center() + Vector2(-5, 6), Vector2(10, 14)), Color("2d2014"))
		draw_line(r.get_center() + Vector2(0, -12), r.get_center() + Vector2(0, -26), Color("2d2014"), 1)
		draw_colored_polygon(PackedVector2Array([r.get_center() + Vector2(0, -26), r.get_center() + Vector2(9, -23), r.get_center() + Vector2(0, -20)]), Color("f6d55c"))
	elif b.type_id == "guard_tower":
		draw_rect(Rect2(r.position + Vector2(3, 0), Vector2(10, 16)), wall)
		draw_colored_polygon(PackedVector2Array([r.position + Vector2(1, 1), r.position + Vector2(8, -8), r.position + Vector2(15, 1)]), roof)
		draw_rect(Rect2(r.position + Vector2(7, 5), Vector2(2, 4)), Color("1a202c"))
	else:
		var body := Rect2(r.position + Vector2(2, 12), Vector2(r.size.x - 4, r.size.y - 12))
		draw_rect(body, wall)
		draw_colored_polygon(PackedVector2Array([
			r.position + Vector2(0, 13), r.position + Vector2(r.size.x / 2, 1), r.position + Vector2(r.size.x, 13)]), roof)
		draw_rect(Rect2(body.get_center() + Vector2(-3, 2), Vector2(6, body.size.y / 2 - 2)), Color("3c2a14"))
		var sign: String = {"fencing_hall": "S", "cavalry_stable": "L", "fighters_guild": "A", "market": "$", "tavern": "T"}.get(b.type_id, "")
		draw_string(font, r.position + Vector2(r.size.x / 2 - 4, 11), sign, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, a))
	if not b.built:
		_draw_hp(r.position + Vector2(r.size.x / 2, r.size.y + 2), r.size.x - 4, b.build_progress)
	elif b.hp < b.max_hp:
		_draw_hp(r.position + Vector2(r.size.x / 2, -4), r.size.x - 4, b.hp_ratio())

func _draw_lair(l: Lair) -> void:
	if not world.is_explored(Vector2i(l.pos)):
		return
	var c := l.pos * TILE
	match l.type_id:
		"goblin_camp":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 10), c + Vector2(0, -12), c + Vector2(13, 10)]), Color("7b5e2b"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-4, 10), c + Vector2(0, 0), c + Vector2(4, 10)]), Color("1a1208"))
			draw_line(c + Vector2(0, -12), c + Vector2(0, -18), Color("3c2a14"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -18), c + Vector2(6, -16), c + Vector2(0, -14)]), Color("e53e3e"))
		"wolf_den":
			draw_circle(c, 12, Color("6f675d"))
			draw_circle(c + Vector2(0, 4), 6, Color("1a1208"))
			draw_circle(c + Vector2(-3, 3), 1, Color("f6e05e"))
			draw_circle(c + Vector2(3, 3), 1, Color("f6e05e"))
		"outlaw_hideout":
			draw_rect(Rect2(c - Vector2(12, 4), Vector2(24, 14)), Color("6b4f2a"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-14, -4), c + Vector2(0, -14), c + Vector2(14, -4)]), Color("4a3519"))
			draw_rect(Rect2(c + Vector2(-3, 2), Vector2(6, 8)), Color("0b0b12"))
			draw_line(c + Vector2(8, -10), c + Vector2(8, -20), Color("3c2a14"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(8, -20), c + Vector2(15, -18), c + Vector2(8, -16)]), Color("1a1a1a"))
		_:
			draw_rect(Rect2(c - Vector2(12, 8), Vector2(24, 18)), Color("4a5568"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-14, -8), c + Vector2(0, -16), c + Vector2(14, -8)]), Color("2d3748"))
			draw_rect(Rect2(c + Vector2(-4, 0), Vector2(8, 10)), Color("0b0b12"))
			draw_line(c + Vector2(0, -15), c + Vector2(0, -22), Color("cbd5e0"))
			draw_line(c + Vector2(-3, -19), c + Vector2(3, -19), Color("cbd5e0"))
	_draw_hp(c + Vector2(0, -24), 24, l.hp_ratio())
	draw_string(font, c + Vector2(-20, 22), "%s  Lv %d" % [l.display_name, l.level], HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 0.9, 0.85))

func _draw_flag(f: RewardFlag) -> void:
	var colors := {"attack": Color("e53e3e"), "explore": Color("3182ce"), "defend": Color("38a169"), "escort": Color("d69e2e")}
	var base := f.tile * TILE + Vector2(10, -2)
	var col: Color = colors[f.type]
	if f.id == selected_flag_id:
		draw_circle(base + Vector2(0, 0), 5, Color(1, 1, 1, 0.4))
	draw_line(base, base + Vector2(0, -16), Color("2d2014"), 1.5)
	draw_colored_polygon(PackedVector2Array([base + Vector2(0, -16), base + Vector2(10, -13), base + Vector2(0, -10)]), col)
	var txt := "%dg" % f.reward
	draw_string(font, base + Vector2(2, -18), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("f6e05e"))

func _draw_bubble(p: Vector2, text: String) -> void:
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
	var r := Rect2(p - Vector2(size.x / 2 + 3, size.y + 1), size + Vector2(6, 3))
	draw_rect(r, Color(1, 1, 1, 0.92))
	draw_rect(r, Color(0.1, 0.1, 0.1), false, 0.5)
	draw_string(font, Vector2(r.position.x + 3, r.position.y + size.y - 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.1, 0.1, 0.1))

func _draw_selection() -> void:
	var u := world.get_unit(selected_id)
	if u == null or not u.alive:
		return
	var p := u.pos * TILE
	draw_arc(p, u.radius * TILE + 4, 0, TAU, 24, Color(1, 1, 0.4), 1.0)
	if u is Hero and u.inside_id == 0:
		var target := Vector2(-1, -1)
		var f: RewardFlag = world.flags.get(u.flag_id)
		if f != null:
			target = f.tile
		elif world.get_unit(u.goal_target) != null and u.goal in ["hunt", "rest", "shop", "drink", "flee"]:
			target = world.get_unit(u.goal_target).pos
		elif u.goal in ["wander", "patrol"]:
			target = u.goal_pos
		if target.x >= 0:
			draw_dashed_line(p, target * TILE, Color(1, 1, 0.4, 0.6), 1.0, 4.0)

func _draw_ghost() -> void:
	if not mode.begins_with("build:"):
		return
	var type := mode.substr(6)
	var size: int = Defs.BUILDINGS[type]["size"]
	var tile := _mouse_tile() - Vector2i(size / 2, size / 2)
	var ok := world.can_place_building(type, tile) == ""
	draw_rect(Rect2(Vector2(tile) * TILE, Vector2(size, size) * TILE), Color(0.3, 1, 0.3, 0.35) if ok else Color(1, 0.3, 0.3, 0.35))
	draw_arc(world.castle().pos * TILE, 15.0 * TILE, 0, TAU, 96, Color(1, 1, 1, 0.25), 1.0)

# ---------------------------------------------------------------- input

func _mouse_world() -> Vector2:
	return get_global_mouse_position() / TILE

func _mouse_tile() -> Vector2i:
	return Vector2i(_mouse_world().floor())

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			camera.zoom = (camera.zoom * 1.15).clamp(Vector2(1, 1), Vector2(5, 5))
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			camera.zoom = (camera.zoom / 1.15).clamp(Vector2(1, 1), Vector2(5, 5))
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			dragging = mb.pressed
			drag_origin = mb.position
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if mode != "":
				_set_mode("")
			else:
				dragging = true
				drag_origin = mb.position
		elif mb.button_index == MOUSE_BUTTON_RIGHT and not mb.pressed:
			dragging = false
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_click(_mouse_world())
	elif event is InputEventMouseMotion and dragging:
		var mm := event as InputEventMouseMotion
		camera.position -= mm.relative / camera.zoom
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: _set_mode("")
			KEY_SPACE: _set_speed(0.0 if speed > 0.0 else 1.0)
			KEY_1: _set_speed(1.0)
			KEY_2: _set_speed(2.0)
			KEY_3: _set_speed(4.0)

func _click(p: Vector2) -> void:
	if world.game_over:
		return
	if mode.begins_with("build:"):
		var type := mode.substr(6)
		var size: int = Defs.BUILDINGS[type]["size"]
		var tile := Vector2i(p.floor()) - Vector2i(size / 2, size / 2)
		var why := world.can_place_building(type, tile)
		if why != "":
			_toast(why)
			return
		world.place_building(type, tile)
		if not Input.is_key_pressed(KEY_SHIFT):
			_set_mode("")
		return
	if mode.begins_with("flag:"):
		var type := mode.substr(5)
		var target := _flag_target(type, p)
		var reward: int = Defs.FLAG_TYPES[type]["default_reward"]
		var why := world.can_place_flag(type, target, p, reward)
		if why != "":
			_toast(why)
			return
		var f := world.place_flag(type, target, p, reward)
		selected_flag_id = f.id
		selected_id = 0
		_set_mode("")
		return
	# Selection: flags first (they're small), then units.
	selected_flag_id = 0
	for f in world.active_flags():
		if (f.tile + Vector2(0.6, -0.6)).distance_to(p) < 0.8:
			selected_flag_id = f.id
			selected_id = 0
			return
	var u := world.unit_at(p, 0.8)
	if u != null and (not (u is Monster or u is Lair) or world.is_explored(Vector2i(u.pos))):
		selected_id = u.id
	else:
		selected_id = 0

func _flag_target(type: String, p: Vector2) -> Unit:
	if type == "explore":
		return null
	var best: Unit = null
	var best_d := 1.5
	for u in world.units.values():
		if not u.alive:
			continue
		var ok := false
		match type:
			"attack": ok = (u is Monster or u is Lair) and world.is_explored(Vector2i(u.pos))
			"defend": ok = u is Building
			"escort": ok = u is Building and u.type_id == "village"
		if ok:
			var d: float = p.distance_to(u.pos) - u.radius
			if d < best_d:
				best_d = d
				best = u
	return best

func _set_mode(m: String) -> void:
	mode = m
	if m == "":
		hint_label.text = "Click to select. Right-drag or WASD to pan, wheel to zoom, Space to pause."
	elif m.begins_with("build:"):
		hint_label.text = "Place the %s near the castle. Right-click to cancel, hold Shift to place several." % Defs.BUILDINGS[m.substr(6)]["name"]
	else:
		var tips := {"attack": "Click a monster or lair.", "explore": "Click somewhere in the fog.", "defend": "Click one of your buildings.", "escort": "Click a village. A caravan will leave the castle for it."}
		hint_label.text = "%s flag: %s Right-click to cancel." % [Defs.FLAG_TYPES[m.substr(5)]["name"], tips[m.substr(5)]]

func _set_speed(s: float) -> void:
	speed = s
	for k in speed_buttons:
		speed_buttons[k].button_pressed = is_equal_approx(k, s)

func _toast(text: String) -> void:
	toast = text
	toast_timer = 2.5

# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var theme := Theme.new()
	theme.default_font_size = 14
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.11, 0.1, 0.09, 0.92)
	panel_style.border_color = Color(0.55, 0.45, 0.3)
	panel_style.set_border_width_all(1)
	panel_style.set_content_margin_all(6)
	theme.set_stylebox("panel", "PanelContainer", panel_style)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme
	ui.add_child(root)

	# Top bar
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	root.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 16)
	top.add_child(top_row)
	top_label = Label.new()
	top_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(top_label)
	tax_label = Label.new()
	top_row.add_child(tax_label)
	tax_slider = HSlider.new()
	tax_slider.min_value = 0
	tax_slider.max_value = 50
	tax_slider.step = 5
	tax_slider.value = world.tax_rate * 100
	tax_slider.custom_minimum_size = Vector2(140, 0)
	tax_slider.value_changed.connect(func(v): world.tax_rate = v / 100.0)
	top_row.add_child(tax_slider)
	for s in [0.0, 1.0, 2.0, 4.0]:
		var b := Button.new()
		b.text = "Pause" if s == 0.0 else "%dx" % int(s)
		b.toggle_mode = true
		b.button_pressed = s == 1.0
		b.pressed.connect(_set_speed.bind(s))
		top_row.add_child(b)
		speed_buttons[s] = b

	# Bottom bar: build + flags
	var bottom := PanelContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(bottom)
	var bcol := VBoxContainer.new()
	bottom.add_child(bcol)
	hint_label = Label.new()
	hint_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.7))
	bcol.add_child(hint_label)
	var brow := HBoxContainer.new()
	bcol.add_child(brow)
	for t in Defs.BUILD_ORDER:
		var b := Button.new()
		b.text = "%s %dg" % [Defs.BUILDINGS[t]["name"], Defs.BUILDINGS[t]["cost"]]
		b.pressed.connect(_set_mode.bind("build:" + t))
		brow.add_child(b)
	brow.add_child(VSeparator.new())
	var flag_colors := {"attack": Color("fc8181"), "explore": Color("90cdf4"), "defend": Color("9ae6b4"), "escort": Color("f6e05e")}
	for t in ["attack", "explore", "defend", "escort"]:
		var b := Button.new()
		b.text = "%s flag" % Defs.FLAG_TYPES[t]["name"]
		b.add_theme_color_override("font_color", flag_colors[t])
		b.pressed.connect(_set_mode.bind("flag:" + t))
		brow.add_child(b)

	# Right panel: selection + roster
	var right := PanelContainer.new()
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.anchor_top = 0.0
	right.anchor_bottom = 1.0
	right.offset_left = -340
	right.offset_top = 44
	right.offset_bottom = -76
	root.add_child(right)
	var rcol := VBoxContainer.new()
	right.add_child(rcol)
	info = RichTextLabel.new()
	info.bbcode_enabled = true
	info.fit_content = true
	info.scroll_active = false
	info.custom_minimum_size = Vector2(320, 0)
	rcol.add_child(info)
	action_box = HBoxContainer.new()
	rcol.add_child(action_box)
	rcol.add_child(HSeparator.new())
	var roster_title := Label.new()
	roster_title.text = "Heroes"
	rcol.add_child(roster_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rcol.add_child(scroll)
	roster_box = VBoxContainer.new()
	roster_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(roster_box)

	# Chronicle, bottom-left
	var logp := PanelContainer.new()
	logp.anchor_top = 1.0
	logp.anchor_bottom = 1.0
	logp.offset_top = -250
	logp.offset_bottom = -80
	logp.offset_left = 6
	logp.offset_right = 560
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.06, 0.75)
	sb.set_content_margin_all(6)
	logp.add_theme_stylebox_override("panel", sb)
	logp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logp)
	log_label = RichTextLabel.new()
	log_label.bbcode_enabled = true
	log_label.scroll_following = true
	log_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	log_label.add_theme_font_size_override("normal_font_size", 13)
	logp.add_child(log_label)

	game_over_label = Label.new()
	game_over_label.set_anchors_preset(Control.PRESET_CENTER)
	game_over_label.add_theme_font_size_override("font_size", 32)
	game_over_label.visible = false
	root.add_child(game_over_label)
	_set_mode("")

var _roster_sig := ""
var _actions_sig := ""
var _log_count := -1

func _update_ui() -> void:
	var tod := world.time_of_day()
	var clock := "Night" if world.is_night() else ("Morning" if tod < 0.35 else ("Afternoon" if tod < 0.6 else "Evening"))
	top_label.text = "  Gold: %d     Day %d (%s)     Heroes: %d     Bounties: %d" % [
		world.gold, world.day_number(), clock, world.heroes().size(), world.active_flags().size()]
	tax_label.text = "Tax %d%%" % int(world.tax_rate * 100)
	if toast_timer > 0.0:
		hint_label.text = toast
	elif hint_label.text == toast:
		_set_mode(mode)

	if world.log_entries.size() != _log_count:
		_log_count = world.log_entries.size()
		var lines: Array[String] = []
		for e in world.log_entries.slice(maxi(0, _log_count - 30)):
			lines.append("[color=#c9a96e]Day %d.[/color] %s" % [e["day"], e["text"]])
		log_label.text = "\n".join(lines)

	info.text = _selection_text()
	_update_actions()
	_update_roster()
	if world.game_over and not game_over_label.visible:
		game_over_label.visible = true
		game_over_label.text = "The castle has fallen on day %d." % world.day_number()

func _selection_text() -> String:
	var f: RewardFlag = world.flags.get(selected_flag_id)
	if f != null and f.active:
		var who: Array[String] = []
		for id in f.assigned:
			var h = world.get_unit(id)
			if h: who.append(h.display_name)
		var t := "[b]%s[/b]\nReward: [color=#f6e05e]%d gold[/color]\n" % [f.label(world), f.reward]
		if f.type == "defend":
			t += "Ends on day %.1f\n" % f.expires_day
		t += "Taken by: %s" % (", ".join(who) if who.size() > 0 else "[i]nobody yet[/i]")
		return t
	var u := world.get_unit(selected_id)
	if u == null or not u.alive:
		return "[b]Nothing selected[/b]\nYou can't command heroes. Post bounties and they'll decide whether you're worth their time."
	if u is Hero:
		var h: Hero = u
		var traits: Array[String] = []
		for tr in h.traits:
			traits.append(Defs.TRAITS[tr]["name"])
		var friends: Array[String] = []
		for oid in h.relations:
			var o = world.get_unit(oid)
			if o == null or not o.alive: continue
			var rel: float = h.relations[oid]
			if rel >= 40: friends.append("[color=#9ae6b4]%s (friend)[/color]" % o.display_name)
			elif rel <= -30: friends.append("[color=#fc8181]%s (rival)[/color]" % o.display_name)
		var t := "[b]%s[/b]\nLevel %d %s (%s)   XP %d/%d\n" % [h.full_name(), h.level, h.class_title(), h.weapon, h.xp, Defs.xp_for_level(h.level)]
		t += "HP %d/%d   Atk %.0f   Def %.0f\n" % [h.hp, h.max_hp, h.atk, h.def]
		t += "Hit %d   Dodge %d   Crit %d\n" % [h.acc, h.dodge, h.crit]
		t += "Gold %d   Potions %d   Gear +%d\n" % [h.gold, h.potions, h.gear]
		t += "Traits: %s\n" % ", ".join(traits)
		t += "Fatigue %d   Morale %d   Loyalty %d\n" % [h.fatigue, h.morale, h.loyalty]
		t += "Kills %d   Bounties won %d\n" % [h.kills, h.bounties_won]
		if friends.size() > 0:
			t += "%s\n" % ", ".join(friends)
		t += "\n[i]%s[/i]" % h.thought
		return t
	if u is Monster:
		return "[b]%s[/b] (level %d, %s)\nHP %d/%d   Atk %.0f\n%s" % [u.display_name, u.level, u.weapon, u.hp, u.max_hp, u.atk, "Raiding!" if u.raiding else ""]
	if u is Lair:
		return "[b]%s[/b], level %d\nHP %d/%d\nMonsters: %d/%d\nGrows stronger every %d days it is left alone." % [
			u.display_name, u.level, u.hp, u.max_hp, u.spawned.size(), u.max_monsters(), int(Defs.LAIR_GROWTH_DAYS)]
	if u is Caravan:
		return "[b]Caravan[/b]\nHP %d/%d\nWaiting for an escort, or rolling on regardless." % [u.hp, u.max_hp]
	if u is Building:
		var b: Building = u
		var t := "[b]%s[/b]\nHP %d/%d\n" % [b.display_name, b.hp, b.max_hp]
		if not b.built:
			t += "Under construction: %d%%\n" % int(b.build_progress * 100)
		if b.type_id == "village":
			t += "Prosperity %.1f. Pays tax daily.\n" % b.prosperity
		if b.is_guild():
			var cls: Dictionary = Defs.HERO_CLASSES[b.def_data()["recruits"]]
			var living := b.recruits.filter(func(id): return world.units.has(id) and world.units[id].alive)
			t += "Recruits %s heroes (%d gold). %d/%d here.\n" % [cls["name"], cls["cost"], living.size(), Defs.MAX_HEROES_PER_GUILD]
		if b.type_id == "market":
			t += "Heroes buy gear and potions here. Their gold becomes yours.\n"
		if b.type_id == "tavern":
			t += "Heroes rest, drink and make friends here.\n"
		return t
	return ""

func _update_actions() -> void:
	var sig := "%d-%d-%d" % [selected_id, selected_flag_id, world.gold / 50]
	if sig == _actions_sig:
		return
	_actions_sig = sig
	for c in action_box.get_children():
		c.queue_free()
	var f: RewardFlag = world.flags.get(selected_flag_id)
	if f != null and f.active:
		_action("+50 gold", func(): world.raise_flag(f, 50); _actions_sig = "", world.gold >= 50)
		_action("+200 gold", func(): world.raise_flag(f, 200); _actions_sig = "", world.gold >= 200)
		_action("Withdraw (no refund)", func(): world.cancel_flag(f); selected_flag_id = 0, true)
		return
	var u := world.get_unit(selected_id)
	if u is Building and u.is_guild():
		var why := world.can_recruit(u)
		var cls: Dictionary = Defs.HERO_CLASSES[u.def_data()["recruits"]]
		_action("Recruit %s (%dg)" % [cls["name"], cls["cost"]], func(): world.recruit(u); _actions_sig = "", why == "")

func _action(text: String, cb: Callable, enabled: bool) -> void:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.pressed.connect(cb)
	action_box.add_child(b)

func _update_roster() -> void:
	var hs := world.heroes()
	var sig := ""
	for h in hs:
		sig += "%d:%d:%s:%d;" % [h.id, h.level, h.goal, int(h.hp_ratio() * 10)]
	if sig == _roster_sig:
		return
	_roster_sig = sig
	for c in roster_box.get_children():
		c.queue_free()
	var goal_words := {"flag": "on a bounty", "hunt": "hunting", "rest": "resting", "shop": "shopping", "drink": "drinking",
		"wander": "exploring", "patrol": "loitering", "flee": "fleeing!", "idle": "thinking"}
	for h in hs:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%s  L%d %s, %s" % [h.display_name, h.level, h.class_title(), goal_words.get(h.goal, h.goal)]
		b.pressed.connect(func(): selected_id = h.id; selected_flag_id = 0; camera.position = h.pos * TILE)
		roster_box.add_child(b)
