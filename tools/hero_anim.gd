extends SceneTree
## Renders an animation strip: heroes walking, then attacking, as numbered PNG frames for
## checking the rig and poses. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x600 -s tools/hero_anim.gd -- --classes=knight,mage --dir=/tmp/anim [--gothic] [--tier=silver] [--frames=48] [--size=2.4]

var frames := 0
var total := 48
var out_dir := "/tmp/anim"
var heroes: Array = []
const FPS := 12.0

func _init() -> void:
	var classes := ["knight", "mage", "archer", "brigand"]
	var tier := "steel"
	var gothic := false
	var cam_size := 2.4
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--classes="):
			classes = Array(a.substr(10).split(","))
		elif a.begins_with("--dir="):
			out_dir = a.substr(6)
		elif a.begins_with("--tier="):
			tier = a.substr(7)
		elif a.begins_with("--frames="):
			total = int(a.substr(9))
		elif a.begins_with("--size="):
			cam_size = float(a.substr(7))
		elif a == "--gothic":
			gothic = true
	HeroModels.gothic = gothic
	DirAccess.make_dir_recursive_absolute(out_dir)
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
	we.environment = env
	scene.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_color = Color("fff0dc")
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	scene.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("3e3a33") if gothic else Color("5d7a3a")
	ground.material_override = gm
	scene.add_child(ground)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = cam_size
	cam.rotation_degrees = Vector3(-30, 45, 0)
	scene.add_child(cam)
	var right := cam.transform.basis.x
	var n := classes.size()
	for i in n:
		var cls: String = classes[i]
		var fams := Defs.class_gear(cls) if Defs.HERO_CLASSES.has(cls) else {}
		var gear := {}
		for slot: String in fams:
			gear[slot] = "%s_%s" % [tier, fams[slot]]
		var ws: Array = Defs.HERO_CLASSES[cls]["weapons"] if Defs.HERO_CLASSES.has(cls) else []
		var h := Models.hero(cls, false, gear, "%s_%s" % [tier, ws[0]] if not ws.is_empty() else "", 7 + i)
		h.position = right * (i - (n - 1) * 0.5) * cam_size * 16.0 / 9.0 / (n + 0.4) * 0.9
		h.rotation_degrees.y = 70.0
		h.scale = Vector3.ONE * 1.35
		if not gothic:
			Models.outline(h, 0.008)
		scene.add_child(h)
		heroes.append(h)
	cam.position = -cam.transform.basis.z * -30.0 + Vector3(0, 0.5, 0)

func _process(_d: float) -> bool:
	# First half walking, second half attacking twice.
	var f := frames
	var t := f / FPS
	var half := total / 2
	for i in heroes.size():
		var h: Node3D = heroes[i]
		var base_y := 0.0
		if f < half:
			h.position.y = base_y + HeroRig.animate(h, true, -1.0, t, 0.0)
		else:
			var p := fmod(float(f - half) / (half / 2.0), 1.0)
			h.position.y = base_y + HeroRig.animate(h, false, p, t, 0.0)
	if frames >= 2:
		root.get_texture().get_image().save_png("%s/f%03d.png" % [out_dir, frames - 2])
	frames += 1
	if frames >= total + 2:
		print("saved ", total, " frames to ", out_dir)
		quit(0)
	return false
