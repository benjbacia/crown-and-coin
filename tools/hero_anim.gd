extends SceneTree
## Renders an animation strip: heroes walking, then attacking, as numbered PNG frames for
## checking the rig and poses. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x600 -s tools/hero_anim.gd -- --classes=knight,mage --dir=/tmp/anim [--gothic] [--tier=silver] [--promoted] [--frames=48] [--size=2.4]
## --turn8: show the first class from all eight facings (a 4 x 2 grid) from the game's camera.
## --hold=0.5: freeze on one moment of the attack (0..1) and save a single frame.

var frames := 0
var total := 48
var out_dir := "/tmp/anim"
var heroes: Array = []
var hold := -1.0
var strip: Array = []   # --strip=0.2,0.4,...: one class frozen at each of these moments, side by side
var fps := 12.0

func _init() -> void:
	var classes := ["knight", "mage", "archer", "brigand"]
	var tier := "steel"
	var gothic := false
	var cam_size := 2.4
	var turn8 := false
	var promoted := false
	var pitch := -30.0   # --pitch=0 looks level, for judging poses from the side
	var lift := -1.0     # --lift=0.6: aim the camera this high, for close views
	var face := 70.0   # which way the heroes face (degrees; 135 is side-on to the camera)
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
		elif a == "--promoted":
			promoted = true
		elif a == "--gothic":
			gothic = true
		elif a == "--turn8":
			turn8 = true
		elif a.begins_with("--strip="):
			for v: String in a.substr(8).split(","):
				strip.append(float(v))
			hold = 0.0
		elif a.begins_with("--fps="):
			fps = float(a.substr(6))
		elif a.begins_with("--face="):
			face = float(a.substr(7))
		elif a.begins_with("--lift="):
			lift = float(a.substr(7))
		elif a.begins_with("--pitch="):
			pitch = float(a.substr(8))
		elif a.begins_with("--hold="):
			hold = float(a.substr(7))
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
	cam.rotation_degrees = Vector3(-35.0 if turn8 else pitch, 45, 0)
	scene.add_child(cam)
	var right := cam.transform.basis.x
	var fwd_flat := Vector3(-cam.transform.basis.z.x, 0, -cam.transform.basis.z.z).normalized()
	var win := DisplayServer.window_get_size()
	var aspect := float(win.x) / float(win.y)
	var n := 8 if turn8 else (strip.size() if not strip.is_empty() else classes.size())
	for i in n:
		var cls: String = classes[0 if turn8 or not strip.is_empty() else i]
		var fams := Defs.class_gear(cls) if Defs.HERO_CLASSES.has(cls) else {}
		var gear := {}
		for slot: String in fams:
			gear[slot] = "%s_%s" % [tier, fams[slot]]
		var ws: Array = Defs.HERO_CLASSES[cls]["weapons"] if Defs.HERO_CLASSES.has(cls) else []
		var h := Models.hero(cls, promoted, gear, "%s_%s" % [tier, ws[0]] if not ws.is_empty() else "", 7 if not strip.is_empty() else 7 + i)
		h.position = right * (i - (n - 1) * 0.5) * cam_size * aspect / (n + 0.4) * 0.9
		h.rotation_degrees.y = face
		if turn8:
			var col := i % 4
			var row := i / 4
			h.position = right * (col - 1.5) * cam_size * aspect / 4.3 - fwd_flat * (row - 0.5) * cam_size * 0.5 / sin(deg_to_rad(35.0))
			h.rotation_degrees.y = 45.0 + 180.0 - i * 45.0   # first one faces the camera, then turning clockwise
		h.scale = Vector3.ONE * 1.35
		if not gothic:
			if not HeroModels.gothic:   # as main.gd: the game draws no ink line on gothic heroes
				Models.outline(h, 0.008)
		scene.add_child(h)
		heroes.append(h)
	cam.position = -cam.transform.basis.z * -30.0 + Vector3(0, lift if lift >= 0.0 else cam_size * (0.17 if turn8 else 0.24), 0)

func _process(_d: float) -> bool:
	# First half walking, second half attacking twice.
	var f := frames
	var t := f / fps
	if hold >= 0.0:
		for i in heroes.size():
			HeroRig.animate(heroes[i], false, hold if strip.is_empty() else float(strip[i]), 0.0, 0.0)
		if frames == 4:
			root.get_texture().get_image().save_png(out_dir + "/hold.png")
			print("saved hold")
			quit(0)
		frames += 1
		return false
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
