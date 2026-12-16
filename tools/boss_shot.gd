extends SceneTree
## A staged screenshot of the first level's goal: Blackspire Hold, its warlord and garrison, and a
## party at the muster point. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/boss_shot.gd -- --out=/tmp/boss.png
## Add --victory to show the victory screen instead.

var main
var frames := 0
var out_path := "/tmp/boss.png"
var victory := false

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a == "--victory":
			victory = true
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		var w: World = main.world
		main.set_speed(0.0)
		w.time = Defs.DAY_LENGTH * 10.42   # early afternoon, day 11
		w.last_day = w.day_number()
		w.gold += 100000
		var hold := w.hold()
		var lord := w.boss()
		w.reveal(hold.pos, 14.0)
		var guild := w.add_building("fighters_guild", Vector2i(w.castle().pos) + Vector2i(-30, 30), true)
		var f := w.place_flag("attack", lord, Vector2.ZERO, 2000)
		var rally := w.muster_point()
		for i in 3:
			var h: Hero = w.recruit(guild)
			h.level = 6
			h.pos = rally + Vector2(i * 0.9 - 0.9, 0.6 * (i % 2))
			h.last_pos = h.pos
			h.flag_id = f.id
			h.goal = "flag"
			f.assigned.append(h.id)
		if victory:
			lord.damage_by[f.assigned[0]] = 100.0
			lord.hp = 1.0
			var killer: Hero = w.get_unit(f.assigned[0])
			killer.acc = 1000
			w.strike(killer, lord, 999.0)
		main.focus(hold.pos + Vector2(0.5, 1.5))
		main.cam_size = 8.0
		main._update_camera(0.0)
		main._sync_units(0.1)
		if not victory:
			main.select_unit(lord.id)
	if frames == 14:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
