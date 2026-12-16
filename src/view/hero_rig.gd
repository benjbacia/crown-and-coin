class_name HeroRig
## Turns an assembled hero (HeroModels) into a jointed figure that can move: every piece is
## handed to the bone it sits on (head, torso, upper arm, forearm, thigh, shin), each bone a
## pivot at its joint, so rotating a shoulder carries the arm, hand, sleeve, bracer and
## weapon with it. Mounts get leg and wing pivots too. Then animate() poses the bones each
## frame for idling, walking, attacking and casting.
##
## All pivots rest at zero rotation, so a pose is just a set of angles. The model faces +Z;
## a negative angle about X swings a limb forward.

## How each weapon type attacks.
const ATTACK := {"lance": "thrust", "sword": "slash", "axe": "chop", "bow": "draw",
	"anima": "cast", "light": "cast", "dark": "cast", "staff": "cast", "": "cast"}

## Builds the rig. layers: "weapon", "extra", "head" -> [first child index, end index) of
## body_root's children added by that layer.
static func build(root: Node3D, body_root: Node3D, j: Dictionary, layers: Dictionary, mount: String, wtype: String, cls: String) -> void:
	var s: float = j["s"]
	var has_legs := j.has("knee_l")
	# Bones: name -> [joint, end] (in body_root space), and their parents.
	var bones := {
		"torso": [j["waist"], j["neck"]],
		"head": [j["neck"], j["head"]],
		"uarm_l": [j["shoulder_l"], j["elbow_l"]],
		"farm_l": [j["elbow_l"], j["hand_l"]],
		"uarm_r": [j["shoulder_r"], j["elbow_r"]],
		"farm_r": [j["elbow_r"], j["hand_r"]],
	}
	var parent := {"torso": "", "head": "torso", "uarm_l": "torso", "farm_l": "uarm_l", "uarm_r": "torso", "farm_r": "uarm_r"}
	if has_legs:
		bones["thigh_l"] = [j["hip_l"], j["knee_l"]]
		bones["shin_l"] = [j["knee_l"], j["foot_l"]]
		bones["thigh_r"] = [j["hip_r"], j["knee_r"]]
		bones["shin_r"] = [j["knee_r"], j["foot_r"]]
		parent["thigh_l"] = ""
		parent["shin_l"] = "thigh_l"
		parent["thigh_r"] = ""
		parent["shin_r"] = "thigh_r"
	# Decide each piece's bone before anything moves.
	var kids := body_root.get_children()
	var owner := {}
	for i in kids.size():
		var n: Node3D = kids[i] as Node3D
		if n == null:
			continue
		var at := n.position
		var layer := _layer_of(i, layers)
		var bone := ""
		match layer:
			"weapon":
				bone = "farm_l" if wtype == "bow" or at.distance_to(j["hand_l"]) < at.distance_to(j["hand_r"]) * 0.7 else "farm_r"
			"extra":
				bone = _nearest(at, bones, ["farm_l", "farm_r", "torso"])
				if bone != "torso" and at.distance_to(bones[bone][1]) > 0.12 * s:
					bone = "torso"
			"head":
				bone = "head" if at.y > (j["neck"] as Vector3).y - 0.03 * s else "torso"
			_:
				bone = _nearest(at, bones, bones.keys())
				# Big drapes (capes, skirts, robes, surcoats) stay with the torso.
				if bone.begins_with("thigh") or bone.begins_with("shin") or bone.begins_with("uarm"):
					if n is MeshInstance3D and _size(n as MeshInstance3D) > 0.16 * s:
						bone = "torso"
		owner[n] = bone
	# Make the pivots, parents first, then hand each piece to its pivot without moving it.
	var pivots := {}
	for name: String in ["torso", "head", "uarm_l", "farm_l", "uarm_r", "farm_r", "thigh_l", "shin_l", "thigh_r", "shin_r"]:
		if not bones.has(name):
			continue
		var p := Node3D.new()
		p.name = name
		var joint: Vector3 = bones[name][0]
		var par: String = parent[name]
		if par == "":
			body_root.add_child(p)
			p.position = joint
		else:
			(pivots[par] as Node3D).add_child(p)
			p.position = joint - _world(pivots[par])
		pivots[name] = p
	for n: Node3D in owner.keys():
		var bone: String = owner[n]
		var p: Node3D = pivots[bone]
		var keep := n.transform
		body_root.remove_child(n)
		p.add_child(n)
		n.transform = Transform3D(keep.basis, keep.origin - _world(p))
	var rig := {"pivots": pivots, "attack": ATTACK.get(wtype, "cast"), "seated": j.get("seated", false), "body": body_root,
		"body_rest": body_root.position, "cls": cls, "s": s}
	if mount != "":
		rig["mount"] = _rig_mount(root, body_root, mount)
	root.set_meta("rig", rig)

## Pivot position in body_root space (pivots only ever translate).
static func _world(p: Node3D) -> Vector3:
	var at := p.position
	var q := p.get_parent() as Node3D
	while q != null and q is Node3D and String(q.name) in ["torso", "head", "uarm_l", "farm_l", "uarm_r", "farm_r", "thigh_l", "shin_l", "thigh_r", "shin_r"]:
		at += q.position
		q = q.get_parent() as Node3D
	return at

static func _layer_of(i: int, layers: Dictionary) -> String:
	for k: String in layers:
		var r: Array = layers[k]
		if i >= int(r[0]) and i < int(r[1]):
			return k
	return ""

static func _size(mi: MeshInstance3D) -> float:
	var b := mi.mesh.get_aabb() if mi.mesh != null else AABB()
	var sc := mi.transform.basis.get_scale()
	return (b.size * sc).length()

static func _nearest(at: Vector3, bones: Dictionary, names: Array) -> String:
	var best := "torso"
	var bd := INF
	for nm: String in names:
		var seg: Array = bones[nm]
		var d := _seg_dist(at, seg[0], seg[1])
		if nm == "torso":
			d -= 0.02   # the torso is thick
		if d < bd:
			bd = d
			best = nm
	return best

static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
	return p.distance_to(a + ab * t)

## Mount pivots: each leg at its hip, and wings at the shoulders.
static func _rig_mount(root: Node3D, body_root: Node3D, kind: String) -> Dictionary:
	var out := {"kind": kind, "legs": [], "wings": []}
	var legs: Array = []
	var wings: Array = []
	if kind == "wyvern":
		return out   # its legs are posed in a crouch; only the body bobs
	for p: Vector3 in [Vector3(-0.07, 0.46, 0.2), Vector3(0.07, 0.46, 0.2), Vector3(-0.07, 0.46, -0.2), Vector3(0.07, 0.46, -0.2)]:
		var piv := Node3D.new()
		root.add_child(piv)
		piv.position = p
		legs.append(piv)
	if kind == "pegasus":
		for side: float in [-1.0, 1.0]:
			var piv := Node3D.new()
			root.add_child(piv)
			piv.position = Vector3(side * 0.08, 0.62, 0.05)
			piv.set_meta("side", side)
			wings.append(piv)
	for n in root.get_children():
		if n == body_root or not (n is MeshInstance3D):
			continue
		var mi := n as MeshInstance3D
		var at := mi.position
		var target: Node3D = null
		if at.y < 0.42 and absf(at.z) > 0.1 and absf(at.z) < 0.3:
			var best := INF
			for piv: Node3D in legs:
				var d := Vector2(at.x - piv.position.x, at.z - piv.position.z).length()
				if d < best and d < 0.08:
					best = d
					target = piv
		elif not wings.is_empty() and absf(at.x) > 0.12 and at.y > 0.6:
			target = wings[0] if at.x < 0 else wings[1]
		if target != null:
			var keep := mi.transform
			root.remove_child(mi)
			target.add_child(mi)
			mi.transform = Transform3D(keep.basis, keep.origin - target.position)
	out["legs"] = legs
	out["wings"] = wings
	return out

# ---------------------------------------------------------------- posing

## Poses a hero for this frame. moving: walking or riding. attack: -1 when not attacking,
## else 0..1 through the swing. t: time in seconds. phase: per-unit offset so a crowd
## doesn't move in lockstep. Returns how high to lift the whole model (the walk's bounce).
static func animate(root: Node3D, moving: bool, attack: float, t: float, phase: float) -> float:
	if not root.has_meta("rig"):
		return 0.0
	var rig: Dictionary = root.get_meta("rig")
	var pv: Dictionary = rig["pivots"]
	var seated: bool = rig["seated"]
	var pose := {}
	for k: String in pv:
		pose[k] = Vector3.ZERO
	var lift := 0.0
	var tt := t + phase
	# Idle: breathing and a slow look around.
	pose["torso"] = Vector3(deg_to_rad(sin(tt * 1.6) * 1.5), deg_to_rad(sin(tt * 0.5) * 3.0), 0)
	pose["head"] = Vector3(0, deg_to_rad(sin(tt * 0.7) * 10.0), deg_to_rad(sin(tt * 0.45) * 3.0))
	pose["uarm_l"] = Vector3(deg_to_rad(sin(tt * 1.6) * 2.0), 0, 0)
	pose["uarm_r"] = Vector3(deg_to_rad(sin(tt * 1.6 + 0.5) * 2.0), 0, 0)
	if moving:
		var w := tt * 10.0
		var sw := sin(w)
		if not seated:
			pose["thigh_l"] = Vector3(deg_to_rad(-sw * 28.0), 0, 0)
			pose["thigh_r"] = Vector3(deg_to_rad(sw * 28.0), 0, 0)
			pose["shin_l"] = Vector3(deg_to_rad(maxf(0.0, sw) * 45.0), 0, 0)
			pose["shin_r"] = Vector3(deg_to_rad(maxf(0.0, -sw) * 45.0), 0, 0)
			pose["uarm_l"] = Vector3(deg_to_rad(sw * 22.0), 0, 0)
			pose["uarm_r"] = Vector3(deg_to_rad(-sw * 10.0), 0, 0)
			pose["farm_l"] = Vector3(deg_to_rad(-12.0 - maxf(0.0, -sw) * 15.0), 0, 0)
			pose["torso"] = Vector3(deg_to_rad(4.0), deg_to_rad(sw * 5.0), 0)
			lift = absf(cos(w)) * 0.02
		else:
			lift = absf(sin(w * 0.8)) * 0.03
			pose["torso"] = Vector3(deg_to_rad(sin(w * 0.8) * 4.0), 0, 0)
	if attack >= 0.0:
		_attack_pose(pose, String(rig["attack"]), attack, String(rig["cls"]))
	for k: String in pv:
		(pv[k] as Node3D).rotation = pose[k]
	# The mount gallops or stands.
	if rig.has("mount"):
		var m: Dictionary = rig["mount"]
		var legs: Array = m["legs"]
		for i in legs.size():
			var off := 0.0 if i in [0, 3] else PI
			(legs[i] as Node3D).rotation.x = deg_to_rad(sin(tt * 8.0 + off) * 30.0) if moving else 0.0
		for wing: Node3D in m["wings"]:
			var side: float = wing.get_meta("side", 1.0)
			wing.rotation.z = side * deg_to_rad((sin(tt * 6.0) * 25.0) if moving else (sin(tt * 1.2) * 4.0))
		var body: Node3D = rig["body"]
		body.position = Vector3(rig["body_rest"]) + Vector3(0, (absf(sin(tt * 8.0)) * 0.02) if moving else 0.0, 0)
	return lift

## Attack poses by kind. p runs 0..1: wind-up, strike, recover.
static func _attack_pose(pose: Dictionary, kind: String, p: float, cls: String) -> void:
	var wind := clampf(p / 0.35, 0.0, 1.0)
	var strike := clampf((p - 0.35) / 0.25, 0.0, 1.0)
	var back := clampf((p - 0.6) / 0.4, 0.0, 1.0)
	var e := func(x: float) -> float: return x * x * (3.0 - 2.0 * x)
	var a: float = e.call(wind) * (1.0 - e.call(back))
	var b: float = e.call(strike) * (1.0 - e.call(back))
	match kind:
		"thrust":
			pose["uarm_r"] = Vector3(deg_to_rad(25.0 * a - 55.0 * b), 0, 0)
			pose["farm_r"] = Vector3(deg_to_rad(20.0 * a - 30.0 * b), 0, 0)
			pose["torso"] = Vector3(deg_to_rad(10.0 * b), deg_to_rad(-15.0 * a + 20.0 * b), 0)
		"slash":
			pose["uarm_r"] = Vector3(deg_to_rad(-120.0 * a + 140.0 * b), deg_to_rad(-20.0 * a), deg_to_rad(30.0 * a - 30.0 * b))
			pose["farm_r"] = Vector3(deg_to_rad(-40.0 * a + 40.0 * b), 0, 0)
			pose["torso"] = Vector3(deg_to_rad(8.0 * b), deg_to_rad(25.0 * a - 40.0 * b), 0)
		"chop":
			pose["uarm_r"] = Vector3(deg_to_rad(-150.0 * a + 170.0 * b), 0, deg_to_rad(10.0 * a))
			pose["uarm_l"] = Vector3(deg_to_rad(-130.0 * a + 150.0 * b), 0, deg_to_rad(-10.0 * a))
			pose["farm_r"] = Vector3(deg_to_rad(-30.0 * a), 0, 0)
			pose["torso"] = Vector3(deg_to_rad(-10.0 * a + 25.0 * b), 0, 0)
		"draw":
			pose["uarm_l"] = Vector3(deg_to_rad(-35.0 * a), 0, 0)
			pose["uarm_r"] = Vector3(deg_to_rad(-25.0 * a + 15.0 * b), deg_to_rad(50.0 * a), 0)
			pose["farm_r"] = Vector3(deg_to_rad(-60.0 * a + 40.0 * b), 0, 0)
			pose["torso"] = Vector3(0, deg_to_rad(-12.0 * a), 0)
		_:
			if cls == "dancer":
				pose["torso"] = Vector3(0, TAU * clampf(p * 1.2, 0.0, 1.0), 0)
				pose["uarm_l"] = Vector3(0, 0, deg_to_rad(-60.0 * (a + b) * 0.5))
				pose["uarm_r"] = Vector3(0, 0, deg_to_rad(60.0 * (a + b) * 0.5))
				return
			# Raise the casting hand, then thrust both hands forward.
			pose["uarm_r"] = Vector3(deg_to_rad(-70.0 * a - 20.0 * b), 0, 0)
			pose["farm_r"] = Vector3(deg_to_rad(-20.0 * a + 10.0 * b), 0, 0)
			pose["uarm_l"] = Vector3(deg_to_rad(-40.0 * b), 0, 0)
			pose["torso"] = Vector3(deg_to_rad(-6.0 * a + 10.0 * b), 0, 0)
			pose["head"] = Vector3(deg_to_rad(-8.0 * a), 0, 0)
