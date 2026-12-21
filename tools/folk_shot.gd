extends SceneTree
## A staged in-game screenshot of the town's people and its mood, at 1600x900. Needs a display (or xvfb):
## xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/folk_shot.gd -- --mood=steady --out=/tmp/folk.png
## --focus=<building type> centres the camera on one (e.g. tavern). --mood=steady|festive|cheer|dire|night   (festive: bunting and banners; cheer: a crowd round returning heroes;
## dire: boarded windows and a double guard; night: only the guards, with lanterns.) --size=N sets the camera (default 9).

var main
var frames := 0
var out_path := "/tmp/folk.png"
var mood := "steady"
var cam := 9.0
var focus_on := ""

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--mood="):
			mood = a.substr(7)
		elif a.begins_with("--focus="):
			focus_on = a.substr(8)
		elif a.begins_with("--size="):
			cam = float(a.substr(7))
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		var w: World = main.world
		main.set_speed(0.0)
		w.gold += 100000
		var c := w.castle()
		for t: String in ["tavern", "market", "temple", "blacksmith"]:
			for i in 400:
				var tile := Vector2i(c.pos + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(4.0, 10.0))
				if w._footprint_free(tile, int(Defs.BUILDINGS[t]["size"]), 0):
					var b := w.add_building(t, tile, true)
					b.hp = b.max_hp
					break
		for m: Monster in w.monsters():
			w.units.erase(m.id)
		w.time = Defs.DAY_LENGTH * (0.88 if mood == "night" else 0.3)
		w.town_spirit = 60.0
		match mood:
			"festive":
				w.town_festival_until = w.time + 999.0
				w.town_spirit = 95.0
			"dire":
				w.town_gloom_until = w.time + 999.0
				w.town_spirit = 8.0
		w.run_for(14.0)
		if mood == "cheer":
			var g := w.add_building("fighters_guild", Vector2i(c.pos) + Vector2i(-30, 30), true)
			var a: Hero = w.recruit(g, "fighter")
			var b: Hero = w.recruit(g, "fighter")
			a.pos = c.pos + Vector2(40, 0)
			b.pos = c.pos + Vector2(40, 1)
			w.run_for(1.0)
			a.pos = c.pos + Vector2(2.5, 4.5)
			b.pos = c.pos + Vector2(3.5, 4.5)
			w.run_for(9.0)
		var look: Vector2 = c.pos + Vector2(1.0, 3.0)
		if focus_on != "" and not w.buildings_of(focus_on).is_empty():
			look = (w.buildings_of(focus_on)[0] as Building).pos + Vector2(0.0, 1.5)
		main.focus(look)
		main.cam_size = cam
		main._update_camera(0.0)
		main._sync_units(0.1)
		main.folk_view._process(0.1)
		main.folk_view._process(0.1)
	if frames == 14:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
