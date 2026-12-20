extends SceneTree
## Close-ups of hero heads: one column a class and view (three-quarter front, then back),
## one row a helm tier. For judging helms and hats. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/head_shot.gd -- --out=/tmp/heads.png --classes=knight,mage [--tiers=iron,steel,silver] [--promoted] [--span=0.34]

var out_path := "/tmp/heads.png"
var frames := 0

func _init() -> void:
	var classes: Array = ["knight", "fighter"]
	var tiers: Array = ["iron", "steel", "silver"]
	var promoted := false
	var span := 0.34   # how much of the figure, from the top of the head down, a cell shows
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--classes="):
			classes = Array(a.substr(10).split(","))
		elif a.begins_with("--tiers="):
			tiers = Array(a.substr(8).split(","))
		elif a.begins_with("--span="):
			span = float(a.substr(7))
		elif a == "--promoted":
			promoted = true
	var fit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/heroes/fit.json"))
	var bg := ColorRect.new()
	bg.color = Color("2a2a2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var grid := GridContainer.new()
	grid.columns = classes.size() * 2
	grid.position = Vector2(8, 8)
	root.add_child(grid)
	var px := int(minf(1580.0 / (classes.size() * 2), 880.0 / tiers.size())) - 4
	for ti in tiers.size():
		for ci in classes.size():
			var cls: String = classes[ci]
			var fams := Defs.class_gear(cls)
			var ws: Array = Defs.HERO_CLASSES[cls]["weapons"]
			var gear := {}
			for slot: String in fams:
				gear[slot] = "%s_%s" % [tiers[ti], fams[slot]]
			for view in 2:
				var vp := SubViewport.new()
				vp.size = Vector2i(px, px)
				vp.own_world_3d = true
				vp.msaa_3d = Viewport.MSAA_4X
				var env := WorldEnvironment.new()
				env.environment = Environment.new()
				env.environment.background_mode = Environment.BG_COLOR
				env.environment.background_color = Color("7d9a66")
				env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
				env.environment.ambient_light_color = Color.WHITE
				env.environment.ambient_light_energy = 0.55
				vp.add_child(env)
				var sun := DirectionalLight3D.new()
				sun.rotation_degrees = Vector3(-45, 30, 0)
				sun.light_energy = 1.1
				vp.add_child(sun)
				var h := HeroModels.hero(cls, promoted, gear, "%s_%s" % [tiers[ti], ws[0]] if not ws.is_empty() else "", 1)
				Models.outline(h, 0.008)
				vp.add_child(h)
				HeroRig.animate(h, false, -1.0, 0.0, 0.0)
				var top := Vector3(0, 0.8, 0)
				if fit.has(cls):
					var t: Array = fit[cls]["head"]["top"]
					top = Vector3(float(t[0]), float(t[1]), float(t[2]))
				var turn := 30.0 if view == 0 else 205.0
				h.rotation_degrees.y = turn
				var at := Basis(Vector3.UP, deg_to_rad(turn)) * Vector3(-top.x, top.y, top.z)
				var cam := Camera3D.new()
				cam.projection = Camera3D.PROJECTION_ORTHOGONAL
				cam.size = span
				cam.rotation_degrees.x = -10.0
				cam.position = at + Vector3(0, -span * 0.22, 0) + cam.basis.z * 4.0
				vp.add_child(cam)
				var tr := TextureRect.new()
				tr.texture = vp.get_texture()
				tr.custom_minimum_size = Vector2(px, px)
				grid.add_child(vp)
				grid.add_child(tr)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 6:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
