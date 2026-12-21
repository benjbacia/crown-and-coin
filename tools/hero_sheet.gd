extends SceneTree
## Renders every hero class in Iron, Steel and Silver kits from the game's camera, close up
## and at game size, for checking the art. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s tools/hero_sheet.gd -- --out=/tmp/heroes.png [--size=9] [--dusk] [--classic] [--promoted] [--turn=180] [--tiers=silver]
## --promoted: every hero promoted. --turn=180: seen from behind.
## The heroes are shown as the game shows them: the gothic look, no ink outlines, on dark earth.
## --classic: the earlier rounded, ink-outlined heroes on grass (--gothic is still accepted).

const CLASSES := ["knight", "myrmidon", "fighter", "brigand", "pirate", "archer", "thief", "dancer",
	"mage", "monk", "shaman", "cleric", "cavalier", "troubadour", "pegasus_knight", "wyvern_rider"]
const TIERS := ["iron", "steel", "silver"]
const OUTLINE := 0.008   # keep in step with main.gd

var frames := 0
var rest := false   # --rest: the sculpt's own resting pose, without the class stance
var out_path := "/tmp/heroes.png"
var cam: Camera3D

func _init() -> void:
	var cam_size := 12.0
	var dusk := false
	var only := ""
	var gothic := true   # the game's look; --classic for the earlier ink-outlined heroes
	var promoted := false
	var turn := 0.0
	var tiers: Array = TIERS
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--size="):
			cam_size = float(a.substr(7))
		elif a == "--dusk":
			dusk = true
		elif a.begins_with("--tiers="):
			tiers = Array(a.substr(8).split(","))
		elif a.begins_with("--turn="):
			turn = float(a.substr(7))
		elif a == "--rest":
			rest = true
		elif a == "--promoted":
			promoted = true
		elif a == "--gothic":
			gothic = true
		elif a == "--classic":
			gothic = false
		elif a.begins_with("--only="):
			only = a.substr(7)
	var scene := Node3D.new()
	root.add_child(scene)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("5d7a3a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.9) if not dusk else Color(0.35, 0.42, 0.7)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.08
	HeroModels.gothic = gothic
	if gothic:
		env.background_color = Color("3a3630")
		env.ambient_light_color = Color(0.8, 0.78, 0.76)
		env.ambient_light_energy = 0.5
		env.adjustment_saturation = 1.0
		env.adjustment_contrast = 1.12
	we.environment = env
	scene.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.shadow_enabled = true
	if gothic:
		sun.light_color = Color("fff0dc")
		sun.light_energy = 1.1
	if dusk:
		sun.light_energy = 0.35
		sun.light_color = Color("8fa0d8")
	scene.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("5d7a3a") if not gothic else Color("3e3a33")
	gm.roughness = 1.0
	ground.material_override = gm
	scene.add_child(ground)
	var classes: Array = CLASSES if only == "" else only.split(",")
	# Lay the heroes out in screen space: columns along the camera's right, rows along its up.
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = cam_size
	cam.rotation_degrees = Vector3(-35, 45, 0)
	scene.add_child(cam)
	var right := cam.transform.basis.x
	var fwd_flat := Vector3(-cam.transform.basis.z.x, 0, -cam.transform.basis.z.z).normalized()
	var n := classes.size()
	var spacing := cam_size * 16.0 / 9.0 / (n + 0.6)
	for ti in tiers.size():
		for ci in n:
			var cls: String = classes[ci]
			var fams := Defs.class_gear(cls) if Defs.HERO_CLASSES.has(cls) else {}
			var gear := {}
			for slot: String in fams:
				gear[slot] = "%s_%s" % [tiers[ti], fams[slot]]
				if tiers[ti] == "legendary":
					for k: String in Defs.LEGENDARY_GEAR:
						if Defs.LEGENDARY_GEAR[k]["family"] == fams[slot]:
							gear[slot] = k
			var ws: Array = Defs.HERO_CLASSES[cls]["weapons"] if Defs.HERO_CLASSES.has(cls) else []   # "monarch" = the Captain
			var weapon := "%s_%s" % ["silver" if tiers[ti] == "legendary" else tiers[ti], ws[0]] if not ws.is_empty() else ""
			var h := Models.hero(cls, promoted, gear, weapon, 7 + ci * 13)
			var col := (ci - (n - 1) * 0.5) * spacing
			var row := (ti - (tiers.size() - 1) * 0.5) * cam_size * 0.3 / sin(deg_to_rad(35.0))
			h.position = right * col - fwd_flat * row
			h.rotation_degrees.y = 45.0 + 15.0 + turn
			h.scale = Vector3.ONE * 1.35   # as in the game
			if not gothic:   # as main.gd: the game draws no ink line on gothic heroes
				Models.outline(h, OUTLINE)
			scene.add_child(h)
			if not rest:
				HeroRig.animate(h, false, -1.0, 0.0, 0.0)   # standing as it does in the game
	cam.position = Vector3.ZERO - cam.transform.basis.z * -60.0 + Vector3(0, 0.5, 0)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 6:
		var img := root.get_texture().get_image()
		img.save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
