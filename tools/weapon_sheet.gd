extends SceneTree
## Renders every weapon type in Iron, Steel and Silver, laid flat, for judging their shapes.
## Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/weapon_sheet.gd -- --out=/tmp/weapons.png [--gothic]

const ROWS := [["sword", "mercenary"], ["sword", "myrmidon"], ["sword", "thief"], ["axe", "fighter"], ["axe", "brigand"], ["lance", "knight"], ["lance", "cavalier"], ["bow", "archer"]]
const TIERS := ["iron", "steel", "silver"]

var frames := 0
var out_path := "/tmp/weapons.png"

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a == "--gothic":
			HeroModels.gothic = true
	var scene := Node3D.new()
	root.add_child(scene)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2c2a30")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 0.9)
	env.ambient_light_energy = 0.6
	we.environment = env
	scene.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.light_energy = 1.0
	scene.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.0
	cam.position = Vector3(0, 0, 5)
	scene.add_child(cam)
	var win := DisplayServer.window_get_size()
	var width := float(win.x) / float(win.y)
	var n := ROWS.size() * TIERS.size()
	for i in n:
		var row: Array = ROWS[i / TIERS.size()]
		var tier: String = TIERS[i % TIERS.size()]
		var holder := Node3D.new()
		var j := {"s": 1.0, "w": 1.0, "hand_r": Vector3.ZERO, "hand_l": Vector3.ZERO}
		HeroModels._weapon(holder, j, String(row[1]), "%s_%s" % [tier, row[0]], {"cls": row[1], "pose": ""})
		# Stand the weapon upright with its flat toward the camera.
		var dir: Vector3 = j.get("w_dir", Vector3.UP)
		var edge: Vector3 = j.get("w_edge", Vector3.RIGHT)
		var frame := HeroRig._frame(dir, edge)
		var turned := Node3D.new()
		turned.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(25.0)) * frame.inverse(), Vector3.ZERO)
		turned.add_child(holder)
		var cell := Node3D.new()
		cell.add_child(turned)
		var col := i % 12
		var line := i / 12
		var tall := String(row[0]) == "lance"
		var kind := String(row[0])
		var k := 0.5 if tall else (0.62 if kind == "axe" else 0.8)
		cell.position = Vector3((col - 5.5) * width / 12.4, (0.5 - line) * 0.5 - (0.2 if tall else (0.0 if kind == "bow" else (0.16 if kind == "axe" else 0.1))), 0)
		cell.scale = Vector3.ONE * k
		HeroModels.bake_scales(cell)
		scene.add_child(cell)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 6:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
