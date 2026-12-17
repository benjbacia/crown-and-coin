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

## The class's model, rigged and ready for HeroRig.animate.
static func build(cls: String, wtype: String) -> Node3D:
	var info := _info(cls)
	if not _scenes.has(cls):
		_scenes[cls] = load(DIR + cls + ".glb")
		_lift(_scenes[cls] as PackedScene)
	var root := Node3D.new()
	var body_root := Node3D.new()
	root.add_child(body_root)
	var model: Node3D = (_scenes[cls] as PackedScene).instantiate()
	root.add_child(model)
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
	if info.has("w_dir"):
		j["w_dir"] = _v(info["w_dir"])
		j["w_edge"] = _v(info.get("w_edge", [0, 0, 1]))
	if info.has("bow"):
		var tips: Array = info["bow"]
		j["bow"] = [_v(tips[0]), _v(tips[1])]
	var layers := {}
	if info.has("w_dir_l"):
		# A second weapon in the off hand, on a pivot of its own.
		j["w_dir_l"] = _v(info["w_dir_l"])
		j["w_edge_l"] = _v(info.get("w_edge_l", [0, 0, 1]))
		layers["weapon_l"] = [0, 0]
	if info.has("moves"):
		j["moves"] = String(info["moves"])
	HeroRig.build(root, body_root, j, layers, "", wtype, cls)
	var rig: Dictionary = root.get_meta("rig")
	var pv: Dictionary = rig["pivots"]
	var follow := {}     # bone index -> the node it follows
	var hips := skel.find_bone("hips")
	if hips >= 0:
		follow[hips] = body_root
	for name: String in LIMBS:
		var bi := skel.find_bone(name)
		if bi >= 0 and pv.has(name):
			follow[bi] = pv[name]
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
	if info.has("w_span"):
		var span: Array = info["w_span"]
		rig["w_span"] = Vector2(float(span[0]), float(span[1]))
		# How far the weapon already rests inside a solid (a lance couched against the saddle).
		var hand: Vector3 = (rig["arm_" + String(rig["main"])] as Dictionary)["hand"]
		var dir: Vector3 = (rig["w_rest"] as Basis).y.normalized()
		var rest_in := 0.0
		for i in 9:
			var t: float = lerpf(float(span[0]), float(span[1]), i / 8.0)
			if absf(t) < 0.06 * float(rig["s"]):
				continue
			var at := hand + dir * t
			rest_in = maxf(rest_in, (HeroRig._clear(at, shapes, Basis.IDENTITY, rig["waist"], 0.012 * float(rig["s"])) - at).length())
		rig["w_allow"] = rest_in
	root.set_meta("rig", rig)
	root.set_meta("head_y", (j["head"] as Vector3).y + 0.02)
	return root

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

## The sculpts were coloured for a studio render; under the game's sun their darks sink to
## black. Lifts every material's colour once, when a class is first loaded.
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
			mat.set_meta("lifted", true)
	probe.free()
