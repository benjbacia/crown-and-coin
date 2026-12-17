extends SceneTree
## A close view of a sculpted hero's hand on its weapon, for judging grips.
## godot --path . --rendering-driver opengl3 --resolution 1600x800 -s tools/hand_shot.gd -- --cls=fighter --out=/tmp/hands.png [--hand=r] [--view=20] [--attack=0.4] [--size=0.4] [--tier=steel]

var frames := 0
var out_path := "/tmp/hands.png"

func _init() -> void:
	var cls := "fighter"
	var hand := "r"
	var attack := -1.0
	var size := 0.4
	var tier := "steel"
	var view := 20.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--cls="):
			cls = a.substr(6)
		elif a.begins_with("--hand="):
			hand = a.substr(7)
		elif a.begins_with("--attack="):
			attack = float(a.substr(9))
		elif a.begins_with("--size="):
			size = float(a.substr(7))
		elif a.begins_with("--view="):
			view = float(a.substr(7))
		elif a.begins_with("--tier="):
			tier = a.substr(7)
	HeroModels.gothic = true
	var scene := Node3D.new()
	root.add_child(scene)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("4a463e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.83, 0.8)
	env.ambient_light_energy = 0.7
	we.environment = env
	scene.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 1.0
	scene.add_child(sun)
	var ws: Array = Defs.HERO_CLASSES[cls]["weapons"]
	var weapon := "%s_%s" % [tier, ws[0]] if not ws.is_empty() else ""
	var h := HeroModels.hero(cls, false, {}, weapon)
	scene.add_child(h)
	HeroRig.animate(h, false, attack, 0.0, 0.0)
	var rig: Dictionary = h.get_meta("rig")
	var pv: Dictionary = rig["pivots"]
	var arm: Dictionary = rig["arm_" + hand]
	var at: Vector3 = HeroMeshes._rel(pv["farm_" + hand] as Node3D, h) * (Vector3(arm["hand"]) - Vector3(arm["el"]))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = size
	cam.rotation_degrees = Vector3(-20, view, 0)
	scene.add_child(cam)
	cam.position = at + cam.transform.basis.z * 3.0
	cam.current = true
	process_frame.connect(_tick)

func _tick() -> void:
	frames += 1
	if frames == 6:
		root.get_texture().get_image().save_png(out_path)
		quit(0)
