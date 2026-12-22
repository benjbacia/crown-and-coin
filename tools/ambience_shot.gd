extends SceneTree
## A staged in-game screenshot of the wilds and the weather: smoke, windows, deer, crows and the sky,
## round the fort at the hour and in the weather you choose. Needs a display (or xvfb):
## xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/ambience_shot.gd -- --out=/tmp/ambience.png --hour=0.42 --sky=rain --zoom=9
## --hour is the fraction of the day (0.42 afternoon, 0.8 dusk, 0.95 night); --sky is clear, rain, storm, fog or snow;
## --frames is how long to wait before the shot (default 40; smoke wants about 200); --zoom is the camera size (smaller is closer); --day picks the day (and so the season: 1 spring, 31 summer...).

var main
var frames := 0
var out_path := "/tmp/ambience.png"
var hour := 0.42
var sky := "clear"
var zoom := 9.0
var day := 12
var forge := Vector2.ZERO
var shot_at := 40   # frames to wait: smoke and rain need a few seconds to fill the air

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--hour="):
			hour = float(a.substr(7))
		elif a.begins_with("--sky="):
			sky = a.substr(6)
		elif a.begins_with("--zoom="):
			zoom = float(a.substr(7))
		elif a.begins_with("--day="):
			day = int(a.substr(6))
		elif a.begins_with("--frames="):
			shot_at = int(a.substr(9))
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		var w: World = main.world
		main.set_speed(0.0)
		w.time = Defs.DAY_LENGTH * (float(day - 1) + hour)
		w.explored.fill(1)
		w.explored_count = World.W * World.H
		var c := w.castle()
		w.gold += 100000
		# A tavern and a forge close to the camera, so there is smoke to see.
		var base := Vector2i(c.pos) + Vector2i(1, 4)
		var spots := {"tavern": Vector2i(-5, 1), "blacksmith": Vector2i(3, 2), "market": Vector2i(-2, 7)}
		for t: String in spots:
			var spot: Vector2i = base + spots[t]
			if w._footprint_free(spot, 2, 0):
				var b := w.add_building(t, spot, true)
				if t == "blacksmith":
					forge = b.pos
		# A herd of deer, a few hares and a murder of crows close to the camera.
		w.critters.clear()
		w.wildlife_seeded = true
		var where := c.pos + Vector2(1.5, 3.5)
		for i in 14:
			var cr := Critter.new()
			w.critter_seq += 1
			cr.id = w.critter_seq
			cr.kind = ["deer", "deer", "hare", "crow"][i % 4]
			cr.pos = where + Vector2.from_angle(i * 1.3) * (3.0 + (i % 5))
			cr.goal = cr.pos
			cr.rest_until = 1.0e9
			w.critters.append(cr)
		main.focus(forge if forge != Vector2.ZERO and zoom < 7.0 else where)
		main.cam_size = zoom
		main._update_camera(0.0)
		main.dark = 0.0
	if frames >= 2:
		# Pin the sky to what was asked for, whatever the seed says.
		Weather.set_override(sky)
	if frames == shot_at:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
