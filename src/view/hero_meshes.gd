class_name HeroMeshes
## Sculpted hero models: one skinned mesh per class (assets/heroes, made by
## tools/rig_heroes.py), posed by the same HeroRig that moves the assembled heroes. The
## rig's pivots are built at the sculpt's own joints, and after each pose every bone of the
## mesh's skeleton is set to wherever its pivot has gone.

const DIR := "res://assets/heroes/"

## Bones that follow a HeroRig pivot of the same name.
const LIMBS := ["torso", "head", "uarm_l", "farm_l", "uarm_r", "farm_r", "weapon", "weapon_l", "thigh_l", "shin_l", "thigh_r", "shin_r"]

## Gamma applied to the sculpts' colours (below 1 brightens the darks most).
const LIFT := 0.72

static var enabled := true
static var _rigs: Dictionary = {}
static var _loaded := false
static var _scenes: Dictionary = {}

static func _info(cls: String) -> Dictionary:
	if not _loaded:
		_loaded = true
		var f := FileAccess.open(DIR + "rigs.json", FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_rigs = parsed
	var out: Dictionary = _rigs.get(cls, {})
	return out

## Whether this class has a sculpted model to use.
static func has(cls: String) -> bool:
	return enabled and not _info(cls).is_empty() and ResourceLoader.exists(DIR + cls + ".glb")

static func _v(a: Variant) -> Vector3:
	var arr: Array = a
	return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))

## The class's model, rigged and ready for HeroRig.animate, holding the weapon given (a key
## of Defs.WEAPONS; "" for the plain iron one of its kind).
static func build(cls: String, weapon: String, wtype: String, gear: Dictionary = {}, promoted := false) -> Node3D:
	var info := _info(cls)
	if not _scenes.has(cls):
		_scenes[cls] = load(DIR + cls + ".glb")
		_lift(_scenes[cls] as PackedScene)
	var root := Node3D.new()
	var body_root := Node3D.new()
	root.add_child(body_root)
	var model: Node3D = (_scenes[cls] as PackedScene).instantiate()
	root.add_child(model)
	HeroKit.tint(model, cls, gear, promoted)
	mark_features(model, HeroKit.has_face(cls))
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return root
	var skel: Skeleton3D = found[0]
	var joints: Dictionary = info["joints"]
	var j := {"s": 1.0, "w": 1.0, "up": Vector3.UP, "fwd": Vector3(0, 0, 1), "seated": bool(info.get("seated", false))}
	for k: String in joints:
		if not bool(info.get("legs", true)) and (k.begins_with("knee_") or k.begins_with("foot_") or k.begins_with("hip_")):
			continue
		j[k] = _v(joints[k])
	var layers := _arm(body_root, j, cls, weapon, wtype, info)
	# Gear and rank: pieces fitted to the sculpt, each riding the bone it was made for.
	var kit := HeroKit.build(cls, gear, promoted, j)
	for bone: String in kit:
		if bone in HeroRig.BONES and (bone in ["torso", "head"] or bone.begins_with("uarm") or bone.begins_with("farm") or j.has("knee_l")):
			body_root.add_child(kit[bone] as Node3D)
	if info.has("moves") and wtype in TOMES:
		j["moves"] = String(info["moves"])
	HeroRig.build(root, body_root, j, layers, "", wtype, cls)
	var rig: Dictionary = root.get_meta("rig")
	if kit.has("hips"):
		body_root.add_child(kit["hips"] as Node3D)
	if kit.has("mount"):
		root.add_child(kit["mount"] as Node3D)   # the animal stands still under its rider
	for bone: String in kit:
		if (kit[bone] as Node3D).get_parent() == null:
			(kit[bone] as Node3D).free()

	var pv: Dictionary = rig["pivots"]
	var follow := {}     # bone index -> the node it follows
	var hips := skel.find_bone("hips")
	if hips >= 0:
		follow[hips] = body_root
	for name: String in LIMBS:
		var bi := skel.find_bone(name)
		if bi >= 0 and pv.has(name):
			follow[bi] = pv[name]
	# The hands are skinned to the weapon bones so a fist turns with what it holds. When the
	# weapon is in the other hand from the one the sculpt was posed for, each hand's skin
	# goes with whatever that hand holds now, or just with its forearm.
	var posed := String(info.get("main", "r"))
	var now := String(rig["main"])
	if posed != now:
		var other := skel.find_bone("weapon_l")
		var mine := skel.find_bone("weapon")
		if posed == "r":
			follow[mine] = pv["farm_r"]
			if other >= 0:
				follow[other] = pv["weapon"]
		else:
			follow[mine] = pv["farm_l"]
	elif not pv.has("weapon_l"):
		var other := skel.find_bone("weapon_l")
		if other >= 0:
			follow[other] = pv["farm_l"]
	# The mount's legs and wings swing on pivots of their own.
	if info.has("mount_rig"):
		var mr: Dictionary = info["mount_rig"]
		var legs: Array = []
		var wings: Array = []
		var at_legs: Array = mr.get("legs", [])
		for i in at_legs.size():
			var piv := Node3D.new()
			root.add_child(piv)
			piv.position = _v(at_legs[i])
			legs.append(piv)
			var bi := skel.find_bone("mleg%d" % i)
			if bi >= 0:
				follow[bi] = piv
		var at_wings: Array = mr.get("wings", [])
		for i in at_wings.size():
			var piv := Node3D.new()
			root.add_child(piv)
			piv.position = _v(at_wings[i])
			piv.set_meta("side", -1.0 if i == 0 else 1.0)
			wings.append(piv)
			var bi := skel.find_bone("wing_l" if i == 0 else "wing_r")
			if bi >= 0:
				follow[bi] = piv
		rig["mount"] = {"kind": String(mr.get("kind", "horse")), "legs": legs, "wings": wings}
		if info.has("wing_range"):
			var wr: Array = info["wing_range"]
			(rig["mount"] as Dictionary)["range"] = Vector2(float(wr[0]), float(wr[1]))
	var rest := {}
	for bi: int in follow:
		rest[bi] = _rel(follow[bi], root).affine_inverse()
	rig["skin"] = {"skel": skel, "follow": follow, "rest": rest}
	# Solids to keep hands and weapons out of, and how far each arm may swing.
	var shapes: Array = []
	var from: Array = info.get("shape", [])
	for e: Dictionary in from:
		shapes.append({"c": _v(e["c"]), "r": _v(e["r"]), "torso": bool(e["torso"])})
	rig["shape"] = shapes
	for side: String in ["l", "r"]:
		var probes: Array = []
		var src: Array = info.get("probe_" + side, [])
		for e: Array in src:
			# How far each point already sits inside a solid at rest (a hand on a hip): that
			# much is the sculpt's own pose and is left alone.
			var at := Vector3(float(e[0]), float(e[1]), float(e[2]))
			var rest_in: float = (HeroRig._clear(at, shapes, Basis.IDENTITY, rig["waist"], float(e[3])) - at).length()
			probes.append([at, float(e[3]), rest_in])
		rig["probe_" + side] = probes
		if info.has("sole_" + side):
			var sole: Array = []
			var pts: Array = info["sole_" + side]
			for e: Array in pts:
				sole.append(_v(e))
			rig["sole_" + side] = sole
	rig["swing_l"] = float(info.get("swing_l", 1.0))
	rig["swing_r"] = float(info.get("swing_r", 1.0))
	if j.has("w_span"):
		var span: Vector2 = j["w_span"]
		rig["w_span"] = span
		# How far the weapon already rests inside a solid (a lance couched against the saddle).
		var hand: Vector3 = (rig["arm_" + String(rig["main"])] as Dictionary)["hand"]
		var dir: Vector3 = (rig["w_rest"] as Basis).y.normalized()
		var rest_in := 0.0
		for i in 9:
			var t: float = lerpf(span.x, span.y, i / 8.0)
			if absf(t) < 0.06 * float(rig["s"]):
				continue
			var at := hand + dir * t
			rest_in = maxf(rest_in, (HeroRig._clear(at, shapes, Basis.IDENTITY, rig["waist"], 0.012 * float(rig["s"])) - at).length())
		rig["w_allow"] = rest_in
	if not layers.is_empty() and String(info.get("main", "r")) == String(rig["main"]):
		# The class's own stance, when it holds the kind of weapon it was posed for.
		var native: Array = (Defs.HERO_CLASSES.get(cls, {}) as Dictionary).get("weapons", [])
		if native.is_empty() or (String(native[0]) == wtype or (wtype in TOMES and String(native[0]) in TOMES)):
			HeroRig.stance(rig, HeroMoves.stance(cls))
	root.set_meta("rig", rig)
	root.set_meta("head_y", (j["head"] as Vector3).y + 0.02)
	return root

## The schools of magic, which share the tome.
const TOMES := ["anima", "light", "dark"]

## The game's weapons are sized for its assembled heroes; the sculpts carry theirs a little larger.
const ARM_SCALE := 1.12
const AXE_SCALE := 0.95     # (as tools/hero_hands.py expects: the fists are closed to these hafts)
const TWO_HAND_UP := 0.1    # how far above its usual place the main hand holds a two-handed axe
const POLE_SCALE := 1.0     # lances and staves already reach as far as the sculpts' did
const TOME_SCALE := 0.82

## How a weapon is carried by a class whose sculpt was posed for another kind: [dir, edge].
const CARRY := {
	"sword": [Vector3(0.1, 0.6, 0.8), Vector3(0, -0.8, 0.6)],
	"lance": [Vector3(0.0, 0.96, 0.28), Vector3(0, 0, 1)],
	"axe": [Vector3(0.05, 0.82, 0.57), Vector3(0, -0.57, 0.82)],
	"bow": [Vector3(0, 1, 0), Vector3(0, 0, 1)],
	"staff": [Vector3(0.0, 0.96, 0.28), Vector3(0, 0, 1)],
	"tome": [Vector3(0.0, 0.86, -0.5), Vector3(0.0, 0.5, 0.86)],
}

## Puts the weapon in the sculpt's hand, built by GothicArms in the tier of the weapon the
## hero carries, along the line the sculpt was posed to hold it. Notes the weapon's frame
## and reach in j, and returns which of body_root's children are the weapon.
static func _arm(body_root: Node3D, j: Dictionary, cls: String, weapon: String, wtype: String, info: Dictionary) -> Dictionary:
	var layers := {}
	var def: Dictionary = Defs.HERO_CLASSES.get(cls, {})
	var native: Array = def.get("weapons", [])
	if wtype == "" or native.is_empty():
		# Nothing the game swaps: whatever the sculpt holds is part of it.
		if info.has("w_dir"):
			j["w_dir"] = _v(info["w_dir"])
			j["w_edge"] = _v(info.get("w_edge", [0, 0, 1]))
		return layers
	var d: Dictionary = Defs.WEAPONS.get(weapon, {})
	var tier: String = d.get("tier", "iron")
	var legend := tier == "legendary"
	var t := "steel" if tier == "keen" else ("silver" if legend else tier)
	var s := ARM_SCALE
	var kind := "tome" if wtype in TOMES else wtype
	var own := String(native[0]) == wtype or (kind == "tome" and String(native[0]) in TOMES)
	var carry: Array = CARRY.get(kind, CARRY["sword"])
	var dir: Vector3 = carry[0]
	var edge: Vector3 = carry[1]
	var main := "l" if wtype == "bow" else "r"
	var theirs := "_l" if main == "l" and info.has("w_dir_l") else ""
	if info.has("w_dir") and (own or (kind != "tome" and bool(info.get("fist_" + main, false)))):
		# The sculpt's own line for its weapon, which is also the line through its closed fist.
		dir = _v(info["w_dir" + theirs])
		edge = _v(info.get("w_edge" + theirs, [0, 0, 1]))
	dir = dir.normalized()
	edge = edge - dir * edge.dot(dir)
	edge = edge.normalized() if edge.length() > 0.001 else HeroModels._side(dir)
	var hand: Vector3 = j["hand_" + main]
	var riding := bool(def.get("mounted", false)) or bool(def.get("flying", false))
	var two_handed := own and kind == "axe" and bool(info.get("two_hand", false))
	if two_handed:
		j["two_hand"] = true
	var held := Node3D.new()
	match kind:
		"sword":
			GothicArms.sword(held, hand, dir, edge, s, t, "sabre" if cls == "myrmidon" else ("dagger" if cls == "thief" else "arming"))
		"axe":
			var size := 1.2 if cls == "brigand" else (0.9 if cls == "pirate" else 1.0)
			GothicArms.axe(held, hand, dir, edge, s, t, size, cls == "brigand" or (t == "silver" and cls != "pirate"))
		"lance":
			GothicArms.lance(held, hand, dir, POLE_SCALE, t, 1.1 if cls == "wyvern_rider" else 1.0, 0.8 if cls == "pegasus_knight" else 1.0, riding)
		"bow":
			# Built upright, then leaned the way the sculpt holds it.
			var tips := GothicArms.bow(held, hand, s, t)
			var lean := Transform3D(HeroRig._frame(dir, edge) * HeroRig._frame(Vector3.UP, Vector3(0, 0, 1)).inverse(), Vector3.ZERO)
			lean = Transform3D(Basis.IDENTITY, hand) * lean * Transform3D(Basis.IDENTITY, -hand)
			for n in held.get_children():
				(n as Node3D).transform = lean * (n as Node3D).transform
			j["bow"] = [lean * Vector3(tips[0]), lean * Vector3(tips[1])]
		"staff":
			GothicArms.staff(held, hand, dir, POLE_SCALE, t, legend)
		"tome":
			# The book lies on the palm, a little ahead of it and out from the body.
			# A caster's own open palm is measured at its surface, so the book sits down on it.
			var sink := 0.026 * TOME_SCALE if own and info.has("w_dir") else 0.0
			GothicArms.tome(held, hand + edge * 0.03 + dir.cross(edge) * 0.015 - dir * sink, dir, edge, TOME_SCALE, t, wtype, legend)
	j["w_dir"] = dir
	j["w_edge"] = edge
	j["w_span"] = _reach(held, hand, dir)
	layers["weapon"] = [body_root.get_child_count(), body_root.get_child_count() + held.get_child_count()]
	_hand_over(held, body_root)
	if kind == "axe" and own and info.has("w_dir_l"):
		# A second axe in the off hand, on a pivot of its own.
		var dir_l := _v(info["w_dir_l"]).normalized()
		var edge_l := _v(info.get("w_edge_l", [0, 0, 1]))
		edge_l = (edge_l - dir_l * edge_l.dot(dir_l)).normalized()
		GothicArms.axe(held, j["hand_l"], dir_l, edge_l, s, t, 0.9, false)
		j["w_dir_l"] = dir_l
		j["w_edge_l"] = edge_l
		layers["weapon_l"] = [body_root.get_child_count(), body_root.get_child_count() + held.get_child_count()]
		_hand_over(held, body_root)
	held.free()
	return layers

static func _hand_over(from: Node3D, to: Node3D) -> void:
	for n in from.get_children():
		from.remove_child(n)
		to.add_child(n)

## How far a weapon runs behind and ahead of the hand along its own line.
static func _reach(held: Node3D, hand: Vector3, dir: Vector3) -> Vector2:
	var lo := 0.0
	var hi := 0.0
	for n in held.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var x := _rel(mi, held)
		var box := mi.mesh.get_aabb()
		for i in 8:
			var t := (x * box.get_endpoint(i) - hand).dot(dir)
			lo = minf(lo, t)
			hi = maxf(hi, t)
	return Vector2(lo, hi)

## A node's transform relative to the model root.
static func _rel(n: Node3D, root: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent() as Node3D
	while p != null and p != root:
		t = p.transform * t
		p = p.get_parent() as Node3D
	return t

## Moves the skeleton to match the rig's pivots. HeroRig.animate calls this last.
static func follow(root: Node3D, rig: Dictionary) -> void:
	var skin: Dictionary = rig["skin"]
	var skel: Skeleton3D = skin["skel"]
	var nodes: Dictionary = skin["follow"]
	var rest: Dictionary = skin["rest"]
	for bi: int in nodes:
		var rest_inv: Transform3D = rest[bi]
		var t: Transform3D = _rel(nodes[bi], root) * rest_inv
		skel.set_bone_pose_position(bi, t.origin)
		skel.set_bone_pose_rotation(bi, t.basis.get_rotation_quaternion())

## What a mount's hide, scales, feathers and trappings are made of, by the sculpt's
## material name: [pattern, cells across a tile, darkest shade, relief, tiles per unit].
const SURFACES := {
	"bay": ["hair", 0.06, 0.62, 0.9, Vector3(12, 4, 12)],
	"whitecoat": ["dapple", 0.05, 0.62, 0.7, Vector3(6, 6, 6), 0.84],
	"greycoat": ["dapple", 0.06, 0.45, 0.7, Vector3(6, 6, 6), 0.66],
	"greymane": ["hair", 0.1, 0.7, 0.9, Vector3(16, 4, 16), 0.8],
	"wyvernscale": ["scales", 0.085, 0.5, 2.2, Vector3(9, 9, 9)],
	"wyvernbelly": ["scales", 0.05, 0.7, 1.4, Vector3(6, 6, 6)],
	"membrane": ["veins", 0.03, 0.62, 1.0, Vector3(3, 3, 3)],
	"feather": ["hair", 0.09, 0.86, 0.7, Vector3(18, 3, 18)],
	"black": ["hair", 0.1, 0.55, 0.9, Vector3(16, 4, 16)],
	"whitemane": ["hair", 0.1, 0.8, 0.9, Vector3(16, 4, 16)],
	"saddlecloth": ["weave", 0.3, 0.8, 0.6, Vector3(12, 12, 12)],
}
static var _surfaces := {}

## Gives a mount's material its texture: a shade pattern and the relief to match, laid on
## from three sides so it needs no unwrapping.
static func _surface(mat: StandardMaterial3D) -> void:
	var name := mat.resource_name
	if not SURFACES.has(name):
		return
	var spec: Array = SURFACES[name]
	if not _surfaces.has(name):
		var noise := FastNoiseLite.new()
		noise.seed = name.hash() & 0xffff
		noise.frequency = float(spec[1])
		match String(spec[0]):
			"scales":
				noise.noise_type = FastNoiseLite.TYPE_CELLULAR
				noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
				noise.cellular_jitter = 0.7
			"veins":
				noise.noise_type = FastNoiseLite.TYPE_CELLULAR
				noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_DIV
			"dapple":
				noise.noise_type = FastNoiseLite.TYPE_CELLULAR
				noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
			_:
				noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
				noise.fractal_octaves = 3
		var grey := noise.get_seamless_image(128, 128)
		grey.convert(Image.FORMAT_RGB8)
		var shade := Image.create(128, 128, false, Image.FORMAT_RGB8)
		var low: float = spec[2]
		for y in 128:
			for x in 128:
				var v := grey.get_pixel(x, y).r
				if String(spec[0]) == "scales":
					v = smoothstep(0.0, 0.35, v)     # dark seams round pale plates
				var k := lerpf(low, 1.0, v)
				shade.set_pixel(x, y, Color(k, k, k))
		var relief := grey.duplicate() as Image
		relief.bump_map_to_normal_map(float(spec[3]) * 4.0)
		_surfaces[name] = [ImageTexture.create_from_image(shade), ImageTexture.create_from_image(relief)]
	var made: Array = _surfaces[name]
	mat.albedo_texture = made[0]
	mat.normal_enabled = true
	mat.normal_texture = made[1]
	mat.normal_scale = 1.0
	mat.uv1_triplanar = true
	mat.uv1_triplanar_sharpness = 4.0
	mat.uv1_scale = spec[4]
	if spec.size() > 5 and not mat.has_meta("tinted"):
		var tint: float = spec[5]
		mat.albedo_color = Color(mat.albedo_color.r * tint, mat.albedo_color.g * tint, mat.albedo_color.b * tint, mat.albedo_color.a)
		mat.set_meta("tinted", true)

## The sculpts were coloured for a studio render; under the game's sun their darks sink to
## black. Lifts every material's colour once, when a class is first loaded.
## The small parts of a face: drawn without a lining and left out of the ink outline (see
## Models.outline), so they stay the size they were sculpted.
const FEATURES := ["eye", "iris", "pupil", "lash", "browhair", "lip"]

static func is_feature(material_name: String) -> bool:
	for f: String in FEATURES:
		if material_name == f or material_name.begins_with(f + "-"):
			return true
	return false

## Marks which surfaces of a sculpt the ink outline leaves alone.
static var _unseen: StandardMaterial3D

static func mark_features(model: Node, hide: bool) -> void:
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		var skip := PackedInt32Array()
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			if mat != null and is_feature(mat.resource_name):
				skip.append(i)
				if hide:
					# HeroKit._face draws this face's features; the sculpt's own would show through.
					if _unseen == null:
						_unseen = StandardMaterial3D.new()
						_unseen.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
						_unseen.albedo_color = Color(0, 0, 0, 0)
						_unseen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					mi.set_surface_override_material(i, _unseen)
		if not skip.is_empty():
			mi.set_meta("ink_skip", skip)

## The inside of a garment, for capes and skirts seen from below. A cape is a thin shell: its
## inner sheet lies a hair behind the outer one and, dark from this side, flickered through
## it as black blots. The inside is drawn set back from the eye, behind the near sheet.
## (Swelling it instead did hide the blots, and stood out of every cuff, bracelet and
## neckline lying near skin as dark shards.)
const LINING := """shader_type spatial;
render_mode cull_front, specular_disabled, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.2);
uniform float back = 0.009;
void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.z -= back;
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 1.0;
}
"""
static var _lining_shader: Shader

static func lining(outside: Color) -> ShaderMaterial:
	if _lining_shader == null:
		_lining_shader = Shader.new()
		_lining_shader.code = LINING
	var m := ShaderMaterial.new()
	m.shader = _lining_shader
	m.set_shader_parameter("tint", outside.darkened(0.35))
	return m

static func _lift(scene: PackedScene) -> void:
	var probe := scene.instantiate()
	for n in probe.find_children("*", "MeshInstance3D", true, false):
		var mesh := (n as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null or mat.has_meta("lifted"):
				continue
			var c := mat.albedo_color
			mat.albedo_color = Color(pow(c.r, LIFT), pow(c.g, LIFT), pow(c.b, LIFT), c.a)
			mat.roughness = maxf(mat.roughness, 0.45)
			# The figure is shown mirrored (see HeroModels.hero), and a two-sided material on a
			# mirrored, skinned mesh lights its outside as its inside. Outside first, then the
			# inside as its own pass, for capes and skirts seen from below.
			mat.cull_mode = BaseMaterial3D.CULL_BACK
			if is_feature(mat.resource_name) or mat.resource_name.begins_with("skin"):
				# Eyes, lashes and brows are slivers lying on the face, and skin is a closed
				# body. A dark inside pass showed through the eye sockets as brown smudges and
				# round the jaw as a mask; neither needs an inside at all.
				mat.set_meta("lifted", true)
				continue
			if mat.resource_name == "feather" or mat.resource_name == "membrane":
				# A wing shows both its faces: the far side keeps the pattern.
				var far := mat.duplicate() as StandardMaterial3D
				far.cull_mode = BaseMaterial3D.CULL_FRONT
				far.albedo_color = mat.albedo_color.darkened(0.08)
				far.metallic = 0.0
				far.grow = true
				far.grow_amount = 0.007
				mat.next_pass = far
				_surface(mat)
				far.albedo_texture = mat.albedo_texture
				far.uv1_triplanar = true
				far.uv1_scale = mat.uv1_scale
			else:
				mat.next_pass = lining(mat.albedo_color)
				_surface(mat)
			mat.set_meta("lifted", true)
	probe.free()
