class_name Models
## Placeholder 3D models built from primitives, for the isometric RTS look.
## One world unit = one map tile. Everything faces +Z by default.
## These get replaced by real models in the art pass.

const KINGDOM := Color("2f6fd6")   # team colour for the crown
const CLASS_COLORS := {
	"myrmidon": Color("3b82f6"),
	"cavalier": Color("2f9e57"),
	"fighter": Color("d9482b"),
}

static var _mats: Dictionary = {}

static func mat(c: Color, unshaded := false) -> StandardMaterial3D:
	var key := "%s-%s" % [c.to_html(), unshaded]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats[key] = m
	return m

static func part(parent: Node3D, mesh: Mesh, c: Color, pos: Vector3, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(c)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m

static func cyl(top: float, bottom: float, h: float, sides := 10) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = sides
	m.rings = 1
	return m

static func sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2
	m.radial_segments = 10
	m.rings = 6
	return m

static func prism(x: float, y: float, z: float) -> PrismMesh:
	var m := PrismMesh.new()
	m.size = Vector3(x, y, z)
	return m

# ---------------------------------------------------------------- people

static func _person(root: Node3D, tunic: Color, skin: Color, y0 := 0.0, scale := 1.0) -> void:
	var s := scale
	part(root, box(0.07 * s, 0.22 * s, 0.08 * s), Color("4a3826"), Vector3(-0.06 * s, y0 + 0.11 * s, 0))
	part(root, box(0.07 * s, 0.22 * s, 0.08 * s), Color("4a3826"), Vector3(0.06 * s, y0 + 0.11 * s, 0))
	part(root, cyl(0.1 * s, 0.14 * s, 0.3 * s), tunic, Vector3(0, y0 + 0.37 * s, 0))
	part(root, sphere(0.09 * s), skin, Vector3(0, y0 + 0.6 * s, 0))

static func _sword(root: Node3D, at: Vector3) -> void:
	part(root, box(0.03, 0.34, 0.06), Color("dfe6ee"), at + Vector3(0, 0.17, 0), Vector3(0, 0, -15))
	part(root, box(0.14, 0.03, 0.04), Color("8a6a2a"), at)

static func _lance(root: Node3D, at: Vector3) -> void:
	part(root, cyl(0.02, 0.025, 1.1, 6), Color("8a6a2a"), at, Vector3(70, 0, 0))
	part(root, cyl(0.0, 0.05, 0.16, 6), Color("dfe6ee"), at + Vector3(0, 0.19, 0.52), Vector3(70, 0, 0))

static func _axe(root: Node3D, at: Vector3) -> void:
	part(root, cyl(0.022, 0.022, 0.5, 6), Color("6b4a22"), at + Vector3(0, 0.2, 0), Vector3(0, 0, -10))
	part(root, box(0.04, 0.16, 0.18), Color("aeb6bf"), at + Vector3(0.04, 0.42, 0.06))

static func hero(cls: String) -> Node3D:
	var root := Node3D.new()
	var c: Color = CLASS_COLORS.get(cls, KINGDOM)
	var skin := Color("f1c27d")
	match cls:
		"cavalier":
			# Horse
			part(root, box(0.26, 0.24, 0.62), Color("7a4b26"), Vector3(0, 0.42, 0))
			for p in [Vector3(-0.09, 0.15, 0.22), Vector3(0.09, 0.15, 0.22), Vector3(-0.09, 0.15, -0.22), Vector3(0.09, 0.15, -0.22)]:
				part(root, box(0.07, 0.3, 0.07), Color("5b3618"), p)
			part(root, box(0.14, 0.26, 0.14), Color("7a4b26"), Vector3(0, 0.62, 0.32), Vector3(-30, 0, 0))
			part(root, box(0.28, 0.06, 0.4), c, Vector3(0, 0.56, -0.02))  # saddle cloth
			part(root, cyl(0.08, 0.11, 0.26), c, Vector3(0, 0.76, -0.04))
			part(root, sphere(0.08), skin, Vector3(0, 0.96, -0.04))
			part(root, cyl(0.06, 0.09, 0.08), Color("c9ced6"), Vector3(0, 1.04, -0.04))
			_lance(root, Vector3(0.16, 0.78, 0.0))
		"fighter":
			_person(root, c, skin, 0.0, 1.12)
			part(root, box(0.36, 0.08, 0.12), Color("6b4a22"), Vector3(0, 0.52, 0))  # belt/shoulders
			_axe(root, Vector3(0.2, 0.15, 0.08))
		_:
			_person(root, c, skin)
			part(root, box(0.2, 0.05, 0.05), Color("2a2a2a"), Vector3(0, 0.66, 0))  # headband
			_sword(root, Vector3(0.17, 0.32, 0.08))
	# Team colour disc under every hero so they read at a glance.
	var disc := part(root, cyl(0.24, 0.24, 0.02, 16), Color(KINGDOM, 0.55), Vector3(0, 0.01, 0))
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root

static func monster(type_id: String) -> Node3D:
	var root := Node3D.new()
	match type_id:
		"goblin":
			_person(root, Color("6b8e23"), Color("7fbf3f"), 0.0, 0.8)
			part(root, box(0.04, 0.12, 0.05), Color("7fbf3f"), Vector3(-0.1, 0.5, 0), Vector3(0, 0, 50))
			part(root, box(0.04, 0.12, 0.05), Color("7fbf3f"), Vector3(0.1, 0.5, 0), Vector3(0, 0, -50))
			_axe(root, Vector3(0.15, 0.1, 0.06))
		"wolf":
			part(root, box(0.2, 0.2, 0.5), Color("7d7f86"), Vector3(0, 0.3, 0))
			part(root, box(0.16, 0.16, 0.2), Color("8d9098"), Vector3(0, 0.38, 0.3))
			part(root, box(0.08, 0.07, 0.12), Color("5d6068"), Vector3(0, 0.34, 0.44))
			for p in [Vector3(-0.07, 0.1, 0.17), Vector3(0.07, 0.1, 0.17), Vector3(-0.07, 0.1, -0.17), Vector3(0.07, 0.1, -0.17)]:
				part(root, box(0.06, 0.2, 0.06), Color("5d6068"), p)
			part(root, box(0.05, 0.05, 0.22), Color("7d7f86"), Vector3(0, 0.38, -0.33), Vector3(-30, 0, 0))
		"skeleton":
			_person(root, Color("e8e4d8"), Color("f4f1e6"))
			part(root, box(0.03, 0.03, 0.03), Color("200000"), Vector3(-0.035, 0.62, 0.08))
			part(root, box(0.03, 0.03, 0.03), Color("200000"), Vector3(0.035, 0.62, 0.08))
			_lance(root, Vector3(0.15, 0.4, 0.0))
		"cutthroat":
			_person(root, Color("6b4a2b"), Color("e0ac69"))
			part(root, cyl(0.03, 0.11, 0.14), Color("1e1e1e"), Vector3(0, 0.68, 0))  # hood
			_sword(root, Vector3(0.17, 0.32, 0.08))
	var disc := part(root, cyl(0.22, 0.22, 0.02, 16), Color(0.85, 0.15, 0.1, 0.5), Vector3(0, 0.01, 0))
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root

static func caravan() -> Node3D:
	var root := Node3D.new()
	part(root, box(0.5, 0.2, 0.8), Color("8a5a2b"), Vector3(0, 0.3, 0))
	part(root, cyl(0.28, 0.28, 0.8, 10), Color("efe6d0"), Vector3(0, 0.42, 0), Vector3(90, 0, 0), Vector3(1, 1, 0.8))
	for p in [Vector3(-0.27, 0.13, 0.25), Vector3(0.27, 0.13, 0.25), Vector3(-0.27, 0.13, -0.25), Vector3(0.27, 0.13, -0.25)]:
		part(root, cyl(0.12, 0.12, 0.05, 10), Color("3a2a1a"), p, Vector3(0, 0, 90))
	part(root, box(0.2, 0.3, 0.35), Color("7a4b26"), Vector3(0, 0.3, 0.65))
	return root

# ---------------------------------------------------------------- buildings

static func _house(root: Node3D, at: Vector3, w: float, h: float, d: float, wall: Color, roof: Color) -> void:
	part(root, box(w, h, d), wall, at + Vector3(0, h / 2, 0))
	part(root, prism(w + 0.08, h * 0.6, d + 0.08), roof, at + Vector3(0, h + h * 0.3, 0))
	part(root, box(w * 0.22, h * 0.5, 0.02), Color("3c2a14"), at + Vector3(0, h * 0.25, d / 2 + 0.01))

static func _tower(root: Node3D, at: Vector3, r: float, h: float, wall: Color, roof: Color) -> void:
	part(root, cyl(r, r * 1.08, h, 12), wall, at + Vector3(0, h / 2, 0))
	part(root, cyl(0.0, r * 1.3, r * 1.6, 12), roof, at + Vector3(0, h + r * 0.8, 0))

static func _banner(root: Node3D, at: Vector3, c: Color, h := 0.6) -> void:
	part(root, cyl(0.015, 0.015, h, 5), Color("3c2a14"), at + Vector3(0, h / 2, 0))
	part(root, box(0.02, 0.16, 0.26), c, at + Vector3(0, h - 0.1, 0.13))

static func building(type_id: String, size: int) -> Node3D:
	var root := Node3D.new()
	var s := float(size)
	var stone := Color("b8b2a6")
	var plaster := Color("e3d5b8")
	match type_id:
		"castle":
			var wall_h := 0.7
			for side in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
				var horiz: bool = side.z != 0.0
				part(root, box(s * 0.9 if horiz else 0.18, wall_h, 0.18 if horiz else s * 0.9), stone, side * s * 0.42 + Vector3(0, wall_h / 2, 0))
			for c in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
				_tower(root, c * s * 0.42, 0.26, 1.2, stone.darkened(0.05), KINGDOM)
			part(root, box(1.3, 1.5, 1.3), stone.lightened(0.05), Vector3(0, 0.75, -0.1))
			part(root, prism(1.4, 0.7, 1.4), KINGDOM, Vector3(0, 1.85, -0.1))
			part(root, box(0.36, 0.5, 0.05), Color("2d2014"), Vector3(0, 0.25, s * 0.42 + 0.1))
			_banner(root, Vector3(0, 2.1, -0.1), Color("f6d55c"), 0.7)
		"village":
			_house(root, Vector3(-0.45, 0, 0.35), 0.55, 0.4, 0.5, plaster, Color("9a5b20"))
			_house(root, Vector3(0.45, 0, -0.1), 0.6, 0.45, 0.55, plaster, Color("a8642a"))
			_house(root, Vector3(-0.2, 0, -0.55), 0.5, 0.35, 0.45, plaster, Color("8e4f1a"))
			part(root, cyl(0.12, 0.14, 0.2), stone, Vector3(0.35, 0.1, 0.6))  # well
		"fencing_hall":
			_house(root, Vector3.ZERO, s * 0.8, 0.8, s * 0.7, plaster, CLASS_COLORS["myrmidon"])
			_sword(root, Vector3(0, 0.55, s * 0.36))
			_banner(root, Vector3(s * 0.35, 0, s * 0.3), KINGDOM)
		"cavalry_stable":
			_house(root, Vector3(-0.2, 0, 0), s * 0.55, 0.7, s * 0.8, Color("b98a52"), CLASS_COLORS["cavalier"])
			for z in [-0.6, -0.2, 0.2, 0.6]:
				part(root, box(0.05, 0.3, 0.05), Color("6b4a22"), Vector3(0.85, 0.15, z))
			part(root, box(0.04, 0.04, 1.3), Color("6b4a22"), Vector3(0.85, 0.27, 0))
		"fighters_guild":
			_house(root, Vector3.ZERO, s * 0.85, 0.75, s * 0.75, stone, CLASS_COLORS["fighter"])
			_axe(root, Vector3(0.0, 0.35, s * 0.39))
			_banner(root, Vector3(-s * 0.35, 0, s * 0.3), KINGDOM)
		"market":
			for i in 3:
				var x := -0.55 + i * 0.55
				var awn: Color = [Color("e53e3e"), Color("f6d55c"), Color("3182ce")][i]
				part(root, box(0.4, 0.3, 0.35), Color("8a6a2a"), Vector3(x, 0.15, 0.2))
				part(root, box(0.48, 0.04, 0.48), awn, Vector3(x, 0.55, 0.2), Vector3(12, 0, 0))
				for px in [-0.2, 0.2]:
					part(root, box(0.03, 0.55, 0.03), Color("6b4a22"), Vector3(x + px, 0.27, 0.42))
			_house(root, Vector3(0, 0, -0.55), 1.4, 0.5, 0.5, plaster, Color("d69e2e"))
		"tavern":
			_house(root, Vector3.ZERO, s * 0.8, 1.0, s * 0.7, Color("c9a77c"), Color("7b341e"))
			part(root, box(0.18, 0.6, 0.18), stone, Vector3(0.45, 1.3, -0.3))
			part(root, box(0.3, 0.2, 0.03), Color("6b4a22"), Vector3(0.55, 0.7, s * 0.36))
		"guard_tower":
			_tower(root, Vector3.ZERO, 0.3, 1.7, stone, Color("4a5568"))
			_banner(root, Vector3(0, 2.3, 0), KINGDOM, 0.4)
	return root

static func lair(type_id: String) -> Node3D:
	var root := Node3D.new()
	match type_id:
		"goblin_camp":
			for p in [Vector3(-0.5, 0, -0.3), Vector3(0.5, 0, -0.2), Vector3(0, 0, 0.45)]:
				part(root, cyl(0.0, 0.42, 0.8, 7), Color("7b5e2b"), p + Vector3(0, 0.4, 0))
			part(root, cyl(0.12, 0.16, 0.12, 8), Color("ff7a1a"), Vector3(0, 0.06, -0.1))
			_banner(root, Vector3(0.7, 0, 0.6), Color("b91c1c"), 1.0)
		"wolf_den":
			part(root, sphere(0.9), Color("6f675d"), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1.0, 0.7, 0.9))
			part(root, sphere(0.35), Color("120c08"), Vector3(0, 0.15, 0.62), Vector3.ZERO, Vector3(1, 0.8, 0.4))
			part(root, box(0.08, 0.3, 0.08), Color("e8e4d8"), Vector3(0.6, 0.1, 0.6), Vector3(0, 0, 70))
		"old_crypt":
			part(root, box(1.4, 0.9, 1.2), Color("6b7280"), Vector3(0, 0.45, 0))
			part(root, prism(1.5, 0.5, 1.3), Color("4b5563"), Vector3(0, 1.15, 0))
			part(root, box(0.4, 0.6, 0.04), Color("0b0b12"), Vector3(0, 0.3, 0.61))
			part(root, box(0.06, 0.5, 0.06), Color("d1d5db"), Vector3(0, 1.6, 0))
			part(root, box(0.3, 0.06, 0.06), Color("d1d5db"), Vector3(0, 1.7, 0))
		"outlaw_hideout":
			_house(root, Vector3.ZERO, 1.2, 0.6, 1.0, Color("6b4f2a"), Color("4a3519"))
			_banner(root, Vector3(0.6, 0, 0.5), Color("111111"), 1.1)
			for p in [Vector3(-0.7, 0, 0.6), Vector3(-0.8, 0, -0.4)]:
				part(root, cyl(0.12, 0.14, 0.3, 8), Color("7a5a33"), p + Vector3(0, 0.15, 0))
	return root

static func flag(c: Color) -> Node3D:
	var root := Node3D.new()
	part(root, cyl(0.025, 0.025, 1.2, 6), Color("3c2a14"), Vector3(0, 0.6, 0))
	part(root, box(0.02, 0.3, 0.45), c, Vector3(0, 1.0, 0.22))
	part(root, sphere(0.05), Color("f6d55c"), Vector3(0, 1.22, 0))
	return root
