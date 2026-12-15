class_name Overlay
extends Control
## 2D drawings that float over the 3D world: health bars, speech bubbles,
## bounty amounts, lair names and the selected hero's intent line.

var game  # main.gd

func _init(p_game) -> void:
	game = p_game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _process(_delta: float) -> void:
	queue_redraw()

func _screen(p: Vector2, lift: float) -> Vector2:
	return game.camera.unproject_position(game.ground_pos(p) + Vector3(0, lift, 0))

func _draw() -> void:
	var w: World = game.world
	var font := ThemeDB.fallback_font
	for u in w.units.values():
		if not u.alive or not game.is_visible_unit(u):
			continue
		var lift := 1.0
		var width := 30.0
		if u is Building:
			lift = 1.6 if u.type_id == "castle" else 1.3
			width = 50.0
			if not u.built:
				_bar(_screen(u.pos, lift), width, u.build_progress, Color("63b3ed"))
				continue
		elif u is Lair:
			lift = 1.4
			width = 50.0
			var sp := _screen(u.pos, -0.2)
			var label := "%s  Lv %d" % [u.display_name, u.level]
			var sz := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			draw_string_outline(font, sp + Vector2(-sz.x / 2, 22), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color(0, 0, 0, 0.8))
			draw_string(font, sp + Vector2(-sz.x / 2, 22), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffd2c2"))
		if u.hp < u.max_hp or u is Lair:
			_bar(_screen(u.pos, lift), width, u.hp_ratio())
	for f in w.active_flags():
		var sp := _screen(f.tile + Vector2(0.45, -0.45), 1.35)
		var txt := "%dg" % f.reward
		draw_string_outline(font, sp + Vector2(-10, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.85))
		draw_string(font, sp + Vector2(-10, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f6e05e"))
	for h in w.heroes():
		if h.bark_timer > 0.0 and h.inside_id == 0:
			_bubble(_screen(h.pos, 1.3), h.bark, font)
	# Selected hero: where are they headed?
	var sel = w.get_unit(game.selected_id)
	if sel is Hero and sel.alive and sel.inside_id == 0:
		var target := Vector2(-1, -1)
		var f: RewardFlag = w.flags.get(sel.flag_id)
		if f != null:
			target = f.tile
		elif w.get_unit(sel.goal_target) != null and sel.goal in ["hunt", "rest", "shop", "drink", "flee"]:
			target = w.get_unit(sel.goal_target).pos
		elif sel.goal in ["wander", "patrol"]:
			target = sel.goal_pos
		if target.x >= 0.0:
			draw_dashed_line(_screen(sel.pos, 0.05), _screen(target, 0.05), Color(1, 1, 0.5, 0.7), 2.0, 8.0)

func _bar(p: Vector2, width: float, ratio: float, col := Color(-1, 0, 0)) -> void:
	var r := Rect2(p - Vector2(width / 2, 0), Vector2(width, 5))
	draw_rect(r.grow(1), Color(0, 0, 0, 0.75))
	var c := col
	if c.r < 0:
		c = Color("48bb78") if ratio > 0.5 else (Color("ecc94b") if ratio > 0.25 else Color("f56565"))
	draw_rect(Rect2(r.position, Vector2(width * clampf(ratio, 0, 1), 5)), c)

func _bubble(p: Vector2, text: String, font: Font) -> void:
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	var r := Rect2(p - Vector2(size.x / 2 + 6, size.y + 4), size + Vector2(12, 6))
	draw_rect(r, Color(1, 1, 1, 0.94))
	draw_rect(r, Color(0.1, 0.1, 0.1), false, 1.0)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -2), p + Vector2(5, -2), p + Vector2(0, 6)]), Color(1, 1, 1, 0.94))
	draw_string(font, Vector2(r.position.x + 6, r.position.y + size.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.1, 0.1, 0.1))
