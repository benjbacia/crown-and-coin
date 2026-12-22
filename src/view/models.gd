class_name Models
## 3D models built in code from primitives, wearing generated textures (see Tex).
## The look: chunky, readable late-90s RTS models with team-coloured trim. Allies wear
## blue and monsters wear red, a nod to the classic tactics-RPG map palette.
## One world unit = one map tile. Everything faces +Z by default.

const KINGDOM := Color("2f6fd6")      # team colour for the crown (allied blue)
const KINGDOM_DARK := Color("1d3f8a")
const ENEMY := Color("c8322a")        # monsters (enemy red)
const ENEMY_DARK := Color("7a1712")
const GOLD := Color("e8b83a")
const SKIN := Color("f1c27d")
const STEEL := Color("c9d1db")
const LEATHER := Color("5a3a1e")
const WOOD := Color("6b4a22")
# The gothic building palette, matched to the interface: iron, bronze, blood red and pale gold.
const IRON_DARK := Color("2b2a2e")
const BRONZE := Color("8a5a2b")
const BLOOD := Color("7a1712")
const PALE_GOLD := Color("e7c67a")
const SLATE := Color("5b6176")         # team roofs: cold slate rather than bright blue
const SLATE_BLUE := Color("3f4a78")    # the Fort's spires
const DARK_WOOD := Color("2a1a0e")
const TIMBER := Color("4b3219")
const CLASS_ACCENT := {
	"myrmidon": Color("8fd3ff"),
	"cavalier": Color("7ee0a0"),
	"fighter": Color("f0a35e"),
}

static var _mats: Dictionary = {}

static func mat(c: Color, unshaded := false) -> StandardMaterial3D:
	var key := "%s-%s" % [c.to_html(), unshaded]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats[key] = m
	return m

static func metal(c: Color) -> StandardMaterial3D:
	var key := "metal-%s" % c.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.75
	m.roughness = 0.22   # crisp specular highlights on armour and gold
	m.metallic_specular = 0.8
	_mats[key] = m
	return m

## The glass of every lit window and lantern. One shared material, so the Ambience can turn the
## whole town's lights up at dusk and down at dawn by changing it.
static func window_glass() -> StandardMaterial3D:
	var m: StandardMaterial3D = _mats.get("window-glass")
	if m == null:
		m = StandardMaterial3D.new()
		m.albedo_color = Color("ff9f3a")
		m.emission_enabled = true
		m.emission = Color("ff9f3a")
		m.emission_energy_multiplier = 0.8
		_mats["window-glass"] = m
	return m

static func glow(c: Color, energy := 2.0) -> StandardMaterial3D:
	var key := "glow-%s-%s" % [c.to_html(), energy]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	_mats[key] = m
	return m

## A mana node: a rocky base with jewel crystals, and one crystal floating above that
## spins (it's in the "spin" group; main.gd turns everything in that group).
static func mana_node(c: Color) -> Node3D:
	var root := Node3D.new()
	part(root, cyl(0.22, 0.32, 0.14, 7), tex("rock", Color(0.8, 0.82, 0.9), 2.0), Vector3(0, 0.07, 0))
	var g := glow(c, 0.85)
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		var h := 0.32 + 0.12 * (i % 2)
		var crystal := part(root, cyl(0.0, 0.065, h, 6), g, Vector3(cos(a) * 0.11, 0.14 + h / 2.0, sin(a) * 0.11), Vector3(14 * cos(a), 0, 14 * sin(a)))
		crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spin := Node3D.new()
	spin.name = "spin"
	spin.position = Vector3(0, 0.72, 0)
	spin.add_to_group("spin")
	spin.set_meta("spin_axis", Vector3.UP)
	spin.set_meta("spin_speed", 1.6)
	root.add_child(spin)
	part(spin, cyl(0.0, 0.08, 0.14, 6), glow(c, 1.1), Vector3(0, 0.07, 0))
	part(spin, cyl(0.08, 0.0, 0.14, 6), glow(c, 1.1), Vector3(0, -0.07, 0))
	_shadowless(part(root, cyl(0.42, 0.42, 0.01, 20), Color(c, 0.35), Vector3(0, 0.012, 0)))
	return root

## Dark ink outlines, like a sprite's: an inverted hull drawn over every mesh in a model.
## A sculpted face is finer than the line: the hull fills the eye sockets and the mouth with
## black and scratches every crease of a cheek. Skin takes no ink of its own; the clothes,
## hair and gear round it still draw its edge. Hair and hoods are locks and folds finer than
## the line too, and at full weight their hull stands out of a fringe as black shards.
const FACE_INK := 0.0
const HAIR_INK := 0.3
const FINE_INKED := ["hair", "hood", "coif", "fur", "beard"]

static func _fine_inked(material_name: String) -> bool:
	for stem: String in FINE_INKED:
		if material_name.begins_with(stem):
			return true
	return false

static func outline(root: Node3D, thickness := 0.012) -> void:
	var key := "outline-%s" % thickness
	var m: StandardMaterial3D = _mats.get(key)
	if m == null:
		m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("140c1c")
		m.cull_mode = BaseMaterial3D.CULL_FRONT
		m.grow = true
		m.grow_amount = thickness
		_mats[key] = m
	var bold_key := "outline-%s" % (thickness * 2.2)
	var bold: StandardMaterial3D = _mats.get(bold_key)
	if bold == null:
		bold = m.duplicate()
		bold.grow_amount = thickness * 2.2
		_mats[bold_key] = bold
	_outline_walk(root, m, bold, _sunk_ink(thickness), _sunk_ink(thickness * HAIR_INK))

## How far the ink of a sculpted hero is set back from the eye, in world units (about 5 cm on
## the figure). The hull of a tunic stands a line's width off it, and a cloak lying closer than
## that showed the hull through its back as black blots. Set back, the line still shows round
## the figure and wherever an arm stands clear of the body, and loses to cloth lying on it.
const INK_BACK := 0.022
const SUNK_INK := """shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float grow = 0.008;
uniform float back = 0.022;
uniform vec3 ink : source_color = vec3(0.08, 0.05, 0.11);
void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX + NORMAL * grow, 1.0);
	v.z -= back;
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	ALBEDO = ink;
}
"""
static var _sunk_shader: Shader

## The ink for a sculpt's surfaces: the same hull as the plain line, drawn set back.
static func _sunk_ink(thickness: float) -> ShaderMaterial:
	var key := "sunk-%s" % thickness
	var m: ShaderMaterial = _mats.get(key)
	if m == null:
		if _sunk_shader == null:
			_sunk_shader = Shader.new()
			_sunk_shader.code = SUNK_INK
		m = ShaderMaterial.new()
		m.shader = _sunk_shader
		m.set_shader_parameter("grow", thickness)
		m.set_shader_parameter("back", INK_BACK)
		m.set_shader_parameter("ink", Color("140c1c"))
		_mats[key] = m
	return m

static var _inked_mats := {}

## A copy of a material with the ink hull as its last pass. Asked for again, the same copy.
static func _inked(base: Material, ink: Material) -> Material:
	if base == null or base.has_meta("inked"):
		return base
	var key := [base.get_instance_id(), ink.get_instance_id()]
	if _inked_mats.has(key):
		return (_inked_mats[key] as Array)[1]
	var copy := base.duplicate() as Material
	var last := copy
	while last.next_pass != null:
		var nxt := last.next_pass.duplicate() as Material
		last.next_pass = nxt
		last = nxt
	last.next_pass = ink
	copy.set_meta("inked", true)
	_inked_mats[key] = [base, copy]      # holding base keeps its id from being reused
	return copy

## Pieces marked "outline_bold" get a heavier line, so small tier changes still read.
static func _outline_walk(n: Node, m: Material, bold: Material, sunk: Material, fine: Material) -> void:
	if n is MeshInstance3D and n.has_meta("ink_skip"):
		# A sculpted hero: ink every surface but the features of the face, whose hull would
		# blot them out. An overlay cannot skip a surface, so the ink rides each material.
		var mi := n as MeshInstance3D
		var skip: PackedInt32Array = n.get_meta("ink_skip")
		for i in mi.mesh.get_surface_count():
			if not skip.has(i):
				var own := mi.mesh.surface_get_material(i)
				var mat_name := own.resource_name if own != null else ""
				if not mat_name.begins_with("skin"):
					mi.set_surface_override_material(i, _inked(mi.get_active_material(i), fine if _fine_inked(mat_name) else sunk))
	elif n is MeshInstance3D and not n.has_meta("no_outline"):
		(n as MeshInstance3D).material_overlay = bold if n.has_meta("outline_bold") else m
	for c in n.get_children():
		_outline_walk(c, m, bold, sunk, fine)

static func tex(name: String, tint := Color.WHITE, scale := 1.0) -> StandardMaterial3D:
	return Tex.mat(name, tint, scale)

## Adds a mesh to parent. `look` is a Color or a Material.
static func part(parent: Node3D, mesh: Mesh, look: Variant, pos: Vector3, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if look is Material:
		mi.material_override = look
	else:
		mi.material_override = mat(look)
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

static func sphere(r: float, segs := 10) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2
	m.radial_segments = segs
	m.rings = maxi(segs / 2, 4)
	return m

static func prism(x: float, y: float, z: float) -> PrismMesh:
	var m := PrismMesh.new()
	m.size = Vector3(x, y, z)
	return m

static func _shadowless(mi: MeshInstance3D) -> MeshInstance3D:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_outline", true)   # flat decals on the ground don't get ink lines
	return mi

# ---------------------------------------------------------------- merged meshes (for MultiMesh flora)

## Merges [Mesh, Color, Transform3D] entries into one vertex-coloured ArrayMesh.
static func _merge(entries: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in entries:
		var m: Mesh = e[0]
		var c: Color = e[1]
		var xf: Transform3D = e[2]
		var arr := m.surface_get_arrays(0)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var order: PackedInt32Array = idx if idx.size() > 0 else PackedInt32Array(range(vs.size()))
		for i in order:
			# Slight top-light baked into vertex colour for a pre-rendered look.
			var n := (xf.basis * ns[i]).normalized()
			st.set_color(c.lightened(maxf(n.y, 0.0) * 0.12).darkened(maxf(-n.y, 0.0) * 0.3))
			st.set_normal(n)
			st.add_vertex(xf * vs[i])
	return st.commit()

static var _flora: Dictionary = {}

static func pine_mesh() -> Mesh:
	if not _flora.has("pine"):
		var e: Array = [[cyl(0.05, 0.07, 0.3, 6), Color("3e2a18"), Transform3D(Basis(), Vector3(0, 0.15, 0))]]
		var tiers := [[0.38, 0.5, 0.45], [0.3, 0.45, 0.72], [0.2, 0.38, 0.97]]
		for t: Array in tiers:
			var tr: float = t[0]
			var th: float = t[1]
			var ty: float = t[2]
			e.append([cyl(0.0, tr, th, 8), Color("12281a"), Transform3D(Basis(), Vector3(0, ty, 0))])
		_flora["pine"] = _merge(e)
	return _flora["pine"]

static func broadleaf_mesh() -> Mesh:
	if not _flora.has("broad"):
		var e: Array = [[cyl(0.05, 0.08, 0.45, 6), Color("3e2a18"), Transform3D(Basis(), Vector3(0, 0.22, 0))]]
		for b: Array in [[Vector3(0, 0.62, 0), 0.3], [Vector3(0.16, 0.55, 0.08), 0.22], [Vector3(-0.14, 0.56, -0.06), 0.23], [Vector3(0.02, 0.78, -0.04), 0.2]]:
			var bp: Vector3 = b[0]
			var br: float = b[1]
			e.append([sphere(br, 8), Color("2a4024"), Transform3D(Basis(), bp)])
		_flora["broad"] = _merge(e)
	return _flora["broad"]

static func bush_mesh() -> Mesh:
	if not _flora.has("bush"):
		var e: Array = []
		for b: Array in [[Vector3(0, 0.06, 0), 0.12], [Vector3(0.1, 0.05, 0.04), 0.09], [Vector3(-0.08, 0.05, -0.03), 0.1]]:
			var bp: Vector3 = b[0]
			var br: float = b[1]
			e.append([sphere(br, 7), Color("2e3a1c"), Transform3D(Basis(), bp)])
		_flora["bush"] = _merge(e)
	return _flora["bush"]

static func boulder_mesh() -> Mesh:
	if not _flora.has("rock"):
		var e: Array = [
			[sphere(0.16, 6), Color("5c5852"), Transform3D(Basis().scaled(Vector3(1.2, 0.7, 1.0)), Vector3(0, 0.05, 0))],
			[sphere(0.1, 5), Color("4a4742"), Transform3D(Basis().scaled(Vector3(1.0, 0.8, 1.1)), Vector3(0.14, 0.03, 0.06))],
		]
		_flora["rock"] = _merge(e)
	return _flora["rock"]

# ---------------------------------------------------------------- people

## A chunky figure with arms. Returns the right-hand position for a weapon.
static func _figure(root: Node3D, body: Color, trim: Color, skin: Color, y0 := 0.0, s := 1.0, bulk := 1.0) -> Vector3:
	var legs := LEATHER.darkened(0.2)
	part(root, box(0.075 * s, 0.22 * s, 0.085 * s), legs, Vector3(-0.055 * s, y0 + 0.11 * s, 0))
	part(root, box(0.075 * s, 0.22 * s, 0.085 * s), legs, Vector3(0.055 * s, y0 + 0.11 * s, 0))
	part(root, box(0.08 * s, 0.04 * s, 0.11 * s), LEATHER, Vector3(-0.055 * s, y0 + 0.02 * s, 0.015 * s))
	part(root, box(0.08 * s, 0.04 * s, 0.11 * s), LEATHER, Vector3(0.055 * s, y0 + 0.02 * s, 0.015 * s))
	part(root, cyl(0.1 * s * bulk, 0.13 * s * bulk, 0.28 * s, 8), body, Vector3(0, y0 + 0.36 * s, 0))
	part(root, cyl(0.135 * s * bulk, 0.135 * s * bulk, 0.04 * s, 8), trim, Vector3(0, y0 + 0.235 * s, 0))  # belt
	var arm_x := 0.14 * s * bulk
	part(root, box(0.06 * s, 0.24 * s, 0.07 * s), body.darkened(0.1), Vector3(-arm_x, y0 + 0.38 * s, 0.01), Vector3(12, 0, 8))
	part(root, box(0.06 * s, 0.24 * s, 0.07 * s), body.darkened(0.1), Vector3(arm_x, y0 + 0.38 * s, 0.03), Vector3(-25, 0, -8))
	part(root, sphere(0.035 * s, 6), skin, Vector3(-arm_x - 0.01, y0 + 0.26 * s, 0.03))
	part(root, sphere(0.035 * s, 6), skin, Vector3(arm_x + 0.01, y0 + 0.27 * s, 0.09))
	part(root, sphere(0.085 * s, 10), skin, Vector3(0, y0 + 0.6 * s, 0))
	return Vector3(arm_x + 0.01, y0 + 0.27 * s, 0.09)

static func _sword(root: Node3D, hand: Vector3, curved := false) -> void:
	var tilt := Vector3(55, 0, -10) if curved else Vector3(60, 0, 0)
	var holder := Node3D.new()
	holder.position = hand
	holder.rotation_degrees = tilt
	root.add_child(holder)
	part(holder, box(0.025, 0.36, 0.055), metal(STEEL), Vector3(0, 0.2, 0), Vector3(0, 0, 6 if curved else 0))
	part(holder, box(0.12, 0.025, 0.04), metal(GOLD), Vector3(0, 0.02, 0))
	part(holder, box(0.03, 0.08, 0.03), LEATHER, Vector3(0, -0.03, 0))

static func _lance(root: Node3D, hand: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = hand
	holder.rotation_degrees = Vector3(72, 0, 0)
	root.add_child(holder)
	part(holder, cyl(0.02, 0.03, 1.15, 6), WOOD, Vector3(0, 0.3, 0))
	part(holder, cyl(0.0, 0.045, 0.2, 6), metal(STEEL), Vector3(0, 0.97, 0))
	part(holder, box(0.02, 0.12, 0.09), KINGDOM, Vector3(0, 0.78, 0.05))  # pennant

static func _axe(root: Node3D, hand: Vector3, size := 1.0) -> void:
	var holder := Node3D.new()
	holder.position = hand
	holder.rotation_degrees = Vector3(20, 0, -15)
	root.add_child(holder)
	part(holder, cyl(0.022, 0.022, 0.55 * size, 6), WOOD, Vector3(0, 0.15 * size, 0))
	part(holder, box(0.03, 0.2 * size, 0.2 * size), metal(STEEL.darkened(0.1)), Vector3(0, 0.36 * size, 0.08 * size))
	part(holder, box(0.035, 0.06 * size, 0.06 * size), metal(STEEL.darkened(0.3)), Vector3(0, 0.36 * size, -0.03))

static func _shield(root: Node3D, at: Vector3, c: Color, r := 0.11) -> void:
	part(root, cyl(r, r, 0.03, 10), c, at, Vector3(90, 0, 90))
	part(root, cyl(r * 0.3, r * 0.3, 0.04, 8), metal(GOLD), at + Vector3(-0.01, 0, 0), Vector3(90, 0, 90))

static func _base_ring(root: Node3D, c: Color, r := 0.25) -> void:
	_shadowless(part(root, cyl(r, r, 0.015, 20), Color(c, 0.6), Vector3(0, 0.01, 0)))

static func _bow(root: Node3D, hand: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = hand + Vector3(0.02, 0.08, 0.02)
	root.add_child(holder)
	for i in 5:
		var a := -0.5 + i * 0.25
		part(holder, box(0.022, 0.1, 0.022), WOOD.lightened(0.1), Vector3(0, a * 0.42, 0.06 - absf(a) * 0.1), Vector3(-a * 70.0, 0, 0))
	part(holder, box(0.006, 0.42, 0.006), Color("e8e0c8"), Vector3(0, 0, -0.02))

static func _quiver(root: Node3D, at: Vector3) -> void:
	part(root, cyl(0.04, 0.035, 0.24, 8), LEATHER, at, Vector3(-20, 0, 15))
	for i in 3:
		part(root, box(0.012, 0.06, 0.012), Color("f2ead8"), at + Vector3(-0.02 + i * 0.02, 0.14, -0.03), Vector3(-20, 0, 15))

static func _tome(root: Node3D, hand: Vector3, glow_c: Color) -> void:
	part(root, box(0.1, 0.13, 0.04), Color("5a2a1a"), hand + Vector3(0, 0.04, 0.02), Vector3(-30, 0, 0))
	part(root, box(0.085, 0.115, 0.045), Color("f2ead8"), hand + Vector3(0.005, 0.04, 0.02), Vector3(-30, 0, 0))
	part(root, sphere(0.05, 8), glow(glow_c, 2.5), hand + Vector3(0, 0.16, 0.06))

static func _staff(root: Node3D, hand: Vector3, head: Color) -> void:
	part(root, cyl(0.016, 0.02, 0.75, 6), Color("e8dcc0"), hand + Vector3(0, 0.12, 0.02))
	part(root, cyl(0.06, 0.06, 0.02, 10), metal(GOLD), hand + Vector3(0, 0.5, 0.02), Vector3(90, 0, 0))
	part(root, sphere(0.035, 8), glow(head, 2.0), hand + Vector3(0, 0.5, 0.02))

## A robed figure (mages, clerics, monks, shamans). Returns the hand position.
static func _robed(root: Node3D, robe: Color, trim: Color, skin: Color, s := 1.0) -> Vector3:
	part(root, cyl(0.09 * s, 0.17 * s, 0.48 * s, 10), robe, Vector3(0, 0.24 * s, 0))
	part(root, cyl(0.172 * s, 0.172 * s, 0.035, 10), trim, Vector3(0, 0.02, 0))
	part(root, box(0.04 * s, 0.4 * s, 0.02), trim, Vector3(0, 0.26 * s, 0.13 * s), Vector3(-10, 0, 0))
	part(root, box(0.055 * s, 0.24 * s, 0.065 * s), robe.darkened(0.12), Vector3(-0.12 * s, 0.36 * s, 0.01), Vector3(12, 0, 8))
	part(root, box(0.055 * s, 0.24 * s, 0.065 * s), robe.darkened(0.12), Vector3(0.12 * s, 0.37 * s, 0.03), Vector3(-25, 0, -8))
	part(root, sphere(0.032 * s, 6), skin, Vector3(0.13 * s, 0.26 * s, 0.09))
	part(root, sphere(0.083 * s, 10), skin, Vector3(0, 0.56 * s, 0))
	return Vector3(0.13 * s, 0.26 * s, 0.09)

static func _horse(root: Node3D, coat: Color, cloth: Color, wings := false) -> void:
	part(root, box(0.24, 0.24, 0.58), coat, Vector3(0, 0.44, 0))
	part(root, sphere(0.13, 8), coat, Vector3(0, 0.45, -0.25), Vector3.ZERO, Vector3(0.95, 0.95, 0.9))
	part(root, sphere(0.13, 8), coat, Vector3(0, 0.45, 0.25), Vector3.ZERO, Vector3(0.95, 0.95, 0.9))
	var hoof := Color("2a1d10") if not wings else Color("c9b27a")
	for p: Vector3 in [Vector3(-0.08, 0.17, 0.22), Vector3(0.08, 0.17, 0.22), Vector3(-0.08, 0.17, -0.22), Vector3(0.08, 0.17, -0.22)]:
		part(root, box(0.065, 0.34, 0.065), coat.darkened(0.2), p)
		part(root, box(0.07, 0.05, 0.075), hoof, p - Vector3(0, 0.15, 0))
	var mane := Color("2a1d10") if not wings else Color("e8f0ff")
	part(root, box(0.12, 0.3, 0.13), coat, Vector3(0, 0.64, 0.33), Vector3(-35, 0, 0))
	part(root, box(0.11, 0.11, 0.24), coat, Vector3(0, 0.76, 0.46), Vector3(15, 0, 0))
	part(root, box(0.04, 0.26, 0.1), mane, Vector3(0, 0.7, 0.3), Vector3(-35, 0, 0))
	part(root, box(0.05, 0.25, 0.06), mane, Vector3(0, 0.42, -0.34), Vector3(25, 0, 0))
	part(root, box(0.3, 0.05, 0.36), cloth, Vector3(0, 0.57, -0.02))
	part(root, box(0.31, 0.14, 0.02), cloth, Vector3(0, 0.5, 0.17))
	part(root, box(0.32, 0.03, 0.37), metal(GOLD), Vector3(0, 0.6, -0.02))
	if wings:
		for side: float in [-1.0, 1.0]:
			var wing := Node3D.new()
			wing.position = Vector3(side * 0.13, 0.6, 0.05)
			wing.rotation_degrees = Vector3(0, 0, side * -35.0)
			root.add_child(wing)
			for i in 3:
				part(wing, box(0.03, 0.06, 0.34 - i * 0.07), Color("f6f8ff").darkened(i * 0.05), Vector3(side * (0.1 + i * 0.12), 0.0, -0.04 * i), Vector3(0, 0, side * -8.0 * i))

static func _wyvern(root: Node3D, scale_c := Color("4f7a3a"), belly := Color("c9b27a"), membrane := Color("7a3a2a")) -> void:
	part(root, sphere(0.2, 10), scale_c, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(1.0, 0.9, 1.6))
	part(root, sphere(0.15, 8), belly, Vector3(0, 0.38, 0.05), Vector3.ZERO, Vector3(1.0, 0.7, 1.5))
	part(root, cyl(0.06, 0.1, 0.35, 8), scale_c, Vector3(0, 0.68, 0.32), Vector3(45, 0, 0))   # neck
	part(root, box(0.12, 0.1, 0.24), scale_c, Vector3(0, 0.82, 0.5))   # head
	part(root, box(0.08, 0.04, 0.16), belly, Vector3(0, 0.77, 0.58))   # jaw
	for side: float in [-1.0, 1.0]:
		part(root, prism(0.03, 0.12, 0.04), Color("e8e2d0"), Vector3(side * 0.04, 0.92, 0.42), Vector3(-20, 0, 0))  # horns
		part(root, box(0.05, 0.3, 0.07), scale_c.darkened(0.2), Vector3(side * 0.12, 0.16, -0.05))   # legs
		var wing := Node3D.new()
		wing.position = Vector3(side * 0.15, 0.62, 0.0)
		wing.rotation_degrees = Vector3(0, 0, side * -25.0)
		root.add_child(wing)
		part(wing, box(0.5, 0.02, 0.04), scale_c.darkened(0.3), Vector3(side * 0.25, 0, 0.12))
		part(wing, prism(0.48, 0.02, 0.36), membrane, Vector3(side * 0.24, 0, -0.06), Vector3(90, 0, 0))
	for i in 4:
		part(root, cyl(0.07 - i * 0.015, 0.08 - i * 0.015, 0.16, 6), scale_c, Vector3(0, 0.42 - i * 0.04, -0.3 - i * 0.14), Vector3(-70 + i * 8, 0, 0))

static func _cape(root: Node3D, c: Color, y: float, z := -0.12) -> void:
	part(root, box(0.26, 0.36, 0.02), c, Vector3(0, y, z), Vector3(10, 0, 0))
	part(root, box(0.27, 0.035, 0.03), metal(GOLD), Vector3(0, y + 0.17, z + 0.01))

static func _crown_circlet(root: Node3D, y: float) -> void:
	part(root, cyl(0.075, 0.08, 0.035, 10), metal(GOLD), Vector3(0, y, 0))

## Heroes and the monarch: smooth, gear-dressed models (see HeroModels). The old blocky
## builder below is kept as hero_classic() for reference.
static func hero(cls: String, promoted := false, gear: Dictionary = {}, weapon := "", seed_v := 1) -> Node3D:
	var root := HeroModels.hero(cls, promoted, gear, weapon, seed_v)
	_base_ring(root, KINGDOM)
	return root

static func hero_classic(cls: String, promoted := false) -> Node3D:
	var root := Node3D.new()
	var accent: Color = CLASS_ACCENT.get(cls, GOLD)
	var rider_y := 0.0   # where a rider's cape goes, if mounted
	match cls:
		"cavalier", "troubadour":
			_horse(root, Color("7a4b26") if cls == "cavalier" else Color("d8d0c0"), KINGDOM)
			if cls == "cavalier":
				part(root, cyl(0.085, 0.11, 0.26, 8), metal(STEEL), Vector3(0, 0.76, -0.04))
				part(root, box(0.26, 0.06, 0.1), metal(KINGDOM), Vector3(0, 0.86, -0.04))
				part(root, sphere(0.075, 8), SKIN, Vector3(0, 0.96, -0.04))
				part(root, cyl(0.07, 0.085, 0.1, 8), metal(STEEL), Vector3(0, 1.02, -0.04))
				part(root, box(0.02, 0.08, 0.1), accent, Vector3(0, 1.1, -0.06))
				_shield(root, Vector3(-0.15, 0.74, 0.0), KINGDOM)
				_lance(root, Vector3(0.15, 0.74, 0.0))
			else:
				part(root, cyl(0.08, 0.12, 0.28, 8), Color("f2ead8"), Vector3(0, 0.76, -0.04))
				part(root, sphere(0.075, 8), SKIN, Vector3(0, 0.96, -0.04))
				part(root, box(0.17, 0.14, 0.1), Color("c8742a"), Vector3(0, 0.97, -0.09))   # hair
				_staff(root, Vector3(0.14, 0.7, 0.02), Color("9effa0"))
			rider_y = 0.78
		"pegasus_knight":
			_horse(root, Color("f4f6fb"), KINGDOM, true)
			part(root, cyl(0.08, 0.1, 0.24, 8), KINGDOM, Vector3(0, 0.76, -0.04))
			part(root, box(0.24, 0.05, 0.1), metal(STEEL), Vector3(0, 0.85, -0.04))
			part(root, sphere(0.072, 8), SKIN, Vector3(0, 0.95, -0.04))
			part(root, box(0.16, 0.16, 0.12), Color("3a6ad0").lightened(0.3), Vector3(0, 0.96, -0.09))  # hair
			_lance(root, Vector3(0.14, 0.74, 0.0))
			rider_y = 0.78
			root.position.y = 0.0
		"wyvern_rider":
			_wyvern(root)
			part(root, cyl(0.085, 0.11, 0.24, 8), metal(Color("6a7080")), Vector3(0, 0.78, -0.05))
			part(root, box(0.26, 0.06, 0.1), metal(KINGDOM), Vector3(0, 0.88, -0.05))
			part(root, sphere(0.072, 8), SKIN, Vector3(0, 0.97, -0.05))
			part(root, cyl(0.07, 0.085, 0.1, 8), metal(Color("6a7080")), Vector3(0, 1.03, -0.05))
			_lance(root, Vector3(0.15, 0.78, 0.0))
			rider_y = 0.8
		"fighter", "journeyman", "brigand", "pirate":
			var big := 1.12 if cls != "journeyman" else 0.95
			var body := KINGDOM
			var hand := _figure(root, body, LEATHER, SKIN, 0.0, big, 1.3 if cls != "journeyman" else 1.1)
			match cls:
				"fighter":
					part(root, box(0.4, 0.08, 0.14), LEATHER, Vector3(0, 0.56, 0))
					part(root, box(0.2, 0.035, 0.18), accent, Vector3(0, 0.72, 0))
					part(root, box(0.1, 0.05, 0.04), Color("6b3a1a"), Vector3(0, 0.62, 0.08))
				"journeyman":
					part(root, box(0.17, 0.04, 0.17), Color("b08040"), Vector3(0, 0.62, 0))   # straw hat brim
					part(root, cyl(0.05, 0.07, 0.06, 8), Color("b08040"), Vector3(0, 0.66, 0))
				"brigand":
					part(root, sphere(0.15, 8), Color("8a6a4a"), Vector3(0, 0.5, -0.02), Vector3.ZERO, Vector3(1.3, 0.5, 1.0))  # fur mantle
					part(root, prism(0.03, 0.08, 0.03), Color("e8e2d0"), Vector3(-0.07, 0.78, 0), Vector3(0, 0, 20))
					part(root, prism(0.03, 0.08, 0.03), Color("e8e2d0"), Vector3(0.07, 0.78, 0), Vector3(0, 0, -20))
					part(root, cyl(0.08, 0.095, 0.06, 8), Color("5a4630"), Vector3(0, 0.73, 0))
				"pirate":
					part(root, box(0.2, 0.06, 0.19), Color("d63a3a"), Vector3(0, 0.71, 0))   # bandana
					part(root, box(0.03, 0.08, 0.03), Color("d63a3a"), Vector3(0, 0.68, -0.11), Vector3(30, 0, 0))
					part(root, box(0.3, 0.05, 0.03), Color("f2ead8"), Vector3(0, 0.45, 0.12), Vector3(0, 0, 25))  # striped sash
			_axe(root, hand, 1.2 if cls != "journeyman" else 0.9)
		"knight", "recruit":
			var s := 1.15 if cls == "knight" else 0.95
			var hand2 := _figure(root, metal(STEEL).albedo_color, KINGDOM, SKIN, 0.0, s, 1.45 if cls == "knight" else 1.1)
			if cls == "knight":
				part(root, cyl(0.17, 0.2, 0.32, 10), metal(STEEL), Vector3(0, 0.42, 0))   # plate
				part(root, box(0.42, 0.08, 0.16), metal(KINGDOM), Vector3(0, 0.6, 0))      # pauldrons
				part(root, cyl(0.1, 0.1, 0.18, 10), metal(STEEL), Vector3(0, 0.72, 0))     # great helm
				part(root, box(0.12, 0.02, 0.02), Color("101010"), Vector3(0, 0.73, 0.1))
				part(root, box(0.02, 0.1, 0.12), accent, Vector3(0, 0.84, 0))
				_shield(root, Vector3(-0.24, 0.4, 0.05), KINGDOM, 0.16)
			else:
				part(root, cyl(0.07, 0.085, 0.07, 8), metal(STEEL), Vector3(0, 0.62, 0))
				_shield(root, Vector3(-0.17, 0.33, 0.04), KINGDOM, 0.09)
			_lance(root, hand2)
		"archer":
			var hand3 := _figure(root, KINGDOM, LEATHER, SKIN)
			part(root, cyl(0.03, 0.1, 0.14, 8), Color("2f6b3a"), Vector3(0, 0.66, -0.01))   # hood
			part(root, box(0.03, 0.06, 0.08), accent, Vector3(0.05, 0.7, -0.05))           # feather
			_quiver(root, Vector3(-0.07, 0.42, -0.12))
			_bow(root, hand3)
		"thief":
			var hand4 := _figure(root, Color("3a3a4a"), KINGDOM, SKIN, 0.0, 0.95, 0.95)
			part(root, cyl(0.04, 0.11, 0.17, 8), KINGDOM.darkened(0.3), Vector3(0, 0.65, -0.01))  # hood
			part(root, box(0.14, 0.045, 0.02), Color("1e1e1e"), Vector3(0, 0.54, 0.075))          # mask
			part(root, box(0.08, 0.06, 0.06), Color("8a6a3a"), Vector3(-0.1, 0.24, 0.06))         # loot pouch
			var holder := Node3D.new()
			holder.position = hand4
			holder.rotation_degrees = Vector3(60, 0, 0)
			root.add_child(holder)
			part(holder, box(0.02, 0.2, 0.04), metal(STEEL), Vector3(0, 0.1, 0))
			part(holder, box(0.07, 0.02, 0.03), metal(GOLD), Vector3(0, 0, 0))
		"mage", "pupil":
			var hand5 := _robed(root, KINGDOM, GOLD, SKIN, 1.0 if cls == "mage" else 0.9)
			if cls == "mage":
				part(root, cyl(0.0, 0.13, 0.28, 10), KINGDOM.darkened(0.2), Vector3(0, 0.74, 0))   # pointed hat
				part(root, cyl(0.17, 0.17, 0.02, 12), KINGDOM.darkened(0.2), Vector3(0, 0.61, 0))
			else:
				part(root, box(0.16, 0.09, 0.16), Color("c8742a"), Vector3(0, 0.56, -0.02))
			_tome(root, hand5, Color("ff7a2a"))
		"monk":
			var hand6 := _robed(root, Color("e8dcc0"), KINGDOM, SKIN)
			part(root, cyl(0.09, 0.09, 0.02, 10), Color("caa060"), Vector3(0, 0.62, 0))   # shaved head band
			part(root, box(0.14, 0.14, 0.02), KINGDOM, Vector3(0, 0.36, 0.14))
			_tome(root, hand6, Color("fff2a0"))
		"shaman":
			var hand7 := _robed(root, Color("3a2a4a"), KINGDOM, Color("d8b88a"))
			part(root, cyl(0.04, 0.12, 0.2, 8), Color("2a1d34"), Vector3(0, 0.62, -0.01))   # hood
			for i in 3:
				part(root, sphere(0.02, 5), Color("e8e2d0"), Vector3(-0.06 + i * 0.06, 0.45, 0.13))   # bone beads
			_tome(root, hand7, Color("b066ff"))
		"cleric":
			var hand8 := _robed(root, Color("f6f2ea"), KINGDOM, SKIN)
			part(root, cyl(0.1, 0.09, 0.08, 10), Color("f6f2ea"), Vector3(0, 0.62, -0.01))   # coif
			part(root, box(0.03, 0.16, 0.02), KINGDOM, Vector3(0, 0.34, 0.145))
			part(root, box(0.1, 0.03, 0.02), KINGDOM, Vector3(0, 0.38, 0.145))
			_staff(root, hand8, Color("9effa0"))
		"dancer":
			_figure(root, Color("f0c43c"), KINGDOM, SKIN, 0.0, 0.95, 0.85)
			part(root, cyl(0.06, 0.2, 0.2, 12), Color("e85a8a"), Vector3(0, 0.27, 0))     # skirt
			part(root, box(0.5, 0.02, 0.06), Color("f6d0e0"), Vector3(0, 0.44, 0), Vector3(0, 0, 15))   # ribbon
			part(root, box(0.17, 0.12, 0.14), Color("8a3a1a"), Vector3(0, 0.6, -0.03))     # hair
			part(root, sphere(0.03, 6), Color("ff6b9a"), Vector3(0.07, 0.64, 0.04))        # flower
		"monarch":
			# The Captain: steel breastplate, company-red cape, a headband instead of a crown.
			var handm := _figure(root, Color("9aa4b0"), GOLD, SKIN, 0.0, 1.1, 1.05)
			part(root, box(0.36, 0.42, 0.03), Color("c8302b"), Vector3(0, 0.36, -0.13), Vector3(8, 0, 0))   # company cape
			part(root, box(0.38, 0.06, 0.06), Color("6a4a30"), Vector3(0, 0.56, -0.1))                     # fur collar
			part(root, box(0.17, 0.08, 0.16), Color("c8a060"), Vector3(0, 0.68, -0.02))                    # hair
			part(root, cyl(0.088, 0.088, 0.03, 10), Color("c8302b"), Vector3(0, 0.71, 0))                  # headband
			_sword(root, handm, true)
			_shield(root, Vector3(-0.17, 0.36, 0.04), Color("c8302b"))
		_:
			var hand2 := _figure(root, KINGDOM, GOLD, SKIN)
			part(root, box(0.17, 0.09, 0.17), Color("2b1d14"), Vector3(0, 0.66, -0.02))
			part(root, cyl(0.03, 0.04, 0.12, 6), Color("2b1d14"), Vector3(0, 0.74, -0.06))
			part(root, box(0.22, 0.2, 0.02), accent, Vector3(0, 0.38, -0.12), Vector3(8, 0, 0))
			_sword(root, hand2, true)
	if promoted:
		# Promotion: a gold-edged cape and circlet. The classic "you've made it" look.
		if rider_y > 0.0:
			_cape(root, Color("b8202a"), rider_y, -0.16)
		else:
			_cape(root, Color("b8202a"), 0.38)
		_shadowless(part(root, cyl(0.3, 0.3, 0.012, 20), Color(GOLD, 0.5), Vector3(0, 0.02, 0)))
	_base_ring(root, KINGDOM)
	return root

static func monster(type_id: String) -> Node3D:
	if HeroModels.gothic:
		var foe := GothicFoes.monster(type_id)
		if foe != null:
			if type_id in GothicFoes.BOSSES:
				_base_ring(foe, GOLD, 0.9 if type_id == "dragon" else 0.42)
			else:
				_base_ring(foe, ENEMY, 0.22)
			return foe
	var root := Node3D.new()
	match type_id:
		"goblin":
			var gskin := Color("7fae3a")
			var hand := _figure(root, ENEMY_DARK, LEATHER, gskin, 0.0, 0.8, 1.1)
			part(root, box(0.04, 0.14, 0.05), gskin, Vector3(-0.1, 0.5, 0), Vector3(0, 0, 60))
			part(root, box(0.04, 0.14, 0.05), gskin, Vector3(0.1, 0.5, 0), Vector3(0, 0, -60))
			part(root, box(0.025, 0.025, 0.02), glow(Color("ffdd33"), 1.5), Vector3(-0.03, 0.49, 0.065))
			part(root, box(0.025, 0.025, 0.02), glow(Color("ffdd33"), 1.5), Vector3(0.03, 0.49, 0.065))
			_axe(root, hand, 0.8)
		"wolf":
			var fur := Color("6f7179")
			part(root, box(0.19, 0.2, 0.46), fur, Vector3(0, 0.3, 0))
			part(root, box(0.22, 0.23, 0.2), fur.lightened(0.1), Vector3(0, 0.33, 0.16))   # ruff
			part(root, box(0.15, 0.14, 0.17), fur.lightened(0.05), Vector3(0, 0.38, 0.32))
			part(root, box(0.08, 0.07, 0.13), fur.darkened(0.2), Vector3(0, 0.34, 0.45))
			part(root, prism(0.05, 0.08, 0.03), fur.darkened(0.2), Vector3(-0.05, 0.49, 0.29))
			part(root, prism(0.05, 0.08, 0.03), fur.darkened(0.2), Vector3(0.05, 0.49, 0.29))
			part(root, box(0.02, 0.02, 0.02), glow(Color("ff4422"), 2.0), Vector3(-0.04, 0.41, 0.41))
			part(root, box(0.02, 0.02, 0.02), glow(Color("ff4422"), 2.0), Vector3(0.04, 0.41, 0.41))
			for p: Vector3 in [Vector3(-0.065, 0.1, 0.16), Vector3(0.065, 0.1, 0.16), Vector3(-0.065, 0.1, -0.16), Vector3(0.065, 0.1, -0.16)]:
				part(root, box(0.055, 0.2, 0.06), fur.darkened(0.25), p)
			part(root, box(0.05, 0.05, 0.24), fur, Vector3(0, 0.36, -0.32), Vector3(-35, 0, 0))
		"skeleton":
			var bone := Color("e8e2d0")
			var hand := _figure(root, Color("3c3a44"), ENEMY, bone, 0.0, 1.0, 0.85)
			part(root, box(0.03, 0.025, 0.02), glow(Color("ff3322"), 2.5), Vector3(-0.03, 0.61, 0.075))
			part(root, box(0.03, 0.025, 0.02), glow(Color("ff3322"), 2.5), Vector3(0.03, 0.61, 0.075))
			for i in 3:
				part(root, box(0.2, 0.02, 0.02), bone, Vector3(0, 0.33 + i * 0.06, 0.1))  # ribs
			part(root, cyl(0.07, 0.095, 0.08, 8), metal(Color("6b6f78")), Vector3(0, 0.67, 0))  # rusty helm
			_shield(root, Vector3(-0.15, 0.37, 0.03), ENEMY_DARK, 0.09)
			_lance(root, hand)
		"poacher":
			var hand := _figure(root, Color("4a5a2a"), ENEMY, Color("e0ac69"))
			part(root, cyl(0.12, 0.12, 0.02, 10), Color("5a4630"), Vector3(0, 0.66, 0))   # wide hat
			part(root, cyl(0.06, 0.07, 0.08, 8), Color("5a4630"), Vector3(0, 0.7, 0))
			_quiver(root, Vector3(-0.07, 0.42, -0.12))
			_bow(root, hand)
		"cutthroat":
			var hand := _figure(root, Color("4a3a2a"), ENEMY, Color("e0ac69"))
			part(root, cyl(0.04, 0.115, 0.17, 8), ENEMY_DARK, Vector3(0, 0.68, -0.01))  # hood
			part(root, box(0.15, 0.05, 0.02), Color("1e1e1e"), Vector3(0, 0.57, 0.08))   # mask
			part(root, box(0.24, 0.26, 0.02), ENEMY_DARK, Vector3(0, 0.38, -0.12), Vector3(8, 0, 0))  # cloak
			_sword(root, hand)
		"raider":
			var plate := Color("3a3a44")
			var hand := _figure(root, plate, ENEMY, Color("c99a6a"), 0.0, 1.05, 1.1)
			part(root, cyl(0.085, 0.1, 0.1, 8), metal(plate.lightened(0.15)), Vector3(0, 0.68, 0))   # iron cap
			part(root, prism(0.04, 0.12, 0.04), Color("e8e2d0"), Vector3(-0.09, 0.76, 0), Vector3(0, 0, 25))   # horns
			part(root, prism(0.04, 0.12, 0.04), Color("e8e2d0"), Vector3(0.09, 0.76, 0), Vector3(0, 0, -25))
			part(root, box(0.3, 0.05, 0.03), ENEMY, Vector3(0, 0.42, 0.11), Vector3(0, 0, 30))   # red sash
			part(root, box(0.16, 0.18, 0.12), metal(plate.lightened(0.1)), Vector3(0, 0.48, 0), Vector3.ZERO, Vector3(1.6, 0.4, 1.0))  # pauldrons
			_axe(root, hand, 1.0)
		"warlord":
			# Varga Blackspire: half again as tall as anyone else, in black plate with a red cloak.
			var plate := Color("24242c")
			var s := 1.5
			var hand := _figure(root, plate, ENEMY, Color("b88a5a"), 0.0, s, 1.25)
			part(root, box(0.46, 0.56, 0.03), ENEMY_DARK, Vector3(0, 0.62, -0.2), Vector3(10, 0, 0))   # cloak
			part(root, box(0.48, 0.05, 0.04), metal(GOLD), Vector3(0, 0.86, -0.17), Vector3(10, 0, 0))
			for x: float in [-0.22, 0.22]:
				part(root, sphere(0.1, 8), metal(plate.lightened(0.2)), Vector3(x, 0.78, 0), Vector3.ZERO, Vector3(1.2, 0.8, 1.1))   # pauldrons
				part(root, prism(0.05, 0.12, 0.05), metal(GOLD), Vector3(x * 1.15, 0.88, 0), Vector3(0, 0, -x * 100.0))   # spikes
			part(root, cyl(0.12, 0.14, 0.16, 10), metal(plate.lightened(0.1)), Vector3(0, 0.95, 0))   # great helm
			part(root, box(0.16, 0.025, 0.02), glow(Color("ff3322"), 3.0), Vector3(0, 0.93, 0.13))   # visor slit
			part(root, prism(0.05, 0.24, 0.05), Color("e8e2d0"), Vector3(-0.15, 1.08, 0), Vector3(0, 0, 35))   # horns
			part(root, prism(0.05, 0.24, 0.05), Color("e8e2d0"), Vector3(0.15, 1.08, 0), Vector3(0, 0, -35))
			part(root, cyl(0.125, 0.125, 0.03, 10), metal(GOLD), Vector3(0, 1.04, 0))   # gold circlet on the helm
			var holder := Node3D.new()
			holder.position = hand
			holder.rotation_degrees = Vector3(65, 0, 0)
			root.add_child(holder)
			part(holder, cyl(0.03, 0.04, 1.7, 6), Color("1a1410"), Vector3(0, 0.45, 0))
			part(holder, cyl(0.0, 0.07, 0.32, 6), metal(STEEL), Vector3(0, 1.45, 0))
			part(holder, box(0.02, 0.2, 0.16), ENEMY, Vector3(0, 1.18, 0.08))   # pennant
			_shield(root, Vector3(-0.3, 0.55, 0.05), ENEMY_DARK, 0.17)
			_base_ring(root, GOLD, 0.42)
		"marsh_raider":
			var hand := _figure(root, Color("3e4a2e"), ENEMY, Color("d9a066"))
			part(root, cyl(0.05, 0.12, 0.17, 8), Color("2e3a22"), Vector3(0, 0.68, -0.01))   # reed-green hood
			part(root, box(0.3, 0.05, 0.03), ENEMY, Vector3(0, 0.42, 0.11), Vector3(0, 0, -30))   # sash
			_axe(root, hand, 0.85)
		"raider_captain":
			# Sable Merrow: tall, lean, in a long black coat with a red sash and a wide hat.
			var coat := Color("1e2420")
			var s := 1.4
			var hand := _figure(root, coat, ENEMY, Color("d9a066"), 0.0, s, 1.0)
			part(root, box(0.36, 0.5, 0.03), coat.lightened(0.05), Vector3(0, 0.5, -0.17), Vector3(8, 0, 0))   # coat tails
			part(root, box(0.42, 0.06, 0.04), ENEMY, Vector3(0, 0.6, 0.15), Vector3(0, 0, 25))   # sash
			part(root, cyl(0.2, 0.2, 0.025, 12), coat, Vector3(0, 0.92, 0))   # wide hat
			part(root, cyl(0.09, 0.1, 0.12, 10), coat, Vector3(0, 0.98, 0))
			part(root, box(0.2, 0.025, 0.02), metal(GOLD), Vector3(0, 0.94, 0.09))
			part(root, box(0.15, 0.04, 0.02), Color("101010"), Vector3(0, 0.84, 0.11))   # mask
			var holder := Node3D.new()
			holder.position = hand
			holder.rotation_degrees = Vector3(55, 0, -10)
			root.add_child(holder)
			part(holder, box(0.035, 0.6, 0.07), metal(STEEL), Vector3(0, 0.32, 0), Vector3(0, 0, 6))
			part(holder, box(0.16, 0.03, 0.05), metal(GOLD), Vector3(0, 0.02, 0))
			_base_ring(root, GOLD, 0.4)
		"kharrow_pike":
			var hand := _figure(root, Color("5a5f6a"), ENEMY, Color("e8c39e"), 0.0, 1.0, 1.05)
			part(root, cyl(0.08, 0.1, 0.1, 8), metal(Color("8a8f99")), Vector3(0, 0.68, 0))   # kettle helm
			part(root, cyl(0.13, 0.13, 0.015, 10), metal(Color("8a8f99")), Vector3(0, 0.64, 0))
			part(root, box(0.26, 0.12, 0.2), Color("d8d0c0"), Vector3(0, 0.5, -0.02))   # fur mantle
			_shield(root, Vector3(-0.16, 0.38, 0.03), ENEMY_DARK, 0.1)
			_lance(root, hand)
		"warmarshal":
			# Hrodna Kell: a broad mountain warrior in grey plate and white fur, with a great axe.
			var plate := Color("50555f")
			var s := 1.5
			var hand := _figure(root, plate, ENEMY, Color("e8c39e"), 0.0, s, 1.3)
			part(root, box(0.5, 0.18, 0.34), Color("e6e0d4"), Vector3(0, 0.76, -0.02))   # fur mantle
			part(root, box(0.46, 0.5, 0.03), ENEMY_DARK, Vector3(0, 0.55, -0.2), Vector3(10, 0, 0))   # cloak
			part(root, cyl(0.12, 0.14, 0.14, 10), metal(plate.lightened(0.2)), Vector3(0, 0.95, 0))   # helm
			part(root, prism(0.05, 0.2, 0.05), Color("e8e2d0"), Vector3(-0.16, 1.05, 0), Vector3(0, 0, 60))   # horns, swept out
			part(root, prism(0.05, 0.2, 0.05), Color("e8e2d0"), Vector3(0.16, 1.05, 0), Vector3(0, 0, -60))
			_axe(root, hand, 1.9)
			_base_ring(root, GOLD, 0.42)
		"cinder_sworn":
			var hand := _robed(root, Color("2a1e1a"), Color("ff6a1a"), Color("4a3a34"))
			part(root, cyl(0.05, 0.11, 0.18, 8), Color("1a1210"), Vector3(0, 0.62, -0.01))   # hood
			part(root, box(0.025, 0.02, 0.02), glow(Color("ff7a1a"), 3.0), Vector3(-0.03, 0.57, 0.075))
			part(root, box(0.025, 0.02, 0.02), glow(Color("ff7a1a"), 3.0), Vector3(0.03, 0.57, 0.075))
			_tome(root, hand, Color("ff5a1a"))
		"steward":
			# Lord-Steward Corvane Dell: tall robes of state, a gold chain, and a stolen crown set with embers.
			var s := 1.4
			var hand := _robed(root, Color("3a1f4a"), GOLD, Color("e8c8a8"), s)
			part(root, box(0.3, 0.04, 0.2), metal(GOLD), Vector3(0, 0.62, 0.02), Vector3(10, 0, 0))   # chain of office
			part(root, cyl(0.1, 0.105, 0.06, 10), metal(GOLD), Vector3(0, 0.88, 0))   # the crown
			for i in 3:
				var a := TAU * i / 3.0
				part(root, sphere(0.025, 6), glow(Color("ff6a1a"), 3.0), Vector3(cos(a) * 0.1, 0.9, sin(a) * 0.1))
			part(root, box(0.5, 0.6, 0.03), Color("26142f"), Vector3(0, 0.48, -0.2), Vector3(8, 0, 0))   # mantle
			_staff(root, hand, Color("ff6a1a"))
			_base_ring(root, GOLD, 0.42)
		"cellar_rat":
			# A rat the size of a dog, which is the size nobody wants a rat to be.
			var fur := Color("5e5248")
			part(root, sphere(0.16, 8), fur, Vector3(0, 0.16, -0.02), Vector3.ZERO, Vector3(0.9, 0.75, 1.4))
			part(root, sphere(0.09, 8), fur.lightened(0.08), Vector3(0, 0.2, 0.2), Vector3.ZERO, Vector3(0.9, 0.85, 1.3))
			part(root, cyl(0.0, 0.035, 0.08, 6), Color("d89a9a"), Vector3(0, 0.18, 0.32), Vector3(90, 0, 0))   # snout
			part(root, sphere(0.04, 6), Color("d89a9a"), Vector3(-0.06, 0.28, 0.16))
			part(root, sphere(0.04, 6), Color("d89a9a"), Vector3(0.06, 0.28, 0.16))
			part(root, box(0.018, 0.018, 0.018), glow(Color("ff4422"), 2.0), Vector3(-0.04, 0.23, 0.27))
			part(root, box(0.018, 0.018, 0.018), glow(Color("ff4422"), 2.0), Vector3(0.04, 0.23, 0.27))
			part(root, cyl(0.008, 0.02, 0.4, 5), Color("c88a8a"), Vector3(0, 0.12, -0.36), Vector3(-70, 0, 0))   # tail
			for p: Vector3 in [Vector3(-0.08, 0.04, 0.1), Vector3(0.08, 0.04, 0.1), Vector3(-0.08, 0.04, -0.12), Vector3(0.08, 0.04, -0.12)]:
				part(root, box(0.04, 0.08, 0.05), fur.darkened(0.3), p)
		"sump_lurker":
			# Something pale and hunched that has lived in the dark under the town for a long time.
			var skin := Color("8f9a7e")
			var hand := _figure(root, Color("3c4636"), Color("23291f"), skin, 0.0, 1.05, 1.25)
			part(root, box(0.04, 0.04, 0.02), glow(Color("b8ff6a"), 2.0), Vector3(-0.035, 0.64, 0.08))
			part(root, box(0.04, 0.04, 0.02), glow(Color("b8ff6a"), 2.0), Vector3(0.035, 0.64, 0.08))
			part(root, box(0.3, 0.05, 0.05), skin.darkened(0.2), Vector3(0, 0.56, -0.06), Vector3(30, 0, 0))   # hunch
			for i in 3:
				part(root, cyl(0.0, 0.012, 0.09, 4), Color("e8e2d0"), hand + Vector3(-0.02 + i * 0.02, -0.04, 0.03), Vector3(160, 0, 0))   # claws
			part(root, cyl(0.16, 0.2, 0.05, 10), Color(0.2, 0.25, 0.18, 0.7), Vector3(0, 0.02, 0))   # puddle
		"dragon":
			# Morvaunt, the Hoard-Mother: an old red-gold dragon, gold coins still stuck in her scales.
			var holder := Node3D.new()
			holder.scale = Vector3.ONE * 2.6
			root.add_child(holder)
			_wyvern(holder, Color("8a2e1a"), Color("e8b83a"), Color("5a1a10"))
			for p: Vector3 in [Vector3(0.12, 0.5, 0.1), Vector3(-0.1, 0.55, -0.1), Vector3(0.05, 0.6, -0.2)]:
				part(holder, cyl(0.03, 0.03, 0.008, 8), metal(GOLD), p, Vector3(60, p.x * 300.0, 0))
			part(holder, box(0.02, 0.02, 0.02), glow(Color("ffcc33"), 3.0), Vector3(-0.04, 0.86, 0.6))
			part(holder, box(0.02, 0.02, 0.02), glow(Color("ffcc33"), 3.0), Vector3(0.04, 0.86, 0.6))
			_base_ring(root, GOLD, 0.9)
	if not bool(Defs.MONSTERS.get(type_id, {}).get("boss", false)):
		_base_ring(root, ENEMY, 0.22)
	return root

## A company tax collector: a clerk's coat in company blue, a ledger and a strongbox on the back.
static func collector() -> Node3D:
	var root := Node3D.new()
	var hand := _figure(root, KINGDOM_DARK, GOLD, SKIN, 0.0, 0.95, 1.0)
	part(root, cyl(0.08, 0.1, 0.07, 10), Color("2a2a30"), Vector3(0, 0.66, 0))   # flat cap
	part(root, cyl(0.13, 0.13, 0.012, 12), Color("2a2a30"), Vector3(0, 0.63, 0))
	part(root, box(0.2, 0.17, 0.13), tex("planks", Color(0.8, 0.65, 0.45), 4.0), Vector3(0, 0.42, -0.14))   # strongbox
	part(root, box(0.21, 0.03, 0.14), metal(Color("6b6f78")), Vector3(0, 0.46, -0.14))
	part(root, box(0.04, 0.05, 0.02), metal(GOLD), Vector3(0, 0.42, -0.21))   # its lock
	part(root, box(0.1, 0.13, 0.03), Color("7a2a1e"), hand + Vector3(0, 0.04, 0.02), Vector3(-20, 0, 0))   # the ledger
	part(root, box(0.085, 0.115, 0.01), Color("f2ead8"), hand + Vector3(0, 0.045, 0.04), Vector3(-20, 0, 0))
	_base_ring(root, GOLD, 0.25)
	return root

## Chests, old barrows and heroes' graves (World treasure). `opened` shows a dug-up grave.
## The old places of the wilds (Defs.LANDMARKS): scenery with a past, each drawn so it can be
## told from a lair at a glance. Nothing here fights or blocks the way.
static func landmark(kind: String) -> Node3D:
	var root := Node3D.new()
	var stone := tex("stone", Color(0.92, 0.9, 0.84), 3.0)
	var dark := tex("dark_stone", Color.WHITE, 2.0)
	var wood := tex("planks", Color(0.6, 0.5, 0.4), 3.0)
	match kind:
		"ruin":
			# Two walls of a roofless waystation and the stump of its tower.
			part(root, box(1.5, 0.06, 1.3), stone, Vector3(0, 0.03, 0))
			part(root, box(1.4, 0.9, 0.16), stone, Vector3(0, 0.45, -0.6))
			part(root, box(0.16, 0.55, 1.1), stone, Vector3(-0.66, 0.28, -0.05))
			part(root, box(0.5, 0.3, 0.16), stone, Vector3(-0.42, 1.0, -0.6))
			part(root, cyl(0.3, 0.34, 1.25, 10), stone, Vector3(0.58, 0.62, -0.5))
			part(root, box(0.3, 0.18, 0.24), stone, Vector3(0.3, 0.09, 0.35), Vector3(0, 25, 8))
			part(root, box(0.22, 0.14, 0.2), stone, Vector3(-0.2, 0.07, 0.5), Vector3(0, -30, 0))
			part(root, box(0.3, 0.42, 0.03), Color("31406e"), Vector3(0.1, 0.55, -0.51))   # what's left of a cobalt banner
		"graveyard":
			for i in 9:
				var gx := -0.7 + 0.7 * (i % 3) + 0.08 * (i % 2)
				var gz := -0.6 + 0.6 * (i / 3)
				part(root, box(0.2, 0.3 + 0.06 * (i % 3), 0.06), stone, Vector3(gx, 0.15, gz), Vector3(-5 + 4 * (i % 3), 6 * (i % 2), 0))
				part(root, box(0.22, 0.05, 0.34), Color("4d3a24"), Vector3(gx, 0.025, gz + 0.24))
			part(root, box(0.08, 0.9, 0.08), dark, Vector3(0.95, 0.45, 0.9))
			part(root, box(0.4, 0.08, 0.08), dark, Vector3(0.95, 0.72, 0.9))   # the Order's lance-and-bar marker
		"stones":
			for i in 9:
				var a := TAU * i / 9.0
				var tall := 0.75 + 0.3 * ((i * 7) % 3)
				part(root, box(0.26, tall, 0.2), stone, Vector3(cos(a) * 1.05, tall * 0.5, sin(a) * 1.05), Vector3(4 * (i % 3) - 4, -rad_to_deg(a), 5 * (i % 2)))
			part(root, box(0.7, 0.16, 0.4), stone, Vector3(0, 0.08, 0))   # the tally stone in the middle
		"mine":
			part(root, sphere(0.9, 12), tex("rock", Color(0.85, 0.82, 0.78), 2.0), Vector3(0, 0.1, -0.5), Vector3.ZERO, Vector3(1.2, 0.9, 0.9))
			part(root, box(0.5, 0.62, 0.1), Color("06060a"), Vector3(0, 0.31, 0.22))
			for x: float in [-0.3, 0.3]:
				part(root, box(0.1, 0.72, 0.1), wood, Vector3(x, 0.36, 0.27))
			part(root, box(0.8, 0.1, 0.12), wood, Vector3(0, 0.74, 0.27))
			part(root, box(0.34, 0.2, 0.5), wood, Vector3(0.55, 0.16, 0.8), Vector3(0, 20, 0))   # an ore cart nobody came back for
			part(root, cyl(0.08, 0.08, 0.05, 8), metal(Color("6b6f78")), Vector3(0.42, 0.08, 0.72), Vector3(0, 20, 90))
		"grove":
			part(root, cyl(0.3, 0.5, 2.0, 10), tex("planks", Color(0.5, 0.4, 0.3), 2.0), Vector3(0, 1.0, 0))
			for i in 5:
				var a := TAU * i / 5.0
				part(root, sphere(0.85, 10), Color("1f5a2a").lightened(0.06 * (i % 3)), Vector3(cos(a) * 0.7, 2.2 + 0.2 * (i % 2), sin(a) * 0.7))
			part(root, sphere(1.0, 10), Color("246b30"), Vector3(0, 2.9, 0))
			for i in 4:
				var a := TAU * i / 4.0 + 0.5
				part(root, cyl(0.07, 0.12, 0.8, 6), tex("planks", Color(0.5, 0.4, 0.3), 2.0), Vector3(cos(a) * 0.55, 0.12, sin(a) * 0.55), Vector3(70, -rad_to_deg(a) + 90, 0))
		"wreck":
			part(root, box(1.9, 0.3, 0.7), wood, Vector3(0, 0.06, 0), Vector3(0, 0, -9))
			part(root, box(0.5, 0.36, 0.6), wood, Vector3(-0.6, 0.3, 0), Vector3(0, 0, -9))
			part(root, cyl(0.05, 0.06, 1.3, 6), wood, Vector3(0.2, 0.65, 0), Vector3(0, 0, 16))
			part(root, box(0.3, 0.24, 0.3), tex("planks", Color(0.8, 0.65, 0.4), 3.0), Vector3(0.7, 0.2, 0.55), Vector3(0, 30, 0))
		"vent":
			part(root, cyl(1.0, 1.1, 0.04, 14), Color("3a2a1c"), Vector3(0, 0.02, 0))   # the browned ring
			part(root, box(1.3, 0.05, 0.16), Color("0a0606"), Vector3(0, 0.04, 0), Vector3(0, 24, 0))
			part(root, box(0.9, 0.06, 0.07), glow(Color("ff7a2a"), 1.6), Vector3(0, 0.045, 0), Vector3(0, 24, 0))
			for i in 4:
				var a := TAU * i / 4.0 + 0.3
				part(root, sphere(0.2, 8), tex("rock", Color(0.5, 0.45, 0.45), 2.0), Vector3(cos(a) * 0.8, 0.08, sin(a) * 0.6))
		_:
			# A ford: marker posts either side, a rope between them.
			for x: float in [-0.5, 0.5]:
				part(root, cyl(0.06, 0.07, 0.9, 6), wood, Vector3(x, 0.45, 0))
				part(root, box(0.16, 0.1, 0.03), Color("d8c07a"), Vector3(x, 0.8, 0.05))
			part(root, box(1.0, 0.03, 0.03), Color("8a7a55"), Vector3(0, 0.62, 0))
	return root

static func treasure(type_id: String, level := 1, opened := false) -> Node3D:
	var root := Node3D.new()
	match type_id:
		"chest":
			var wood := tex("planks", [Color(0.85, 0.65, 0.45), Color(0.55, 0.5, 0.48), Color(0.75, 0.45, 0.35)][clampi(level, 1, 3) - 1], 3.0)
			var band := metal([Color("7a5a2a"), Color("6b6f78"), GOLD][clampi(level, 1, 3) - 1])
			part(root, box(0.42, 0.24, 0.28), wood, Vector3(0, 0.12, 0))
			part(root, cyl(0.14, 0.14, 0.42, 10), wood, Vector3(0, 0.24, 0), Vector3(0, 0, 90), Vector3(1, 1, 1))   # domed lid
			for x: float in [-0.15, 0.15]:
				part(root, box(0.04, 0.27, 0.3), band, Vector3(x, 0.135, 0))
				part(root, cyl(0.145, 0.145, 0.04, 10), band, Vector3(x, 0.24, 0), Vector3(0, 0, 90))
			part(root, box(0.07, 0.08, 0.03), metal(GOLD), Vector3(0, 0.22, 0.15))   # the lock
			part(root, box(0.05, 0.03, 0.02), glow(GOLD, 0.9), Vector3(0, 0.33, 0.12))   # a glint
		"barrow":
			# A low earth mound ringed with pale standing stones, a dark doorway on one side.
			part(root, sphere(0.5, 14), tex("dirt", Color(0.95, 0.85, 0.7), 2.0), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1.0, 0.6, 0.85))
			part(root, sphere(0.42, 14), tex("grass", Color(1.25, 1.2, 0.9), 2.0), Vector3(0, 0.05, -0.04), Vector3.ZERO, Vector3(1.0, 0.6, 0.85))
			var ds := tex("stone", Color(1.1, 1.08, 1.0), 3.0)
			part(root, box(0.24, 0.22, 0.06), Color("08080c") if not opened else Color("3a2a1a"), Vector3(0, 0.11, 0.4))
			for x: float in [-0.15, 0.15]:
				part(root, box(0.07, 0.26, 0.07), ds, Vector3(x, 0.13, 0.42))
			part(root, box(0.4, 0.07, 0.1), ds, Vector3(0, 0.29, 0.42))   # lintel
			for i in 7:
				var a := TAU * i / 7.0 + 0.9
				part(root, box(0.09, 0.34 + 0.08 * (i % 2), 0.07), ds, Vector3(cos(a) * 0.72, 0.17, sin(a) * 0.62), Vector3(0, -rad_to_deg(a), 7 * (i % 2)))
			if opened:
				part(root, box(0.28, 0.08, 0.22), Color("5a4026"), Vector3(0.12, 0.04, 0.62))   # spoil heap
		"wreck":
			# A wagon on its side: the bed tipped over, a wheel in the air, one lying loose, goods spilled.
			var planks := tex("planks", Color(0.8, 0.72, 0.6), 2.0)
			part(root, box(0.46, 0.16, 0.8), planks, Vector3(0, 0.22, 0), Vector3(0, 25, 78))
			part(root, cyl(0.26, 0.26, 0.5, 12), Color("d8cfb8"), Vector3(-0.16, 0.2, 0.08), Vector3(90, 25, 0), Vector3(1, 1, 0.6))   # torn canvas
			part(root, cyl(0.12, 0.12, 0.04, 12), Color("3a2a1a"), Vector3(0.12, 0.42, 0.22), Vector3(0, 25, 12))   # a wheel in the air
			part(root, cyl(0.12, 0.12, 0.04, 12), Color("3a2a1a"), Vector3(0.42, 0.02, -0.3))   # and one that came off
			part(root, box(0.04, 0.04, 0.34), WOOD, Vector3(0.1, 0.03, 0.55), Vector3(0, -30, 0))   # the broken shaft
			part(root, box(0.16, 0.13, 0.14), planks, Vector3(-0.42, 0.065, 0.3), Vector3(0, 20, 0))
			part(root, box(0.13, 0.1, 0.12), planks, Vector3(-0.5, 0.05, 0.02), Vector3(0, -15, 0))
			part(root, cyl(0.07, 0.07, 0.16, 10), Color("8a5a2b"), Vector3(-0.3, 0.07, -0.25), Vector3(90, 40, 0))   # a barrel on its side
			part(root, box(0.22, 0.02, 0.16), Color("a83a3a"), Vector3(-0.34, 0.01, 0.55), Vector3(0, 35, 0))   # a bolt of cloth
			part(root, box(0.04, 0.02, 0.03), glow(GOLD, 0.9), Vector3(-0.3, 0.14, 0.3))   # a glint
		"foe_grave":
			# A foe's grave: a low mound of turned earth and a crooked stake, no stone and no sword.
			var stake := tex("planks", Color(0.5, 0.42, 0.34), 3.0)
			part(root, box(0.035, 0.26, 0.035), stake, Vector3(0, 0.13, -0.18), Vector3(-9, 0, 7))
			part(root, box(0.15, 0.03, 0.025), stake, Vector3(0.005, 0.2, -0.17), Vector3(-9, 0, 12))
			if opened:
				part(root, box(0.22, 0.04, 0.32), Color("2a1d10"), Vector3(0, 0.02, 0.04))   # the open hole
				part(root, box(0.14, 0.06, 0.12), Color("4a3520"), Vector3(0.2, 0.03, 0.1), Vector3(0, 20, 0))
			else:
				part(root, box(0.2, 0.05, 0.32), Color("4a3520"), Vector3(0, 0.025, 0.04))
				part(root, box(0.1, 0.04, 0.1), Color("6b6f66"), Vector3(-0.06, 0.06, 0.12), Vector3(0, 30, 0))   # a stone to keep the wolves off
		_:
			# A hero's grave: a headstone and a low mound, with their sword driven in at the head.
			var stone := tex("stone", Color(0.85, 0.85, 0.82), 3.0)
			part(root, box(0.2, 0.28, 0.05), stone, Vector3(0, 0.14, -0.2), Vector3(-6, 0, 0))
			part(root, cyl(0.1, 0.1, 0.05, 10), stone, Vector3(0, 0.28, -0.2), Vector3(84, 0, 0))
			if opened:
				part(root, box(0.26, 0.05, 0.38), Color("2a1d10"), Vector3(0, 0.02, 0.04))   # the open hole
				part(root, box(0.16, 0.08, 0.14), Color("5a4026"), Vector3(0.24, 0.04, 0.12), Vector3(0, 20, 0))
			else:
				part(root, box(0.24, 0.07, 0.36), Color("5a4026"), Vector3(0, 0.035, 0.04))
				part(root, box(0.025, 0.3, 0.01), metal(STEEL), Vector3(0.0, 0.17, -0.12), Vector3(-6, 0, 0))   # the sword
				part(root, box(0.1, 0.02, 0.02), metal(GOLD), Vector3(0.0, 0.26, -0.12))
	return root

## The mark of a lair's elite: a gold ring underfoot and a small gold crest above the head.
static func elite_mark(root: Node3D) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.3
	ring.outer_radius = 0.35
	ring.rings = 24
	ring.ring_segments = 6
	_shadowless(part(root, ring, glow(GOLD, 0.6), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 0.3, 1))).set_meta("no_outline", true)
	var crest := part(root, cyl(0.0, 0.05, 0.1, 4), glow(GOLD, 0.9), Vector3(0, 0.78, 0))
	crest.set_meta("no_outline", true)
	crest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func caravan() -> Node3D:
	var root := Node3D.new()
	part(root, box(0.46, 0.16, 0.8), tex("planks", Color.WHITE, 2.0), Vector3(0, 0.3, 0))
	part(root, cyl(0.26, 0.26, 0.78, 12), Color("efe6d0"), Vector3(0, 0.44, -0.02), Vector3(90, 0, 0), Vector3(1, 1, 0.85))
	for z: float in [-0.3, 0.0, 0.3]:
		part(root, cyl(0.27, 0.27, 0.03, 12), KINGDOM, Vector3(0, 0.44, z), Vector3(90, 0, 0), Vector3(1, 1, 0.85))
	for p: Vector3 in [Vector3(-0.26, 0.13, 0.25), Vector3(0.26, 0.13, 0.25), Vector3(-0.26, 0.13, -0.25), Vector3(0.26, 0.13, -0.25)]:
		part(root, cyl(0.12, 0.12, 0.04, 12), Color("3a2a1a"), p, Vector3(0, 0, 90))
		part(root, cyl(0.03, 0.03, 0.05, 6), metal(Color("8a8a8a")), p, Vector3(0, 0, 90))
	# Ox
	part(root, box(0.2, 0.2, 0.36), Color("8a6a4a"), Vector3(0, 0.3, 0.65))
	part(root, box(0.13, 0.13, 0.14), Color("8a6a4a"), Vector3(0, 0.33, 0.88))
	part(root, box(0.24, 0.025, 0.025), Color("e8e0c8"), Vector3(0, 0.42, 0.86))
	for p: Vector3 in [Vector3(-0.07, 0.1, 0.55), Vector3(0.07, 0.1, 0.55), Vector3(-0.07, 0.1, 0.76), Vector3(0.07, 0.1, 0.76)]:
		part(root, box(0.05, 0.2, 0.05), Color("5e4630"), p)
	part(root, box(0.04, 0.04, 0.3), WOOD, Vector3(0, 0.28, 0.45))
	return root

# ---------------------------------------------------------------- buildings

## A pointed (lancet) window: dark glass lit warm from within, in a stone surround. Faces +z, or +x with `side`.
static func _lancet(root: Node3D, at: Vector3, w: float, h: float, side := false, lit := true) -> void:
	var n := Node3D.new()
	n.position = at
	if side:
		n.rotation_degrees = Vector3(0, 90, 0)
	root.add_child(n)
	var stone := tex("stone", Color(1.3, 1.3, 1.3), 4.0)
	var glass: Material = window_glass() if lit else mat(Color("141c26"))
	part(n, box(w + 0.04, h + 0.02, 0.02), stone, Vector3.ZERO)
	part(n, prism(w + 0.04, w * 1.1, 0.02), stone, Vector3(0, h / 2 + w * 0.55, 0))
	part(n, box(w, h, 0.026), glass, Vector3(0, 0, 0.002))
	part(n, prism(w, w * 1.0, 0.026), glass, Vector3(0, h / 2 + w * 0.5, 0.002))
	part(n, box(0.012, h + w, 0.032), metal(IRON_DARK), Vector3(0, w * 0.5, 0.004))   # mullion
	part(n, box(w, 0.012, 0.032), metal(IRON_DARK), Vector3(0, h * 0.1, 0.004))

## A pointed door with iron straps and a bronze ring. Faces +z, or +x with `side`.
static func _gothic_door(root: Node3D, at: Vector3, w: float, h: float, side := false) -> void:
	var n := Node3D.new()
	n.position = at
	if side:
		n.rotation_degrees = Vector3(0, 90, 0)
	root.add_child(n)
	var planks := tex("planks", Color(0.75, 0.62, 0.5), 4.0)
	part(n, box(w + 0.05, h + 0.02, 0.03), tex("stone", Color(1.25, 1.25, 1.25), 4.0), Vector3(0, h / 2, -0.004))
	part(n, prism(w + 0.05, w * 0.7, 0.03), tex("stone", Color(1.25, 1.25, 1.25), 4.0), Vector3(0, h + w * 0.35, -0.004))
	part(n, box(w, h, 0.034), planks, Vector3(0, h / 2, 0))
	part(n, prism(w, w * 0.62, 0.034), planks, Vector3(0, h + w * 0.31, 0))
	for f: float in [0.25, 0.7]:
		part(n, box(w + 0.01, 0.022, 0.04), metal(IRON_DARK), Vector3(0, h * f, 0.002))
	part(n, box(0.012, h, 0.04), metal(IRON_DARK), Vector3(0, h / 2, 0.002))
	part(n, sphere(0.014, 5), metal(BRONZE), Vector3(w * 0.28, h * 0.5, 0.025))

## An iron fire-bowl on a post: a lit brazier for gates, yards and towers.
static func _brazier(root: Node3D, at: Vector3, s := 1.0) -> void:
	part(root, cyl(0.014 * s, 0.02 * s, 0.24 * s, 5), metal(IRON_DARK), at + Vector3(0, 0.12 * s, 0))
	part(root, cyl(0.06 * s, 0.03 * s, 0.07 * s, 8), metal(IRON_DARK), at + Vector3(0, 0.26 * s, 0))
	part(root, cyl(0.0, 0.05 * s, 0.12 * s, 6), glow(Color("ff8a2a"), 2.6), at + Vector3(0, 0.33 * s, 0))
	part(root, cyl(0.0, 0.025 * s, 0.14 * s, 5), glow(Color("ffd070"), 3.0), at + Vector3(0, 0.36 * s, 0))

## A stepped stone buttress against a wall. `yaw` turns it to face +z (0), +x (90), and so on.
static func _buttress(root: Node3D, at: Vector3, h: float, yaw := 0.0, stone := "stone") -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees = Vector3(0, yaw, 0)
	root.add_child(n)
	part(n, box(0.1, h, 0.08), tex(stone, Color(0.9, 0.9, 0.9), 4.0), Vector3(0, h / 2, 0.04))
	part(n, box(0.08, h * 0.45, 0.14), tex(stone, Color(0.9, 0.9, 0.9), 4.0), Vector3(0, h * 0.225, 0.07))
	part(n, prism(0.08, 0.09, 0.14), tex(stone, Color(1.1, 1.1, 1.1), 4.0), Vector3(0, h * 0.45 + 0.045, 0.07), Vector3(0, 0, 0))

## A slim pinnacle: a stone shaft and a spike, topped with a bronze bead.
static func _pinnacle(root: Node3D, at: Vector3, h: float, stone := "stone") -> void:
	part(root, box(0.07, h, 0.07), tex(stone, Color.WHITE, 4.0), at + Vector3(0, h / 2, 0))
	part(root, cyl(0.0, 0.055, h * 0.7, 4), tex(stone, Color(1.1, 1.1, 1.1), 4.0), at + Vector3(0, h + h * 0.35, 0), Vector3(0, 45, 0))
	part(root, sphere(0.018, 5), metal(BRONZE), at + Vector3(0, h * 1.72, 0))

## Timber-framed house: weathered walls, dark beams, stone corner posts, lancet windows, an iron-strapped door, a steep roof.
static func _house(root: Node3D, at: Vector3, w: float, h: float, d: float, wall_tex: String, roof: Material, chimney := true) -> void:
	part(root, box(w, h, d), tex(wall_tex, Color.WHITE, 2.0), at + Vector3(0, h / 2, 0))
	part(root, box(w + 0.05, 0.1, d + 0.05), tex("stone", Color.WHITE, 3.0), at + Vector3(0, 0.05, 0))  # plinth
	var beam := DARK_WOOD
	if wall_tex == "plaster":
		for x: float in [-w / 2 + 0.02, w / 2 - 0.02]:
			for z: float in [-d / 2, d / 2]:
				part(root, box(0.045, h, 0.045), beam, at + Vector3(x, h / 2, z))
		part(root, box(w + 0.02, 0.04, 0.02), beam, at + Vector3(0, h * 0.55, d / 2 + 0.005))
		part(root, box(0.02, 0.04, d + 0.02), beam, at + Vector3(w / 2 + 0.005, h * 0.55, 0))
		# Cross-braces, for that half-timbered frown.
		part(root, box(0.03, h * 0.5, 0.02), beam, at + Vector3(-w * 0.18, h * 0.28, d / 2 + 0.008), Vector3(0, 0, 40))
		part(root, box(0.03, h * 0.5, 0.02), beam, at + Vector3(w * 0.18, h * 0.28, d / 2 + 0.008), Vector3(0, 0, -40))
	else:
		# Dressed stone corner posts, a shade lighter than the walls.
		for x: float in [-w / 2, w / 2]:
			for z: float in [-d / 2, d / 2]:
				part(root, box(0.07, h + 0.02, 0.07), tex("stone", Color(1.25, 1.2, 1.15), 4.0), at + Vector3(x, h / 2, z))
	# Windows: pointed, lit warm from within, on the two sides the camera sees. Then the door.
	var wh := minf(h * 0.3, 0.17)
	for x: float in [-w * 0.3, w * 0.3]:
		_lancet(root, at + Vector3(x, h * 0.68, d / 2 + 0.01), 0.075, wh)
	_lancet(root, at + Vector3(w / 2 + 0.01, h * 0.68, 0), 0.075, wh, true)
	_gothic_door(root, at + Vector3(0, 0.1, d / 2 + 0.012), minf(w * 0.18, 0.13), h * 0.38)
	# A wall lantern on an iron bracket by the door.
	part(root, box(0.02, 0.02, 0.06), metal(IRON_DARK), at + Vector3(w * 0.22, h * 0.52, d / 2 + 0.04))
	part(root, box(0.04, 0.055, 0.04), window_glass(), at + Vector3(w * 0.22, h * 0.47, d / 2 + 0.065))
	# Steep roof, with iron spikes at the gable ends.
	part(root, prism(w + 0.14, h * 0.85, d + 0.12), roof, at + Vector3(0, h + h * 0.425, 0))
	part(root, box(0.05, 0.035, d + 0.16), beam, at + Vector3(0, h + h * 0.85, 0))   # ridge beam
	for z: float in [-d / 2 - 0.07, d / 2 + 0.07]:
		part(root, cyl(0.0, 0.016, 0.11, 4), metal(IRON_DARK), at + Vector3(0, h + h * 0.85 + 0.05, z))
	if chimney:
		part(root, box(0.11, h * 0.75, 0.11), tex("stone", Color.WHITE, 4.0), at + Vector3(w * 0.28, h + h * 0.5, -d * 0.2))
		part(root, box(0.15, 0.03, 0.15), tex("stone", Color(1.2, 1.2, 1.2), 4.0), at + Vector3(w * 0.28, h + h * 0.88, -d * 0.2))
		part(root, cyl(0.03, 0.035, 0.07, 6), mat(Color("3a2a22")), at + Vector3(w * 0.28, h + h * 0.88 + 0.05, -d * 0.2))
		smoke_point(root, at + Vector3(w * 0.28, h + h * 0.88 + 0.1, -d * 0.2), 0.7)

static func _round_tower(root: Node3D, at: Vector3, r: float, h: float, roof: Color, crenel := true, stone := "stone", spire := 1.7) -> void:
	part(root, cyl(r, r * 1.1, h, 14), tex(stone, Color.WHITE, 2.0), at + Vector3(0, h / 2, 0))
	# Iron bands round the shaft, and a corbelled ring under the parapet.
	part(root, cyl(r * 1.04, r * 1.04, 0.03, 14), metal(IRON_DARK), at + Vector3(0, h * 0.38, 0))
	part(root, cyl(r * 1.0, r * 1.0, 0.03, 14), metal(IRON_DARK), at + Vector3(0, h * 0.8, 0))
	part(root, cyl(r * 1.22, r * 1.02, 0.1, 14), tex(stone, Color(0.85, 0.85, 0.85), 3.0), at + Vector3(0, h - 0.02, 0))
	part(root, cyl(r * 1.2, r * 1.2, 0.05, 14), tex(stone, Color(0.8, 0.8, 0.8), 3.0), at + Vector3(0, h + 0.03, 0))
	if crenel:
		for i in 8:
			var a := TAU * i / 8.0
			part(root, box(0.07, 0.1, 0.07), tex(stone, Color.WHITE, 4.0), at + Vector3(cos(a) * r * 1.14, h + 0.1, sin(a) * r * 1.14), Vector3(0, -rad_to_deg(a), 0))
	part(root, cyl(0.0, r * 1.18, r * spire, 14), tex("roof_neutral", roof, 2.0), at + Vector3(0, h + 0.06 + r * spire / 2.0, 0))
	if stone == "marble":
		# A pale-gold band and stained glass on the High Kingdom's pale towers.
		part(root, cyl(r * 1.24, r * 1.24, 0.03, 14), metal(PALE_GOLD), at + Vector3(0, h + 0.07, 0))
		_stained_glass(root, at + Vector3(0, h * 0.62, r * 1.04), 0.07, 0.13)
	else:
		_lancet(root, at + Vector3(0, h * 0.62, r * 1.02), 0.05, 0.12, false, false)
	for a: float in [-0.5, 0.5]:
		part(root, box(0.025, 0.1, 0.02), mat(Color("0e0e10")), at + Vector3(sin(a) * r * 1.0, h * 0.88, cos(a) * r * 1.0), Vector3(0, rad_to_deg(a), 0))   # arrow slits
	part(root, sphere(0.035, 6), metal(BRONZE), at + Vector3(0, h + 0.06 + r * spire, 0))
	part(root, cyl(0.004, 0.012, 0.12, 5), metal(IRON_DARK), at + Vector3(0, h + 0.11 + r * spire, 0))

## A glowing stained-glass window: jewel-coloured panes in a pale-gold frame.
static func _stained_glass(root: Node3D, at: Vector3, w: float, h: float) -> void:
	part(root, box(w + 0.02, h + 0.02, 0.012), metal(PALE_GOLD), at)
	part(root, prism(w + 0.02, w * 0.9, 0.012), metal(PALE_GOLD), at + Vector3(0, h / 2 + w * 0.45, 0))
	var cols := [Color("2a4fa8"), Color("a01a2a"), Color("d8a830"), Color("2a8a5a")]
	for i in 4:
		var x := (i % 2 - 0.5) * w * 0.5
		var y := (i / 2 - 0.5) * h * 0.5
		part(root, box(w * 0.46, h * 0.46, 0.014), glow(cols[i], 0.7), at + Vector3(x, y, 0.004))
	part(root, prism(w * 0.9, w * 0.8, 0.014), glow(cols[1], 0.7), at + Vector3(0, h / 2 + w * 0.42, 0.004))

static func _wall(root: Node3D, a: Vector3, b: Vector3, h: float, thick := 0.16, stone := "stone") -> void:
	var mid := (a + b) / 2.0
	var len := a.distance_to(b)
	var yaw := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
	var seg := Node3D.new()
	seg.position = mid
	seg.rotation_degrees = Vector3(0, yaw, 0)
	root.add_child(seg)
	part(seg, box(thick, h, len), tex(stone, Color.WHITE, 2.5), Vector3(0, h / 2, 0))
	part(seg, box(thick + 0.04, 0.05, len), tex(stone, Color(0.8, 0.8, 0.8), 3.0), Vector3(0, 0.025, 0))   # battered foot
	var n := int(len / 0.16)
	for i in n:
		if i % 2 == 0:
			part(seg, box(thick + 0.02, 0.08, 0.08), tex(stone, Color.WHITE, 4.0), Vector3(0, h + 0.04, -len / 2 + (i + 0.5) * len / n))
	# Pilasters along the wall, and a dark arrow slit between each pair.
	var k := maxi(int(len / 0.45), 1)
	for i in k:
		var z := -len / 2 + (i + 0.5) * len / k
		part(seg, box(thick + 0.05, h, 0.06), tex(stone, Color(0.9, 0.9, 0.9), 4.0), Vector3(0, h / 2, z))
	if stone == "marble":
		part(seg, box(thick + 0.03, 0.025, len), metal(PALE_GOLD), Vector3(0, h - 0.02, 0))

static func _banner(root: Node3D, at: Vector3, c: Color, h := 0.6) -> void:
	part(root, cyl(0.014, 0.014, h, 5), metal(IRON_DARK), at + Vector3(0, h / 2, 0))
	part(root, sphere(0.025, 6), metal(BRONZE), at + Vector3(0, h + 0.02, 0))
	part(root, box(0.015, 0.18, 0.26), c.darkened(0.2), at + Vector3(0, h - 0.11, 0.13))
	part(root, box(0.017, 0.03, 0.26), metal(PALE_GOLD), at + Vector3(0, h - 0.19, 0.13))
	part(root, box(0.017, 0.12, 0.03), metal(PALE_GOLD), at + Vector3(0, h - 0.11, 0.13))   # a pale-gold stripe down the cloth

static func _sign(root: Node3D, at: Vector3, c: Color) -> void:
	part(root, box(0.02, 0.02, 0.18), metal(IRON_DARK), at + Vector3(0, 0.1, 0.09))
	part(root, box(0.16, 0.14, 0.02), c.darkened(0.25), at + Vector3(0, 0.0, 0.17))
	part(root, box(0.18, 0.16, 0.015), metal(BRONZE), at + Vector3(0, 0.0, 0.16))

# ---- props shared by the buildings: each building pairs its own outline with one big prop.

## A timber fence from a to b: posts and two rails.
static func _fence(root: Node3D, a: Vector3, b: Vector3, h := 0.24, c := TIMBER) -> void:
	var span := a.distance_to(b)
	var n := maxi(int(round(span / 0.38)), 1)
	for i in n + 1:
		part(root, box(0.045, h, 0.045), c, a.lerp(b, float(i) / n) + Vector3(0, h / 2, 0))
	var seg := Node3D.new()
	seg.position = (a + b) / 2.0
	seg.rotation_degrees = Vector3(0, rad_to_deg(atan2(b.x - a.x, b.z - a.z)), 0)
	root.add_child(seg)
	for f: float in [0.45, 0.85]:
		part(seg, box(0.025, 0.03, span), c, Vector3(0, h * f, 0))

static func _barrel(root: Node3D, at: Vector3, k := 1.0, c := Color("7a4f26")) -> void:
	part(root, cyl(0.07 * k, 0.07 * k, 0.18 * k, 8), c, at + Vector3(0, 0.09 * k, 0))
	part(root, cyl(0.08 * k, 0.08 * k, 0.1 * k, 8), c.lightened(0.08), at + Vector3(0, 0.09 * k, 0))
	for y: float in [0.04, 0.14]:
		part(root, cyl(0.082 * k, 0.082 * k, 0.02 * k, 8), metal(IRON_DARK), at + Vector3(0, y * k, 0))

static func _crate(root: Node3D, at: Vector3, k := 0.18, yaw := 0.0, tint := Color.WHITE) -> void:
	part(root, box(k, k, k), tex("planks", tint, 4.0), at + Vector3(0, k / 2, 0), Vector3(0, yaw, 0))

## A straw practice dummy on a post, arms out, with a painted mark on its chest.
static func _dummy(root: Node3D, at: Vector3, yaw := 0.0) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees = Vector3(0, yaw, 0)
	root.add_child(n)
	var straw := Color("c2a352")
	part(n, cyl(0.022, 0.022, 0.5, 5), TIMBER, Vector3(0, 0.25, 0))
	part(n, cyl(0.09, 0.1, 0.26, 8), straw, Vector3(0, 0.36, 0))
	part(n, box(0.44, 0.04, 0.04), TIMBER, Vector3(0, 0.43, 0))
	part(n, sphere(0.075, 6), straw, Vector3(0, 0.57, 0))
	part(n, cyl(0.05, 0.05, 0.012, 8), Color("a3211c"), Vector3(0, 0.38, 0.1), Vector3(90, 0, 0))

## A tall mast flying a big cloth flag towards +z: the building's colour, seen from far off.
static func _flag_mast(root: Node3D, at: Vector3, c: Color, h := 1.3, w := 0.42, drop := 0.26) -> void:
	part(root, cyl(0.016, 0.022, h, 5), DARK_WOOD, at + Vector3(0, h / 2, 0))
	part(root, sphere(0.03, 6), metal(PALE_GOLD), at + Vector3(0, h + 0.02, 0))
	part(root, box(0.02, drop, w), c, at + Vector3(0, h - drop / 2 - 0.03, w / 2 + 0.01))
	part(root, box(0.024, drop * 0.28, w), c.darkened(0.35), at + Vector3(0, h - drop * 0.86 - 0.03, w / 2 + 0.01))

## A ridge tent with a dark door flap and a lighter patch sewn on one side. Opens towards +z before `yaw`.
static func _tent(root: Node3D, at: Vector3, c: Color, w: float, h: float, d: float, yaw := 0.0) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees = Vector3(0, yaw, 0)
	root.add_child(n)
	part(n, prism(w, h, d), c, Vector3(0, h / 2, 0))
	part(n, prism(w * 0.34, h * 0.72, 0.02), Color("15110d"), Vector3(0, h * 0.36, d / 2 + 0.006))
	part(n, box(0.03, h + 0.14, 0.03), TIMBER, Vector3(0, (h + 0.14) / 2, d / 2 + 0.025))
	var slope := rad_to_deg(atan2(h, w / 2.0))
	part(n, box(w * 0.22, 0.014, d * 0.3), c.lightened(0.3), Vector3(w * 0.26, h * 0.5, -d * 0.1), Vector3(0, 0, -slope))

## A round archery target on a straw butt, facing +z.
static func _target(root: Node3D, at: Vector3, r := 0.2) -> void:
	var y := r * 1.25 + 0.1
	part(root, cyl(r * 1.15, r * 1.15, 0.1, 12), Color("c2a352"), at + Vector3(0, y, -0.05), Vector3(90, 0, 0))
	part(root, cyl(r, r, 0.03, 14), Color("e6dcc0"), at + Vector3(0, y, 0.012), Vector3(90, 0, 0))
	part(root, cyl(r * 0.66, r * 0.66, 0.036, 14), Color("a3211c"), at + Vector3(0, y, 0.014), Vector3(90, 0, 0))
	part(root, cyl(r * 0.3, r * 0.3, 0.042, 10), Color("e0b030"), at + Vector3(0, y, 0.016), Vector3(90, 0, 0))
	for x: float in [-1.0, 1.0]:
		part(root, box(0.03, y + r * 0.6, 0.03), TIMBER, at + Vector3(x * r * 0.8, (y + r * 0.6) / 2, -0.12), Vector3(-12, 0, 0))

## A short post with a lit lantern.
static func _lamp_post(root: Node3D, at: Vector3, h := 0.42, c := Color("ffc850")) -> void:
	part(root, cyl(0.014, 0.02, h, 5), metal(IRON_DARK), at + Vector3(0, h / 2, 0))
	part(root, box(0.075, 0.09, 0.075), glow(c, 1.3), at + Vector3(0, h + 0.045, 0))
	part(root, cyl(0.0, 0.06, 0.05, 4), metal(IRON_DARK), at + Vector3(0, h + 0.115, 0), Vector3(0, 45, 0))

## A market stall: a counter of wares under a striped awning in the stall's own colour.
static func _stall(root: Node3D, at: Vector3, c: Color, yaw := 0.0) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees = Vector3(0, yaw, 0)
	root.add_child(n)
	part(n, box(0.62, 0.24, 0.3), tex("planks", Color.WHITE, 3.0), Vector3(0, 0.12, 0))
	for px: float in [-0.33, 0.33]:
		part(n, box(0.035, 0.76, 0.035), TIMBER, Vector3(px, 0.38, -0.22))
		part(n, box(0.035, 0.52, 0.035), TIMBER, Vector3(px, 0.26, 0.32))
	for k in 6:
		var stripe: Color = c if k % 2 == 0 else Color("d8cdb0")
		part(n, box(0.12, 0.03, 0.64), stripe, Vector3(-0.3 + k * 0.12, 0.65, 0.05), Vector3(24, 0, 0))
		part(n, box(0.12, 0.08, 0.02), stripe, Vector3(-0.3 + k * 0.12, 0.49, 0.345))   # the scalloped front edge
	var fruit: Array[Color] = [Color("b0301c"), Color("d9a92e"), Color("5a8a30"), Color("c96a22")]
	for j in 4:
		part(n, sphere(0.045, 6), fruit[j], Vector3(-0.21 + j * 0.14, 0.27, 0.02))

## Where a chimney smokes. An invisible marker: the Ambience grows a wisp of smoke on every one in
## the "smoke_point" group. `strength` scales how much (1 is a cottage hearth).
static func smoke_point(root: Node3D, at: Vector3, strength := 1.0) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.set_meta("smoke", strength)
	n.add_to_group("smoke_point")
	root.add_child(n)
	return n

## A bare branch: leans `tilt` degrees from upright, towards compass `yaw`.
static func _branch(root: Node3D, at: Vector3, span: float, yaw: float, tilt: float, c: Color, thick := 0.03) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees = Vector3(0, yaw, 0)
	root.add_child(n)
	var t := deg_to_rad(tilt)
	part(n, cyl(thick * 0.4, thick, span, 5), c, Vector3(sin(t) * span / 2.0, cos(t) * span / 2.0, 0), Vector3(0, 0, -tilt))

## `variant` picks a look within a type: villages use "hamlet", "village" or "town".
static func building(type_id: String, size: int, variant := "") -> Node3D:
	var root := Node3D.new()
	var s := float(size)
	var team_roof := tex("roof_neutral", SLATE, 2.0)
	var clay_roof := tex("roof_tiles", Color.WHITE, 2.0)
	var thatch := tex("thatch", Color.WHITE, 2.0)
	match type_id:
		"castle":
			var e := s * 0.44
			var wall_h := 0.6
			var corners: Array[Vector3] = [Vector3(-e, 0, -e), Vector3(e, 0, -e), Vector3(e, 0, e), Vector3(-e, 0, e)]
			# The High Kingdom: white marble, gilded spires, cobalt roofs, stained glass.
			_wall(root, corners[0], corners[1], wall_h, 0.16, "marble")
			_wall(root, corners[1], corners[2], wall_h, 0.16, "marble")
			_wall(root, corners[3], corners[0], wall_h, 0.16, "marble")
			# Front wall split around the gatehouse.
			_wall(root, corners[2], Vector3(0.28, 0, e), wall_h, 0.16, "marble")
			_wall(root, Vector3(-0.28, 0, e), corners[3], wall_h, 0.16, "marble")
			for c in corners:
				_round_tower(root, c, 0.24, 1.05, SLATE_BLUE, true, "marble", 2.6)
			# Gatehouse
			part(root, box(0.56, 0.85, 0.3), tex("marble", Color.WHITE, 2.0), Vector3(0, 0.425, e))
			part(root, box(0.26, 0.4, 0.03), tex("planks", Color(0.7, 0.55, 0.4), 4.0), Vector3(0, 0.2, e + 0.16))
			part(root, box(0.3, 0.04, 0.035), metal(Color("555555")), Vector3(0, 0.42, e + 0.16))
			for x: float in [-0.22, -0.07, 0.07, 0.22]:
				part(root, box(0.08, 0.09, 0.3), tex("marble", Color.WHITE, 4.0), Vector3(x, 0.9, e))
			_banner(root, Vector3(-0.2, 0.85, e + 0.12), BLOOD.lightened(0.1), 0.45)
			_banner(root, Vector3(0.2, 0.85, e + 0.12), BLOOD.lightened(0.1), 0.45)
			# Keep
			part(root, box(1.2, 1.3, 1.0), tex("marble", Color.WHITE, 2.0), Vector3(0, 0.65, -0.25))
			part(root, box(1.24, 0.04, 1.04), metal(PALE_GOLD), Vector3(0, 1.3, -0.25))
			part(root, prism(1.3, 0.65, 1.1), team_roof, Vector3(0, 1.62, -0.25))
			for x: float in [-0.35, 0.0, 0.35]:
				_stained_glass(root, Vector3(x, 0.98, 0.26), 0.11, 0.2)
			# A great rose window over the gate side of the keep.
			part(root, cyl(0.15, 0.15, 0.02, 16), metal(PALE_GOLD), Vector3(0, 0.55, 0.255), Vector3(90, 0, 0))
			part(root, cyl(0.12, 0.12, 0.024, 16), glow(Color("3a7bff"), 0.8), Vector3(0, 0.55, 0.258), Vector3(90, 0, 0))
			part(root, cyl(0.05, 0.05, 0.028, 10), glow(Color("f6c445"), 1.0), Vector3(0, 0.55, 0.262), Vector3(90, 0, 0))
			_round_tower(root, Vector3(0.45, 0, -0.6), 0.2, 1.9, SLATE_BLUE, true, "marble", 3.2)
			_banner(root, Vector3(0.45, 2.35, -0.6), GOLD, 0.6)
			# Gothic dressing: a portcullis, braziers at the gate, buttresses and pinnacles on the keep.
			for x: float in [-0.1, -0.03, 0.04, 0.11]:
				part(root, box(0.015, 0.36, 0.02), metal(IRON_DARK), Vector3(x, 0.2, e + 0.185))
			part(root, box(0.3, 0.015, 0.02), metal(IRON_DARK), Vector3(0, 0.3, e + 0.185))
			part(root, prism(0.3, 0.14, 0.03), tex("planks", Color(0.55, 0.45, 0.38), 4.0), Vector3(0, 0.47, e + 0.16))
			_brazier(root, Vector3(-0.3, 0, e + 0.3))
			_brazier(root, Vector3(0.3, 0, e + 0.3))
			for x: float in [-0.6, -0.2, 0.2, 0.6]:
				_buttress(root, Vector3(x, 0, 0.26), 1.15, 0.0, "marble")
			for x: float in [-0.6, 0.6]:
				_pinnacle(root, Vector3(x, 1.3, 0.26), 0.14, "marble")
			for x: float in [-0.6, 0.6]:
				_pinnacle(root, Vector3(x, 1.3, -0.76), 0.14, "marble")
			# Courtyard paving
			_shadowless(part(root, box(s * 0.8, 0.02, s * 0.8), tex("cobble", Color.WHITE, 3.0), Vector3(0, 0.01, 0)))
		"village":
			_house(root, Vector3(-0.45, 0, 0.35), 0.55, 0.38, 0.48, "plaster", thatch)
			_house(root, Vector3(0.45, 0, -0.1), 0.6, 0.44, 0.52, "plaster", thatch)
			if variant != "hamlet":
				_house(root, Vector3(-0.25, 0, -0.55), 0.5, 0.34, 0.44, "plaster", thatch, false)
			if variant == "town":
				# A grown town: more houses, a bell tower and a market awning.
				_house(root, Vector3(-0.85, 0, -0.65), 0.45, 0.5, 0.42, "plaster", clay_roof)
				_house(root, Vector3(0.95, 0, -0.75), 0.42, 0.46, 0.4, "plaster", clay_roof, false)
				_round_tower(root, Vector3(0.05, 0, -0.95), 0.14, 1.15, Color("6a2a20"), false)
				part(root, sphere(0.06, 8), metal(PALE_GOLD), Vector3(0.05, 1.05, -0.83))
				part(root, box(0.5, 0.03, 0.32), Color("8a2a24"), Vector3(-0.1, 0.42, 0.05), Vector3(12, 0, 0))
				for x: float in [-0.32, 0.12]:
					part(root, box(0.03, 0.4, 0.03), TIMBER, Vector3(x, 0.2, 0.18))
				_banner(root, Vector3(-0.95, 0, 0.75), KINGDOM, 0.7)
			# A little mill with a spinning wheel on its millrace.
			_shadowless(part(root, box(0.16, 0.012, 0.75), glow(Color("27c4d8"), 0.4), Vector3(0.98, 0.012, 0.15)))
			var wheel := Node3D.new()
			wheel.position = Vector3(0.98, 0.24, 0.25)
			wheel.add_to_group("spin")
			wheel.set_meta("spin_axis", Vector3.RIGHT)
			wheel.set_meta("spin_speed", -1.2)
			root.add_child(wheel)
			part(wheel, cyl(0.22, 0.22, 0.05, 14), TIMBER, Vector3.ZERO, Vector3(0, 0, 90))
			for i in 6:
				part(wheel, box(0.07, 0.46, 0.05), Color("8a6232"), Vector3.ZERO, Vector3(i * 30.0, 0, 0))
			part(root, cyl(0.12, 0.13, 0.16, 10), tex("stone", Color.WHITE, 4.0), Vector3(0.35, 0.08, 0.6))  # well
			part(root, cyl(0.09, 0.09, 0.02, 10), Color("1d4a6a"), Vector3(0.35, 0.15, 0.6))
			part(root, prism(0.3, 0.12, 0.3), thatch, Vector3(0.35, 0.4, 0.6))
			for x: float in [0.22, 0.48]:
				part(root, box(0.02, 0.26, 0.02), TIMBER, Vector3(x, 0.23, 0.6))
			_brazier(root, Vector3(-0.1, 0, 0.75), 0.9)   # the village fire-bowl by the road
			# Hay bales and fence
			part(root, cyl(0.07, 0.07, 0.12, 8), Color("8a7340"), Vector3(0.75, 0.07, 0.55), Vector3(0, 0, 90))
			for z in 5:
				part(root, box(0.025, 0.14, 0.025), TIMBER, Vector3(-0.85, 0.07, -0.1 + z * 0.15))
			part(root, box(0.02, 0.02, 0.65), TIMBER, Vector3(-0.85, 0.11, 0.2))
		"fencing_hall":
			# The Myrmidons' hall: sun-baked sandstone under a lapis dome, a slim watch-tower, great crossed scimitars over a pointed arch.
			var sandstone := tex("plaster", Color(1.45, 1.2, 0.85), 2.0)
			var trim := tex("plaster", Color(1.7, 1.5, 1.15), 3.0)
			var lapis := metal(Color("24509c"))
			var hc := Vector3(-0.3, 0, -0.2)
			part(root, box(1.24, 0.08, 1.34), tex("stone", Color(1.3, 1.15, 0.9), 3.0), hc + Vector3(0, 0.04, 0))
			part(root, box(1.15, 0.72, 1.25), sandstone, hc + Vector3(0, 0.4, 0))
			part(root, box(1.21, 0.05, 1.31), trim, hc + Vector3(0, 0.77, 0))
			for i in 6:   # stepped merlons along the two sides the camera sees
				part(root, box(0.1, 0.1, 0.05), trim, hc + Vector3(-0.5 + i * 0.2, 0.84, 0.62))
				part(root, box(0.05, 0.1, 0.1), trim, hc + Vector3(0.57, 0.84, -0.5 + i * 0.2))
			part(root, cyl(0.46, 0.48, 0.16, 12), trim, hc + Vector3(0, 0.84, 0))   # the drum and the dome
			part(root, cyl(0.47, 0.47, 0.03, 12), metal(GOLD), hc + Vector3(0, 0.93, 0))
			part(root, sphere(0.44, 14), lapis, hc + Vector3(0, 0.98, 0), Vector3.ZERO, Vector3(1, 1.15, 1))
			part(root, cyl(0.0, 0.16, 0.3, 8), lapis, hc + Vector3(0, 1.56, 0))
			part(root, cyl(0.008, 0.02, 0.26, 5), metal(GOLD), hc + Vector3(0, 1.8, 0))
			for y: float in [1.72, 1.8]:
				part(root, sphere(0.04 - (y - 1.72) * 0.15, 6), metal(GOLD), hc + Vector3(0, y, 0))
			# The door: a tall pointed arch banded in pale and crimson stone, with the crossed scimitars above it.
			var fz := hc.z + 0.625
			part(root, box(0.36, 0.44, 0.03), trim, Vector3(hc.x, 0.3, fz + 0.004))
			part(root, prism(0.36, 0.2, 0.03), trim, Vector3(hc.x, 0.62, fz + 0.004))
			for y: float in [0.16, 0.32, 0.48]:
				part(root, box(0.37, 0.05, 0.034), Color("8a1f1a"), Vector3(hc.x, y, fz + 0.004))
			part(root, box(0.22, 0.4, 0.04), Color("1c1410"), Vector3(hc.x, 0.28, fz + 0.008))
			part(root, prism(0.22, 0.14, 0.04), Color("1c1410"), Vector3(hc.x, 0.55, fz + 0.008))
			for side: float in [-1.0, 1.0]:
				var blade := Node3D.new()
				blade.position = Vector3(hc.x + side * 0.26, 0.5, fz + 0.06)
				blade.rotation_degrees = Vector3(0, 0, side * 38.0)
				root.add_child(blade)
				part(blade, box(0.03, 0.12, 0.03), LEATHER, Vector3(0, -0.02, 0))
				part(blade, box(0.14, 0.03, 0.04), metal(GOLD), Vector3(0, 0.05, 0))
				for k in 4:   # four short lengths, each bent a little more, make the curve
					part(blade, box(0.07 - k * 0.008, 0.2, 0.022), metal(STEEL), Vector3(side * -0.012 * k * k, 0.16 + k * 0.17, 0), Vector3(0, 0, side * 7.0 * k))
				part(blade, prism(0.05, 0.1, 0.022), metal(STEEL), Vector3(side * -0.24, 0.8, 0), Vector3(0, 0, side * 32.0))
			for x: float in [-0.42, 0.42]:
				_lancet(root, Vector3(hc.x + x, 0.42, fz + 0.01), 0.07, 0.16)
			for z: float in [-0.3, 0.3]:
				_lancet(root, hc + Vector3(0.585, 0.42, z), 0.07, 0.16, true)
			# A slim tower at the back corner, with a balcony and a little dome of its own.
			var tw := hc + Vector3(-0.5, 0, -0.52)
			part(root, cyl(0.1, 0.13, 1.7, 8), sandstone, tw + Vector3(0, 0.85, 0))
			part(root, cyl(0.18, 0.12, 0.08, 8), trim, tw + Vector3(0, 1.4, 0))
			part(root, cyl(0.12, 0.12, 0.03, 8), metal(GOLD), tw + Vector3(0, 1.72, 0))
			part(root, sphere(0.12, 10), lapis, tw + Vector3(0, 1.75, 0), Vector3.ZERO, Vector3(1, 1.2, 1))
			part(root, cyl(0.0, 0.02, 0.2, 5), metal(GOLD), tw + Vector3(0, 1.98, 0))
			# The duelling court beside it: pale tiles edged in blue, shaded by a striped awning.
			_shadowless(part(root, box(0.56, 0.03, 1.7), tex("sand", Color(1.6, 1.45, 1.1), 3.0), Vector3(0.62, 0.015, 0.0)))
			for x: float in [0.36, 0.88]:
				_shadowless(part(root, box(0.04, 0.034, 1.7), Color("24509c"), Vector3(x, 0.016, 0.0)))
			_shadowless(part(root, box(0.3, 0.034, 0.3), Color("24509c"), Vector3(0.62, 0.016, 0.0), Vector3(0, 45, 0)))
			for k in 5:
				part(root, box(0.6, 0.025, 0.12), Color("8a1f1a") if k % 2 == 0 else Color("d8cdb0"), Vector3(0.6, 0.62 - k * 0.002, -0.78 + k * 0.12), Vector3(0, 0, -12))
			for z: float in [-0.82, -0.26]:
				part(root, box(0.03, 0.56, 0.03), TIMBER, Vector3(0.88, 0.28, z))
			_sword(root, Vector3(0.5, 0.12, 0.78), true)
			_flag_mast(root, Vector3(0.9, 0, 0.5), Color("27408f"), 0.75, 0.3, 0.16)
		"fighters_guild":
			# A squat, wide stone longhouse under a flat sod roof, with a huge double axe standing over the door.
			var orange := Color("c96a22")
			part(root, box(1.8, 0.46, 1.2), tex("stone", Color(0.95, 0.92, 0.88), 2.0), Vector3(0, 0.23, -0.2))
			part(root, box(1.86, 0.1, 1.26), tex("stone", Color(0.8, 0.8, 0.8), 3.0), Vector3(0, 0.05, -0.2))
			for x: float in [-0.9, 0.9]:
				for z: float in [-0.8, 0.4]:
					part(root, box(0.16, 0.52, 0.16), tex("stone", Color(1.2, 1.15, 1.1), 4.0), Vector3(x, 0.26, z))
			part(root, box(1.96, 0.07, 1.36), DARK_WOOD, Vector3(0, 0.5, -0.2))
			part(root, box(1.9, 0.11, 1.3), tex("grass", Color(1.0, 1.15, 0.72), 3.0), Vector3(0, 0.585, -0.2))
			for p: Vector3 in [Vector3(-0.6, 0.68, -0.5), Vector3(0.5, 0.68, -0.6), Vector3(0.7, 0.68, 0.1), Vector3(-0.3, 0.68, 0.05), Vector3(0.1, 0.68, -0.35), Vector3(-0.75, 0.68, 0.2)]:
				part(root, cyl(0.0, 0.06, 0.13, 4), Color("5a7530"), p)
			_gothic_door(root, Vector3(0, 0.1, 0.412), 0.2, 0.24)
			for x: float in [-0.55, 0.55]:
				_lancet(root, Vector3(x, 0.28, 0.41), 0.07, 0.11)
			_lancet(root, Vector3(0.91, 0.28, -0.2), 0.07, 0.11, true)
			part(root, cyl(0.03, 0.036, 1.05, 6), DARK_WOOD, Vector3(0, 1.0, 0.46))
			for side: float in [-1.0, 1.0]:
				part(root, prism(0.56, 0.32, 0.05), metal(STEEL), Vector3(side * 0.18, 1.22, 0.46), Vector3(0, 0, side * 90.0))
				part(root, box(0.03, 0.56, 0.056), metal(STEEL.darkened(0.35)), Vector3(side * 0.34, 1.22, 0.46))   # the ground edge
			part(root, cyl(0.0, 0.04, 0.16, 5), metal(STEEL), Vector3(0, 1.6, 0.46))
			for z: float in [-0.55, 0.1]:
				_shield(root, Vector3(0.92, 0.3, z), orange, 0.11)
			# Chopping block with an axe in it, a log pile, and the guild's orange banners.
			part(root, cyl(0.11, 0.12, 0.14, 10), tex("planks", Color.WHITE, 4.0), Vector3(0.55, 0.07, 0.78))
			_axe(root, Vector3(0.55, 0.14, 0.78), 0.7)
			for i in 3:
				part(root, cyl(0.055, 0.055, 0.34, 8), Color("7a5130"), Vector3(-0.6 + (i % 2) * 0.03, 0.055 + i * 0.075, 0.8 - i * 0.03), Vector3(0, 0, 90))
			part(root, cyl(0.055, 0.055, 0.34, 8), Color("7a5130"), Vector3(-0.6, 0.055, 0.69), Vector3(0, 0, 90))
			_banner(root, Vector3(-0.3, 0, 0.55), orange, 0.7)
			_banner(root, Vector3(0.3, 0, 0.55), orange, 0.7)
			_brazier(root, Vector3(0.88, 0, 0.6), 0.8)
		"barracks":
			# One long, low block under a blue roof: a row of identical doors, shuttered windows, a lance rack and a tall flag.
			part(root, box(1.9, 0.44, 0.8), tex("stone", Color.WHITE, 2.0), Vector3(0, 0.22, -0.45))
			part(root, box(1.95, 0.08, 0.85), tex("stone", Color(0.8, 0.8, 0.8), 3.0), Vector3(0, 0.04, -0.45))
			part(root, prism(0.98, 0.36, 2.02), tex("roof_neutral", Color(0.32, 0.46, 0.98), 2.0), Vector3(0, 0.62, -0.45), Vector3(0, 90, 0))
			part(root, box(2.06, 0.035, 0.05), DARK_WOOD, Vector3(0, 0.81, -0.45))
			for x: float in [-0.6, 0.0, 0.6]:
				part(root, box(0.1, 0.2, 0.1), tex("stone", Color.WHITE, 4.0), Vector3(x, 0.86, -0.45))   # a chimney for every room
			for x: float in [-0.72, -0.24, 0.24, 0.72]:
				_gothic_door(root, Vector3(x, 0.08, -0.04), 0.11, 0.2)
			for x: float in [-0.48, 0.0, 0.48]:
				part(root, box(0.09, 0.11, 0.02), mat(Color("141c26")), Vector3(x, 0.29, -0.042))
				for sx: float in [-0.07, 0.07]:
					part(root, box(0.05, 0.13, 0.026), KINGDOM_DARK, Vector3(x + sx, 0.29, -0.036))
			part(root, box(0.02, 0.11, 0.09), mat(Color("141c26")), Vector3(0.958, 0.29, -0.45))
			for sz: float in [-0.07, 0.07]:
				part(root, box(0.026, 0.13, 0.05), KINGDOM_DARK, Vector3(0.964, 0.29, -0.45 + sz))
			_shadowless(part(root, box(1.9, 0.02, 0.92), tex("cobble", Color.WHITE, 3.0), Vector3(0, 0.01, 0.46)))   # the parade ground
			for i in 6:
				var lx := -0.8 + i * 0.15
				part(root, cyl(0.014, 0.018, 0.84, 5), WOOD, Vector3(lx, 0.42, 0.72))
				part(root, cyl(0.0, 0.032, 0.13, 5), metal(STEEL), Vector3(lx, 0.9, 0.72))
				part(root, box(0.016, 0.07, 0.11), KINGDOM, Vector3(lx, 0.76, 0.78))
			part(root, box(0.9, 0.035, 0.035), TIMBER, Vector3(-0.42, 0.42, 0.72))
			for x: float in [-0.88, 0.04]:
				part(root, box(0.04, 0.46, 0.04), TIMBER, Vector3(x, 0.23, 0.72))
			_flag_mast(root, Vector3(0.78, 0, 0.3), KINGDOM, 1.55, 0.52, 0.32)
			_brazier(root, Vector3(0.4, 0, 0.8), 0.8)
		"training_yard":
			# No roof at all: a fenced ring of pale sand, straw dummies and a weapon rack.
			_shadowless(part(root, box(1.86, 0.02, 1.86), tex("dirt", Color(0.95, 0.9, 0.85), 3.0), Vector3(0, 0.01, 0)))
			_shadowless(part(root, cyl(0.8, 0.8, 0.03, 20), tex("sand", Color(1.6, 1.5, 1.15), 3.0), Vector3(0, 0.016, 0)))
			var c := 0.93
			_fence(root, Vector3(-c, 0, -c), Vector3(c, 0, -c))
			_fence(root, Vector3(-c, 0, -c), Vector3(-c, 0, c))
			_fence(root, Vector3(c, 0, -c), Vector3(c, 0, c))
			_fence(root, Vector3(-c, 0, c), Vector3(-0.3, 0, c))
			_fence(root, Vector3(0.3, 0, c), Vector3(c, 0, c))
			for x: float in [-0.3, 0.3]:
				part(root, box(0.06, 0.62, 0.06), TIMBER, Vector3(x, 0.31, c))   # the gate
			part(root, box(0.72, 0.06, 0.06), TIMBER, Vector3(0, 0.63, c))
			_dummy(root, Vector3(-0.38, 0, -0.1), 30.0)
			_dummy(root, Vector3(0.36, 0, -0.32), 60.0)
			_dummy(root, Vector3(0.12, 0, 0.42), 20.0)
			part(root, box(0.7, 0.04, 0.04), TIMBER, Vector3(-0.3, 0.46, -0.78))   # weapon rack along the back fence
			for x: float in [-0.64, 0.04]:
				part(root, box(0.045, 0.5, 0.045), TIMBER, Vector3(x, 0.25, -0.78))
			for i in 4:
				part(root, box(0.03, 0.4, 0.016), metal(STEEL), Vector3(-0.54 + i * 0.16, 0.32, -0.74), Vector3(-10, 0, 0))
				part(root, box(0.1, 0.025, 0.03), metal(GOLD), Vector3(-0.54 + i * 0.16, 0.49, -0.775))
			_shield(root, Vector3(0.95, 0.22, 0.35), KINGDOM, 0.1)
			_shield(root, Vector3(0.95, 0.22, -0.4), Color("a3211c"), 0.1)
			_flag_mast(root, Vector3(-c, 0, -c), Color("d9b450"), 1.0, 0.32, 0.2)
		"archery_range":
			# A timber pavilion on stilts under a green roof, a lane of big targets, and a tall green pennant.
			var green := Color("2f7a3a")
			var pc := Vector3(-0.5, 0, 0.42)
			for x: float in [-0.36, 0.36]:
				for z: float in [-0.3, 0.3]:
					part(root, box(0.055, 1.02, 0.055), TIMBER, pc + Vector3(x, 0.51, z))
			part(root, box(0.88, 0.06, 0.76), tex("planks", Color.WHITE, 3.0), pc + Vector3(0, 0.42, 0))
			part(root, box(0.8, 0.03, 0.03), TIMBER, pc + Vector3(0, 0.62, -0.33))
			part(root, box(0.03, 0.03, 0.66), TIMBER, pc + Vector3(-0.38, 0.62, 0))
			part(root, box(0.03, 0.55, 0.03), DARK_WOOD, pc + Vector3(0.36, 0.2, 0), Vector3(50, 0, 0))   # cross-braces under the deck
			part(root, box(0.03, 0.55, 0.03), DARK_WOOD, pc + Vector3(0, 0.2, 0.3), Vector3(0, 0, 50))
			part(root, prism(1.04, 0.4, 0.94), tex("roof_neutral", Color(0.3, 0.6, 0.33), 2.0), pc + Vector3(0, 1.22, 0))
			part(root, box(0.05, 0.035, 1.0), DARK_WOOD, pc + Vector3(0, 1.42, 0))
			part(root, box(0.6, 0.03, 0.22), tex("planks", Color(0.9, 0.85, 0.8), 4.0), pc + Vector3(0.66, 0.2, 0.1), Vector3(0, 0, -38))   # the ramp up
			_shadowless(part(root, box(1.8, 0.02, 0.6), tex("dirt", Color(1.15, 1.1, 1.0), 3.0), Vector3(0.0, 0.01, -0.55)))
			for x: float in [-0.6, 0.02, 0.64]:
				_target(root, Vector3(x, 0, -0.8), 0.2)
			_flag_mast(root, Vector3(0.86, 0, 0.3), green, 1.6, 0.55, 0.2)
			_barrel(root, Vector3(0.35, 0, 0.7))
			for a: float in [-12.0, 0.0, 12.0]:
				part(root, cyl(0.008, 0.008, 0.26, 4), Color("d8cdb0"), Vector3(0.35 + a * 0.003, 0.28, 0.7), Vector3(a, 0, a))
		"cavalry_stable":
			# A long barn under bright straw thatch: red doors, a hay loft, a horse-head weathervane, and a horse in the paddock.
			var hay := Color("d4b24c")
			var bc := Vector3(-0.45, 0, -0.12)
			part(root, box(0.95, 0.6, 1.6), tex("planks", Color(1.2, 0.95, 0.75), 2.0), bc + Vector3(0, 0.3, 0))
			part(root, box(1.0, 0.08, 1.65), tex("stone", Color.WHITE, 3.0), bc + Vector3(0, 0.04, 0))
			part(root, prism(1.12, 0.64, 1.74), tex("thatch", Color(1.12, 1.0, 0.62), 2.0), bc + Vector3(0, 0.92, 0))
			part(root, box(0.06, 0.04, 1.8), DARK_WOOD, bc + Vector3(0, 1.24, 0))
			var fz := bc.z + 0.8 + 0.014
			part(root, box(0.5, 0.46, 0.03), Color("6a1f18"), Vector3(bc.x, 0.25, fz))
			for a: float in [47.0, -47.0]:
				part(root, box(0.035, 0.62, 0.036), Color("d8cdb0"), Vector3(bc.x, 0.25, fz), Vector3(0, 0, a))
			part(root, box(0.56, 0.04, 0.04), Color("d8cdb0"), Vector3(bc.x, 0.49, fz))
			part(root, box(0.24, 0.2, 0.03), Color("15110d"), Vector3(bc.x, 0.84, bc.z + 0.875))   # the loft door, spilling hay
			part(root, sphere(0.1, 6), hay, Vector3(bc.x, 0.76, bc.z + 0.9), Vector3.ZERO, Vector3(1.3, 0.6, 0.8))
			part(root, box(0.04, 0.04, 0.3), DARK_WOOD, Vector3(bc.x, 1.05, bc.z + 0.98))
			for z: float in [-0.5, 0.0, 0.5]:
				part(root, box(0.02, 0.22, 0.26), Color("15110d"), Vector3(bc.x + 0.48, 0.42, bc.z + z))   # stall half-doors down the flank
				part(root, box(0.024, 0.2, 0.26), Color("6a1f18"), Vector3(bc.x + 0.48, 0.2, bc.z + z))
			var vane := Vector3(bc.x, 1.26, bc.z + 0.45)
			part(root, cyl(0.012, 0.012, 0.3, 4), metal(IRON_DARK), vane + Vector3(0, 0.15, 0))
			part(root, box(0.02, 0.02, 0.46), metal(BRONZE), vane + Vector3(0, 0.28, 0))
			part(root, box(0.035, 0.26, 0.12), metal(BRONZE), vane + Vector3(0, 0.42, 0.02), Vector3(30, 0, 0))   # neck
			part(root, box(0.04, 0.11, 0.24), metal(BRONZE), vane + Vector3(0, 0.54, 0.16), Vector3(25, 0, 0))   # head
			part(root, prism(0.03, 0.08, 0.05), metal(BRONZE), vane + Vector3(0, 0.63, 0.06))
			_fence(root, Vector3(0.08, 0, 0.9), Vector3(0.93, 0, 0.9))
			_fence(root, Vector3(0.93, 0, 0.9), Vector3(0.93, 0, -0.9))
			_fence(root, Vector3(0.93, 0, -0.9), Vector3(0.08, 0, -0.9))
			_shadowless(part(root, box(0.85, 0.02, 1.8), tex("dirt", Color(1.05, 1.0, 0.9), 3.0), Vector3(0.5, 0.01, 0)))
			var nag := Node3D.new()
			nag.position = Vector3(0.52, 0, 0.2)
			nag.rotation_degrees = Vector3(0, 35, 0)
			nag.scale = Vector3.ONE * 0.85
			root.add_child(nag)
			_horse(nag, Color("6b4423"), KINGDOM)
			part(root, box(0.24, 0.15, 0.15), hay, Vector3(0.35, 0.075, -0.65))
			part(root, box(0.24, 0.15, 0.15), hay, Vector3(0.38, 0.225, -0.66), Vector3(0, 12, 0))
			part(root, cyl(0.09, 0.09, 0.16, 8), hay, Vector3(0.68, 0.09, -0.62), Vector3(0, 0, 90))
			part(root, box(0.3, 0.08, 0.12), tex("planks", Color(0.8, 0.7, 0.55), 4.0), Vector3(0.7, 0.04, 0.7))
			part(root, box(0.26, 0.012, 0.08), Color("4a7a9a"), Vector3(0.7, 0.082, 0.7))
		"mercenary_camp":
			# No walls: a ragged ring of mismatched tents round a campfire, each company flying its own colours.
			_shadowless(part(root, cyl(0.92, 0.92, 0.02, 16), tex("dirt", Color(0.9, 0.85, 0.8), 3.0), Vector3(0, 0.01, 0)))
			_tent(root, Vector3(-0.5, 0, -0.5), Color("8a2a22"), 0.78, 0.62, 0.82, 35.0)
			_tent(root, Vector3(0.52, 0, -0.55), Color("9a8a66"), 0.7, 0.5, 0.75, -25.0)
			_tent(root, Vector3(-0.62, 0, 0.42), Color("56683c"), 0.6, 0.45, 0.62, 80.0)
			part(root, cyl(0.0, 0.34, 0.72, 7), Color("b8862a"), Vector3(0.62, 0.36, 0.3))   # a round ochre tent
			part(root, cyl(0.012, 0.012, 0.2, 4), TIMBER, Vector3(0.62, 0.8, 0.3))
			part(root, prism(0.16, 0.3, 0.02), Color("15110d"), Vector3(0.42, 0.15, 0.5), Vector3(-25, -45, 0))
			for i in 6:
				var a := TAU * i / 6.0
				part(root, box(0.06, 0.05, 0.06), tex("rock", Color.WHITE, 4.0), Vector3(0.02 + cos(a) * 0.14, 0.025, 0.08 + sin(a) * 0.14))
			part(root, cyl(0.0, 0.1, 0.3, 6), glow(Color("ff8a1a"), 3.0), Vector3(0.02, 0.15, 0.08))
			part(root, cyl(0.0, 0.05, 0.22, 5), glow(Color("ffd070"), 3.4), Vector3(0.03, 0.14, 0.09))
			for a: float in [0.0, 120.0, 240.0]:
				_branch(root, Vector3(0.02, 0.5, 0.08), 0.56, a, 158.0, DARK_WOOD, 0.016)   # the cooking tripod
			part(root, cyl(0.05, 0.035, 0.06, 6), metal(IRON_DARK), Vector3(0.02, 0.34, 0.08))
			_banner(root, Vector3(-0.12, 0, -0.86), Color("a3211c"), 1.05)
			_banner(root, Vector3(0.9, 0, -0.15), Color("3a5a8a"), 0.75)
			_banner(root, Vector3(-0.88, 0, 0.05), Color("b8862a"), 0.6)
			_axe(root, Vector3(0.3, 0.02, 0.75), 0.9)
			_sword(root, Vector3(-0.15, 0.3, 0.7))
			_shield(root, Vector3(-0.2, 0.12, 0.62), Color("56683c"), 0.11)
			_barrel(root, Vector3(0.05, 0, 0.8))
			_crate(root, Vector3(0.1, 0, -0.45), 0.16, 20.0)
		"pirate_wreck":
			# A ship run aground and lived in: a heeling hull, a patched black sail, a red flag, and a gangplank down to the grog.
			var hull_wood := tex("planks", Color(0.8, 0.62, 0.5), 2.5)
			var tar := Color("1d1a1c")
			_shadowless(part(root, cyl(0.95, 0.95, 0.02, 16), tex("sand", Color(1.3, 1.2, 0.95), 3.0), Vector3(0, 0.01, 0)))
			var ship := Node3D.new()
			ship.position = Vector3(-0.1, -0.04, -0.15)
			ship.rotation_degrees = Vector3(0, -50, 9)   # broadside to the usual view, heeled over on her keel
			root.add_child(ship)
			part(ship, box(0.56, 0.4, 1.2), hull_wood, Vector3(0, 0.26, 0))
			part(ship, prism(0.56, 0.5, 0.4), hull_wood, Vector3(0, 0.26, 0.85), Vector3(90, 0, 0))   # the bow
			part(ship, box(0.6, 0.3, 0.42), hull_wood, Vector3(0, 0.6, -0.5))   # the sterncastle
			part(ship, box(0.64, 0.04, 0.46), tar, Vector3(0, 0.76, -0.5))
			part(ship, box(0.6, 0.05, 1.24), tar, Vector3(0, 0.47, 0.0))   # the gunwale
			part(ship, box(0.58, 0.07, 1.22), tar, Vector3(0, 0.08, 0.0))   # tarred below the waterline
			for z: float in [-0.5, -0.36]:
				part(ship, box(0.02, 0.09, 0.09), window_glass(), Vector3(0.305, 0.6, z))   # lit cabin windows
			for z: float in [-0.1, 0.2, 0.5]:
				part(ship, cyl(0.04, 0.04, 0.02, 8), tar, Vector3(0.285, 0.3, z), Vector3(0, 0, 90))   # gun ports
			part(ship, cyl(0.02, 0.02, 0.5, 5), DARK_WOOD, Vector3(0, 0.5, 1.2), Vector3(60, 0, 0))   # the bowsprit
			var mast := Node3D.new()
			mast.position = Vector3(0, 0.45, 0.1)
			mast.rotation_degrees = Vector3(0, 95, 0)   # the yard braced round, so the sail shows to the usual view
			ship.add_child(mast)
			part(mast, cyl(0.025, 0.04, 1.5, 6), DARK_WOOD, Vector3(0, 0.75, 0))
			part(mast, cyl(0.016, 0.016, 0.9, 5), DARK_WOOD, Vector3(0, 1.2, 0), Vector3(0, 0, 90))
			part(mast, cyl(0.016, 0.016, 0.8, 5), DARK_WOOD, Vector3(0, 0.55, 0), Vector3(0, 0, 90))
			part(mast, box(0.78, 0.62, 0.02), tar, Vector3(0, 0.88, 0.02))   # the black sail
			part(mast, box(0.2, 0.16, 0.024), Color("6a5c46"), Vector3(0.18, 0.75, 0.022), Vector3(0, 0, 12))   # patched
			part(mast, box(0.14, 0.2, 0.024), Color("8a2a22"), Vector3(-0.2, 1.0, 0.022), Vector3(0, 0, -8))
			part(mast, cyl(0.07, 0.06, 0.08, 8), DARK_WOOD, Vector3(0, 1.36, 0))   # the crow's nest
			part(mast, box(0.02, 0.16, 0.3), Color("a3211c"), Vector3(0, 1.62, 0.16))   # and the red flag
			part(mast, cyl(0.01, 0.01, 0.3, 4), DARK_WOOD, Vector3(0, 1.58, 0))
			# Ashore: the gangplank, an anchor dropped in the sand, grog barrels, a chest and a lantern.
			part(root, box(0.2, 0.025, 0.75), tex("planks", Color.WHITE, 4.0), Vector3(0.42, 0.2, 0.5), Vector3(26, 35, 0))
			part(root, cyl(0.016, 0.016, 0.4, 5), metal(IRON_DARK), Vector3(-0.6, 0.18, 0.7), Vector3(0, 0, 20))
			part(root, box(0.26, 0.035, 0.035), metal(IRON_DARK), Vector3(-0.54, 0.03, 0.7))
			for side: float in [-1.0, 1.0]:
				part(root, box(0.035, 0.12, 0.035), metal(IRON_DARK), Vector3(-0.54 + side * 0.13, 0.08, 0.7), Vector3(0, 0, side * 30.0))
			part(root, cyl(0.04, 0.04, 0.02, 8), metal(IRON_DARK), Vector3(-0.67, 0.38, 0.7), Vector3(90, 0, 0))
			_barrel(root, Vector3(0.78, 0, 0.2))
			_barrel(root, Vector3(0.62, 0, 0.78))
			part(root, cyl(0.07, 0.07, 0.18, 8), Color("7a4f26"), Vector3(0.8, 0.07, 0.6), Vector3(0, 40, 90))
			part(root, box(0.22, 0.13, 0.15), tex("planks", Color(0.8, 0.6, 0.4), 4.0), Vector3(0.1, 0.065, 0.82), Vector3(0, 20, 0))
			part(root, box(0.23, 0.035, 0.16), metal(GOLD), Vector3(0.1, 0.14, 0.82), Vector3(0, 20, 0))
			_lamp_post(root, Vector3(0.9, 0, -0.3), 0.4, Color("ffb347"))
		"temple":
			# The grandest shrine: a broad pale nave under a steep gable, twin gilded towers, and a pale-gold spire over the crossing.
			var pale_stone := tex("marble", Color(1.3, 1.27, 1.2), 2.0)
			part(root, box(1.8, 0.12, 1.9), tex("stone", Color(1.2, 1.18, 1.12), 3.0), Vector3(0, 0.06, 0))
			part(root, box(1.2, 0.8, 1.45), pale_stone, Vector3(0, 0.52, -0.15))
			part(root, box(1.3, 0.04, 1.5), metal(PALE_GOLD), Vector3(0, 0.93, -0.15))
			part(root, prism(1.34, 0.75, 1.55), tex("roof_neutral", Color(1.35, 1.25, 1.0), 2.0), Vector3(0, 1.31, -0.15))
			_gothic_door(root, Vector3(0, 0.12, 0.59), 0.24, 0.36)
			part(root, cyl(0.18, 0.18, 0.02, 16), metal(PALE_GOLD), Vector3(0, 1.16, 0.63), Vector3(90, 0, 0))   # the rose window
			part(root, cyl(0.14, 0.14, 0.026, 16), glow(Color("b01a2a"), 1.0), Vector3(0, 1.16, 0.633), Vector3(90, 0, 0))
			part(root, cyl(0.05, 0.05, 0.03, 10), glow(Color("f6c445"), 1.2), Vector3(0, 1.16, 0.636), Vector3(90, 0, 0))
			for x: float in [-0.7, 0.7]:
				part(root, box(0.28, 1.25, 0.28), pale_stone, Vector3(x, 0.745, 0.52))
				part(root, box(0.32, 0.04, 0.32), metal(PALE_GOLD), Vector3(x, 1.39, 0.52))
				part(root, cyl(0.0, 0.2, 0.62, 4), metal(PALE_GOLD), Vector3(x, 1.72, 0.52), Vector3(0, 45, 0))
				_lancet(root, Vector3(x, 0.95, 0.665), 0.07, 0.2)
				_lancet(root, Vector3(x + 0.145, 0.95, 0.52), 0.07, 0.2, true)
			part(root, box(0.18, 0.2, 0.18), pale_stone, Vector3(0, 1.72, -0.15))
			part(root, cyl(0.0, 0.13, 0.85, 6), metal(PALE_GOLD), Vector3(0, 2.24, -0.15))
			part(root, box(0.03, 0.22, 0.03), metal(PALE_GOLD), Vector3(0, 2.74, -0.15))
			part(root, box(0.13, 0.03, 0.03), metal(PALE_GOLD), Vector3(0, 2.77, -0.15))
			for z: float in [-0.62, -0.22, 0.18]:
				_lancet(root, Vector3(0.61, 0.55, z), 0.09, 0.32, true)
			for z: float in [-0.82, -0.42, -0.02]:
				_buttress(root, Vector3(0.6, 0.12, z), 0.78, 90.0, "marble")
			_brazier(root, Vector3(-0.32, 0.12, 0.82), 0.8)
			_brazier(root, Vector3(0.32, 0.12, 0.82), 0.8)
		"lamp_chapel":
			# A small whitewashed chapel beside a tall lantern tower: the great lamp at the top, small lamps along the path.
			var white := tex("plaster", Color(1.4, 1.38, 1.3), 2.0)
			var cc := Vector3(0.24, 0, -0.22)
			part(root, box(0.86, 0.08, 1.12), tex("stone", Color(1.1, 1.08, 1.05), 3.0), cc + Vector3(0, 0.04, 0))
			part(root, box(0.8, 0.5, 1.05), white, cc + Vector3(0, 0.33, 0))
			part(root, prism(0.92, 0.5, 1.15), team_roof, cc + Vector3(0, 0.83, 0))
			_gothic_door(root, cc + Vector3(0, 0.08, 0.535), 0.14, 0.22)
			part(root, cyl(0.07, 0.07, 0.02, 10), glow(Color("ffd060"), 1.2), cc + Vector3(0, 0.78, 0.582), Vector3(90, 0, 0))
			for z: float in [-0.25, 0.2]:
				_lancet(root, cc + Vector3(0.41, 0.33, z), 0.075, 0.2, true)
			var tc := Vector3(-0.52, 0, 0.28)
			part(root, box(0.48, 0.14, 0.48), tex("stone", Color(1.1, 1.08, 1.05), 3.0), tc + Vector3(0, 0.07, 0))
			part(root, box(0.4, 1.5, 0.4), white, tc + Vector3(0, 0.75, 0))
			part(root, box(0.5, 0.05, 0.5), tex("stone", Color(1.2, 1.2, 1.2), 3.0), tc + Vector3(0, 1.52, 0))
			for x: float in [-0.19, 0.19]:
				for z: float in [-0.19, 0.19]:
					part(root, box(0.045, 0.38, 0.045), metal(PALE_GOLD), tc + Vector3(x, 1.74, z))
			part(root, sphere(0.16, 10), glow(Color("ffd060"), 1.5), tc + Vector3(0, 1.74, 0))   # the lamp
			part(root, box(0.5, 0.04, 0.5), metal(PALE_GOLD), tc + Vector3(0, 1.95, 0))
			part(root, cyl(0.0, 0.34, 0.45, 4), team_roof, tc + Vector3(0, 2.19, 0), Vector3(0, 45, 0))
			part(root, sphere(0.035, 6), metal(PALE_GOLD), tc + Vector3(0, 2.43, 0))
			_lancet(root, tc + Vector3(0, 0.95, 0.205), 0.06, 0.24)
			_lancet(root, tc + Vector3(0.205, 0.95, 0), 0.06, 0.24, true)
			_lancet(root, tc + Vector3(0, 0.4, 0.205), 0.06, 0.16)
			_shadowless(part(root, box(1.5, 0.02, 0.3), tex("cobble", Color(1.2, 1.2, 1.2), 3.0), Vector3(0.2, 0.01, 0.62)))
			for p: Vector3 in [Vector3(-0.1, 0, 0.84), Vector3(0.4, 0, 0.84), Vector3(0.88, 0, 0.84), Vector3(0.88, 0, 0.3), Vector3(0.88, 0, -0.3)]:
				_lamp_post(root, p)
		"kindlers_hearth":
			# A squat black stone tower, wider than it is tall, with Oriel's fire roaring in an iron bowl on top.
			var black := tex("dark_stone", Color(0.7, 0.66, 0.66), 2.0)
			part(root, cyl(0.72, 0.82, 0.2, 10), tex("dark_stone", Color.WHITE, 3.0), Vector3(0, 0.1, 0))
			part(root, cyl(0.5, 0.66, 0.95, 10), black, Vector3(0, 0.67, 0))
			part(root, cyl(0.7, 0.5, 0.2, 10), tex("dark_stone", Color.WHITE, 3.0), Vector3(0, 1.24, 0))
			part(root, cyl(0.68, 0.42, 0.2, 10), metal(IRON_DARK), Vector3(0, 1.42, 0))
			part(root, cyl(0.62, 0.62, 0.03, 10), glow(Color("ff4a10"), 1.4), Vector3(0, 1.525, 0))   # the coals
			part(root, cyl(0.0, 0.42, 0.9, 8), glow(Color("ff4a10"), 1.0), Vector3(0, 1.97, 0))
			part(root, cyl(0.0, 0.24, 0.62, 7), glow(Color("ff9020"), 1.2), Vector3(0.03, 1.88, 0.05))
			for a: float in [0.6, 2.7, 4.6]:
				part(root, cyl(0.0, 0.16, 0.42, 6), glow(Color("ff4a10"), 1.0), Vector3(cos(a) * 0.36, 1.74, sin(a) * 0.36))
			for i in 5:
				var a := TAU * i / 5.0 + 0.3
				part(root, cyl(0.0, 0.05, 0.4, 4), metal(IRON_DARK), Vector3(cos(a) * 0.7, 1.66, sin(a) * 0.7), Vector3(sin(a) * 14.0, 0, -cos(a) * 14.0))   # iron horns round the bowl
			for i in 8:
				var a := TAU * i / 8.0 + 0.2
				part(root, box(0.05, 0.3, 0.05), glow(Color("ff6a1a"), 1.2), Vector3(cos(a) * 0.56, 0.75, sin(a) * 0.56), Vector3(0, -rad_to_deg(a), 0))   # ember slits
			for y: float in [0.4, 1.05]:
				part(root, cyl(0.64 - y * 0.13, 0.66 - y * 0.13, 0.04, 10), metal(IRON_DARK), Vector3(0, y, 0))
			part(root, box(0.26, 0.36, 0.06), glow(Color("ff6a1a"), 1.4), Vector3(0, 0.38, 0.62))
			part(root, box(0.34, 0.06, 0.1), tex("dark_stone", Color.WHITE, 4.0), Vector3(0, 0.59, 0.62))
			for p: Vector3 in [Vector3(0.78, 0.03, 0.55), Vector3(0.66, 0.03, 0.7), Vector3(0.72, 0.1, 0.62)]:
				part(root, sphere(0.1, 5), Color("17161a"), p, Vector3.ZERO, Vector3(1.1, 0.7, 1.0))   # a coal heap
		"hollow_grove":
			# No building: a ring of leaning standing stones round the Hollow Mother's violet pool, under a bare white tree.
			var violet := Color("7a2ad0")
			var bark := Color("8a8078")
			_shadowless(part(root, cyl(0.96, 0.96, 0.02, 18), tex("grass_dark", Color(0.9, 0.8, 1.2), 3.0), Vector3(0, 0.01, 0)))
			var hs: Array[float] = [0.75, 0.55, 0.9, 0.8, 0.8, 0.5, 0.7]
			for i in 7:
				var a := TAU * i / 7.0 + 0.2
				var hh: float = hs[i]
				part(root, box(0.22, hh, 0.14), tex("rock", Color(0.85, 0.8, 0.98), 3.0), Vector3(cos(a) * 0.78, hh / 2 - 0.02, sin(a) * 0.78), Vector3(0, -rad_to_deg(a) + 90.0, (0.0 if i == 3 or i == 4 else 6.0 * ((i % 2) * 2 - 1))))
			var mid := TAU * 3.5 / 7.0 + 0.2
			part(root, box(0.86, 0.13, 0.17), tex("rock", Color(0.8, 0.75, 0.92), 3.0), Vector3(cos(mid) * 0.7, 0.84, sin(mid) * 0.7), Vector3(0, -rad_to_deg(mid) + 90.0, 0))   # the lintel
			part(root, cyl(0.44, 0.48, 0.06, 12), tex("rock", Color(0.6, 0.58, 0.7), 3.0), Vector3(0.12, 0.03, 0.12))
			_shadowless(part(root, cyl(0.38, 0.38, 0.02, 12), glow(violet, 0.8), Vector3(0.12, 0.066, 0.12)))
			_shadowless(part(root, cyl(0.2, 0.2, 0.02, 10), glow(Color("9a4af0"), 0.9), Vector3(0.12, 0.07, 0.12)))
			for p: Vector3 in [Vector3(0.0, 0.34, 0.2), Vector3(0.28, 0.5, 0.05), Vector3(0.14, 0.72, 0.22)]:
				var wisp := part(root, sphere(0.035, 6), glow(Color("a860ff"), 1.0), p)
				wisp.set_meta("no_outline", true)
			var tp := Vector3(-0.3, 0, -0.3)
			part(root, cyl(0.05, 0.11, 1.15, 6), bark, tp + Vector3(0, 0.575, 0), Vector3(0, 0, 4))
			_branch(root, tp + Vector3(-0.03, 0.7, 0), 0.6, 20.0, 50.0, bark)
			_branch(root, tp + Vector3(-0.04, 0.9, 0), 0.55, 200.0, 45.0, bark)
			_branch(root, tp + Vector3(-0.05, 1.05, 0), 0.5, 110.0, 35.0, bark)
			_branch(root, tp + Vector3(-0.05, 1.1, 0), 0.5, 290.0, 30.0, bark)
			_branch(root, tp + Vector3(-0.05, 1.12, 0), 0.45, 0.0, 8.0, bark)
			_branch(root, tp + Vector3(0.3, 1.02, -0.12), 0.3, 60.0, 15.0, bark, 0.018)
			_branch(root, tp + Vector3(-0.38, 1.22, 0.14), 0.3, 170.0, 20.0, bark, 0.018)
			part(root, box(0.03, 0.5, 0.03), TIMBER, Vector3(0.7, 0.25, 0.62))   # a skull on a stake, hung with a violet charm
			part(root, sphere(0.06, 6), Color("e8e2d0"), Vector3(0.7, 0.53, 0.62))
			part(root, box(0.02, 0.12, 0.05), violet, Vector3(0.7, 0.36, 0.66))
		"aerie":
			# A round, open roost of white pillars under a tall sky-blue cone: a straw nest inside, white wings on the peak.
			var white := tex("marble", Color(1.5, 1.5, 1.55), 3.0)
			var feather := Color("f6f8ff")
			part(root, cyl(0.78, 0.88, 0.3, 14), tex("stone", Color(1.15, 1.15, 1.2), 2.5), Vector3(0, 0.15, 0))
			for i in 8:
				var a := TAU * i / 8.0
				part(root, cyl(0.05, 0.06, 1.0, 6), white, Vector3(cos(a) * 0.68, 0.8, sin(a) * 0.68))
			part(root, cyl(0.8, 0.8, 0.08, 14), white, Vector3(0, 1.34, 0))
			part(root, cyl(0.0, 0.94, 0.9, 14), tex("roof_neutral", Color(0.85, 1.15, 1.55), 2.0), Vector3(0, 1.83, 0))
			part(root, cyl(0.44, 0.36, 0.14, 10), Color("c2a352"), Vector3(0, 0.37, 0))   # the nest, with eggs
			part(root, cyl(0.32, 0.32, 0.02, 10), Color("7a6532"), Vector3(0, 0.44, 0))
			for p: Vector3 in [Vector3(-0.08, 0.5, 0.05), Vector3(0.1, 0.5, 0.08), Vector3(0.02, 0.5, -0.1)]:
				part(root, sphere(0.07, 6), feather, p, Vector3.ZERO, Vector3(0.85, 1.15, 0.85))
			for i in 12:
				var a := TAU * i / 12.0
				part(root, prism(0.12, 0.26, 0.02), feather, Vector3(cos(a) * 0.9, 1.26, sin(a) * 0.9), Vector3(180, -rad_to_deg(a) + 90.0, 0))   # feathers hung round the eaves
			var crest := Node3D.new()
			crest.position = Vector3(0, 2.24, 0)
			crest.rotation_degrees = Vector3(0, 45, 0)
			root.add_child(crest)
			part(crest, sphere(0.06, 6), metal(PALE_GOLD), Vector3.ZERO)
			for side: float in [-1.0, 1.0]:
				for i in 3:
					part(crest, box(0.1, 0.52 - i * 0.1, 0.03), feather, Vector3(side * (0.1 + i * 0.1), 0.2 - i * 0.06, 0), Vector3(0, 0, side * -(28.0 + i * 24.0)))
			part(root, box(0.34, 0.6, 0.02), feather, Vector3(0.6, 0.98, 0.6), Vector3(0, 45, 0))   # the long white banner
			part(root, box(0.1, 0.6, 0.024), Color("4a8ad0"), Vector3(0.6, 0.98, 0.6), Vector3(0, 45, 0))
		"wyvern_roost":
			# A bare crag with a great perch beam jutting from it: shed green hide, claw gouges, and a litter of bones.
			var rock := tex("rock", Color(0.9, 0.9, 0.95), 1.5)
			var scale_green := Color("437f34")
			var bone := Color("e8e2d0")
			part(root, cyl(0.26, 0.76, 1.5, 6), rock, Vector3(-0.3, 0.75, -0.3), Vector3(0, 20, 4))
			part(root, cyl(0.0, 0.3, 0.62, 5), rock, Vector3(-0.38, 1.76, -0.34), Vector3(6, 0, -8))
			part(root, cyl(0.18, 0.5, 0.8, 5), rock, Vector3(0.45, 0.4, -0.5), Vector3(0, 50, -6))
			part(root, cyl(0.14, 0.4, 0.5, 5), rock, Vector3(-0.55, 0.25, 0.5), Vector3(0, 10, 5))
			part(root, sphere(0.3, 6), rock, Vector3(0.15, 0.05, 0.15), Vector3.ZERO, Vector3(1.3, 0.6, 1.1))
			var perch := Node3D.new()
			perch.position = Vector3(-0.22, 1.28, -0.22)
			perch.rotation_degrees = Vector3(0, 135, 0)
			root.add_child(perch)
			part(perch, cyl(0.07, 0.085, 1.4, 7), DARK_WOOD, Vector3(0, 0, 0.55), Vector3(90, 0, 0))
			for z: float in [0.35, 1.15]:
				part(perch, cyl(0.09, 0.09, 0.05, 7), metal(IRON_DARK), Vector3(0, 0, z), Vector3(90, 0, 0))
			part(perch, cyl(0.04, 0.04, 0.85, 5), DARK_WOOD, Vector3(0, -0.32, 0.5), Vector3(-52, 0, 0))   # the strut beneath
			part(perch, box(0.2, 0.5, 0.36), scale_green, Vector3(0, -0.22, 0.9))   # a shed hide slung over the beam
			part(perch, box(0.21, 0.5, 0.12), Color("c9b27a"), Vector3(0, -0.22, 0.9))
			part(perch, box(0.2, 0.14, 0.12), scale_green, Vector3(0, -0.54, 0.78))
			part(perch, box(0.2, 0.2, 0.1), scale_green, Vector3(0, -0.57, 1.02))
			var gouge := Node3D.new()
			gouge.position = Vector3(0.1, 0.62, 0.1)
			gouge.rotation_degrees = Vector3(0, 45, 0)
			root.add_child(gouge)
			for i in 3:
				part(gouge, box(0.04, 0.46, 0.05), Color("121014"), Vector3(-0.13 + i * 0.13, -i * 0.03, 0), Vector3(-18, 0, 16))   # claw gouges in the rock
			for p: Vector3 in [Vector3(-0.1, 0.62, 0.22), Vector3(0.5, 0.74, -0.42), Vector3(-0.6, 0.42, 0.55)]:
				part(root, sphere(0.12, 6), scale_green, p, Vector3.ZERO, Vector3(1.3, 0.45, 1.0))   # scales shed on the ledges
			var ribs := Node3D.new()
			ribs.position = Vector3(0.55, 0, 0.55)
			ribs.rotation_degrees = Vector3(0, 40, 0)
			root.add_child(ribs)
			part(ribs, box(0.035, 0.035, 0.5), bone, Vector3(0, 0.03, 0))
			for i in 4:
				for side: float in [-1.0, 1.0]:
					part(ribs, cyl(0.012, 0.02, 0.26, 4), bone, Vector3(side * 0.07, 0.13, -0.18 + i * 0.12), Vector3(0, 0, side * 28.0))
			part(ribs, sphere(0.08, 6), bone, Vector3(0, 0.07, 0.36), Vector3.ZERO, Vector3(0.9, 0.8, 1.3))
			part(ribs, prism(0.03, 0.1, 0.03), bone, Vector3(0.05, 0.16, 0.34))
			part(ribs, prism(0.03, 0.1, 0.03), bone, Vector3(-0.05, 0.16, 0.34))
			_banner(root, Vector3(0.88, 0, -0.1), scale_green, 0.7)
		"thieves_den":
			# A crooked shack half sunk in the ground, its roof lopsided, with one dim green lantern outside.
			var dark_planks := tex("planks", Color(0.62, 0.55, 0.6), 2.0)
			var shack := Node3D.new()
			shack.position = Vector3(-0.12, -0.14, -0.18)
			shack.rotation_degrees = Vector3(-3, 8, 6)
			root.add_child(shack)
			part(shack, box(1.15, 0.6, 0.95), dark_planks, Vector3(0, 0.3, 0))
			var lop := PrismMesh.new()
			lop.size = Vector3(1.42, 0.52, 1.12)
			lop.left_to_right = 0.2
			part(shack, lop, tex("roof_neutral", Color(0.5, 0.34, 0.62), 2.0), Vector3(0.02, 0.86, 0))
			part(shack, cyl(0.04, 0.05, 0.42, 6), metal(IRON_DARK), Vector3(0.36, 0.95, -0.2), Vector3(0, 0, -12))
			part(shack, box(0.2, 0.3, 0.03), Color("120c0c"), Vector3(-0.2, 0.32, 0.48), Vector3(0, 0, -4))
			part(shack, box(0.26, 0.035, 0.04), TIMBER, Vector3(-0.2, 0.49, 0.485), Vector3(0, 0, -4))
			part(shack, box(0.18, 0.15, 0.02), Color("0e0e10"), Vector3(0.28, 0.38, 0.48))
			for a: float in [16.0, -12.0]:
				part(shack, box(0.26, 0.035, 0.03), TIMBER, Vector3(0.28, 0.38, 0.49), Vector3(0, 0, a))   # a boarded window
			part(shack, box(0.02, 0.1, 0.13), glow(Color("9ac23a"), 0.7), Vector3(0.58, 0.38, -0.05))
			for p: Vector3 in [Vector3(-0.72, 0.0, -0.5), Vector3(-0.15, 0.0, -0.78), Vector3(0.5, 0.0, -0.62)]:
				part(root, sphere(0.42, 7), tex("dirt", Color(0.8, 0.75, 0.7), 3.0), p, Vector3.ZERO, Vector3(1.2, 0.5, 1.0))   # earth banked against the walls
			part(root, cyl(0.014, 0.02, 0.66, 5), DARK_WOOD, Vector3(0.66, 0.33, 0.55), Vector3(0, 0, -8))
			part(root, box(0.2, 0.02, 0.02), DARK_WOOD, Vector3(0.6, 0.63, 0.55))
			part(root, box(0.08, 0.1, 0.08), glow(Color("b8d24a"), 1.8), Vector3(0.52, 0.55, 0.55))
			_barrel(root, Vector3(-0.72, 0, 0.5))
			_barrel(root, Vector3(-0.54, 0, 0.66))
			part(root, cyl(0.07, 0.07, 0.18, 8), Color("7a4f26"), Vector3(-0.3, 0.07, 0.78), Vector3(0, 30, 90))
			_crate(root, Vector3(0.2, 0, 0.72), 0.16, 20.0, Color(0.8, 0.75, 0.75))
			part(root, box(0.32, 0.03, 0.26), tex("planks", Color(0.6, 0.55, 0.55), 4.0), Vector3(0.74, 0.02, -0.1), Vector3(0, 12, 0))   # the cellar hatch
			part(root, cyl(0.03, 0.03, 0.012, 8), metal(IRON_DARK), Vector3(0.74, 0.04, -0.1))
		"market":
			# No hall, just the square: three stalls under red, ochre and indigo striped awnings, with crates of goods.
			_shadowless(part(root, box(1.86, 0.02, 1.86), tex("cobble", Color.WHITE, 3.0), Vector3(0, 0.01, 0)))
			_stall(root, Vector3(-0.5, 0, -0.58), Color("a3211c"))
			_stall(root, Vector3(0.42, 0, -0.62), Color("c9962a"))
			_stall(root, Vector3(-0.52, 0, 0.36), Color("2f3a8a"))
			part(root, cyl(0.1, 0.13, 0.12, 8), tex("stone", Color.WHITE, 4.0), Vector3(0.45, 0.06, 0.2))   # the market cross
			part(root, cyl(0.03, 0.04, 0.9, 6), tex("stone", Color(1.2, 1.2, 1.2), 4.0), Vector3(0.45, 0.57, 0.2))
			part(root, sphere(0.06, 8), metal(GOLD), Vector3(0.45, 1.06, 0.2))
			var bunting: Array[Color] = [Color("a3211c"), Color("c9962a"), Color("2f3a8a")]
			for i in 3:
				part(root, prism(0.1, 0.14, 0.015), bunting[i], Vector3(0.45, 0.9 - i * 0.14, 0.2 + 0.06), Vector3(180, 0, 0))
			_crate(root, Vector3(0.72, 0, 0.62), 0.2)
			_crate(root, Vector3(0.5, 0, 0.72), 0.17, 25.0, Color(0.85, 0.8, 0.7))
			_crate(root, Vector3(0.7, 0.2, 0.62), 0.15, -15.0)
			for j in 3:
				part(root, sphere(0.04, 6), Color("b0301c"), Vector3(0.44 + j * 0.06, 0.19, 0.7 + (j % 2) * 0.05))
			_barrel(root, Vector3(0.82, 0, 0.3))
			for p: Vector3 in [Vector3(0.1, 0.06, 0.74), Vector3(0.22, 0.06, 0.82)]:
				part(root, sphere(0.09, 8), Color("cdb98a"), p, Vector3.ZERO, Vector3(1.1, 0.75, 0.9))
		"trading_wagon":
			# A big canvas-covered wagon, its goods laid out on a red blanket beside it.
			var wg := Node3D.new()
			wg.position = Vector3(-0.3, 0, -0.2)
			wg.rotation_degrees = Vector3(0, 25, 0)
			wg.scale = Vector3.ONE * 1.3
			root.add_child(wg)
			part(wg, box(0.55, 0.18, 0.95), tex("planks", Color.WHITE, 2.0), Vector3(0, 0.34, 0))
			part(wg, cyl(0.3, 0.3, 0.9, 12), Color("b9ad8e"), Vector3(0, 0.5, 0), Vector3(90, 0, 0), Vector3(1, 1, 0.9))
			for z: float in [-0.4, -0.13, 0.13, 0.4]:
				part(wg, cyl(0.31, 0.31, 0.035, 12), Color("8a2a22"), Vector3(0, 0.5, z), Vector3(90, 0, 0), Vector3(1, 1, 0.9))
			part(wg, cyl(0.24, 0.24, 0.02, 12), Color("15110d"), Vector3(0, 0.52, 0.452), Vector3(90, 0, 0), Vector3(1, 1, 0.85))
			for p: Vector3 in [Vector3(-0.3, 0.17, 0.3), Vector3(0.3, 0.17, 0.3), Vector3(-0.3, 0.17, -0.3), Vector3(0.3, 0.17, -0.3)]:
				part(wg, cyl(0.17, 0.17, 0.04, 12), Color("3a2a1a"), p, Vector3(0, 0, 90))
				part(wg, cyl(0.05, 0.05, 0.06, 8), metal(BRONZE), p, Vector3(0, 0, 90))
			for x: float in [-0.18, 0.18]:
				part(wg, box(0.03, 0.03, 0.55), TIMBER, Vector3(x, 0.22, 0.72), Vector3(14, 0, 0))   # the shafts
			part(root, box(0.9, 0.02, 0.62), Color("8a1f1a"), Vector3(0.48, 0.01, 0.52), Vector3(0, 10, 0))
			part(root, box(0.94, 0.016, 0.66), GOLD.darkened(0.2), Vector3(0.48, 0.008, 0.52), Vector3(0, 10, 0))
			_sword(root, Vector3(0.25, 0.04, 0.45))
			_crate(root, Vector3(0.75, 0.02, 0.6), 0.15)
			part(root, sphere(0.055, 8), glow(Color("e59cff"), 1.5), Vector3(0.75, 0.22, 0.6))
			part(root, cyl(0.05, 0.05, 0.4, 8), Color("2f3a8a"), Vector3(0.5, 0.07, 0.72), Vector3(0, 20, 90))   # rolled cloth
			part(root, cyl(0.05, 0.05, 0.4, 8), Color("c9962a"), Vector3(0.52, 0.07, 0.6), Vector3(0, 12, 90))
			for p: Vector3 in [Vector3(0.48, 0.08, 0.35), Vector3(0.64, 0.07, 0.38)]:
				part(root, sphere(0.06, 6), Color("9a5a3a"), p, Vector3.ZERO, Vector3(1, 1.2, 1))   # pots
			_banner(root, Vector3(0.9, 0, -0.5), GOLD, 0.75)
			_lamp_post(root, Vector3(0.88, 0, 0.2), 0.4)
		"trading_post":
			# A two-storey counting house under a green copper roof, great gold scales on its peak, and a loading dock with a crane.
			var copper := tex("roof_neutral", Color(0.36, 0.9, 0.78), 2.0)
			var hc := Vector3(-0.32, 0, -0.25)
			part(root, box(1.05, 0.5, 1.1), tex("stone", Color.WHITE, 2.0), hc + Vector3(0, 0.25, 0))
			part(root, box(1.1, 0.08, 1.15), tex("stone", Color(0.8, 0.8, 0.8), 3.0), hc + Vector3(0, 0.04, 0))
			part(root, box(1.2, 0.06, 1.25), DARK_WOOD, hc + Vector3(0, 0.53, 0))
			part(root, box(1.16, 0.46, 1.2), tex("plaster", Color(1.15, 1.1, 1.0), 2.0), hc + Vector3(0, 0.79, 0))
			for x: float in [-0.58, 0.58]:
				for z: float in [-0.6, 0.6]:
					part(root, box(0.05, 0.46, 0.05), DARK_WOOD, hc + Vector3(x, 0.79, z))
			part(root, cyl(0.24, 0.94, 0.5, 4), copper, hc + Vector3(0, 1.27, 0), Vector3(0, 45, 0))
			part(root, cyl(0.0, 0.27, 0.18, 4), copper, hc + Vector3(0, 1.61, 0), Vector3(0, 45, 0))
			for x: float in [-0.3, 0.3]:
				_lancet(root, hc + Vector3(x, 0.78, 0.61), 0.08, 0.18)
			for z: float in [-0.3, 0.3]:
				_lancet(root, hc + Vector3(0.59, 0.78, z), 0.08, 0.18, true)
			_gothic_door(root, hc + Vector3(-0.2, 0.08, 0.565), 0.16, 0.26)
			_lancet(root, hc + Vector3(0.25, 0.3, 0.56), 0.07, 0.12)
			var scales := Node3D.new()   # the great scales, turned to face the usual view
			scales.position = hc + Vector3(0, 1.7, 0)
			scales.rotation_degrees = Vector3(0, 45, 0)
			root.add_child(scales)
			part(scales, cyl(0.02, 0.03, 0.42, 6), metal(GOLD), Vector3(0, 0.21, 0))
			part(scales, box(0.72, 0.03, 0.03), metal(GOLD), Vector3(0, 0.42, 0))
			part(scales, sphere(0.04, 6), metal(GOLD), Vector3(0, 0.45, 0))
			for side: float in [-1.0, 1.0]:
				part(scales, box(0.012, 0.22, 0.012), metal(GOLD), Vector3(side * 0.34, 0.31, 0))
				part(scales, cyl(0.13, 0.05, 0.05, 10), metal(GOLD), Vector3(side * 0.34, 0.18, 0))
			part(root, box(0.03, 0.03, 0.3), metal(IRON_DARK), hc + Vector3(0.36, 0.5, 0.72))   # a gold coin for a sign
			part(root, cyl(0.13, 0.13, 0.03, 14), metal(GOLD), hc + Vector3(0.36, 0.34, 0.8), Vector3(0, 0, 90))
			part(root, cyl(0.07, 0.07, 0.036, 10), metal(GOLD.darkened(0.25)), hc + Vector3(0.36, 0.34, 0.8), Vector3(0, 0, 90))
			# The dock down the right-hand side, its crane, and the goods waiting on it.
			part(root, box(0.66, 0.16, 1.3), tex("planks", Color.WHITE, 2.0), Vector3(0.58, 0.08, -0.2))
			part(root, box(0.66, 0.03, 0.3), tex("planks", Color(0.9, 0.85, 0.8), 3.0), Vector3(0.58, 0.07, 0.58), Vector3(-28, 0, 0))
			part(root, cyl(0.035, 0.045, 1.1, 6), TIMBER, Vector3(0.82, 0.71, 0.32))
			part(root, box(0.045, 0.045, 0.7), TIMBER, Vector3(0.82, 1.18, 0.05), Vector3(-12, 0, 0))
			part(root, box(0.012, 0.42, 0.012), mat(Color("3a2a1a")), Vector3(0.82, 0.9, -0.24))
			_crate(root, Vector3(0.82, 0.52, -0.24), 0.17, 15.0)
			_barrel(root, Vector3(0.44, 0.16, 0.2))
			_barrel(root, Vector3(0.6, 0.16, 0.12))
			_crate(root, Vector3(0.48, 0.16, -0.55), 0.2)
			_crate(root, Vector3(0.74, 0.16, -0.62), 0.18, 20.0, Color(0.85, 0.8, 0.7))
			_crate(root, Vector3(0.52, 0.36, -0.56), 0.15, -12.0)
			for p: Vector3 in [Vector3(-0.1, 0.06, 0.6), Vector3(0.06, 0.06, 0.7), Vector3(-0.02, 0.16, 0.64)]:
				part(root, sphere(0.09, 8), Color("cdb98a"), p, Vector3.ZERO, Vector3(1.1, 0.75, 0.9))
			_banner(root, Vector3(-0.82, 0, 0.6), GOLD, 0.8)
		"blacksmith":
			# A low stone forge under a soot-black roof, dwarfed by its chimney, which glows at the top and smokes.
			var soot := tex("roof_neutral", Color(0.36, 0.34, 0.36), 2.0)
			var fc := Vector3(-0.25, 0, -0.38)
			part(root, box(1.25, 0.42, 0.95), tex("stone", Color(0.82, 0.8, 0.78), 2.0), fc + Vector3(0, 0.21, 0))
			part(root, box(1.3, 0.08, 1.0), tex("stone", Color(0.7, 0.7, 0.7), 3.0), fc + Vector3(0, 0.04, 0))
			part(root, prism(1.4, 0.3, 1.08), soot, fc + Vector3(0, 0.57, 0))
			part(root, box(1.3, 0.04, 0.62), soot, Vector3(fc.x, 0.47, 0.38), Vector3(14, 0, 0))   # the open smithy at the front
			for x: float in [-0.6, 0.6]:
				part(root, box(0.05, 0.42, 0.05), DARK_WOOD, Vector3(fc.x + x, 0.21, 0.66))
			part(root, box(0.34, 0.24, 0.03), glow(Color("ff5a12"), 1.4), Vector3(fc.x - 0.3, 0.22, 0.105))   # the forge mouth
			part(root, box(0.42, 0.05, 0.05), tex("stone", Color(1.1, 1.1, 1.1), 4.0), Vector3(fc.x - 0.3, 0.36, 0.11))
			part(root, cyl(0.12, 0.14, 0.16, 8), tex("planks", Color.WHITE, 4.0), Vector3(0.0, 0.08, 0.46))
			part(root, box(0.16, 0.06, 0.12), metal(IRON_DARK), Vector3(0.0, 0.19, 0.46))
			part(root, box(0.32, 0.08, 0.13), metal(Color("4a4d55")), Vector3(0.0, 0.26, 0.46))
			part(root, cyl(0.0, 0.05, 0.16, 6), metal(Color("4a4d55")), Vector3(0.22, 0.27, 0.46), Vector3(0, 0, -90))   # the horn
			part(root, box(0.03, 0.22, 0.03), WOOD, Vector3(-0.05, 0.36, 0.46), Vector3(0, 0, 55))   # a hammer left on it
			part(root, box(0.07, 0.07, 0.1), metal(IRON_DARK), Vector3(-0.14, 0.42, 0.46))
			part(root, box(0.34, 0.14, 0.16), tex("planks", Color(0.7, 0.6, 0.5), 4.0), Vector3(-0.6, 0.07, 0.5))   # the quench trough
			part(root, box(0.3, 0.012, 0.12), Color("3a6a8a"), Vector3(-0.6, 0.142, 0.5))
			var ch := Vector3(0.58, 0, -0.5)
			var flue := tex("dark_stone", Color(0.9, 0.85, 0.85), 2.0)
			part(root, cyl(0.26, 0.4, 1.75, 4), flue, ch + Vector3(0, 0.875, 0), Vector3(0, 45, 0))
			part(root, cyl(0.33, 0.28, 0.1, 4), tex("stone", Color(0.9, 0.9, 0.9), 3.0), ch + Vector3(0, 1.78, 0), Vector3(0, 45, 0))
			part(root, cyl(0.24, 0.24, 0.03, 4), glow(Color("ff5a12"), 1.6), ch + Vector3(0, 1.84, 0), Vector3(0, 45, 0))
			part(root, cyl(0.0, 0.15, 0.34, 5), glow(Color("ff6a1a"), 1.6), ch + Vector3(0, 2.0, 0))
			part(root, box(0.26, 0.28, 0.04), glow(Color("ff5a12"), 1.4), ch + Vector3(0, 0.26, 0.275))   # the hearth at its foot
			for y: float in [0.75, 1.2]:
				part(root, box(0.05, 0.16, 0.03), glow(Color("ff6a1a"), 1.2), ch + Vector3(0, y, 0.285 - y * 0.055))   # glowing vents up the stack
				part(root, box(0.03, 0.16, 0.05), glow(Color("ff6a1a"), 1.2), ch + Vector3(0.285 - y * 0.055, y, 0))
			smoke_point(root, ch + Vector3(0.04, 2.2, 0), 2.2)   # the forge smokes hard
			for p: Vector3 in [Vector3(0.62, 0.03, 0.2), Vector3(0.76, 0.03, 0.32), Vector3(0.68, 0.1, 0.26)]:
				part(root, sphere(0.1, 5), Color("17161a"), p, Vector3.ZERO, Vector3(1.1, 0.7, 1.0))   # coal
			part(root, box(0.36, 0.035, 0.035), TIMBER, Vector3(0.6, 0.36, 0.75))   # new blades on a rack
			for x: float in [0.44, 0.76]:
				part(root, box(0.04, 0.4, 0.04), TIMBER, Vector3(x, 0.2, 0.75))
			for i in 3:
				part(root, box(0.03, 0.3, 0.014), metal(STEEL), Vector3(0.5 + i * 0.1, 0.24, 0.78), Vector3(-8, 0, 0))
		"tavern":
			# The big inn: two storeys under an oxblood roof, every upstairs window lit, a great tankard hanging over the door.
			var amber := window_glass()
			var tc := Vector3(-0.08, 0, -0.18)
			part(root, box(1.5, 0.5, 1.3), tex("stone", Color.WHITE, 2.0), tc + Vector3(0, 0.25, 0))
			part(root, box(1.55, 0.08, 1.35), tex("stone", Color(0.8, 0.8, 0.8), 3.0), tc + Vector3(0, 0.04, 0))
			part(root, box(1.66, 0.06, 1.46), DARK_WOOD, tc + Vector3(0, 0.53, 0))
			part(root, box(1.62, 0.48, 1.42), tex("plaster", Color(1.2, 1.12, 0.98), 2.0), tc + Vector3(0, 0.8, 0))
			for x: float in [-0.81, 0.0, 0.81]:
				part(root, box(0.05, 0.48, 0.05), DARK_WOOD, tc + Vector3(x, 0.8, 0.71))
			for z: float in [-0.71, 0.0]:
				part(root, box(0.05, 0.48, 0.05), DARK_WOOD, tc + Vector3(0.81, 0.8, z))
			part(root, prism(1.76, 0.78, 1.54), clay_roof, tc + Vector3(0, 1.43, 0))
			part(root, box(0.05, 0.035, 1.6), DARK_WOOD, tc + Vector3(0, 1.82, 0))
			for x: float in [-0.58, -0.22, 0.22, 0.58]:
				part(root, box(0.2, 0.26, 0.02), DARK_WOOD, tc + Vector3(x, 0.8, 0.716))
				part(root, box(0.15, 0.21, 0.026), amber, tc + Vector3(x, 0.8, 0.718))
			for z: float in [-0.5, -0.2, 0.2, 0.5]:
				part(root, box(0.02, 0.26, 0.2), DARK_WOOD, tc + Vector3(0.816, 0.8, z))
				part(root, box(0.026, 0.21, 0.15), amber, tc + Vector3(0.818, 0.8, z))
			part(root, box(0.16, 0.16, 0.026), amber, tc + Vector3(0, 1.3, 0.78))   # the attic window
			_gothic_door(root, tc + Vector3(-0.2, 0.08, 0.665), 0.18, 0.26)
			for x: float in [-0.55, 0.3]:
				part(root, box(0.14, 0.16, 0.026), amber, tc + Vector3(x, 0.3, 0.655))
			for z: float in [-0.35, 0.25]:
				part(root, box(0.026, 0.16, 0.14), amber, tc + Vector3(0.755, 0.3, z))
			part(root, box(0.2, 0.95, 0.2), tex("stone", Color.WHITE, 4.0), tc + Vector3(0.5, 1.5, -0.4))
			part(root, box(0.26, 0.04, 0.26), tex("stone", Color(1.2, 1.2, 1.2), 4.0), tc + Vector3(0.5, 1.98, -0.4))
			smoke_point(root, tc + Vector3(0.52, 2.1, -0.4), 1.2)
			var sg := tc + Vector3(0.45, 0, 0.72)
			part(root, box(0.035, 0.035, 0.36), metal(IRON_DARK), sg + Vector3(0, 1.0, 0.17))
			part(root, box(0.012, 0.1, 0.012), metal(IRON_DARK), sg + Vector3(0, 0.94, 0.27))
			part(root, cyl(0.1, 0.11, 0.2, 10), metal(BRONZE), sg + Vector3(0, 0.78, 0.27))   # the tankard
			part(root, cyl(0.115, 0.105, 0.06, 10), Color("f2ead2"), sg + Vector3(0, 0.9, 0.27))
			part(root, box(0.03, 0.13, 0.08), metal(BRONZE), sg + Vector3(0, 0.78, 0.4))
			for y: float in [0.72, 0.84]:
				part(root, cyl(0.113, 0.113, 0.02, 10), metal(IRON_DARK), sg + Vector3(0, y, 0.27))
			# Barrels stacked by the door, and a table and bench outside.
			for i in 2:
				part(root, cyl(0.09, 0.09, 0.22, 8), Color("7a4f26"), Vector3(-0.78 + i * 0.19, 0.09, 0.72), Vector3(90, 0, 0))
			part(root, cyl(0.09, 0.09, 0.22, 8), Color("8a5a2b"), Vector3(-0.685, 0.25, 0.72), Vector3(90, 0, 0))
			_barrel(root, Vector3(-0.42, 0, 0.8), 1.1)
			part(root, box(0.36, 0.03, 0.2), tex("planks", Color.WHITE, 4.0), Vector3(0.5, 0.17, 0.82))
			for x: float in [0.36, 0.64]:
				part(root, box(0.03, 0.16, 0.16), TIMBER, Vector3(x, 0.08, 0.82))
			part(root, cyl(0.03, 0.03, 0.06, 6), metal(BRONZE), Vector3(0.45, 0.215, 0.82))
			_lamp_post(root, Vector3(0.05, 0, 0.72), 0.36, Color("ffb347"))
		"guard_tower":
			part(root, box(0.62, 0.18, 0.62), tex("stone", Color.WHITE, 3.0), Vector3(0, 0.09, 0))
			part(root, cyl(0.24, 0.3, 1.6, 12), tex("stone", Color.WHITE, 2.0), Vector3(0, 0.88, 0))
			part(root, cyl(0.36, 0.3, 0.14, 12), tex("stone", Color(0.9, 0.9, 0.9), 3.0), Vector3(0, 1.72, 0))
			for i in 8:
				var a := TAU * i / 8.0
				part(root, box(0.09, 0.12, 0.09), tex("stone", Color.WHITE, 4.0), Vector3(cos(a) * 0.32, 1.85, sin(a) * 0.32), Vector3(0, -rad_to_deg(a), 0))
			for i in 4:
				var a := TAU * i / 4.0 + PI / 4
				part(root, box(0.03, 0.4, 0.03), TIMBER, Vector3(cos(a) * 0.22, 2.0, sin(a) * 0.22))
			part(root, cyl(0.0, 0.36, 0.38, 4), team_roof, Vector3(0, 2.38, 0), Vector3(0, 45, 0))
			_lancet(root, Vector3(0, 1.1, 0.265), 0.05, 0.14, false, false)
			for y: float in [0.5, 1.35]:
				part(root, cyl(0.27, 0.27, 0.03, 12), metal(IRON_DARK), Vector3(0, y, 0))   # iron bands
			part(root, cyl(0.3, 0.3, 0.05, 12), tex("stone", Color(0.85, 0.85, 0.85), 3.0), Vector3(0, 1.66, 0))   # corbels
			part(root, cyl(0.17, 0.09, 0.09, 8), metal(IRON_DARK), Vector3(0, 1.84, 0))   # the watch fire
			part(root, cyl(0.0, 0.14, 0.3, 6), glow(Color("ff6a1a"), 1.8), Vector3(0, 2.02, 0))
			part(root, cyl(0.0, 0.07, 0.22, 5), glow(Color("ffb030"), 2.0), Vector3(0, 2.0, 0))
			for i in 4:
				var a := TAU * i / 4.0
				_buttress(root, Vector3(cos(a) * 0.3, 0, sin(a) * 0.3), 0.55, 90.0 - rad_to_deg(a))
			_banner(root, Vector3(0, 2.55, 0), KINGDOM, 0.4)
		"waystation":
			# A small roadside house: thatch, a lit lantern on a post, a trough and a hitching rail.
			_house(root, Vector3(-0.08, 0, -0.1), 0.5, 0.36, 0.42, "plaster", thatch, false)
			part(root, box(0.07, 0.3, 0.07), tex("stone", Color.WHITE, 4.0), Vector3(0.08, 0.62, -0.2))
			part(root, box(0.07, 0.09, 0.02), glow(Color("ffb347"), 0.9), Vector3(-0.2, 0.2, 0.12))
			part(root, cyl(0.015, 0.022, 0.8, 6), TIMBER, Vector3(0.36, 0.4, 0.32))   # lantern post
			part(root, box(0.16, 0.02, 0.02), TIMBER, Vector3(0.3, 0.78, 0.32))
			part(root, box(0.08, 0.1, 0.08), glow(Color("ffc850"), 1.5), Vector3(0.24, 0.7, 0.32))
			part(root, box(0.26, 0.07, 0.1), tex("planks", Color(0.8, 0.7, 0.55), 4.0), Vector3(-0.2, 0.035, 0.38))   # trough
			part(root, box(0.22, 0.01, 0.06), Color("4a7a9a"), Vector3(-0.2, 0.07, 0.38))
			for x: float in [0.05, 0.25]:
				part(root, box(0.03, 0.16, 0.03), TIMBER, Vector3(x, 0.08, 0.42))
			part(root, box(0.26, 0.025, 0.025), TIMBER, Vector3(0.15, 0.15, 0.42))
			_sign(root, Vector3(0.1, 0.34, 0.12), Color("2f6b2a"))
	return root

static func lair(type_id: String) -> Node3D:
	var root := Node3D.new()
	type_id = String(Defs.LAIRS.get(type_id, {}).get("look", type_id))   # side-mission lairs borrow a look
	match type_id:
		"goblin_camp":
			var hide := Color("8a6a3e")
			for p: Vector3 in [Vector3(-0.5, 0, -0.3), Vector3(0.5, 0, -0.2), Vector3(0, 0, 0.45)]:
				part(root, cyl(0.0, 0.4, 0.75, 7), hide, p + Vector3(0, 0.375, 0))
				part(root, cyl(0.0, 0.08, 0.2, 5), WOOD, p + Vector3(0, 0.8, 0))  # poles poking out
				part(root, box(0.16, 0.22, 0.02), Color("1a120a"), p + Vector3(0, 0.11, 0.33))
			# Palisade
			for i in 14:
				var a := TAU * i / 14.0
				if i == 3 or i == 4:
					continue
				part(root, cyl(0.0, 0.045, 0.45, 5), WOOD, Vector3(cos(a) * 0.95, 0.22, sin(a) * 0.95))
			# Campfire
			for i in 6:
				var a := TAU * i / 6.0
				part(root, box(0.06, 0.05, 0.06), tex("rock", Color.WHITE, 4.0), Vector3(cos(a) * 0.14, 0.025, -0.05 + sin(a) * 0.14))
			part(root, cyl(0.0, 0.08, 0.2, 6), glow(Color("ff8a1a"), 3.0), Vector3(0, 0.1, -0.05))
			part(root, cyl(0.0, 0.04, 0.12, 5), glow(Color("ffe066"), 3.0), Vector3(0, 0.1, -0.05))
			_banner(root, Vector3(0.75, 0, 0.55), ENEMY, 1.0)
			part(root, sphere(0.05, 6), Color("e8e2d0"), Vector3(0.75, 1.05, 0.55))  # skull on the pole
		"wolf_den":
			var rock := tex("rock", Color.WHITE, 1.5)
			part(root, sphere(0.85, 10), rock, Vector3(0, 0.0, -0.1), Vector3.ZERO, Vector3(1.1, 0.75, 0.9))
			part(root, sphere(0.45, 8), rock, Vector3(0.6, 0.0, 0.35), Vector3.ZERO, Vector3(1.0, 0.8, 1.0))
			part(root, sphere(0.38, 8), rock, Vector3(-0.65, 0.0, 0.3), Vector3.ZERO, Vector3(1.0, 0.9, 1.0))
			part(root, sphere(0.3, 8), Color("0e0a06"), Vector3(0, 0.15, 0.6), Vector3.ZERO, Vector3(1.1, 0.85, 0.35))
			for p: Vector3 in [Vector3(0.35, 0.03, 0.85), Vector3(-0.3, 0.03, 0.9), Vector3(0.1, 0.03, 1.0)]:
				part(root, box(0.04, 0.04, 0.2), Color("e8e2d0"), p, Vector3(0, p.x * 200.0, 0))
			part(root, box(0.02, 0.02, 0.02), glow(Color("ff4422"), 3.0), Vector3(-0.05, 0.2, 0.66))
			part(root, box(0.02, 0.02, 0.02), glow(Color("ff4422"), 3.0), Vector3(0.05, 0.2, 0.66))
		"old_crypt":
			var ds := tex("dark_stone", Color.WHITE, 2.0)
			part(root, box(1.5, 0.12, 1.3), ds, Vector3(0, 0.06, 0))
			part(root, box(1.2, 0.85, 1.0), ds, Vector3(0, 0.55, -0.05))
			part(root, prism(1.35, 0.5, 1.15), tex("dark_stone", Color(0.8, 0.8, 0.85), 2.0), Vector3(0, 1.22, -0.05))
			for x: float in [-0.45, -0.18, 0.18, 0.45]:
				part(root, cyl(0.06, 0.07, 0.8, 8), tex("dark_stone", Color(1.2, 1.2, 1.25), 4.0), Vector3(x, 0.52, 0.52))
			part(root, box(0.3, 0.55, 0.04), Color("06060c"), Vector3(0, 0.39, 0.46))
			part(root, box(0.26, 0.08, 0.02), glow(Color("7cff9a"), 1.2), Vector3(0, 0.75, 0.48))  # eerie light
			part(root, box(0.06, 0.45, 0.06), Color("bfc4cc"), Vector3(0, 1.65, -0.05))
			part(root, box(0.26, 0.06, 0.06), Color("bfc4cc"), Vector3(0, 1.75, -0.05))
			for p: Vector3 in [Vector3(-0.85, 0, 0.6), Vector3(0.85, 0, 0.55), Vector3(0.75, 0, -0.6)]:
				part(root, box(0.16, 0.26, 0.06), ds, p + Vector3(0, 0.13, 0), Vector3(-8, p.x * 20.0, 0))  # gravestones
		"undercroft":
			# A cellar door torn off its hinges, a hole into the dark and a stain spreading round it.
			var ds := tex("stone", Color(0.7, 0.68, 0.62), 2.0)
			part(root, cyl(0.95, 1.0, 0.06, 16), Color("2e2a22"), Vector3(0, 0.03, 0))   # muck
			part(root, box(1.0, 0.18, 0.85), ds, Vector3(0, 0.09, 0))
			part(root, box(0.7, 0.1, 0.55), Color("07060a"), Vector3(0, 0.14, 0.02))   # the hole
			part(root, box(0.6, 0.06, 0.04), glow(Color("b8ff6a"), 0.8), Vector3(0, 0.16, -0.22))   # something glinting below
			part(root, box(0.55, 0.04, 0.42), tex("planks", Color(0.7, 0.6, 0.5), 3.0), Vector3(0.55, 0.32, 0.45), Vector3(-15, 25, 65))   # the door
			part(root, box(0.06, 0.06, 0.06), metal(Color("6b6f78")), Vector3(0.6, 0.5, 0.45))
			for i in 7:
				var a := TAU * i / 7.0
				part(root, box(0.18, 0.1, 0.12), tex("rock", Color.WHITE, 4.0), Vector3(cos(a) * 0.72, 0.05, sin(a) * 0.6), Vector3(0, a * 57.0, 10))   # broken flagstones
			part(root, cyl(0.03, 0.03, 0.55, 6), WOOD, Vector3(-0.6, 0.27, -0.45), Vector3(0, 0, 18))   # a ladder rail
			part(root, cyl(0.03, 0.03, 0.55, 6), WOOD, Vector3(-0.42, 0.27, -0.45), Vector3(0, 0, 18))
			_banner(root, Vector3(-0.75, 0, 0.55), ENEMY, 0.7)
		"poachers_lodge":
			_house(root, Vector3(0, 0, -0.1), 0.9, 0.5, 0.75, "planks", tex("thatch", Color(0.55, 0.5, 0.45), 2.0))
			for x: float in [-0.6, -0.3]:
				part(root, box(0.03, 0.6, 0.03), WOOD, Vector3(x, 0.3, 0.6))
			part(root, box(0.4, 0.03, 0.03), WOOD, Vector3(-0.45, 0.58, 0.6))
			part(root, box(0.1, 0.22, 0.04), Color("8a6a4a"), Vector3(-0.45, 0.44, 0.6))   # hanging pelt
			part(root, cyl(0.17, 0.17, 0.03, 14), Color("f2ead8"), Vector3(0.7, 0.3, 0.5), Vector3(0, 0, 90))
			part(root, cyl(0.1, 0.1, 0.035, 14), ENEMY, Vector3(0.7, 0.3, 0.5), Vector3(0, 0, 90))
			_banner(root, Vector3(0.7, 0, -0.5), ENEMY_DARK, 1.0)
		"blackspire_hold":
			# A black fortress: curtain walls, four squat towers and a needle-thin central spire.
			var ds := "dark_stone"
			var c := 0.95
			for p: Array in [[Vector3(-c, 0, -c), Vector3(c, 0, -c)], [Vector3(c, 0, -c), Vector3(c, 0, c)],
					[Vector3(-c, 0, c), Vector3(-0.3, 0, c)], [Vector3(0.3, 0, c), Vector3(c, 0, c)], [Vector3(-c, 0, c), Vector3(-c, 0, -c)]]:
				_wall(root, p[0], p[1], 0.45, 0.16, ds)
			for p: Vector3 in [Vector3(-c, 0, -c), Vector3(c, 0, -c), Vector3(-c, 0, c), Vector3(c, 0, c)]:
				_round_tower(root, p, 0.2, 0.75, ENEMY_DARK, true, ds, 1.4)
			# Gate: dark arch with a red glow behind the portcullis.
			part(root, box(0.6, 0.5, 0.12), tex(ds, Color(0.8, 0.8, 0.85), 2.0), Vector3(0, 0.25, c))
			part(root, box(0.3, 0.36, 0.04), Color("08080c"), Vector3(0, 0.18, c + 0.05))
			part(root, box(0.24, 0.1, 0.02), glow(Color("ff3a1a"), 1.6), Vector3(0, 0.06, c + 0.06))
			for x: float in [-0.1, 0.0, 0.1]:
				part(root, box(0.015, 0.34, 0.015), metal(Color("3a3a44")), Vector3(x, 0.18, c + 0.08))
			# The keep and its spire.
			part(root, box(0.8, 1.0, 0.8), tex(ds, Color.WHITE, 2.0), Vector3(0, 0.5, -0.1))
			part(root, cyl(0.26, 0.32, 1.0, 8), tex(ds, Color(0.9, 0.9, 0.95), 2.0), Vector3(0, 1.5, -0.1))
			part(root, cyl(0.0, 0.26, 1.5, 8), tex("roof_neutral", Color("1a1418"), 2.0), Vector3(0, 2.75, -0.1))
			part(root, sphere(0.07, 8), glow(Color("ff3a1a"), 2.5), Vector3(0, 3.55, -0.1))
			for i in 4:
				var a := TAU * i / 4.0 + PI / 4.0
				part(root, box(0.06, 0.12, 0.02), glow(Color("ff5a2a"), 1.4), Vector3(cos(a) * 0.3, 1.7, -0.1 + sin(a) * 0.3), Vector3(0, -rad_to_deg(a) + 90.0, 0))
			for p: Vector3 in [Vector3(-0.5, 0, 1.15), Vector3(0.5, 0, 1.15)]:
				_banner(root, p, ENEMY, 1.2)
			root.scale = Vector3(1.35, 1.35, 1.35)
		"reedmarsh_camp":
			# Stilt huts over the marsh, reeds all round, and the raiders' red banners.
			var water := Color("2e4a52")
			part(root, cyl(1.15, 1.15, 0.03, 18), water, Vector3(0, 0.015, 0))
			for hp: Vector3 in [Vector3(-0.45, 0, -0.25), Vector3(0.5, 0, -0.1), Vector3(0.0, 0, 0.5)]:
				for leg: Vector3 in [Vector3(-0.2, 0, -0.2), Vector3(0.2, 0, -0.2), Vector3(-0.2, 0, 0.2), Vector3(0.2, 0, 0.2)]:
					part(root, cyl(0.025, 0.03, 0.4, 5), WOOD, hp + leg + Vector3(0, 0.2, 0))
				part(root, box(0.5, 0.05, 0.5), tex("planks", Color.WHITE, 3.0), hp + Vector3(0, 0.42, 0))
				part(root, box(0.42, 0.3, 0.42), tex("planks", Color(0.8, 0.75, 0.65), 3.0), hp + Vector3(0, 0.6, 0))
				part(root, prism(0.52, 0.28, 0.5), tex("thatch", Color(0.55, 0.6, 0.45), 2.0), hp + Vector3(0, 0.89, 0))
			for i in 16:
				var a := TAU * i / 16.0
				part(root, cyl(0.0, 0.03, 0.4 + 0.15 * (i % 3), 4), Color("7a8a4a"), Vector3(cos(a) * 1.05, 0.2, sin(a) * 1.05))
			_banner(root, Vector3(0.85, 0, 0.6), ENEMY, 1.3)
			_banner(root, Vector3(-0.85, 0, 0.55), ENEMY_DARK, 1.1)
			root.scale = Vector3(1.3, 1.3, 1.3)
		"kharrow_camp":
			# A walled war camp: grey tents, a palisade and the Thane's great banner.
			for i in 18:
				var a := TAU * i / 18.0
				if i == 4 or i == 5:
					continue
				part(root, cyl(0.0, 0.05, 0.6, 5), WOOD, Vector3(cos(a) * 1.05, 0.3, sin(a) * 1.05))
			for tp: Vector3 in [Vector3(-0.45, 0, -0.35), Vector3(0.45, 0, -0.35), Vector3(-0.45, 0, 0.3), Vector3(0.45, 0, 0.3)]:
				part(root, prism(0.5, 0.42, 0.55), Color("8a8f99"), tp + Vector3(0, 0.21, 0))
				part(root, box(0.12, 0.2, 0.02), Color("1a1a20"), tp + Vector3(0, 0.1, 0.28))
			part(root, prism(0.7, 0.6, 0.7), ENEMY_DARK, Vector3(0, 0.3, -0.02))   # the command tent
			part(root, cyl(0.03, 0.03, 1.8, 6), WOOD, Vector3(0, 0.9, -0.02))
			part(root, box(0.02, 0.5, 0.7), ENEMY, Vector3(0, 1.5, 0.33))   # great banner
			part(root, box(0.025, 0.1, 0.7), metal(Color("d8d0c0")), Vector3(0, 1.3, 0.33))
			root.scale = Vector3(1.3, 1.3, 1.3)
		"cinder_vault":
			# A squat black vault, its seams glowing like a banked fire.
			var ds := tex("dark_stone", Color(0.7, 0.62, 0.6), 2.0)
			part(root, box(1.5, 0.12, 1.4), ds, Vector3(0, 0.06, 0))
			part(root, box(1.2, 0.7, 1.1), ds, Vector3(0, 0.47, 0))
			part(root, cyl(0.45, 0.62, 0.35, 6), ds, Vector3(0, 0.99, 0))
			for x: float in [-0.3, 0.0, 0.3]:
				part(root, box(0.03, 0.5, 0.02), glow(Color("ff5a1a"), 2.0), Vector3(x, 0.47, 0.56))
			part(root, box(1.0, 0.03, 0.02), glow(Color("ff5a1a"), 2.0), Vector3(0, 0.8, 0.56))
			part(root, box(0.3, 0.42, 0.04), Color("08060a"), Vector3(0, 0.33, 0.56))
			part(root, sphere(0.16, 8), glow(Color("ffb02a"), 2.6), Vector3(0, 1.22, 0))   # the Mark, smouldering
			for p: Vector3 in [Vector3(-0.8, 0, 0.6), Vector3(0.75, 0, -0.65), Vector3(0.85, 0, 0.5)]:
				part(root, box(0.12, 0.05, 0.12), glow(Color("ff7a1a"), 1.2), p + Vector3(0, 0.025, 0))   # embers
		"hoard_gate":
			# A gate cut into the rock beneath the Marches, gold light spilling from behind it.
			var rock := tex("dark_stone", Color(0.75, 0.7, 0.68), 1.5)
			part(root, sphere(1.0, 10), rock, Vector3(0, 0.0, -0.35), Vector3.ZERO, Vector3(1.3, 1.25, 0.8))
			for x: float in [-0.55, 0.55]:
				part(root, box(0.3, 1.3, 0.3), tex("dark_stone", Color.WHITE, 2.0), Vector3(x, 0.65, 0.4))
				part(root, sphere(0.08, 8), glow(Color("ff7a1a"), 2.5), Vector3(x, 1.38, 0.4))
			part(root, box(1.4, 0.26, 0.34), tex("dark_stone", Color.WHITE, 2.0), Vector3(0, 1.38, 0.4))
			part(root, box(0.8, 1.15, 0.06), Color("1a1006"), Vector3(0, 0.58, 0.34))
			part(root, box(0.7, 0.5, 0.02), glow(Color("ffc23a"), 1.8), Vector3(0, 0.3, 0.38))   # the hoard's glow
			for x: float in [-0.25, -0.08, 0.08, 0.25]:
				part(root, box(0.03, 1.1, 0.03), metal(Color("3a3a44")), Vector3(x, 0.56, 0.42))
			for p: Vector3 in [Vector3(-0.2, 0.03, 0.75), Vector3(0.15, 0.03, 0.85), Vector3(0.35, 0.03, 0.7)]:
				part(root, cyl(0.05, 0.05, 0.015, 8), metal(GOLD), p)   # spilled coins
			_banner(root, Vector3(-0.95, 0, 0.75), Color("3a1f4a"), 1.3)
			_banner(root, Vector3(0.95, 0, 0.75), Color("3a1f4a"), 1.3)
			root.scale = Vector3(1.35, 1.35, 1.35)
		"outlaw_hideout":
			_house(root, Vector3(0, 0, -0.1), 1.1, 0.55, 0.85, "planks", tex("thatch", Color(0.6, 0.55, 0.5), 2.0))
			_banner(root, Vector3(0.65, 0, 0.55), ENEMY_DARK, 1.1)
			for p: Vector3 in [Vector3(-0.7, 0, 0.6), Vector3(-0.8, 0, -0.4), Vector3(-0.55, 0, 0.75)]:
				part(root, cyl(0.1, 0.12, 0.26, 10), tex("planks", Color.WHITE, 4.0), p + Vector3(0, 0.13, 0))
			part(root, box(0.3, 0.2, 0.2), tex("planks", Color(0.8, 0.7, 0.6), 4.0), Vector3(0.3, 0.1, 0.6))
			part(root, box(0.04, 0.04, 0.04), metal(GOLD), Vector3(0.3, 0.21, 0.71))
			# Lookout platform
			for p: Vector3 in [Vector3(0.75, 0, -0.55), Vector3(0.95, 0, -0.55), Vector3(0.75, 0, -0.75), Vector3(0.95, 0, -0.75)]:
				part(root, box(0.04, 0.8, 0.04), WOOD, p + Vector3(0, 0.4, 0))
			part(root, box(0.3, 0.04, 0.3), tex("planks", Color.WHITE, 4.0), Vector3(0.85, 0.8, -0.65))
	return root

## Where a side mission is: a tall post with a hanging notice and a wax seal.
static func mission_marker() -> Node3D:
	var root := Node3D.new()
	part(root, cyl(0.035, 0.045, 1.9, 6), WOOD, Vector3(0, 0.95, 0))
	part(root, box(0.6, 0.04, 0.04), WOOD, Vector3(0.22, 1.82, 0))
	part(root, box(0.42, 0.56, 0.02), Color("efe1b8"), Vector3(0.28, 1.5, 0))
	for y: float in [1.62, 1.52, 1.42]:
		part(root, box(0.3, 0.02, 0.025), Color("5a4630"), Vector3(0.28, y, 0))
	part(root, cyl(0.07, 0.07, 0.03, 10), glow(Color("b3201a"), 0.8), Vector3(0.36, 1.3, 0.012), Vector3(PI / 2, 0, 0))
	part(root, sphere(0.07, 8), metal(GOLD), Vector3(0, 1.94, 0))
	part(root, cyl(0.16, 0.2, 0.08, 8), tex("stone", Color.WHITE, 4.0), Vector3(0, 0.04, 0))
	return root

static func flag(c: Color) -> Node3D:
	var root := Node3D.new()
	part(root, cyl(0.025, 0.03, 1.2, 6), WOOD, Vector3(0, 0.6, 0))
	part(root, box(0.02, 0.32, 0.46), c, Vector3(0, 1.0, 0.23))
	part(root, box(0.022, 0.05, 0.46), metal(GOLD), Vector3(0, 0.86, 0.23))
	part(root, sphere(0.055, 8), metal(GOLD), Vector3(0, 1.24, 0))
	part(root, cyl(0.12, 0.15, 0.06, 8), tex("stone", Color.WHITE, 4.0), Vector3(0, 0.03, 0))
	return root
