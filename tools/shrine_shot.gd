extends SceneTree
## A staged screenshot of the rival shrines: the Lamp Chapel, Kindler's Hearth and Hollow Grove
## (the third set down directly, since only two may stand in play) beside the Temple, with the
## Lamp Chapel's card showing its patron and doubled blessing. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/shrine_shot.gd -- --out=/tmp/shrines.png

var main
var frames := 0
var out_path := "/tmp/shrines.png"

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	frames += 1
	var w: World = main.world
	if frames == 2:
		main.set_speed(0.0)
		w.briefed = true
		w.gold += 100000
		var c := w.castle()
		w.reveal(c.pos, 16)
		var chapel := w.add_building("lamp_chapel", Vector2i(c.pos) + Vector2i(-4, 3), true)
		w.add_building("kindlers_hearth", Vector2i(c.pos) + Vector2i(-1, 4), true)
		w.add_building("hollow_grove", Vector2i(c.pos) + Vector2i(2, 4), true)
		w.add_building("temple", Vector2i(c.pos) + Vector2i(5, 3), true)
		# Staged sole devotion, so the card shows the doubled blessing.
		w.shrine_alone_type = "lamp_chapel"
		w.shrine_alone_since = -Defs.DAY_LENGTH * 2.0
		w.shrine_devoted = true
		w.time = Defs.DAY_LENGTH * 0.42
		for cls in ["monk", "mage", "shaman"]:
			var g: Building = w.buildings_of({"monk": "lamp_chapel", "mage": "kindlers_hearth", "shaman": "hollow_grove"}[cls])[0]
			var h := w.recruit(g, cls)
			h.pos = g.pos + Vector2(0.3, 1.6)
			h.last_pos = h.pos
		main.select_unit(chapel.id)
		main.focus(c.pos + Vector2(0.5, 4.5))
		main.cam_size = 9.0
		main._update_camera(0.0)
		main._sync_units(0.1)
	if frames == 14:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
