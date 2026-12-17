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

const BONES := ["torso", "head", "uarm_l", "farm_l", "uarm_r", "farm_r", "weapon", "weapon_l", "thigh_l", "shin_l", "thigh_r", "shin_r"]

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
		elif layer == "weapon_l":
			bone = "weapon_l"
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
	if j.has("w_dir"):
		weapon_dir = j["w_dir"]
	bones["weapon"] = [hand_w, hand_w + weapon_dir]
	parent["weapon"] = "farm_" + weapon_hand
	if layers.has("weapon_l"):
		bones["weapon_l"] = [j["hand_l"], j["hand_l"]]
		parent["weapon_l"] = "farm_l"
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
	var up: Vector3 = j["up"]
	var fwd: Vector3 = j["fwd"]
	var rig := {"pivots": pivots, "attack": ATTACK.get(wtype, "cast"), "seated": j.get("seated", false), "body": body_root,
		"body_rest": body_root.position, "cls": cls, "s": s, "main": weapon_hand,
		"tilt": Basis(Vector3.RIGHT, up, fwd), "waist": j["waist"],
		"w_rest": _frame(weapon_dir, j.get("w_edge", Vector3(0, 0, 1))),
		"w_rest_l": _frame(j.get("w_dir_l", Vector3.UP), j.get("w_edge_l", Vector3(0, 0, 1)))}
	for side: String in ["l", "r"]:
		var sx := -1.0 if side == "l" else 1.0
		rig["arm_" + side] = _arm_rest(j["shoulder_" + side], j["elbow_" + side], j["hand_" + side], sx)
	if j.has("bow"):
		rig["bow"] = _rig_bow(pivots["weapon"], j, s)
	var half: float = absf((j["shoulder_r"] as Vector3).x - (j["shoulder_l"] as Vector3).x) * 0.5 / s
	rig["keys"] = _fill(HeroMoves.style(cls, String(rig["attack"]), half))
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
		# Its legs stay in their crouch; the bat wings beat from the shoulders.
		for side: float in [-1.0, 1.0]:
			var piv := Node3D.new()
			root.add_child(piv)
			piv.position = Vector3(side * 0.13, 0.64, 0.08)
			piv.set_meta("side", side)
			wings.append(piv)
		for n in root.get_children():
			if n == body_root or not (n is MeshInstance3D):
				continue
			var mi := n as MeshInstance3D
			if mi.has_meta("wing") or (absf(mi.position.x) > 0.22 and mi.position.y > 0.55):
				var target: Node3D = wings[0] if mi.position.x < 0 else wings[1]
				var keep := mi.transform
				root.remove_child(mi)
				target.add_child(mi)
				mi.transform = Transform3D(keep.basis, keep.origin - target.position)
		out["wings"] = wings
		return out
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
		elif not wings.is_empty() and (mi.has_meta("wing") or (absf(at.x) > 0.12 and at.y > 0.6)):
			target = wings[0] if at.x < 0 else wings[1]
		if target != null:
			var keep := mi.transform
			root.remove_child(mi)
			target.add_child(mi)
			mi.transform = Transform3D(keep.basis, keep.origin - target.position)
	out["legs"] = legs
	out["wings"] = wings
	return out

# ---------------------------------------------------------------- arms that reach

## An orthonormal frame with y along `dir` and x as near `edge` as it can be.
static func _frame(dir: Vector3, edge: Vector3) -> Basis:
	var y := dir.normalized()
	var x := edge - y * edge.dot(y)
	if x.length() < 0.001:
		x = Vector3.RIGHT - y * y.x
		if x.length() < 0.001:
			x = Vector3.BACK
	x = x.normalized()
	return Basis(x, y, x.cross(y))

## An arm at rest: joints, bone lengths, and the frames of both bones (y down the bone,
## x along the elbow's hinge), so a solved pose can be turned into rotations from rest.
static func _arm_rest(sh: Vector3, el: Vector3, hand: Vector3, sx: float) -> Dictionary:
	var hinge := _hinge(sh, el, hand, Vector3(sx, -0.4, -0.6))
	return {"sh": sh, "a": sh.distance_to(el), "b": el.distance_to(hand), "sx": sx,
		"f_u": _frame(el - sh, hinge), "f_f": _frame(hand - el, hinge)}

## The elbow's hinge axis for an arm bent at `el`; `pole` says which way elbows point
## when the arm is too straight to tell.
static func _hinge(sh: Vector3, el: Vector3, hand: Vector3, pole: Vector3) -> Vector3:
	var dir := (hand - sh).normalized()
	var perp := (el - sh) - dir * (el - sh).dot(dir)
	if perp.length() < 0.004:
		perp = pole - dir * pole.dot(dir)
	return -dir.cross(perp.normalized()).normalized()

## Solves an arm from shoulder `sh` to `target`: returns [upper-arm rotation, forearm
## rotation] from rest, in body space.
static func _solve_arm(arm: Dictionary, sh: Vector3, target: Vector3, pole: Vector3) -> Array:
	var a: float = arm["a"]
	var b: float = arm["b"]
	var d := target - sh
	var dist := clampf(d.length(), absf(a - b) + 0.002, a + b - 0.0015)
	var dir := d.normalized() if d.length() > 0.0001 else Vector3(0, -1, 0)
	var hand := sh + dir * dist
	var along := (a * a - b * b + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(a * a - along * along, 0.0))
	var perp := pole - dir * pole.dot(dir)
	perp = perp.normalized() if perp.length() > 0.001 else Vector3.BACK
	var el := sh + dir * along + perp * h
	var hinge := -dir.cross(perp).normalized()
	var gu := _frame(el - sh, hinge) * (arm["f_u"] as Basis).inverse()
	var gf := _frame(hand - el, hinge) * (arm["f_f"] as Basis).inverse()
	return [gu, gf, hand]

# ---------------------------------------------------------------- the bow

## Swaps the bow's fixed string for one that bends to a nocking point, and adds an arrow.
static func _rig_bow(weapon: Node3D, j: Dictionary, s: float) -> Dictionary:
	for n in weapon.get_children():
		if n.has_meta("bowstring"):
			(n as Node3D).visible = false
	var hl: Vector3 = j["hand_l"]
	var tips: Array = j["bow"]
	var top: Vector3 = tips[0] - hl
	var bot: Vector3 = tips[1] - hl
	var look := HeroModels.cloth(Color("f2ead8"), 0.4)
	var segs: Array = []
	for i in 2:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0022 * s
		cm.bottom_radius = 0.0022 * s
		cm.height = 1.0
		cm.radial_segments = 5
		cm.rings = 0
		mi.mesh = cm
		mi.material_override = look
		mi.set_meta("no_bake", true)
		weapon.add_child(mi)
		segs.append(mi)
	var arrow := Node3D.new()
	weapon.add_child(arrow)
	var length := 0.37 * s
	HeroModels.tube(arrow, Vector3.ZERO, Vector3(0, 0, length), 0.0035 * s, 0.0035 * s, HeroModels.cloth(Color("b89a68"), 0.6), 6)
	HeroModels.tube(arrow, Vector3(0, 0, length), Vector3(0, 0, length + 0.035 * s), 0.009 * s, 0.0, HeroModels.metal(HeroModels.STEEL, 0.7), 6)
	for k in 3:
		var a := k * TAU / 3.0
		var fl := HeroModels.blob(arrow, Vector3(cos(a), sin(a), 0) * 0.008 * s + Vector3(0, 0, 0.035 * s), Vector3(0.008, 0.0015, 0.028) * s, HeroModels.cloth(Color("d8d0c0") if k > 0 else HeroModels.HOUSE, 0.8))
		fl.rotation.z = a
	arrow.visible = false
	var bow := {"top": top, "bot": bot, "mid": (top + bot) * 0.5, "segs": segs, "arrow": arrow, "draw": 0.3 * s}
	_string(bow, 0.0, 0.0, 0.0)
	return bow

## Bends the string to the nocking point and places the arrow. pull: 0..1 of a full draw.
static func _string(bow: Dictionary, pull: float, arrow: float, fly: float) -> void:
	var nock: Vector3 = bow["mid"] + Vector3(0, 0, -float(bow["draw"]) * pull)
	var segs: Array = bow["segs"]
	var ends: Array = [bow["top"], bow["bot"]]
	for i in 2:
		var v: Vector3 = nock - ends[i]
		(segs[i] as Node3D).transform = Transform3D(HeroModels._basis_y(v) * Basis.from_scale(Vector3(1, v.length(), 1)), (nock + ends[i]) * 0.5)
	var ar: Node3D = bow["arrow"]
	ar.visible = arrow > 0.5 and fly < 0.97
	ar.position = nock + Vector3(0, 0, fly * 1.8)

# ---------------------------------------------------------------- posing

const KEY_DEFAULTS := {"torso": Vector3.ZERO, "head": Vector3.ZERO, "lunge": 0.0, "drop": 0.0, "step": 0.0,
	"spin": 0.0, "turn": 0.0, "pull": 0.0, "nock": 0.0, "arrow": 0.0, "fly": 0.0, "grip": 0.0, "wings": 0.0}

## Completes a move's keys: anything a key leaves out carries on from the key before it.
static func _fill(keys: Array) -> Array:
	var seen := {}
	for k: Dictionary in keys:
		for name: String in k:
			seen[name] = true
	var out: Array = []
	var last := {}
	for k: Dictionary in keys:
		var full := {}
		for name: String in seen:
			if k.has(name):
				full[name] = k[name]
			elif last.has(name):
				full[name] = last[name]
			elif KEY_DEFAULTS.has(name):
				full[name] = KEY_DEFAULTS[name]
		full["hit"] = k.get("hit", false)
		out.append(full)
		last = full
	return out

## Where a move is at p: the two keys around p and how far between them (eased).
static func _span(keys: Array, p: float) -> Array:
	var n := keys.size()
	if p <= float(keys[0]["p"]):
		return [0, 0, 0.0]
	for i in n - 1:
		var p0: float = keys[i]["p"]
		var p1: float = keys[i + 1]["p"]
		if p <= p1:
			var t := (p - p0) / maxf(p1 - p0, 0.0001)
			var hit: bool = keys[i + 1]["hit"]
			return [i, i + 1, t * t if hit else t * t * (3.0 - 2.0 * t)]
	return [n - 1, n - 1, 0.0]

static func _num(keys: Array, sp: Array, name: String) -> float:
	if not keys[0].has(name):
		return float(KEY_DEFAULTS.get(name, 0.0))
	return lerpf(float(keys[sp[0]][name]), float(keys[sp[1]][name]), float(sp[2]))

static func _vec(keys: Array, sp: Array, name: String) -> Vector3:
	var a: Vector3 = keys[sp[0]][name]
	var b: Vector3 = keys[sp[1]][name]
	return a.lerp(b, float(sp[2]))

## The axis a weapon turns about between keys i and i+1 (so its edge can lead the way).
static func _swing_axis(keys: Array, i: int, name: String) -> Vector3:
	var n := keys.size()
	# The nearest pair of keys, from i onward then backward, whose directions differ.
	for k in range(i, n - 1):
		var c := (keys[k][name] as Vector3).normalized().cross((keys[k + 1][name] as Vector3).normalized())
		if c.length() > 0.05:
			return c.normalized()
	for k in range(mini(i, n - 1) - 1, -1, -1):
		var c := (keys[k][name] as Vector3).normalized().cross((keys[k + 1][name] as Vector3).normalized())
		if c.length() > 0.05:
			return c.normalized()
	return Vector3.RIGHT

## A weapon's frame at this moment: its axis turned smoothly between keys, and its edge
## facing the way the head is travelling.
static func _weapon_frame(keys: Array, sp: Array, name: String) -> Basis:
	var i: int = sp[0]
	var a: Vector3 = (keys[i][name] as Vector3).normalized()
	var b: Vector3 = (keys[sp[1]][name] as Vector3).normalized()
	var t: float = sp[2]
	var axis := _swing_axis(keys, i, name)
	var dir := a
	var ang := a.angle_to(b)
	if ang > 0.001:
		var c := a.cross(b)
		dir = a.rotated(c.normalized(), ang * t) if c.length() > 0.001 else a.lerp(b, t).normalized()
	if keys[0].has("edge") and name == "dir":
		return _frame(dir, _vec(keys, sp, "edge"))
	# Turn the wrist over from the last swing's axis early in this one.
	if i > 0 and i != int(sp[1]):
		var prev := _swing_axis(keys, i - 1, name)
		var f := clampf(t / 0.3, 0.0, 1.0)
		if prev.dot(axis) > -0.95:
			axis = prev.slerp(axis, f).normalized()
		elif f < 0.5:
			axis = prev
	return _frame(dir, axis.cross(dir))

## Poses a hero for this frame. moving: walking or riding. attack: -1 when not attacking,
## else 0..1 through the move. t: time in seconds. phase: per-unit offset so a crowd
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
	var q := {}
	for k: String in pv:
		q[k] = Quaternion.from_euler(pose[k])
	var shift := Vector3.ZERO
	var spin := 0.0
	var flare := 0.0
	var keys: Array = rig["keys"]
	if attack >= 0.0 and not keys.is_empty():
		var first: float = keys[0]["p"]
		var last: float = keys[keys.size() - 1]["p"]
		var wgt := smoothstep(0.0, first, attack) * (1.0 - smoothstep(last, 1.0, attack))
		var sp := _span(keys, attack)
		var s: float = rig["s"]
		var tilt: Basis = rig["tilt"]
		# Body: twist and lean, a step into the blow, a lunge.
		var tv := _vec(keys, sp, "torso") if keys[0].has("torso") else Vector3.ZERO
		if not seated and not q.has("thigh_l"):
			tv.x *= 0.4   # a long robe hangs from the waist: bow, don't topple
		q["torso"] = (q["torso"] as Quaternion).slerp(Quaternion.from_euler(Vector3(deg_to_rad(tv.x), deg_to_rad(tv.y), deg_to_rad(tv.z))), wgt)
		if keys[0].has("head"):
			var hv := _vec(keys, sp, "head")
			q["head"] = (q["head"] as Quaternion).slerp(Quaternion.from_euler(Vector3(deg_to_rad(hv.x), deg_to_rad(hv.y), deg_to_rad(hv.z))), wgt)
		var step := _num(keys, sp, "step") * wgt
		if q.has("thigh_l") and absf(step) > 0.001:
			q["thigh_l"] = Quaternion.from_euler(Vector3(deg_to_rad(-30.0 * step), 0, 0))
			q["shin_l"] = Quaternion.from_euler(Vector3(deg_to_rad(26.0 * step), 0, 0))
			q["thigh_r"] = Quaternion.from_euler(Vector3(deg_to_rad(20.0 * step), 0, 0))
			q["shin_r"] = Quaternion.from_euler(Vector3(deg_to_rad(12.0 * step), 0, 0))
		shift = (Vector3(0, _num(keys, sp, "drop"), _num(keys, sp, "lunge")) + Vector3(0, -0.02 * absf(step), 0)) * s * wgt
		if seated:
			shift.y = maxf(shift.y, 0.0)
		# A turn of the whole body (an archer standing side-on); targets stay where they were.
		var turn := deg_to_rad(_num(keys, sp, "turn")) * wgt
		var unturn := Basis(Vector3.UP, -turn)
		spin = deg_to_rad(_num(keys, sp, "spin")) + turn
		flare = _num(keys, sp, "wings") * wgt
		# Arms: each hand reaches for its target; the weapon turns to its own heading.
		var rt := Basis(q["torso"] as Quaternion)
		var waist: Vector3 = rig["waist"]
		var main: String = rig["main"]
		var hands := {}
		var arm_rot := {}
		var frames := {}
		if keys[0].has("dir"):
			frames["weapon"] = unturn * _weapon_frame(keys, sp, "dir") * (rig["w_rest"] as Basis).inverse()
		if keys[0].has("dir_l") and pv.has("weapon_l"):
			frames["weapon_l"] = unturn * _weapon_frame(keys, sp, "dir_l") * (rig["w_rest_l"] as Basis).inverse()
		for side: String in [main, "r" if main == "l" else "l"]:
			var arm: Dictionary = rig["arm_" + side]
			var sx: float = arm["sx"]
			var sh: Vector3 = waist + rt * (Vector3(arm["sh"]) - waist)
			var target := Vector3.ZERO
			var have := false
			if keys[0].has(side):
				var v := _vec(keys, sp, side)
				target = sh + unturn * (tilt * (Vector3(v.x * sx, v.y, v.z) * s))
				have = true
			if side != main and hands.has(main):
				var grip := _num(keys, sp, "grip")
				var nock := _num(keys, sp, "nock")
				if keys[0].has("grip") and frames.has("weapon"):
					# The off hand holds the haft below (or above) the main hand.
					target = Vector3(hands[main]) + (frames["weapon"] as Basis) * (rig["w_rest"] as Basis).y * grip * s
					have = true
				elif nock > 0.0 and rig.has("bow") and frames.has("weapon"):
					var bow: Dictionary = rig["bow"]
					var at: Vector3 = Vector3(bow["mid"]) + Vector3(0, 0, -float(bow["draw"]) * _num(keys, sp, "pull"))
					var np: Vector3 = Vector3(hands[main]) + (frames["weapon"] as Basis) * at
					target = target.lerp(np, nock) if have else np
					have = true
			if not have:
				continue
			var pole := Vector3(sx, -0.4, -0.6)
			if keys[0].has("pole_" + side):
				var pk := _vec(keys, sp, "pole_" + side)
				pole = unturn * Vector3(pk.x * sx, pk.y, pk.z)
			var sol := _solve_arm(arm, sh, target, pole)
			var gu: Basis = sol[0]
			var gf: Basis = sol[1]
			hands[side] = sol[2]
			arm_rot[side] = gf
			q["uarm_" + side] = (q["uarm_" + side] as Quaternion).slerp((rt.inverse() * gu).get_rotation_quaternion(), wgt)
			q["farm_" + side] = (q["farm_" + side] as Quaternion).slerp((gu.inverse() * gf).get_rotation_quaternion(), wgt)
		for wn: String in frames:
			var side := "l" if wn == "weapon_l" else main
			if arm_rot.has(side):
				q[wn] = (q[wn] as Quaternion).slerp(((arm_rot[side] as Basis).inverse() * (frames[wn] as Basis)).get_rotation_quaternion(), wgt)
		if rig.has("bow"):
			_string(rig["bow"], _num(keys, sp, "pull"), _num(keys, sp, "arrow"), _num(keys, sp, "fly"))
	elif rig.has("bow"):
		_string(rig["bow"], 0.0, 0.0, 0.0)
	for k: String in pv:
		(pv[k] as Node3D).quaternion = q[k]
	var body: Node3D = rig["body"]
	var bob := Vector3.ZERO
	# The mount gallops or stands.
	if rig.has("mount"):
		var m: Dictionary = rig["mount"]
		var legs: Array = m["legs"]
		for i in legs.size():
			var off := 0.0 if i in [0, 3] else PI
			(legs[i] as Node3D).rotation.x = deg_to_rad(sin(tt * 8.0 + off) * 30.0) if moving else 0.0
		var beat := sin(tt * 6.0) * 25.0 if moving else sin(tt * 1.2) * 4.0
		if String(m["kind"]) == "wyvern":
			# Bat wings beat hard on the move and never quite settle.
			beat = sin(tt * 9.0) * 30.0 - 6.0 if moving else sin(tt * 2.2) * 11.0
		beat = lerpf(beat, 34.0, clampf(flare, 0.0, 1.0)) + minf(flare, 0.0) * 30.0
		for wing: Node3D in m["wings"]:
			var side: float = wing.get_meta("side", 1.0)
			wing.rotation.z = side * deg_to_rad(beat)
		bob = Vector3(0, (absf(sin(tt * 8.0)) * 0.02) if moving else 0.0, 0)
	body.position = Vector3(rig["body_rest"]) + bob + shift
	body.rotation.y = spin
	if rig.has("skin"):
		HeroMeshes.follow(root, rig)
	return lift
