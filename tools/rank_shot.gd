extends SceneTree
## A staged in-game screenshot of gear and rank on the heroes: each row is the same classes
## in Iron, then Steel, then Silver kit, then Silver and promoted, standing by the castle in
## the real game view with the interface hidden. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/rank_shot.gd -- --out=/tmp/rank.png [--classes=knight,mage,...] [--zoom=7] [--turn]
## --turn: the heroes face away, to show capes and quivers.

const TIERS := ["iron", "steel", "silver", "silver"]

var main
var frames := 0
var out_path := "/tmp/rank.png"
var classes: Array = ["knight", "fighter", "brigand", "myrmidon", "pirate", "archer", "thief", "dancer"]
var zoom := 7.0
var turn := false
var gap := 0.8
var made: Array = []

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--classes="):
			classes = Array(a.substr(10).split(","))
		elif a.begins_with("--zoom="):
			zoom = float(a.substr(7))
		elif a.begins_with("--gap="):
			gap = float(a.substr(6))
		elif a == "--turn":
			turn = true
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		var w: World = main.world
		main.set_speed(0.0)
		w.time = Defs.DAY_LENGTH * 0.42   # early afternoon
		w.gold += 100000
		var c := w.castle()
		var guilds := {}
		var spot := Vector2i(c.pos) + Vector2i(-40, -10)
		var at := c.pos + Vector2(6.5, -6.5)
		w.reveal(at, 18.0)
		for row in TIERS.size():
			for i in classes.size():
				var cls: String = classes[i]
				var gname: String = Defs.HERO_CLASSES[cls]["guild"]
				var gkey := "%s%d" % [gname, row]
				if not guilds.has(gkey):
					guilds[gkey] = w.add_building(gname, spot + Vector2i((guilds.size() % 8) * 5, -(guilds.size() / 8) * 5), true)
				var h: Hero = w.recruit(guilds[gkey], cls)
				if h == null:
					continue
				var fams := Defs.class_gear(cls)
				for slot: String in fams:
					h.gear_slots[slot] = "%s_%s" % [TIERS[row], fams[slot]]
				var ws: Array = Defs.HERO_CLASSES[cls]["weapons"]
				if not ws.is_empty():
					h.weapon_item = "%s_%s" % [TIERS[row], ws[0]]
				h.promoted = row == 3 and (Defs.HERO_CLASSES[cls] as Dictionary).has("promotion")
				h.recompute_stats()
				# Rows run toward the camera, so the plainest kit stands at the back.
				h.pos = at + Vector2(1, -1) * (i - classes.size() * 0.5 + 0.5) * gap + Vector2(1, 1) * (row - 1.5) * gap * 1.25
				h.bark_timer = 0.0
				made.append(h)
		main.focus(at)
		main.cam_size = zoom
		main._update_camera(0.0)
		main._sync_units(0.1)
		main.hud.visible = false
		var cam: Camera3D = main.get_viewport().get_camera_3d()
		var to_cam := cam.global_transform.basis.z
		for h: Hero in made:
			var n: Node3D = main.unit_nodes.get(h.id)
			if n != null:
				n.rotation.y = atan2(to_cam.x, to_cam.z) + (PI if turn else 0.0) + 0.35
	if frames == 14:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
