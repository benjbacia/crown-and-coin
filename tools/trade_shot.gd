extends SceneTree
## A staged screenshot of a Trading Post with its route shown, a caravan at the gate and a
## Waystation out by the village. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/trade_shot.gd -- --out=/tmp/trade.png

var main
var frames := 0
var out_path := "/tmp/trade.png"

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		var w: World = main.world
		main.set_speed(0.0)
		w.time = Defs.DAY_LENGTH * 0.3
		w.gold += 5000
		w.fort_rank = 2
		var c := w.castle()
		var at := Vector2i(c.pos)
		var vs: Array = w.buildings_of("village")
		for v in vs:
			v.visited = true
		vs.sort_custom(func(a, b): return c.pos.distance_to(a.pos) < c.pos.distance_to(b.pos))
		var v: Building = vs[0]
		var dir := (v.pos - c.pos).normalized()
		var post := w.add_building("trading_post", w.find_spot(c.pos + dir * 5.0, 0.0, 2.0, 2), true)
		Trade.set_route(w, post, v)
		post.standing = true
		w.add_building("market", at + Vector2i(-6, 2), true)
		var ws := w.add_building("waystation", w.find_spot(v.pos - dir * 3.5, 0.0, 1.5, 1), true)
		var mid := (post.pos + v.pos) / 2.0
		w.reveal(mid, post.pos.distance_to(v.pos) / 2.0 + 6.0)
		Trade.dawn(w)
		var guild := w.add_building("cavalry_stable", w.find_spot(c.pos - dir * 5.0, 0.0, 2.0, 2), true)
		var h := w.recruit(guild)
		for u in w.units.values():
			if u is Caravan and h != null:
				h.pos = u.pos + Vector2(0.9, 0.5)
		var wreck := w._add_treasure("wreck", Vector2(w.nearest_passable(Vector2i(mid + dir.orthogonal() * 2.0))) + Vector2(0.5, 0.5))
		wreck.gold = 48
		wreck.until = w.day() + 1.0
		main.selected_id = post.id
		main.focus(mid)
		main.cam_size = clampf(post.pos.distance_to(v.pos) * 0.5 + 3.0, 7.0, 16.0)
		main._update_camera(0.0)
		main._sync_units(0.1)
		print("waystation at ", ws.pos, " village ", v.pos, " post ", post.pos)
	if frames == 14:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
