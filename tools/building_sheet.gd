extends SceneTree
## A staged in-game screenshot of buildings standing on the real ground, lit as in the game.
## --set=0 shows the Fort and town, 1 the guilds, 2 the shrines and the trade buildings.
## Needs a display (or xvfb):
## xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/building_sheet.gd -- --set=1 --out=/tmp/buildings.png

const SETS := [
	["village", "market", "blacksmith", "tavern", "guard_tower", "waystation"],
	["fencing_hall", "fighters_guild", "barracks", "archery_range", "cavalry_stable", "training_yard", "thieves_den", "mercenary_camp"],
	["temple", "lamp_chapel", "kindlers_hearth", "hollow_grove", "aerie", "wyvern_roost", "trading_post", "trading_wagon"],
]

var main
var frames := 0
var out_path := "/tmp/buildings.png"
var set_idx := 0

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--set="):
			set_idx = int(a.substr(6))
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		var w: World = main.world
		main.set_speed(0.0)
		w.time = Defs.DAY_LENGTH * 0.42
		w.explored.fill(1)
		w.explored_count = World.W * World.H
		main.hud.visible = false
		var c := w.castle()
		var names: Array = SETS[set_idx]
		var origin := Vector2i(c.pos) + Vector2i(-6, 8)
		if set_idx == 0:
			main.focus(c.pos + Vector2(0, 2))
		for i in names.size():
			var t := origin + Vector2i((i % 4) * 5 + (i / 4) * 2, (i / 4) * 5)
			w.add_building(names[i], t, true)
		if set_idx != 0:
			main.focus(Vector2(origin) + Vector2(8.5, 5.0))
		main.cam_size = 10.0 if set_idx == 0 else 9.0
		main._update_camera(0.0)
		main.terrain.refresh()
		main._sync_units(0.1)
	if frames == 14:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
