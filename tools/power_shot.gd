extends SceneTree
## A staged screenshot of a guild power being aimed: the Lamp Chapel at level 2 with Consecrate
## picked, the ring showing the ground it will bless, and its card with the power button.
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/power_shot.gd -- --out=/tmp/power.png

var main
var frames := 0
var out_path := "/tmp/power.png"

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
		w.gold += 3000
		w.time = Defs.DAY_LENGTH * 0.42
		var c := w.castle()
		w.reveal(c.pos, 16)
		Fort._finish_rank(w)
		var chapel := w.add_building("lamp_chapel", Vector2i(c.pos) + Vector2i(-5, 3), true)
		chapel.level = 2
		var barracks := w.add_building("barracks", Vector2i(c.pos) + Vector2i(3, 4), true)
		barracks.level = 2
		for g: Building in [chapel, chapel, barracks, barracks]:
			var h := w.recruit(g)
			h.pos = g.pos + Vector2(w.heroes().size() * 0.8 - 1.5, 1.7)
			h.last_pos = h.pos
		Fort.teach_all(w)
		w.consecrated.append({"pos": c.pos + Vector2(6.5, 8.5), "until": w.time + 100.0})
		main.select_unit(chapel.id)
		main.focus(c.pos + Vector2(0.5, 5.0))
		main.cam_size = 10.0
		main._update_camera(0.0)
		main._sync_units(0.1)
		main.hud.refresh()
		main.start_power(chapel)
		var sp: Vector2 = main.camera.unproject_position(main.ground_pos(c.pos + Vector2(-1.5, 8.0)))
		Input.warp_mouse(sp)
		var ev := InputEventMouseMotion.new()
		ev.position = sp
		ev.global_position = sp
		Input.parse_input_event(ev)
	if frames == 16:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
