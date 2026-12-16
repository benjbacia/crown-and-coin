extends SceneTree
## A staged screenshot of the Veterans' Roll: the muster screen at the end of an act, or with
## --roll the Fort tab in the next act, with veterans waiting to be rehired. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/muster_shot.gd -- --out=/tmp/muster.png [--roll]

var main
var frames := 0
var out_path := "/tmp/muster.png"
var show_roll := false

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a == "--roll":
			show_roll = true
	if show_roll:
		var w := World.new()
		w.setup(31)
		_stage(w)
		w._win_act("staged")
		var n2 := World.next_act(w)
		n2.gold = 2400
		n2.briefed = true
		GameLaunch._pending = {"mode": "world", "world": n2}
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

## Eight heroes of mixed levels and classes, a couple of friendships and one legendary piece.
func _stage(w: World) -> void:
	w.gold += 100000
	var c := w.castle()
	var guilds := [w.add_building("fighters_guild", Vector2i(c.pos) + Vector2i(-6, 4), true),
		w.add_building("archery_range", Vector2i(c.pos) + Vector2i(5, 4), true),
		w.add_building("temple", Vector2i(c.pos) + Vector2i(-6, -5), true)]
	var hs: Array[Hero] = []
	var levels := [9, 7, 6, 6, 5, 4, 3, 2]
	for i in levels.size():
		var g: Building = guilds[i % guilds.size()]
		var h := w.recruit(g)
		if h == null:
			continue
		h.level = levels[i]
		h.recompute_stats()
		hs.append(h)
	w._change_relation(hs[0].id, hs[4].id, 70.0)
	w._change_relation(hs[1].id, hs[5].id, 50.0)
	hs[5].gear_slots["body"] = "oathplate"

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		var w: World = main.world
		main.set_speed(0.0)
		if show_roll:
			main.hud.show_tab("fort")
			main.select_unit(w.castle().id)
			main.focus(w.castle().pos)
		else:
			w.briefed = true
			_stage(w)
			w._win_act("Varga Blackspire has fallen, and the Hold with her.")
			main.focus(w.castle().pos)
		main._update_camera(0.0)
		main._sync_units(0.1)
		main.hud.refresh()
	if frames == 14:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
