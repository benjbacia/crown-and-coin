extends SceneTree
## Staged screenshots of side missions. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/mission_shot.gd -- --act=1 --out=/tmp/missions.png
## --mode=map (default) frames the act's named mission monster with the tracker open;
## --mode=letter opens that mission's letter; --mode=site frames a job to find something or raze a lair.

var main
var frames := 0
var out_path := "/tmp/missions.png"
var act := 1
var mode := "map"

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--act="):
			act = int(a.substr(6))
		elif a.begins_with("--mode="):
			mode = a.substr(7)
	var w := World.new()
	w.setup(3, act)
	w.briefed = true
	GameLaunch._pending = {"mode": "world", "world": w}
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		var w: World = main.world
		main.set_speed(0.0)
		w.time = Defs.DAY_LENGTH * 6.42
		w.last_day = w.day_number()
		for v: Building in w.buildings_of("village"):
			v.visited = true
			w.reveal(v.pos, 9.0)
		if act == 5:
			w.add_story_hero(Defs.ACTS[2]["joins"][0])
		for d: Dictionary in Defs.side_missions(act):
			Missions.offer(w, d)
		Missions.update(w)
		var shown := {}
		for m: Dictionary in Missions.active(w):
			var kind: String = Defs.side_mission(String(m["key"]))["kind"]
			if (mode == "site") == (kind != "slay") and (shown.is_empty() or kind == "raze"):
				shown = m
		if shown.is_empty():
			shown = Missions.active(w)[0]
		var p: Vector2 = shown["pos"]
		w.reveal(p, 9.0)
		main.selected_id = int(shown["target_id"])
		main.focus(p + Vector2(0.5, 1.5))
		main.cam_size = 8.0
		main._update_camera(0.0)
		main._sync_units(0.1)
		if mode == "letter":
			main.open_mission(String(shown["key"]))
	if frames == 14:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
