extends SceneTree
## Every building side by side on open ground in the real game view, to check each one can be
## told from the others at a glance. Trees are hidden and the flattest clear field is used.
## --page=all shows all 24 from the zoomed-out camera; --page=0 the fighting guilds, 1 the shrines,
## roosts and defences, 2 trade and town, each close up. --labels writes the names underneath.
## Needs a display (or xvfb):
## xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/building_lineup.gd -- --seed=3 --page=all --labels --out=/tmp/lineup.png

const PAGES := [
	["fencing_hall", "fighters_guild", "barracks", "training_yard", "archery_range", "cavalry_stable", "mercenary_camp", "pirate_wreck", "thieves_den"],
	["temple", "lamp_chapel", "kindlers_hearth", "hollow_grove", "aerie", "wyvern_roost", "guard_tower", "castle"],
	["market", "trading_wagon", "trading_post", "waystation", "blacksmith", "tavern", "village"],
]

var main
var frames := 0
var out_path := "/tmp/lineup.png"
var page := "all"
var labels := false

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--page="):
			page = a.substr(7)
		elif a == "--labels":
			labels = true
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

## The top-left tile of the clearest w x h field: no water, hills or buildings, and the most plain grass.
func _field(w: World, fw: int, fh: int) -> Vector2i:
	var best := Vector2i(8, 8)
	var best_score := -1
	for y in range(4, World.H - fh - 4, 2):
		for x in range(4, World.W - fw - 4, 2):
			var score := 0
			for ty in range(y, y + fh):
				for tx in range(x, x + fw):
					var t := w.terrain[ty * World.W + tx]
					if t == Defs.TERRAIN_WATER or t == Defs.TERRAIN_MOUNTAIN or t == Defs.TERRAIN_MARSH or w.building_tiles.has(Vector2i(tx, ty)):
						score = -1
						break
					if t == Defs.TERRAIN_GRASS:
						score += 1
				if score < 0:
					break
			if score > best_score:
				best_score = score
				best = Vector2i(x, y)
	return best

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		var w: World = main.world
		main.set_speed(0.0)
		w.time = Defs.DAY_LENGTH * 0.42
		w.explored.fill(1)
		w.explored_count = World.W * World.H
		main.hud.visible = false
		main.overlay.visible = false
		var names: Array = []
		var cols := 4
		var gap := 5
		if page == "all":
			for p: Array in PAGES:
				names.append_array(p)
			cols = 6
			gap = 4
		else:
			names = PAGES[int(page)]
		var rows := int(ceil(names.size() / float(cols)))
		var origin := _field(w, cols * gap + 2, rows * gap + 2) + Vector2i(1, 1)
		for u: Unit in w.units.values():
			# Clear the field of wanderers, so nothing stands in front of a building.
			if not (u is Building) and u.pos.distance_to(Vector2(origin) + Vector2(cols * gap, rows * gap) / 2.0) < 30.0:
				u.pos = Vector2(2, 2)
		for i in names.size():
			var t := origin + Vector2i((i % cols) * gap, (i / cols) * gap)
			var b := w.add_building(names[i], t, true)
			if labels:
				var l := Label3D.new()
				l.text = b.display_name
				l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				l.no_depth_test = true
				l.pixel_size = 0.012 if page == "all" else 0.007
				l.outline_size = 10
				l.position = main.ground_pos(b.pos + Vector2(b.size, b.size) * 0.5 + Vector2(0.4, 0.4)) + Vector3(0, 0.05, 0)
				main.add_child(l)
		main.focus(Vector2(origin) + Vector2((cols - 1) * gap + 2, (rows - 1) * gap + 2) / 2.0)
		main.cam_size = 20.0 if page == "all" else 11.5 + maxi(rows - 2, 0) * 2.5
		main._update_camera(0.0)
		main.terrain.refresh()
		for f: Node3D in main.terrain.flora:
			f.visible = false
		for m: Array in main.terrain.mana_nodes + main.terrain.landmark_nodes:
			(m[0] as Node3D).visible = false
		main._sync_units(0.1)
	if frames == 14:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
