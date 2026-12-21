extends SceneTree
## Renders one class in its Iron, Steel and Silver kits side by side, close up, for judging
## detail. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/hero_closeup.gd -- --cls=knight --out=/tmp/knight.png [--gothic] [--size=1.6] [--turn=60]

const TIERS := ["iron", "steel", "silver"]

var frames := 0
var out_path := "/tmp/closeup.png"

func _init() -> void:
	var cls := "knight"
	var gothic := false
	var cam_size := 1.6
	var turn := 60.0
	var head := false   # --head: frame the face. --bare: leave the helm or hood off
	var bare := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--cls="):
			cls = a.substr(6)
		elif a.begins_with("--size="):
			cam_size = float(a.substr(7))
		elif a.begins_with("--turn="):
			turn = float(a.substr(7))
		elif a == "--head":
			head = true
		elif a == "--bare":
			bare = true
		elif a == "--gothic":
			gothic = true
	HeroModels.gothic = gothic
	var scene := Node3D.new()
	root.add_child(scene)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("3a3630") if gothic else Color("5d7a3a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.78, 0.76)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	we.environment = env
	scene.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_color = Color("fff0dc")
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	if head:
		sun.light_energy = 0.75
		env.adjustment_contrast = 1.0
	scene.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(50, 50)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("3e3a33") if gothic else Color("5d7a3a")
	gm.roughness = 1.0
	ground.material_override = gm
	scene.add_child(ground)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = cam_size
	cam.rotation_degrees = Vector3(-8 if head else -30, 45, 0)
	scene.add_child(cam)
	var right := cam.transform.basis.x
	var fams := Defs.class_gear(cls)
	var ws: Array = Defs.HERO_CLASSES[cls]["weapons"]
	for ti in TIERS.size():
		var gear := {}
		for slot: String in fams:
			gear[slot] = "%s_%s" % [TIERS[ti], fams[slot]]
		if bare:
			gear["head"] = ""
		var weapon := "%s_%s" % [TIERS[ti], ws[0]] if not ws.is_empty() else ""
		var h := Models.hero(cls, false, gear, weapon, 7 + (ti if head else 0))
		h.position = right * (ti - 1) * cam_size * 0.55
		h.rotation_degrees.y = turn
		h.scale = Vector3.ONE * 1.35
		if not gothic:
			if not HeroModels.gothic:   # as main.gd: the game draws no ink line on gothic heroes
				Models.outline(h, 0.008)
		scene.add_child(h)
	cam.position = -cam.transform.basis.z * -30.0 + Vector3(0, 0.55 if not head else 1.0 * float(HeroModels.BUILD.get(cls, {}).get("h", 1.0)) + (0.0 if not HeroModels.BUILD.get(cls, {}).has("mount") else 0.55), 0)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 6:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
