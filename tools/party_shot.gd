extends SceneTree
## A staged screenshot of an adventuring party: the leader selected, the party ringed, the hero
## card showing who rides with whom. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/party_shot.gd -- --out=/tmp/party.png [--tavern]

var main
var frames := 0
var out_path := "/tmp/party.png"
var show_tavern := false
var tavern: Building

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a == "--tavern":
			show_tavern = true
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		var w: World = main.world
		main.set_speed(0.0)
		w.time = Defs.DAY_LENGTH * 0.42
		w.gold += 100000
		w.briefed = true
		var c := w.castle()
		var hall := w.add_building("fighters_guild", Vector2i(c.pos) + Vector2i(-30, 30), true)
		var temple := w.add_building("temple", Vector2i(c.pos) + Vector2i(-24, 30), true)
		var range_b := w.add_building("archery_range", Vector2i(c.pos) + Vector2i(-18, 30), true)
		tavern = w.add_building("tavern", Vector2i(c.pos) + Vector2i(4, 4), true)
		var at := c.pos + Vector2(-2.0, 5.0)
		var hs: Array[Hero] = [w.recruit(hall, "fighter"), w.recruit(range_b, "archer"), w.recruit(temple, "cleric"), w.recruit(hall, "fighter"), w.recruit(range_b, "archer")]
		hs[0].level = 5
		hs[0].recompute_stats()
		for i in hs.size():
			hs[i].pos = at + Vector2(i * 1.3, (i % 2) * 1.0)
			hs[i].last_pos = hs[i].pos
		if not show_tavern:
			for i in 3:
				for j in range(i + 1, 3):
					w._change_relation(hs[i].id, hs[j].id, 45.0)
			Party.form(w, [hs[0], hs[1]], "tavern")
			Party.join(w, Party.of(w, hs[0]), hs[2], "")
			main.select_unit(hs[0].id)
		else:
			main.select_unit(tavern.id)
		main.focus(c.pos + Vector2(0.5, 4.0))
		main.cam_size = 9.0
		main._update_camera(0.0)
		main._sync_units(0.1)
	if frames == 14:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
