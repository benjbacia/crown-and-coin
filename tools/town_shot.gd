extends SceneTree
## A staged in-game screenshot: a line-up of heroes in mixed gear beside the castle, in the
## real game view. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/town_shot.gd -- --out=/tmp/town.png

const LINEUP := [
	["knight", "silver", "silver", "silver"], ["myrmidon", "silver", "silver", ""], ["mage", "silver", "steel", ""],
	["brigand", "steel", "silver", ""], ["cleric", "silver", "silver", ""], ["archer", "steel", "steel", "silver"],
	["cavalier", "steel", "steel", "steel"], ["fighter", "iron", "steel", ""], ["thief", "silver", "silver", ""],
	["dancer", "steel", "iron", "silver"], ["knight", "iron", "iron", "silver"], ["monk", "iron", "steel", ""],
]

var main
var frames := 0
var out_path := "/tmp/town.png"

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
		w.time = Defs.DAY_LENGTH * 0.42   # early afternoon
		w.gold += 100000
		var c := w.castle()
		var guilds := {}
		var spot := Vector2i(c.pos) + Vector2i(-30, 30)
		var at := c.pos + Vector2(-1.5, 4.5)
		for i in LINEUP.size():
			var row: Array = LINEUP[i]
			var cls: String = row[0]
			var gname: String = Defs.HERO_CLASSES[cls]["guild"]
			if not guilds.has(gname):
				guilds[gname] = w.add_building(gname, spot + Vector2i(guilds.size() * 5, 0), true)
			var h: Hero = w.recruit(guilds[gname], cls)
			if h == null:
				continue
			var fams := Defs.class_gear(cls)
			for k in 3:
				var slot: String = ["body", "head", "extra"][k]
				if fams.has(slot) and row[k + 1] != "":
					h.gear_slots[slot] = "%s_%s" % [row[k + 1], fams[slot]]
			var ws: Array = Defs.HERO_CLASSES[cls]["weapons"]
			if not ws.is_empty():
				h.weapon_item = "%s_%s" % [row[1], ws[0]]
			h.recompute_stats()
			h.pos = at + Vector2((i % 6) * 1.15 + (i / 6) * 0.6, (i / 6) * 1.5)
			h.last_pos = h.pos
		main.focus(c.pos + Vector2(1.5, 3.5))
		main.cam_size = 8.0
		main._update_camera(0.0)
		main._sync_units(0.1)
	if frames == 12:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
