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

const BONES := ["torso", "head", "uarm_l", "farm_l", "uarm_r", "farm_r", "weapon", "thigh_l", "shin_l", "thigh_r", "shin_r"]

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
	# Decide each piece's bone before anything moves. Arms swing far in an attack, so a
	# piece rides an arm only if it sits right on it; anything else stays with the torso.
	var sw := sqrt(float(j["w"]))
	var weapon_hand := "l" if wtype == "bow" else "r"
	var hand_w: Vector3 = j["hand_" + weapon_hand]
	var extra_fam: String = layers.get("extra_fam", "")
	var kids := body_root.get_children()
	var owner := {}
	var weapon_dir := Vector3.UP
	var weapon_len := 0.0
	for i in kids.size():
		var n: Node3D = kids[i] as Node3D
		if n == null:
			continue
		var at := n.position
		var layer := _layer_of(i, layers)
		var bone := "torso"
		if n.has_meta("bone"):
			bone = String(n.get_meta("bone"))
		elif layer == "weapon":
			bone = "weapon"
			if wtype in ["anima", "light", "dark"] and at.distance_to(j["hand_l"]) < at.distance_to(j["hand_r"]) * 0.7:
				bone = "farm_l"   # a tome or off-hand piece
			elif n is MeshInstance3D and _size(n as MeshInstance3D) > weapon_len:
				weapon_len = _size(n as MeshInstance3D)
				weapon_dir = n.transform.basis.y.normalized()
				if weapon_dir.dot(at - hand_w) < 0.0:
					weapon_dir = -weapon_dir
		elif layer == "extra":
			match extra_fam:
				"shield": bone = "farm_l"
				"scarves": bone = "farm_l" if at.distance_to(j["hand_l"]) < at.distance_to(j["hand_r"]) else "farm_r"
				_: bone = "torso"
		elif layer == "head":
			bone = "head" if at.y > (j["neck"] as Vector3).y - 0.03 * s else "torso"
		else:
			bone = _body_bone(at, bones, j, s, sw)
		owner[n] = bone
	bones["weapon"] = [hand_w, hand_w + weapon_dir]
	parent["weapon"] = "farm_" + weapon_hand
	# Make the pivots, parents first, then hand each piece to its pivot without moving it.
	var pivots := {}
	for name: String in BONES:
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
		"body_rest": body_root.position, "cls": cls, "s": s,
		"weapon_elev": atan2(weapon_dir.y, weapon_dir.z)}
	if mount != "":
		rig["mount"] = _rig_mount(root, body_root, mount)
	root.set_meta("rig", rig)

## Pivot position in body_root space (pivots only ever translate).
static func _world(p: Node3D) -> Vector3:
	var at := p.position
	var q := p.get_parent() as Node3D
	while q != null and q is Node3D and String(q.name) in BONES:
		at += q.position
		q = q.get_parent() as Node3D
	return at

static func _layer_of(i: int, layers: Dictionary) -> String:
	for k: String in layers:
		if not (layers[k] is Array):
			continue
		var r: Array = layers[k]
		if i >= int(r[0]) and i < int(r[1]):
			return k
	return ""

static func _size(mi: MeshInstance3D) -> float:
	var b := mi.mesh.get_aabb() if mi.mesh != null else AABB()
	var sc := mi.transform.basis.get_scale()
	return (b.size * sc).length()

## Which bone a body or armour piece rides. Head pieces by height; arm pieces only when
## they sit on the arm itself, past the shoulder (pauldrons stay on the torso); leg pieces
## when near a leg and off the body's midline (skirts, surcoats and capes hang from the torso).
static func _body_bone(at: Vector3, bones: Dictionary, j: Dictionary, s: float, sw: float) -> String:
	var neck: Vector3 = j["neck"]
	var up: Vector3 = j["up"]
	if (at - neck).dot(up) > 0.012 * s and at.distance_to(j["head"]) < 0.1 * s:
		return "head"
	var best := "torso"
	var bd := 0.04 * s * sw
	for nm: String in ["farm_l", "farm_r", "uarm_l", "uarm_r"]:
		var seg: Array = bones[nm]
		var d := _seg_dist(at, seg[0], seg[1])
		if nm.begins_with("uarm") and _seg_t(at, seg[0], seg[1]) < 0.2:
			continue
		if d < bd:
			bd = d
			best = nm
	if best != "torso" or not bones.has("thigh_l"):
		return best
	if absf(at.x - (j["pelvis"] as Vector3).x) < 0.02 * s:
		return "torso"
	bd = 0.055 * s * sw
	for nm: String in ["shin_l", "shin_r", "thigh_l", "thigh_r"]:
		var seg: Array = bones[nm]
		var d := _seg_dist(at, seg[0], seg[1])
		if nm.begins_with("shin"):
			d = minf(d, at.distance_to(seg[1] + Vector3(0, 0, 0.03 * s)) - 0.03 * s)   # the foot
		if nm.begins_with("thigh") and _seg_t(at, seg[0], seg[1]) < 0.12:
			continue
		if d < bd:
			bd = d
			best = nm
	return best

static func _seg_t(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	return clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)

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
		_attack_pose(pose, String(rig["attack"]), attack, String(rig["cls"]), float(rig["weapon_elev"]))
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

## Attack poses by kind. p runs 0..1: wind-up, strike, recover. Angles in degrees until
## the end. The weapon has its own joint at the hand, so it can level or swing on its own.
static func _attack_pose(pose: Dictionary, kind: String, p: float, cls: String, elev: float) -> void:
	var wind := clampf(p / 0.35, 0.0, 1.0)
	var strike := clampf((p - 0.35) / 0.2, 0.0, 1.0)
	var back := clampf((p - 0.6) / 0.4, 0.0, 1.0)
	var e := func(x: float) -> float: return x * x * (3.0 - 2.0 * x)
	var a: float = e.call(wind) * (1.0 - e.call(back))
	var b: float = e.call(strike) * (1.0 - e.call(back))
	var d := {}
	match kind:
		"thrust":
			# Level the lance, draw the arm back, then drive it forward.
			var level := rad_to_deg(elev) - 8.0
			var ua := 22.0 * a - 60.0 * b
			var fa := -25.0 * a + 15.0 * b
			d["uarm_r"] = Vector3(ua, 0, 0)
			d["farm_r"] = Vector3(fa, 0, 0)
			d["weapon"] = Vector3(level * a - ua - fa, 0, 0)
			d["torso"] = Vector3(8.0 * b, -12.0 * a + 16.0 * b, 0)
		"slash":
			var ua := -95.0 * a + 105.0 * b
			d["uarm_r"] = Vector3(ua, 0, 12.0 * a)
			d["farm_r"] = Vector3(-25.0 * a + 20.0 * b, 0, 0)
			d["weapon"] = Vector3(-25.0 * a + 85.0 * b, 0, 0)
			d["torso"] = Vector3(6.0 * b, 18.0 * a - 30.0 * b, 0)
		"chop":
			var ua := -105.0 * a + 115.0 * b
			d["uarm_r"] = Vector3(ua, 0, 0)
			d["uarm_l"] = Vector3(ua * 0.85, 0, 0)
			d["farm_r"] = Vector3(-20.0 * a + 15.0 * b, 0, 0)
			d["weapon"] = Vector3(-15.0 * a + 75.0 * b, 0, 0)
			d["torso"] = Vector3(-8.0 * a + 20.0 * b, 0, 0)
		"draw":
			d["uarm_l"] = Vector3(-18.0 * a, 0, 0)
			d["uarm_r"] = Vector3(-10.0 * a, 22.0 * a - 22.0 * b, 0)
			d["farm_r"] = Vector3(-30.0 * a + 30.0 * b, 0, 0)
			d["torso"] = Vector3(0, -10.0 * a, 0)
		_:
			if cls == "dancer":
				d["torso"] = Vector3(0, 360.0 * e.call(clampf(p * 1.15, 0.0, 1.0)), 0)
				d["uarm_l"] = Vector3(0, 0, -35.0 * a)
				d["uarm_r"] = Vector3(0, 0, 35.0 * a)
			elif cls in ["monk", "shaman"]:
				# Both hands lift the orb a little, then push it forward.
				d["uarm_r"] = Vector3(-14.0 * a - 22.0 * b, 0, 0)
				d["uarm_l"] = Vector3(-14.0 * a - 22.0 * b, 0, 0)
				d["torso"] = Vector3(-4.0 * a + 8.0 * b, 0, 0)
			else:
				# Raise the casting hand, then push the spell forward. A staff stays upright.
				var ua := -55.0 * a - 15.0 * b
				var fa := -15.0 * a + 10.0 * b
				d["uarm_r"] = Vector3(ua, 0, 0)
				d["farm_r"] = Vector3(fa, 0, 0)
				d["weapon"] = Vector3(-(ua + fa) * 0.85, 0, 0)
				d["uarm_l"] = Vector3(-25.0 * b, 0, 0)
				d["torso"] = Vector3(-5.0 * a + 9.0 * b, 0, 0)
				d["head"] = Vector3(-6.0 * a, 0, 0)
	for k: String in d:
		if pose.has(k):
			var v: Vector3 = d[k]
			pose[k] = Vector3(deg_to_rad(v.x), deg_to_rad(v.y), deg_to_rad(v.z))
