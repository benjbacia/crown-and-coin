extends SceneTree
## A staged screenshot of spirits showing: a gloomy hero slumped under a rain cloud, an elated one
## with sparks about them, a content one between, with the gloomy hero's card open (grudge shown).
## Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/mood_shot.gd -- --out=/tmp/mood.png

var main
var frames := 0
var out_path := "/tmp/mood.png"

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
		w.time = Defs.DAY_LENGTH * 0.42
		w.gold += 100000
		w.briefed = true
		var c := w.castle()
		var hall := w.add_building("fighters_guild", Vector2i(c.pos) + Vector2i(-30, 30), true)
		var range_b := w.add_building("archery_range", Vector2i(c.pos) + Vector2i(-18, 30), true)
		var at := c.pos + Vector2(-2.0, 5.0)
		var hs: Array[Hero] = [w.recruit(hall, "fighter"), w.recruit(range_b, "archer"), w.recruit(hall, "fighter")]
		var morale := [8.0, 55.0, 95.0]
		for i in hs.size():
			hs[i].pos = at + Vector2(i * 1.8, 0.0)
			hs[i].last_pos = hs[i].pos
			hs[i].morale = morale[i]
		hs[0].grudges = ["goblin"]
		w._change_relation(hs[0].id, hs[1].id, 45.0)
		main.select_unit(hs[0].id)
		main.focus(c.pos + Vector2(0.5, 4.0))
		main.cam_size = 7.0
		main._update_camera(0.0)
	if frames >= 2 and frames < 30:
		for h in main.world.heroes():
			h.bark_timer = 0.0
		main._sync_units(0.1)
	if frames == 30:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
