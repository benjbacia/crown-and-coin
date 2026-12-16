extends SceneTree
## Staged screenshots of the Fort features in the real game view. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/fort_shot.gd -- --out=/tmp/fort
## Writes <out>-fort.png (the Fort tab, a Keep Out sign, a hero's skills) and <out>-bounties.png
## (likely takers on the bounty list, and a Captain's order being aimed).

var main
var frames := 0
var out_path := "/tmp/fort"
var hero: Hero

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	frames += 1
	var w: World = main.world
	if frames == 2:
		main.set_speed(0.0)
		w.time = Defs.DAY_LENGTH * 0.42
		w.gold += 100000
		var c := w.castle()
		w.reveal(c.pos, 16)
		Fort._finish_rank(w)   # a Stone Keep
		var hall := w.add_building("fighters_guild", Vector2i(c.pos) + Vector2i(3, 2), true)
		var temple := w.add_building("temple", Vector2i(c.pos) + Vector2i(-5, 2), true)
		w.add_building("guard_tower", Vector2i(c.pos) + Vector2i(-2, -5), true)
		hall.level = 3   # staged: a Stone Keep's guilds stop at level 2 in play
		temple.level = 2
		for i in 4:
			var h := w.recruit(hall if i < 3 else temple, "" if i < 3 else "cleric")
			h.pos = c.pos + Vector2(1.0 + i * 1.1, 4.5)
			h.last_pos = h.pos
			if i == 0:
				hero = h
		Fort.teach_all(w)
		hero.level = 6
		hero.recompute_stats()
		# A Keep Out sign over a goblin camp to the south-west, and an Attack bounty to the east.
		var lair: Lair = w.lairs()[0]
		var spot := c.pos + Vector2(-7, 8)
		w.reveal(spot, 6)
		w.place_flag("keepout", null, spot)
		var m := w.spawn_monster(lair)
		m.lair_id = 0
		m.pos = Vector2(w.nearest_passable(Vector2i(c.pos + Vector2(8, 5)))) + Vector2(0.5, 0.5)
		m.wander_to = m.pos
		w.reveal(m.pos, 4)
		w.place_flag("attack", m, Vector2.ZERO, 200)
		w.place_flag("explore", null, w.random_frontier(c.pos, 20.0), 100)
		Fort.update(w, Defs.TAKERS_EVERY + 0.1)
		main.select_unit(hero.id)
		main.hud.show_tab("fort")
		main.focus(c.pos + Vector2(0, 4))
		main.cam_size = 13.0
		main._update_camera(0.0)
		main._sync_units(0.1)
	if frames == 14:
		root.get_texture().get_image().save_png(out_path + "-fort.png")
		print("saved ", out_path + "-fort.png")
		main.hud.show_tab("bounties")
		main.select_unit(w.castle_id)
		main.set_mode("order:rallying_horn")
		Input.warp_mouse(main.camera.unproject_position(main.ground_pos(hero.pos)))
	if frames == 26:
		root.get_texture().get_image().save_png(out_path + "-bounties.png")
		print("saved ", out_path + "-bounties.png")
		quit(0)
	return false
