extends SceneTree
## A staged screenshot of the kingdom's enemies lined up on the green south of the castle,
## facing a few heroes, for checking how the monsters read in the game itself. Needs a
## display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/foe_shot.gd -- --out=/tmp/foes.png [--only=goblin,wolf]

var main
var frames := 0
var out_path := "/tmp/foes.png"
var ids: Array = ["goblin", "wolf", "skeleton", "poacher", "cutthroat", "raider", "warlord", "marsh_raider", "raider_captain",
	"kharrow_pike", "warmarshal", "cinder_sworn", "steward", "cellar_rat", "sump_lurker"]

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--only="):
			ids = Array(a.substr(7).split(","))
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
		# On screen, (1, -1) runs to the right and (1, 1) runs down.
		var at := c.pos + Vector2(1.0, 6.0)
		var cols := 5
		for i in ids.size():
			var p := at + Vector2(1, -1) * ((i % cols) - 2.0 + (0.5 if (i / cols) % 2 == 1 else 0.0)) * 1.25 + Vector2(1, 1) * (i / cols) * 1.15
			w.make_monster(String(ids[i]), 1, p)
		var hall := w.add_building("fighters_guild", Vector2i(c.pos) + Vector2i(-30, 30), true)
		for i in 2:
			var h: Hero = w.recruit(hall, "fighter")
			h.pos = at + Vector2(1, -1) * (i * 1.4 - 0.7) - Vector2(1, 1) * 1.6
			h.last_pos = h.pos
		main.focus(at + Vector2(1, 1) * 0.9)
		main.cam_size = 7.4
		main._update_camera(0.0)
		main._sync_units(0.1)
		for id in main.unit_nodes:
			var u: Unit = w.units.get(id)
			if u is Monster:
				(main.unit_nodes[id] as Node3D).rotation.y = 0.9
	if frames == 14:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
