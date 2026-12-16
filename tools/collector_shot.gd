extends SceneTree
## A staged screenshot of a tax collector on the rounds, with an Undercroft open in town and its
## vermin about. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/collector_shot.gd -- --out=/tmp/collector.png

var main
var frames := 0
var out_path := "/tmp/collector.png"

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
		w.gold += 5000
		var c := w.castle()
		var at := Vector2i(c.pos)
		var market := w.add_building("market", at + Vector2i(4, 2), true)
		w.add_building("tavern", at + Vector2i(-6, 2), true)
		var u := w.add_lair("undercroft", at + Vector2i(-2, 6))
		u.display_name = "Undercroft by the Tavern"
		var col: TaxCollector = w.collectors()[0]
		col.inside = false
		col.state = "rounds"
		col.carrying = 180
		col.stop_id = market.id
		col.pos = c.pos + Vector2(2.2, 3.6)
		var rat := w.spawn_monster(u, "cellar_rat")
		rat.pos = u.pos + Vector2(1.4, 1.0)
		var rat2 := w.spawn_monster(u, "cellar_rat")
		rat2.pos = u.pos + Vector2(-1.2, 1.4)
		var lurker := w.spawn_monster(u, "sump_lurker")
		lurker.pos = u.pos + Vector2(0.4, 1.8)
		var guild := w.add_building("fighters_guild", at + Vector2i(6, -4), true)
		var h := w.recruit(guild, "fighter")
		if h != null:
			h.pos = col.pos + Vector2(-1.0, 1.0)
		main.selected_id = col.id
		main.focus(c.pos + Vector2(0.5, 4.0))
		main.cam_size = 7.0
		main._update_camera(0.0)
		main._sync_units(0.1)
	if frames == 14:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
