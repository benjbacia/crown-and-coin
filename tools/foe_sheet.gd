extends SceneTree
## Renders monsters side by side for judging their models and attack poses. Needs a display
## (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1800x700 -s tools/foe_sheet.gd -- --out=/tmp/foes.png [--only=goblin,wolf] [--classic] [--size=1.8] [--turn=60] [--hold=0.45] [--walk] [--frames=48 --dir=/tmp/foes]

var frames := 0
var out_path := "/tmp/foes.png"
var foes: Array = []
var hold := -1.0
var walk := false
var walk_t := 0.3
var total := 0
var out_dir := ""
var fps := 16.0

func _init() -> void:
	var ids: Array = Defs.MONSTERS.keys()
	var cam_size := 1.8
	var turn := 60.0
	var gothic := true
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--only="):
			ids = Array(a.substr(7).split(","))
		elif a.begins_with("--size="):
			cam_size = float(a.substr(7))
		elif a.begins_with("--turn="):
			turn = float(a.substr(7))
		elif a.begins_with("--hold="):
			hold = float(a.substr(7))
		elif a.begins_with("--frames="):
			total = int(a.substr(9))
		elif a.begins_with("--dir="):
			out_dir = a.substr(6)
		elif a.begins_with("--t="):
			walk_t = float(a.substr(4))
		elif a == "--walk":
			walk = true
		elif a == "--classic":
			gothic = false
	HeroModels.gothic = gothic
	if out_dir != "":
		DirAccess.make_dir_recursive_absolute(out_dir)
	var scene := Node3D.new()
	root.add_child(scene)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("3a3630")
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
	scene.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("3e3a33")
	gm.roughness = 1.0
	ground.material_override = gm
	scene.add_child(ground)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = cam_size
	cam.rotation_degrees = Vector3(-30, 45, 0)
	scene.add_child(cam)
	var right := cam.transform.basis.x
	var win := DisplayServer.window_get_size()
	var aspect := float(win.x) / float(win.y)
	var n := ids.size()
	for i in n:
		var m := (Models.hero(String(ids[i]).substr(5)) if String(ids[i]).begins_with("hero:") else Models.monster(String(ids[i])))
		m.position = right * (i - (n - 1) * 0.5) * cam_size * aspect / (n + 0.3) * 0.94
		m.rotation_degrees.y = turn
		m.scale = Vector3.ONE * 1.35
		if not gothic:
			Models.outline(m, 0.016)
		scene.add_child(m)
		foes.append(m)
	cam.position = -cam.transform.basis.z * -30.0 + Vector3(0, cam_size * 0.3, 0)

func _pose(p: float, moving: bool, t: float) -> void:
	for m: Node3D in foes:
		if m.has_meta("rig"):
			m.position.y = HeroRig.animate(m, moving, p, t, 0.0)
		elif m.has_meta("beast"):
			m.position.y = GothicFoes.animate(m, moving, p, t, 0.0)

func _process(_d: float) -> bool:
	frames += 1
	if total > 0:
		# First half walking, second half attacking twice.
		var f := frames - 1
		var half := total / 2
		if f < half:
			_pose(-1.0, true, f / fps)
		else:
			_pose(fmod(float(f - half) / (half / 2.0), 1.0), false, f / fps)
		if frames >= 3:
			root.get_texture().get_image().save_png("%s/f%03d.png" % [out_dir, frames - 3])
		if frames >= total + 2:
			print("saved ", total, " frames")
			quit(0)
		return false
	_pose(hold, walk, walk_t if walk else 0.0)
	if frames == 6:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
