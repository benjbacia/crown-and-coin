class_name HeroModels
## Heroes built like pre-rendered late-90s RTS units: smooth, shaded bodies with realistic
## proportions (about seven heads tall), each class with its own size and silhouette, and
## every gear slot drawn on the body so its tier reads at a glance (mood board rules 2 to 8).
##
## A hero is assembled in layers: body and clothes, then the body piece, head piece, extra
## piece and weapon, each chosen by its tier. Iron is dark and plain, Steel bright with the
## house colour, Silver polished with gold trim and the biggest outline. Legendary pieces use
## their own signature colour and glow softly.
## One world unit = one tile; heroes face +Z and hold their weapon in the right hand (+X).

const HOUSE := Color("c8302b")         # the kingdom's house colour: tabards, capes, pennants, sashes
const HOUSE_DARK := Color("7e1a17")
const GOLD := Color("ecb648")
const IRON := Color("5f6168")
const STEEL := Color("a6b0be")
const SILVER := Color("eef2f8")
const LEATHER := Color("5e3d22")
const LEATHER_DARK := Color("3b2615")
const WOOD := Color("7a5430")
const SKINS := [Color("f3cfa6"), Color("e8b98c"), Color("c98f62"), Color("9c6a45"), Color("f6dcc0")]
const HAIRS := [Color("2a1d14"), Color("5b3a1e"), Color("8c5a2b"), Color("c9a25e"), Color("e0c98a"), Color("9a3b1c"), Color("1c1c22"), Color("8a8a8a")]

## Body shape per class: height and width (the Myrmidon is 1.0 wide, the Knight 1.6),
## pose, and how the base clothes look. Trainees reuse their class at a smaller size.
const BUILD := {
	"knight": {"h": 1.04, "w": 1.6, "pose": "planted", "shirt": "6b6f78", "legs": "3a3d44"},
	"myrmidon": {"h": 1.0, "w": 1.0, "pose": "lunge", "shirt": "e8dcc4", "legs": "3b3a46", "ponytail": true},
	"fighter": {"h": 1.03, "w": 1.35, "pose": "axe_across", "shirt": "8a5a32", "legs": "4a3524", "beard": 0.7, "bare_arms": true},
	"brigand": {"h": 1.1, "w": 1.5, "pose": "great_axe", "shirt": "6a4a30", "legs": "3c2c1c", "beard": 0.9, "bare_arms": true},
	"pirate": {"h": 1.0, "w": 1.3, "pose": "swagger", "shirt": "efe6d2", "legs": "2d3550", "beard": 0.5, "bare_arms": true},
	"archer": {"h": 1.0, "w": 1.05, "pose": "bow", "shirt": "4f6b38", "legs": "4a3a2a"},
	"thief": {"h": 0.92, "w": 0.9, "pose": "crouch", "shirt": "3d3f4a", "legs": "2a2b33"},
	"dancer": {"h": 0.96, "w": 0.9, "pose": "dance", "shirt": "f2cf5b", "legs": "f2cf5b", "long_hair": true},
	"mage": {"robed": true, "h": 1.0, "w": 1.05, "pose": "cast", "shirt": "6a4a32", "legs": "3a2a20"},
	"monk": {"robed": true, "h": 1.0, "w": 1.1, "pose": "tome", "shirt": "d8ccb0", "legs": "8a7a60"},
	"shaman": {"robed": true, "h": 1.04, "w": 1.1, "pose": "orb", "shirt": "4a4550", "legs": "2a2630"},
	"cleric": {"robed": true, "h": 0.98, "w": 1.05, "pose": "staff", "shirt": "f4f0e8", "legs": "d8d0c0", "long_hair": true},
	"cavalier": {"h": 1.0, "w": 1.2, "pose": "rider", "shirt": "6b6f78", "legs": "3a3d44", "mount": "horse"},
	"troubadour": {"h": 0.96, "w": 1.0, "pose": "rider", "shirt": "f2ead8", "legs": "c8b898", "mount": "white_horse", "long_hair": true},
	"pegasus_knight": {"h": 0.96, "w": 1.0, "pose": "rider", "shirt": "e8e2d8", "legs": "4a4f63", "mount": "pegasus", "long_hair": true},
	"wyvern_rider": {"h": 1.02, "w": 1.25, "pose": "rider", "shirt": "4a4d55", "legs": "2a2c33", "mount": "wyvern"},
	"monarch": {"h": 1.08, "w": 1.25, "pose": "royal", "shirt": "2f4fb8", "legs": "2a2d44"},
}

static var _mats: Dictionary = {}

## The gothic look (GothicHeroes, GothicForms and friends) is the game's hero look.
## `--classic` on the command line turns it off for the earlier rounded heroes.
static var gothic := true

# ---------------------------------------------------------------- materials

## Cloth and skin: soft, slightly sheened.
static func cloth(c: Color, rough := 0.78) -> StandardMaterial3D:
	var key := "cloth-%s-%s-%s" % [c.to_html(), rough, gothic]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.6
	if gothic:
		GothicHeroes.roughen(m)
	_mats[key] = m
	return m

## Metal by finish: iron is dark and matte, steel bright, silver polished, gold warm.
static func metal(c: Color, shine := 0.5) -> StandardMaterial3D:
	var key := "metal-%s-%s-%s" % [c.to_html(), shine, gothic]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = lerpf(0.45, 0.85, shine)
	m.roughness = lerpf(0.7, 0.12, shine)
	m.metallic_specular = 0.7
	m.rim_enabled = true
	m.rim = 0.2
	if gothic:
		GothicHeroes.roughen(m, true)
	_mats[key] = m
	return m

static func tier_metal(tier: String) -> StandardMaterial3D:
	match tier:
		"iron": return metal(IRON, 0.15)
		"steel": return metal(STEEL, 0.6)
	return metal(SILVER, 0.95)

static func gold() -> StandardMaterial3D:
	return metal(GOLD, 0.85)

static func glow(c: Color, energy := 1.2) -> StandardMaterial3D:
	return Models.glow(c, energy)

# ---------------------------------------------------------------- smooth shapes

## True while a gothic hero's body and gear are being assembled: limbs and large panels
## then come out as the shaped GothicForms meshes. Mounts keep the classic shapes.
static var _shape := false

## An ellipsoid: radii along x, y, z.
static func blob(parent: Node3D, at: Vector3, r: Vector3, look: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = 18 if not gothic else 10
	m.rings = 10 if not gothic else 6
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = look
	mi.position = at
	mi.rotation_degrees = rot
	mi.scale = r
	parent.add_child(mi)
	return mi

## A rounded limb from a to b.
static func limb(parent: Node3D, a: Vector3, b: Vector3, r: float, look: Material) -> MeshInstance3D:
	if gothic and _shape and r >= 0.014:
		return GothicForms.taper(parent, a, b, r, r * 0.8, look)
	var d := b - a
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = d.length() + r * 2.0
	m.radial_segments = 14 if not gothic else 8
	m.rings = 3 if not gothic else 2
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = look
	parent.add_child(mi)
	mi.transform = Transform3D(_basis_y(d), (a + b) * 0.5)
	return mi

## A tapered tube from a (radius ra) to b (radius rb).
static func tube(parent: Node3D, a: Vector3, b: Vector3, ra: float, rb: float, look: Material, segs := 16) -> MeshInstance3D:
	var d := b - a
	var m := CylinderMesh.new()
	m.bottom_radius = ra
	m.top_radius = rb
	m.height = maxf(d.length(), 0.001)
	m.radial_segments = segs if not gothic else mini(segs, 8)
	m.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = look
	parent.add_child(mi)
	mi.transform = Transform3D(_basis_y(d), (a + b) * 0.5)
	return mi

## A thin curved panel (cape, tabard, wing membrane): a flattened ellipsoid.
static func panel(parent: Node3D, at: Vector3, size: Vector3, look: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	if gothic and _shape and size.y >= 0.09:
		return GothicForms.sheet(parent, at, size, look, rot)
	return blob(parent, at, size * 0.5, look, rot)

static func _basis_y(d: Vector3) -> Basis:
	var up := d.normalized() if d.length() > 0.0001 else Vector3.UP
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := ref.cross(up).normalized()
	var z := x.cross(up).normalized()
	return Basis(x, up, z)

## Where a joint goes between a and b, bending toward `bend`, for limbs of lengths l1 and l2.
static func _ik(a: Vector3, b: Vector3, l1: float, l2: float, bend: Vector3) -> Vector3:
	var d := b - a
	var dist := clampf(d.length(), 0.001, l1 + l2 - 0.001)
	var dir := d.normalized()
	var along := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - along * along, 0.0))
	var side := (bend - dir * bend.dot(dir))
	side = side.normalized() if side.length() > 0.0001 else Vector3.FORWARD
	return a + dir * along + side * h

# ---------------------------------------------------------------- the body

## Builds a posed body. Returns its joints, for gear and weapons:
## head, head_r (radius), neck, chest, waist, pelvis, shoulder_l/r, elbow_l/r, hand_l/r,
## hip_l/r, knee_l/r, foot_l/r, s (scale), w (width), lean, up (torso's up), fwd.
static func body(root: Node3D, b: Dictionary, seed_v: int, pose: String) -> Dictionary:
	var s: float = b.get("h", 1.0)
	var w: float = b.get("w", 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var skin_c: Color = SKINS[rng.randi() % SKINS.size()]
	var hair_c: Color = HAIRS[rng.randi() % HAIRS.size()]
	if b.has("skin"):
		skin_c = Color(String(b["skin"]))
	if b.has("hair"):
		hair_c = Color(String(b["hair"]))
	var skin := cloth(skin_c, 0.6)
	var shirt := cloth(Color(String(b.get("shirt", "777777"))))
	var legs := cloth(Color(String(b.get("legs", "444444"))))
	var boots := cloth(LEATHER_DARK, 0.55)
	var wf := sqrt(w) * float(b.get("limb", 1.0))       # limbs thicken more slowly than the torso widens
	var j := {"s": s, "w": w, "skin": skin_c, "hair": hair_c, "rng_beard": rng.randf(), "rng_style": rng.randi() % 3}

	# Hips and legs.
	var pelvis_y := 0.4 * s
	var lean := 0.0
	var foot_l := Vector3(-0.055 * s * wf, 0.03 * s, 0.0)
	var foot_r := Vector3(0.055 * s * wf, 0.03 * s, 0.0)
	match pose:
		"planted":
			foot_l = Vector3(-0.1 * s * wf, 0.03 * s, 0.03)
			foot_r = Vector3(0.1 * s * wf, 0.03 * s, -0.02)
			pelvis_y = 0.38 * s
		"lunge":
			foot_l = Vector3(-0.07 * s, 0.03 * s, -0.2 * s)
			foot_r = Vector3(0.08 * s, 0.03 * s, 0.21 * s)
			pelvis_y = 0.31 * s
			lean = 18.0
		"crouch":
			foot_l = Vector3(-0.08 * s, 0.03 * s, -0.08 * s)
			foot_r = Vector3(0.08 * s, 0.03 * s, 0.1 * s)
			pelvis_y = 0.31 * s
			lean = 22.0
		"great_axe", "axe_across", "swagger":
			foot_l = Vector3(-0.09 * s * wf, 0.03 * s, 0.04)
			foot_r = Vector3(0.09 * s * wf, 0.03 * s, -0.04)
			pelvis_y = 0.385 * s
			lean = 4.0
		"dance":
			foot_l = Vector3(-0.03 * s, 0.03 * s, 0.02)
			foot_r = Vector3(0.1 * s, 0.09 * s, 0.06)
		"bow":
			foot_l = Vector3(-0.07 * s, 0.03 * s, 0.07)
			foot_r = Vector3(0.07 * s, 0.03 * s, -0.06)
		"rider":
			pelvis_y = 0.0   # set by the mount
	j["lean"] = lean
	j["seated"] = pose == "rider"
	var pelvis := Vector3(0, pelvis_y, -0.02 * s if pose in ["lunge", "crouch"] else 0.0)
	var hip_l := pelvis + Vector3(-0.05 * s * w * 0.9, -0.01 * s, 0)
	var hip_r := pelvis + Vector3(0.05 * s * w * 0.9, -0.01 * s, 0)
	var thigh := 0.19 * s
	var shin := 0.19 * s
	if b.get("robed", false):
		# Under a robe only the feet show.
		for f: Vector3 in [foot_l, foot_r]:
			if gothic:
				GothicForms.foot(root, f, s, wf, boots, 0.92)
			else:
				blob(root, f + Vector3(0, 0.0, 0.035 * s), Vector3(0.03 * wf, 0.025, 0.055) * s, boots)
	elif pose != "rider":
		var knee_l := _ik(hip_l, foot_l + Vector3(0, 0.02 * s, 0), thigh, shin, Vector3(-0.2, 0, 1))
		var knee_r := _ik(hip_r, foot_r + Vector3(0, 0.02 * s, 0), thigh, shin, Vector3(0.2, 0, 1))
		_leg(root, hip_l, knee_l, foot_l, s, wf, legs, boots)
		_leg(root, hip_r, knee_r, foot_r, s, wf, legs, boots)
		j["knee_l"] = knee_l
		j["knee_r"] = knee_r
	j["hip_l"] = hip_l
	j["hip_r"] = hip_r
	j["foot_l"] = foot_l
	j["foot_r"] = foot_r
	j["pelvis"] = pelvis

	# The upper body leans forward around the pelvis.
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(lean))
	var up := tilt * Vector3.UP
	var fwd := tilt * Vector3(0, 0, 1)
	j["up"] = up
	j["fwd"] = fwd
	var P := func(v: Vector3) -> Vector3: return pelvis + tilt * v
	var waist: Vector3 = P.call(Vector3(0, 0.08 * s, 0))
	var chest: Vector3 = P.call(Vector3(0, 0.17 * s, 0.004))
	var neck: Vector3 = P.call(Vector3(0, 0.27 * s, 0))
	var head: Vector3 = P.call(Vector3(0, 0.33 * s, 0.006))
	var sh_l: Vector3 = P.call(Vector3(-0.088 * s * w, 0.235 * s, 0))
	var sh_r: Vector3 = P.call(Vector3(0.088 * s * w, 0.235 * s, 0))
	j["waist"] = waist
	j["chest"] = chest
	j["neck"] = neck
	j["head"] = head
	j["head_r"] = 0.05 * s
	j["shoulder_l"] = sh_l
	j["shoulder_r"] = sh_r
	# Torso: pelvis, belly and chest, widened for broad classes.
	if gothic:
		# A shaped trunk: hips, a narrower waist, ribs and a shoulder line.
		GothicForms.torso(root, j, legs, -0.04, 0.04)
		GothicForms.torso(root, j, shirt, 0.03, 0.268)
		tube(root, neck - up * 0.02 * s, neck + up * 0.03 * s, 0.021 * s, 0.019 * s, skin, 12)
	else:
		blob(root, pelvis + Vector3(0, 0.01 * s, 0), Vector3(0.066 * s * w, 0.05 * s, 0.048 * s), legs, Vector3(lean, 0, 0))
		tube(root, pelvis + up * 0.02 * s, chest, 0.058 * s * w, 0.07 * s * w, shirt, 18)
		blob(root, chest, Vector3(0.08 * s * w, 0.07 * s, 0.05 * s * wf), shirt, Vector3(lean, 0, 0))
		limb(root, chest, neck, 0.022 * s, skin)
	# Head: a face, a nose, ears and hair.
	_head(root, j, b, skin, rng)

	# Arms reach for where the pose wants the hands.
	var hand_l: Vector3 = P.call(Vector3(-0.12 * s * w, 0.03 * s, 0.05 * s))
	var hand_r: Vector3 = P.call(Vector3(0.12 * s * w, 0.05 * s, 0.09 * s))
	match pose:
		"planted":
			hand_l = P.call(Vector3(-0.16 * s * w, 0.08 * s, 0.1 * s))
			hand_r = P.call(Vector3(0.14 * s * w, 0.08 * s, 0.12 * s))
		"lunge":
			hand_l = P.call(Vector3(-0.16 * s, 0.06 * s, -0.12 * s))
			hand_r = P.call(Vector3(0.22 * s, 0.14 * s, 0.17 * s))
		"crouch":
			hand_l = P.call(Vector3(-0.12 * s, 0.06 * s, 0.1 * s))
			hand_r = P.call(Vector3(0.14 * s, 0.07 * s, 0.14 * s))
		"axe_across", "great_axe":
			hand_l = P.call(Vector3(-0.07 * s * w, 0.12 * s, 0.11 * s))
			hand_r = P.call(Vector3(0.09 * s * w, 0.04 * s, 0.1 * s))
		"swagger":
			hand_l = P.call(Vector3(-0.1 * s * w, 0.04 * s, 0.03 * s))
			hand_r = P.call(Vector3(0.16 * s * w, 0.12 * s, 0.08 * s))
		"bow":
			hand_l = P.call(Vector3(-0.08 * s, 0.2 * s, 0.24 * s))
			hand_r = P.call(Vector3(0.05 * s, 0.21 * s, 0.03 * s))
		"cast":
			hand_l = P.call(Vector3(-0.12 * s, 0.07 * s, 0.1 * s))
			hand_r = P.call(Vector3(0.17 * s, 0.2 * s, 0.13 * s))
		"tome", "orb":
			hand_l = P.call(Vector3(-0.07 * s, 0.1 * s, 0.13 * s))
			hand_r = P.call(Vector3(0.08 * s, 0.11 * s, 0.13 * s))
		"staff":
			hand_l = P.call(Vector3(-0.1 * s, 0.06 * s, 0.08 * s))
			hand_r = P.call(Vector3(0.13 * s, 0.12 * s, 0.1 * s))
		"dance":
			hand_l = P.call(Vector3(-0.2 * s, 0.14 * s, 0.03 * s))
			hand_r = P.call(Vector3(0.08 * s, 0.47 * s, 0.03 * s))
		"rider":
			hand_l = P.call(Vector3(-0.07 * s, 0.07 * s, 0.14 * s))
			hand_r = P.call(Vector3(0.13 * s * w, 0.08 * s, 0.1 * s))
		"royal":
			hand_l = P.call(Vector3(-0.14 * s * w, 0.06 * s, 0.08 * s))
			hand_r = P.call(Vector3(0.14 * s * w, 0.06 * s, 0.12 * s))
	var bare: bool = b.get("bare_arms", false)
	var sleeve := skin if bare else shirt
	var elbow_l := _ik(sh_l, hand_l, 0.135 * s, 0.125 * s, Vector3(-1, -0.4, -0.6))
	var elbow_r := _ik(sh_r, hand_r, 0.135 * s, 0.125 * s, Vector3(1, -0.4, -0.6))
	if gothic:
		# Arms that narrow from shoulder to wrist, with muscle on bare-armed bruisers, and
		# squared fists in place of ball hands.
		var brawn := 0.14 if bare else 0.05
		for arm: Array in [[sh_l, elbow_l, hand_l, "l"], [sh_r, elbow_r, hand_r, "r"]]:
			GothicForms.arm(root, arm[0], arm[1], arm[2], fwd, 0.0235 * s * wf, sleeve, brawn * 4.0, String(arm[3]))
			GothicForms.hand(root, arm[2], arm[1], 0.0175 * s, skin, String(arm[3]))
	else:
		limb(root, sh_l, elbow_l, 0.026 * s * wf, sleeve)
		limb(root, sh_r, elbow_r, 0.026 * s * wf, sleeve)
		limb(root, elbow_l, hand_l, 0.021 * s * wf, skin if bare else sleeve)
		limb(root, elbow_r, hand_r, 0.021 * s * wf, skin if bare else sleeve)
		blob(root, hand_l, Vector3(0.022, 0.026, 0.022) * s, skin)
		blob(root, hand_r, Vector3(0.022, 0.026, 0.022) * s, skin)
		blob(root, sh_l, Vector3(0.034, 0.03, 0.034) * s * wf, sleeve)
		blob(root, sh_r, Vector3(0.034, 0.03, 0.034) * s * wf, sleeve)
	j["elbow_l"] = elbow_l
	j["elbow_r"] = elbow_r
	j["hand_l"] = hand_l
	j["hand_r"] = hand_r
	return j

static func _leg(root: Node3D, hip: Vector3, knee: Vector3, foot: Vector3, s: float, wf: float, legs: Material, boots: Material) -> void:
	if gothic:
		# A thigh that narrows to the knee, a calf, and a boot with a cuff and a flat sole.
		var ank := foot + Vector3(0, 0.03 * s, 0)
		GothicForms.leg(root, hip, knee, ank, 0.035 * s * wf, legs, "l" if hip.x < 0.0 else "r")
		var cuff := knee.lerp(ank, 0.38)
		tube(root, ank + Vector3(0, -0.012 * s, 0), cuff, 0.021 * s * wf, 0.027 * s * wf, boots, 12)
		tube(root, cuff, cuff + (knee - ank).normalized() * 0.014 * s, 0.03 * s * wf, 0.03 * s * wf, boots, 12)
		GothicForms.foot(root, foot, s, wf, boots)
		return
	limb(root, hip, knee, 0.032 * s * wf, legs)
	var ankle := foot + Vector3(0, 0.03 * s, 0)
	limb(root, knee, ankle, 0.025 * s * wf, legs)
	tube(root, ankle + Vector3(0, -0.02 * s, 0), knee.lerp(ankle, 0.35), 0.03 * s * wf, 0.03 * s * wf, boots)
	blob(root, foot + Vector3(0, 0.0, 0.03 * s), Vector3(0.03 * wf, 0.025, 0.06) * s, boots)

static func _head(root: Node3D, j: Dictionary, b: Dictionary, skin: Material, rng: RandomNumberGenerator) -> void:
	if gothic and b.has("head_fn"):
		# A foe with a head of its own (a bare skull, say).
		var first := root.get_child_count()
		(b["head_fn"] as Callable).call(root, j)
		for i in range(first, root.get_child_count()):
			root.get_child(i).set_meta("bone", "head")
		return
	if gothic:
		GothicFaces.head(root, j, b, skin, String(b.get("face", b.get("cls", ""))))
		return
	var s: float = j["s"]
	var head: Vector3 = j["head"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var hair := cloth(j["hair"], 0.65)
	blob(root, head, Vector3(0.045, 0.056, 0.05) * s, skin).set_meta("head", true)
	blob(root, head + fwd * 0.048 * s + up * -0.005 * s, Vector3(0.009, 0.014, 0.012) * s, skin)   # nose
	for side: float in [-1.0, 1.0]:
		blob(root, head + Vector3(side * 0.045 * s, 0, -0.004), Vector3(0.008, 0.014, 0.01) * s, skin)
		# Eyes: a dark glint under the brow, so faces read at portrait size.
		blob(root, head + fwd * 0.042 * s + up * 0.008 * s + Vector3(side * 0.018 * s, 0, 0), Vector3(0.008, 0.009, 0.005) * s, cloth(Color("1c1820"), 0.3))
		blob(root, head + fwd * 0.043 * s + up * 0.022 * s + Vector3(side * 0.019 * s, 0, 0), Vector3(0.012, 0.003, 0.004) * s, cloth(Color(j["hair"]).darkened(0.2), 0.6))   # brow
	# Hair: a cap over the top and back, cut differently per hero.
	blob(root, head + up * 0.016 * s - fwd * 0.008 * s, Vector3(0.049, 0.048, 0.052) * s, hair)
	var style: int = j["rng_style"]
	if b.get("long_hair", false) or style == 2:
		blob(root, head - fwd * 0.035 * s - up * 0.04 * s, Vector3(0.045, 0.07, 0.025) * s, hair)
	if b.get("ponytail", false):
		limb(root, head - fwd * 0.05 * s + up * 0.02 * s, head - fwd * 0.13 * s - up * 0.07 * s, 0.014 * s, hair)
	blob(root, head + fwd * 0.043 * s - up * 0.024 * s, Vector3(0.012, 0.003, 0.004) * s, cloth(Color(j["skin"]).darkened(0.35), 0.5))   # mouth
	var beard: float = b.get("beard", 0.12)
	if float(j["rng_beard"]) < beard:
		blob(root, head + fwd * 0.026 * s - up * 0.036 * s, Vector3(0.036, 0.03, 0.026) * s, cloth(Color(j["hair"]).darkened(0.15), 0.8))

# ---------------------------------------------------------------- assembling a hero

## A full hero. gear: slot -> gear key (as Hero.gear_slots). weapon: a weapon key or "".
## spec is for GothicFoes, which builds monsters on a hero class's frame: "build" (changes to
## the class's BUILD entry), "head" and "deco" (callables that add a hat or other pieces),
## "arm" (pieces that ride the weapon), "unarmed", "wtype" and "moves" (whose attack to use).
## Every figure is modelled with its weapon on +X. The game faces them down +Z, where +X is
## the left hand, so the finished figure is mirrored to put the weapon in the right one.
static func hero(cls: String, promoted := false, gear: Dictionary = {}, weapon := "", seed_v := 1, spec: Dictionary = {}) -> Node3D:
	var inner := _hero(cls, promoted, gear, weapon, seed_v, spec)
	var outer := Node3D.new()
	outer.add_child(inner)
	# The rigs carry the weapon on the left, so the figure is shown mirrored: sword, lance and
	# bow in the right hand. A tome stays in the left, which leaves the right free to cast.
	var made: Dictionary = inner.get_meta("rig", {})
	if not made.get("tome", false):
		inner.scale = Vector3(-1, 1, 1)
	for k: StringName in inner.get_meta_list():
		outer.set_meta(k, inner.get_meta(k))
	outer.set_meta("inner", inner)
	return outer

static func _hero(cls: String, promoted: bool, gear: Dictionary, weapon: String, seed_v: int, spec: Dictionary) -> Node3D:
	if spec.is_empty() and HeroMeshes.has(cls):
		# A sculpted model stands in for the assembled one.
		var wt: String = Defs.WEAPONS.get(weapon, {}).get("type", "")
		if wt == "":
			var wl: Array = Defs.HERO_CLASSES.get(cls, {}).get("weapons", [])
			wt = String(wl[0]) if not wl.is_empty() else ""
		return HeroMeshes.build(cls, weapon, wt, gear, promoted)
	var root := Node3D.new()
	var base_cls: String = cls
	var trainee := ""
	if cls != "monarch" and Defs.HERO_CLASSES.has(cls) and Defs.HERO_CLASSES[cls].has("trainee"):
		trainee = cls
		base_cls = Defs.HERO_CLASSES[cls]["trainee"]
	var b: Dictionary = BUILD.get(base_cls, BUILD["myrmidon"]).duplicate()
	if trainee != "":
		b["h"] = float(b["h"]) * 0.9
		b["w"] = float(b["w"]) * 0.82
		if base_cls == "knight":
			b["pose"] = "staff"   # a recruit holds the lance upright, not braced
	if gothic and base_cls == "pirate":
		# A bruiser: barrel chest, thick arms and a full beard.
		b["h"] = float(b["h"]) * 1.07
		b["w"] = float(b["w"]) * 1.22
		b["beard"] = 1.0
	b["cls"] = base_cls
	b.merge(spec.get("build", {}) as Dictionary, true)
	var pose: String = b["pose"]
	var fams := Defs.class_gear(cls) if cls != "monarch" else {}
	var g := {}
	for slot: String in fams:
		g[slot] = gear.get(slot, "iron_" + String(fams[slot]))
	if not spec.is_empty():
		for slot: String in gear:
			g[slot] = gear[slot]
	var body_root := Node3D.new()
	root.add_child(body_root)
	var mount: String = b.get("mount", "")
	var saddle := Vector3.ZERO
	_shape = gothic
	if mount != "":
		saddle = _mount(root, mount, String(g.get("extra", "")), promoted, base_cls)
	var j := body(body_root, b, seed_v, pose)
	if mount != "":
		_seat(body_root, j, saddle, b)
	# Layers, back to front: body piece, head piece, extra, weapon.
	var ctx := {"cls": base_cls, "promoted": promoted, "trainee": trainee != "", "pose": pose}
	if cls == "monarch":
		_royal(body_root, j)
	if String(g.get("body", "")) != "":
		_body_piece(body_root, j, String(g["body"]), ctx)
	var layers := {}
	if g.has("head") or spec.has("head"):
		var h0 := body_root.get_child_count()
		if spec.has("head"):
			(spec["head"] as Callable).call(body_root, j)
		elif String(g["head"]) != "":
			_head_piece(body_root, j, String(g["head"]), ctx)
			if gothic:
				GothicGarb.head_after(body_root, j, String(g["head"]), base_cls)
		layers["head"] = [h0, body_root.get_child_count()]
		if gothic:
			GothicFaces.tuck(body_root, layers["head"], float(j["s"]))
	if String(g.get("extra", "")) != "" and mount == "":
		var e0 := body_root.get_child_count()
		_extra_piece(body_root, j, String(g["extra"]), ctx)
		if gothic:
			GothicGarb.extra_after(body_root, j, String(g["extra"]), base_cls)
		layers["extra"] = [e0, body_root.get_child_count()]
		layers["extra_fam"] = String(Defs.GEAR.get(String(g["extra"]), {}).get("family", ""))
	if gothic:
		GothicForms.flatten_trunk(body_root, j, [[0, body_root.get_child_count()]])
	if spec.has("deco"):
		(spec["deco"] as Callable).call(body_root, j)
	var w0 := body_root.get_child_count()
	if not spec.get("unarmed", false):
		_weapon(body_root, j, cls, weapon, ctx)
	if spec.has("arm"):
		(spec["arm"] as Callable).call(body_root, j)
	layers["weapon"] = [w0, body_root.get_child_count()]
	if gothic and base_cls == "pirate":
		# A second axe in the off hand.
		var j2 := j.duplicate()
		j2["hand_r"] = j["hand_l"]
		var ctx2 := ctx.duplicate()
		ctx2["off_hand"] = true
		_weapon(body_root, j2, cls, weapon, ctx2)
		layers["weapon_l"] = [int(layers["weapon"][1]), body_root.get_child_count()]
		j["w_dir_l"] = j2["w_dir"]
		j["w_edge_l"] = j2["w_edge"]
	if promoted:
		_promoted(body_root, j, ctx)
	var wtype: String = Defs.WEAPONS.get(weapon, {}).get("type", "")
	if cls == "monarch":
		wtype = "sword"
	elif wtype == "":
		var ws: Array = Defs.HERO_CLASSES.get(cls, {}).get("weapons", [])
		wtype = String(ws[0]) if not ws.is_empty() else ""
	wtype = String(spec.get("wtype", wtype))
	_shape = false
	HeroRig.build(root, body_root, j, layers, mount, wtype, String(spec.get("moves", base_cls)))
	bake_scales(root)
	return root

static var _baked: Dictionary = {}

## Folds each mesh's scale and squash into its vertices, so ink outlines (which grow along
## the normals in the mesh's own space) come out the same thickness on a tiny eye as on a
## horse's flank. Without this a blob scaled to 5 cm wide gets a line 5% as thick.
static func bake_scales(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var b := mi.transform.basis
		var sc := b.get_scale()
		# In the gothic look everything but faces and lights is cut in flat planes.
		var cut := gothic and not mi.has_meta("face") and not (mi.material_override is StandardMaterial3D and (mi.material_override as StandardMaterial3D).emission_enabled)
		if not mi.has_meta("no_bake") and mi.mesh is PrimitiveMesh and (cut or absf(sc.x - 1.0) > 0.001 or absf(sc.y - 1.0) > 0.001 or absf(sc.z - 1.0) > 0.001):
			mi.mesh = _baked_mesh(mi.mesh as PrimitiveMesh, b, cut)
			mi.transform = Transform3D(Basis(), mi.transform.origin)
	for c in n.get_children():
		bake_scales(c)

static func _baked_mesh(pm: PrimitiveMesh, b: Basis, flat := false) -> ArrayMesh:
	var key := "%s|%s|%s|%s" % [pm.get_class(), _mesh_params(pm), b, flat]
	if _baked.has(key):
		return _baked[key]
	var arr: Array = pm.get_mesh_arrays()
	var nb := b.inverse().transposed()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in verts.size():
		verts[i] = b * verts[i]
	for i in norms.size():
		norms[i] = (nb * norms[i]).normalized()
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TANGENT] = null
	if b.determinant() < 0.0 and arr[Mesh.ARRAY_INDEX] != null:
		# A mirrored basis turns the triangles inside out: flip their winding back.
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in range(0, idx.size() - 2, 3):
			var t := idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = t
		arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if flat:
		am = _faceted(am)
	_baked[key] = am
	return am

## The same mesh with every triangle its own flat plane.
static func _faceted(src: ArrayMesh) -> ArrayMesh:
	var arr := src.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs := PackedVector2Array()
	if arr[Mesh.ARRAY_TEX_UV] != null:
		uvs = arr[Mesh.ARRAY_TEX_UV]
	var idx := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		idx = arr[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var n := idx.size() if not idx.is_empty() else verts.size()
	for i in range(0, n - 2, 3):
		var tri: Array[int] = []
		for k in 3:
			tri.append(idx[i + k] if not idx.is_empty() else i + k)
		if (verts[tri[1]] - verts[tri[0]]).cross(verts[tri[2]] - verts[tri[0]]).length_squared() < 1e-16:
			continue
		for v: int in tri:
			if not uvs.is_empty():
				st.set_uv(uvs[v])
			st.add_vertex(verts[v])
	st.generate_normals()
	return st.commit()

static func _mesh_params(pm: PrimitiveMesh) -> String:
	if pm is SphereMesh:
		var sm := pm as SphereMesh
		return "%s,%s,%s,%s" % [sm.radius, sm.height, sm.radial_segments, sm.rings]
	if pm is CylinderMesh:
		var cm := pm as CylinderMesh
		return "%s,%s,%s,%s" % [cm.top_radius, cm.bottom_radius, cm.height, cm.radial_segments]
	if pm is CapsuleMesh:
		var ca := pm as CapsuleMesh
		return "%s,%s,%s" % [ca.radius, ca.height, ca.radial_segments]
	return str(pm.get_instance_id())

## Moves the rider onto the saddle: legs astride, body upright.
static func _seat(body_root: Node3D, j: Dictionary, saddle: Vector3, b: Dictionary) -> void:
	var s: float = j["s"]
	var w: float = j["w"]
	var wf := sqrt(w)
	body_root.position = saddle
	var pelvis: Vector3 = j["pelvis"]
	var legs := cloth(Color(String(b.get("legs", "444444"))))
	var boots := cloth(LEATHER_DARK, 0.55)
	for side: float in [-1.0, 1.0]:
		var hip := pelvis + Vector3(side * 0.05 * s * w, -0.01 * s, 0)
		var knee := Vector3(side * 0.14 * s, -0.08 * s, 0.1 * s)
		var foot := Vector3(side * 0.13 * s, -0.26 * s, 0.03 * s)
		_leg(body_root, hip, knee, foot, s, wf, legs, boots)
		j["knee_l" if side < 0 else "knee_r"] = knee
		j["foot_l" if side < 0 else "foot_r"] = foot

# ---------------------------------------------------------------- gear: body pieces

static func _tier(item: String) -> String:
	return String(Defs.GEAR.get(item, {}).get("tier", "iron"))

static func _legend_color(item: String) -> Color:
	return Color(String(Defs.LEGENDARY_GEAR.get(item, {}).get("color", "c8302b")))

## The house colour, or a legendary piece's own colour in its place.
static func _house(item: String) -> Color:
	return _legend_color(item) if Defs.LEGENDARY_GEAR.has(item) else HOUSE

static func _bold(mi: MeshInstance3D) -> MeshInstance3D:
	mi.set_meta("outline_bold", true)
	return mi

static func _body_piece(r: Node3D, j: Dictionary, item: String, ctx: Dictionary) -> void:
	var fam: String = Defs.GEAR.get(item, {}).get("family", "garb")
	var tier := _tier(item)
	var legend := tier == "legendary"
	var t := "silver" if legend else tier
	var cls: String = ctx["cls"]
	var s: float = j["s"]
	var w: float = j["w"]
	var chest: Vector3 = j["chest"]
	var waist: Vector3 = j["waist"]
	var pelvis: Vector3 = j["pelvis"]
	var lean: float = j["lean"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var house := _house(item)
	if gothic and GothicHeroes.body_piece(r, j, item, cls):
		return
	match fam:
		"armor":
			var m := tier_metal(t) if not legend else metal(_legend_color(item).lightened(0.15), 0.9)
			blob(r, chest + fwd * 0.004, Vector3(0.088 * w, 0.078, 0.06 * sqrt(w)) * s, m, Vector3(lean, 0, 0))
			tube(r, pelvis + up * 0.03 * s, chest, 0.066 * s * w, 0.08 * s * w, m, 18)
			tube(r, pelvis + up * 0.03 * s, pelvis - up * 0.06 * s, 0.075 * s * w, 0.09 * s * w, m)   # faulds
			var pr := 0.05 if t == "iron" else (0.058 if t == "steel" else 0.068)
			if ctx["promoted"] and cls == "knight":
				pr *= 1.25
			for side: float in [-1.0, 1.0]:
				var sh: Vector3 = j["shoulder_l" if side < 0 else "shoulder_r"]
				blob(r, sh + up * 0.012 * s, Vector3(pr * 1.1, pr * 0.75, pr) * s * sqrt(w), m, Vector3(0, 0, side * -18))
				if t != "iron":
					blob(r, sh + up * -0.012 * s + Vector3(side * 0.012 * s, 0, 0), Vector3(pr * 1.0, pr * 0.55, pr * 0.95) * s * sqrt(w), m, Vector3(0, 0, side * -28))
				if t == "silver":
					tube(r, sh + up * 0.03 * s, sh + up * 0.036 * s, pr * s * sqrt(w) * 1.05, pr * s * sqrt(w) * 0.9, gold())
				# Arm plates.
				var el: Vector3 = j["elbow_l" if side < 0 else "elbow_r"]
				var hd: Vector3 = j["hand_l" if side < 0 else "hand_r"]
				limb(r, sh.lerp(el, 0.3), el, 0.031 * s * sqrt(w), m)
				tube(r, el.lerp(hd, 0.25), el.lerp(hd, 0.85), 0.03 * s * sqrt(w), 0.026 * s * sqrt(w), m)
				if j.has("knee_l"):
					var kn: Vector3 = j["knee_l" if side < 0 else "knee_r"]
					var hp: Vector3 = j["hip_l" if side < 0 else "hip_r"]
					var ft: Vector3 = j["foot_l" if side < 0 else "foot_r"]
					limb(r, hp.lerp(kn, 0.25), kn, 0.036 * s * sqrt(w), m)
					tube(r, kn, kn.lerp(ft, 0.75), 0.033 * s * sqrt(w), 0.03 * s * sqrt(w), m)
					blob(r, kn, Vector3(0.03, 0.03, 0.032) * s * sqrt(w), m)
			if t == "iron":
				for i in 5:   # rivets
					var a := -0.6 + i * 0.3
					blob(r, chest + fwd * 0.058 * s * sqrt(w) + Vector3(a * 0.07 * s * w, -0.04 * s, 0), Vector3(0.006, 0.006, 0.006) * s, metal(Color("3a3c42"), 0.2))
			else:
				# A tabard in the house colour, front and back.
				panel(r, waist + fwd * 0.052 * s * sqrt(w) - up * 0.03 * s, Vector3(0.07 * w, 0.2, 0.012) * s, cloth(house), Vector3(lean, 0, 0))
				panel(r, waist - fwd * 0.05 * s * sqrt(w) - up * 0.03 * s, Vector3(0.07 * w, 0.2, 0.012) * s, cloth(house), Vector3(lean, 0, 0))
			if t == "silver":
				tube(r, waist - up * 0.05 * s, waist - up * 0.035 * s, 0.07 * s * w, 0.07 * s * w, gold())
				blob(r, chest + fwd * 0.06 * s * sqrt(w) + up * 0.02 * s, Vector3(0.018, 0.018, 0.008) * s, gold())
				_cape(r, j, house, 1.0)
			if legend:
				blob(r, chest + fwd * 0.062 * s * sqrt(w), Vector3(0.014, 0.014, 0.006) * s, glow(house.lightened(0.4), 1.4))
		"garb":
			_garb(r, j, item, t, cls, legend, house)
		"robe":
			_robe(r, j, item, t, cls, legend, house)

static func _cape(r: Node3D, j: Dictionary, c: Color, length := 1.0, width := 1.0, lining := Color(0, 0, 0, 0)) -> void:
	j["caped"] = true
	var s: float = j["s"]
	var w: float = j["w"]
	var chest: Vector3 = j["chest"]
	var fwd: Vector3 = j["fwd"]
	var neck: Vector3 = j["neck"]
	var top := neck - fwd * 0.05 * s * sqrt(w)
	var hang := 0.34 * s * length
	var bottom := Vector3(top.x, maxf(0.03, top.y - hang), top.z - 0.06 * s)
	var mid := (top + bottom) * 0.5 - fwd * 0.012 * s
	var ang := rad_to_deg(atan2(bottom.z - top.z, top.y - bottom.y))
	panel(r, mid, Vector3(0.2 * w * s * width, hang, 0.016 * s), cloth(c, 0.85), Vector3(-ang, 0, 0))
	if lining.a > 0.0:
		# A coloured lining that shows at the edges and from behind the shoulders.
		panel(r, mid + fwd * 0.006 * s, Vector3(0.19 * w * s * width, hang * 0.97, 0.014 * s), cloth(lining, 0.7), Vector3(-ang, 0, 0))
	tube(r, top + Vector3(-0.07 * s * w, 0, 0), top + Vector3(0.07 * s * w, 0, 0), 0.01 * s, 0.01 * s, gold())

## A shoulder guard: a rounded plate over the shoulder, optionally gold-edged.
static func _pauldron(r: Node3D, j: Dictionary, side: float, m: Material, size := 1.0, trim := false) -> void:
	var s: float = j["s"]
	var sw := sqrt(float(j["w"]))
	var sh: Vector3 = j["shoulder_l" if side < 0 else "shoulder_r"]
	var up: Vector3 = j["up"]
	if gothic:
		GothicForms.pauldron(r, sh + up * 0.004 * s, up, j["fwd"], side, 0.04 * s * sw * size, 0.04 * s * sw * size, m, 2, gold() if trim else null)
		return
	var r0 := Vector3(0.05, 0.034, 0.048) * s * sw * size
	blob(r, sh + up * 0.014 * s + Vector3(side * 0.008 * s, 0, 0), r0, m, Vector3(0, 0, side * -22))
	blob(r, sh - up * 0.008 * s + Vector3(side * 0.016 * s, 0, 0), r0 * Vector3(0.9, 0.7, 0.95), m, Vector3(0, 0, side * -32))
	if trim:
		_bold(tube(r, sh + up * 0.03 * s + Vector3(side * 0.006 * s, 0, 0), sh + up * 0.036 * s + Vector3(side * 0.006 * s, 0, 0), r0.x * 0.95, r0.x * 0.85, gold()))

static func _garb(r: Node3D, j: Dictionary, item: String, t: String, cls: String, legend: bool, house: Color) -> void:
	var s: float = j["s"]
	var w: float = j["w"]
	var chest: Vector3 = j["chest"]
	var waist: Vector3 = j["waist"]
	var pelvis: Vector3 = j["pelvis"]
	var lean: float = j["lean"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var sw := sqrt(w)
	var base := {"fighter": ["6b4628", "7a5232", "8a9098"], "brigand": ["6a5038", "5c4430", "4a3826"], "pirate": ["d8ccb4", "8a3a2a", "2a2f4a"],
		"archer": ["6a5638", "4f6b38", "33522a"], "thief": ["6a5a46", "3c3a54", "2e2a46"], "dancer": ["d8c8a0", "f2cf5b", "f6e4a8"],
		"myrmidon": ["b8a07a", "e4dccb", "2a3768"]}
	var cols: Array = base.get(cls, ["6b5a44", "7a6a50", "8a7a60"])
	var ti := 0 if t == "iron" else (1 if t == "steel" else 2)
	var c := Color(String(cols[ti]))
	if legend:
		c = _legend_color(item)
	var m := cloth(c, 0.82)
	match cls:
		"brigand":
			# Iron: a leather harness on a bare chest. Steel: a pelt over the shoulders and a
			# house loincloth. Silver: a great wolf-pelt cloak, gold torc and arm rings.
			var leather := cloth(LEATHER, 0.8)
			tube(r, waist - up * 0.06 * s, waist + up * 0.02 * s, 0.065 * s * w, 0.062 * s * w, leather)
			if ti == 0:
				limb(r, j["shoulder_l"] + up * 0.005 * s, waist + Vector3(0.05 * s * w, -0.02 * s, 0.03 * s), 0.011 * s, cloth(LEATHER_DARK, 0.7))
				blob(r, chest + fwd * 0.05 * s * sw, Vector3(0.014, 0.014, 0.006) * s, metal(IRON, 0.2))
			else:
				var fur := cloth(Color("8a6a46") if ti == 1 else Color("b8b2a8"), 0.95)
				if gothic:
					GothicForms.mantle(r, j, fur, 0.08 + 0.012 * ti, 1.1, 1.8)
				else:
					blob(r, j["neck"] - up * 0.02 * s, Vector3(0.11 * w, 0.05 + 0.012 * ti, 0.075) * s, fur, Vector3(lean, 0, 0))
				for side: float in [-1.0, 1.0]:
					if not gothic:
						blob(r, j["shoulder_l" if side < 0 else "shoulder_r"] + up * 0.008 * s, Vector3(0.056 + 0.01 * ti, 0.04, 0.054) * s * sw, fur)
				panel(r, waist + fwd * 0.05 * s * sw - up * 0.07 * s, Vector3(0.06, 0.16, 0.01) * s, cloth(house), Vector3(lean, 0, 0))
				if ti >= 2 or legend:
					_cape(r, j, Color("a8a298") if not legend else c, 0.95, 1.35, Color("6a5a48"))
					_bold(tube(r, j["neck"] - up * 0.005 * s, j["neck"] + up * 0.012 * s, 0.036 * s, 0.036 * s, gold()))
					for side: float in [-1.0, 1.0]:
						var el: Vector3 = j["elbow_l" if side < 0 else "elbow_r"]
						var sh: Vector3 = j["shoulder_l" if side < 0 else "shoulder_r"]
						tube(r, sh.lerp(el, 0.55), sh.lerp(el, 0.7), 0.03 * s * sw, 0.03 * s * sw, gold())
		"dancer":
			# Costume: a skirt that layers up by tier.
			var skirt := cloth(Color(["c8b48a", "e85a8a", "fff0c8"][ti]) if not legend else c, 0.7)
			tube(r, pelvis + up * 0.03 * s, pelvis - up * (0.2 + 0.03 * ti) * s, 0.06 * s, (0.13 + 0.02 * ti) * s, skirt, 20)
			if ti >= 1:
				tube(r, pelvis + up * 0.03 * s, pelvis - up * 0.12 * s, 0.065 * s, 0.11 * s, cloth(house), 20)
				panel(r, waist, Vector3(0.14, 0.025, 0.11) * s, cloth(house), Vector3(0, 0, 12))
			if ti >= 2 or legend:
				tube(r, pelvis - up * 0.17 * s, pelvis - up * 0.18 * s, 0.14 * s, 0.14 * s, gold(), 20)
				for i in 3:
					blob(r, chest + fwd * 0.05 * s + Vector3((i - 1) * 0.025 * s, -0.03 * s, 0), Vector3(0.008, 0.008, 0.006) * s, glow(Color("7fe0ff"), 0.8))
			if gothic:
				GothicForms.torso(r, j, m, 0.11, 0.235, 0.004)
			else:
				blob(r, chest, Vector3(0.082 * w, 0.06, 0.055) * s, m, Vector3(lean, 0, 0))
		_:
			# Tunic, vest or jerkin over the shirt.
			if gothic:
				# Cut to the body: no sleeves, an open collar.
				GothicForms.torso(r, j, m, 0.02, 0.263, 0.005)
			else:
				blob(r, chest + fwd * 0.003, Vector3(0.084 * w, 0.074, 0.054 * sw) * s, m, Vector3(lean, 0, 0))
				tube(r, pelvis + up * 0.03 * s, chest, 0.062 * s * w, 0.074 * s * w, m, 18)
			if cls == "pirate" and ti == 0:
				panel(r, chest + fwd * 0.055 * s, Vector3(0.03, 0.09, 0.01) * s, cloth(Color("b89a7a")), Vector3(lean, 0, 0))   # torn shirt opening
			if cls == "fighter" and ti >= 1:
				for i in 6:   # studs, or mail rings on Silver
					var a := -0.5 + (i % 3) * 0.5
					blob(r, chest + fwd * 0.058 * s * sw + Vector3(a * 0.06 * s * w, (0.01 - 0.04 * (i / 3)) * s, 0), Vector3(0.007, 0.007, 0.006) * s, metal(STEEL, 0.6))
			# Skirt of the tunic, longer at Silver (a long coat or cloak).
			var length := 0.1 if ti == 0 else (0.14 if ti == 1 else 0.3)
			if cls in ["archer", "thief"]:
				length = 0.12 if ti == 0 else (0.2 if ti == 1 else 0.33)
			tube(r, waist - up * 0.02 * s, pelvis - up * length * s, 0.064 * s * w, (0.08 + 0.05 * length) * s * w, m, 18)
			# Sash or belt in the house colour from Steel up.
			var sash := cloth(house) if ti >= 1 else cloth(LEATHER_DARK, 0.6)
			tube(r, waist - up * 0.045 * s, waist - up * 0.02 * s, 0.067 * s * w, 0.066 * s * w, sash)
			if ti >= 1 and cls in ["myrmidon", "pirate", "fighter"]:
				panel(r, pelvis + Vector3(0.06 * s * w, -0.03 * s, 0.03 * s), Vector3(0.025, 0.12, 0.012) * s, sash, Vector3(0, 0, 10))
			if ti >= 2 or legend:
				tube(r, pelvis - up * length * s, pelvis - up * (length - 0.012) * s, (0.08 + 0.05 * length) * s * w, (0.08 + 0.05 * length) * s * w, gold(), 18)
				blob(r, waist + fwd * 0.05 * s * sw - up * 0.03 * s, Vector3(0.012, 0.012, 0.006) * s, gold())
			if cls in ["archer", "thief"] and ti >= 1:
				# A cloak, house-lined for Thieves, house-coloured for Archers; long and gold-edged at Silver.
				var lin := Color(0, 0, 0, 0)
				if ti >= 2:
					lin = house if cls == "thief" else Color("2a3a1e")
				_cape(r, j, house if cls == "archer" else Color("2a2838"), 0.8 if ti == 1 else 1.05, 1.0 if ti == 1 else 1.2, lin)
			if cls == "myrmidon":
				# Steel: one lacquered guard on the off-hand shoulder. Silver: a long indigo
				# coat with guards on both shoulders, gold-edged.
				if ti >= 1:
					_pauldron(r, j, -1.0, cloth(house, 0.4), 0.9, ti >= 2)
				if ti >= 2:
					_pauldron(r, j, 1.0, cloth(house, 0.4), 0.8, true)
			if cls == "fighter":
				if ti >= 1:
					_pauldron(r, j, -1.0, tier_metal(t), 1.0, ti >= 2)
				if ti >= 2:
					_pauldron(r, j, 1.0, tier_metal(t), 1.0, true)
					if gothic:
						GothicForms.mantle(r, j, cloth(Color("8a6a46"), 0.95), 0.045, 0.9, 1.5)
					else:
						blob(r, j["neck"] - up * 0.02 * s, Vector3(0.09 * w, 0.035, 0.065) * s, cloth(Color("8a6a46"), 0.95))   # fur collar
			if cls == "archer" and ti >= 2:
				_pauldron(r, j, -1.0, cloth(LEATHER, 0.6), 0.85, true)
			if cls == "thief" and ti >= 2:
				# A long scarf in the house colour, trailing from the neck.
				var nk: Vector3 = j["neck"]
				tube(r, nk - up * 0.012 * s, nk + up * 0.02 * s, 0.047 * s, 0.042 * s, cloth(house))
				var e0 := nk + fwd * 0.035 * s + Vector3(0.02 * s, -0.01 * s, 0)
				var e1 := e0 + fwd * 0.02 * s - up * 0.09 * s + Vector3(0.03 * s, 0, 0)
				var e2 := e1 - up * 0.08 * s + Vector3(0.05 * s, 0, -0.04 * s)
				limb(r, e0, e1, 0.02 * s, cloth(house))
				limb(r, e1, e2, 0.018 * s, cloth(house))
				limb(r, e2, e2 + Vector3(0.07 * s, -0.03 * s, -0.06 * s), 0.015 * s, cloth(house))
				_bold(blob(r, e0, Vector3(0.012, 0.012, 0.008) * s, gold()))
			if cls == "pirate" and ti >= 2:
				for i in 3:
					blob(r, chest + fwd * 0.058 * s + Vector3(0.02 * s, (0.02 - i * 0.035) * s, 0), Vector3(0.007, 0.007, 0.005) * s, gold())
	if legend:
		blob(r, chest + fwd * 0.062 * s * sw, Vector3(0.012, 0.012, 0.006) * s, glow(house.lightened(0.4), 1.4))
	# Myrmidon and Archer Silver pieces barely differ from Steel at game size: ink them heavier.
	if (ti >= 2 or legend) and cls in ["myrmidon", "archer"]:
		for c2 in r.get_children():
			if c2 is MeshInstance3D and (c2 as MeshInstance3D).material_override == m:
				_bold(c2)

static func _robe(r: Node3D, j: Dictionary, item: String, t: String, cls: String, legend: bool, house: Color) -> void:
	var s: float = j["s"]
	var w: float = j["w"]
	var chest: Vector3 = j["chest"]
	var waist: Vector3 = j["waist"]
	var pelvis: Vector3 = j["pelvis"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var cols := {"mage": ["7a5a3a", "2f5cc8", "6a2a9a"], "monk": ["b0a07c", "e8e2d4", "f0ead8"], "shaman": ["6a6670", "2e2838", "15121c"],
		"cleric": ["a8a090", "ece6da", "f2eee4"], "troubadour": ["8a6a4a", "e2dac8", "f2ecdc"]}
	var cl: Array = cols.get(cls, ["7a5a3a", "2f5cc8", "6a2a9a"])
	var ti := 0 if t == "iron" else (1 if t == "steel" else 2)
	var c := Color(String(cl[ti]))
	if legend:
		c = _legend_color(item)
	var m := cloth(c, 0.85)
	var hem_y := (pelvis.y - 0.16 * s) if j.get("seated", false) else 0.02 * s
	var hem := Vector3(pelvis.x, hem_y, pelvis.z + 0.01)
	var flare := (0.13 + 0.02 * ti) * s * sqrt(w)
	blob(r, chest + fwd * 0.003, Vector3(0.082 * w, 0.074, 0.055) * s, m)
	tube(r, waist, chest, 0.066 * s * w, 0.075 * s * w, m, 20)
	var knee_y := lerpf(waist.y, hem.y, 0.55)
	var knee_c := Vector3(waist.x, knee_y, waist.z + 0.01)
	tube(r, waist, knee_c, 0.07 * s * w, 0.095 * s * sqrt(w), m, 22)
	tube(r, knee_c, hem, 0.095 * s * sqrt(w), flare, m, 22)
	# Wide sleeves over the arms.
	for side: float in [-1.0, 1.0]:
		var sh: Vector3 = j["shoulder_l" if side < 0 else "shoulder_r"]
		var el: Vector3 = j["elbow_l" if side < 0 else "elbow_r"]
		var hd: Vector3 = j["hand_l" if side < 0 else "hand_r"]
		limb(r, sh, el, 0.03 * s * sqrt(w), m)
		tube(r, el, el.lerp(hd, 0.8), 0.03 * s, 0.045 * s, m, 14)
	if ti == 0:
		tube(r, waist - up * 0.03 * s, waist - up * 0.012 * s, 0.07 * s * w, 0.07 * s * w, cloth(Color("b8a070"), 0.9))   # rope belt
		limb(r, waist + Vector3(0.03 * s, -0.03 * s, 0.06 * s), waist + Vector3(0.035 * s, -0.12 * s, 0.065 * s), 0.006 * s, cloth(Color("b8a070"), 0.9))
	else:
		# A mantle or stole in the house colour.
		if cls in ["cleric", "monk"]:
			for side: float in [-1.0, 1.0]:
				panel(r, chest + fwd * 0.05 * s + Vector3(side * 0.03 * s, -0.08 * s, 0), Vector3(0.026, 0.26, 0.012) * s, cloth(house))
		else:
			blob(r, j["neck"] - up * 0.035 * s, Vector3(0.1 * w, 0.04, 0.07) * s, cloth(house, 0.8))
	if ti >= 2 or legend:
		tube(r, hem + up * 0.006 * s, hem + up * 0.02 * s, flare * 1.01, flare * 0.97, gold(), 22)
		if cls in ["mage", "troubadour", "shaman"]:
			tube(r, j["neck"] - up * 0.02 * s, j["neck"] + up * 0.03 * s, 0.045 * s, 0.06 * s, m)   # high collar
			_cape(r, j, house if cls != "shaman" else Color("2a0f3a"), 1.0)
		if cls in ["cleric", "monk"]:
			# A cope: a house-coloured cloak with a gold edge and clasp, and a mantle over
			# the shoulders so it reads from the front too.
			_cape(r, j, house, 1.0, 1.15, GOLD)
			blob(r, j["neck"] - up * 0.04 * s, Vector3(0.112 * w, 0.048, 0.08) * s, cloth(house, 0.75))
			_bold(tube(r, j["neck"] - up * 0.075 * s, j["neck"] - up * 0.062 * s, 0.108 * s * w, 0.1 * s * w, gold(), 24))
			_bold(blob(r, j["neck"] + fwd * 0.04 * s - up * 0.02 * s, Vector3(0.018, 0.018, 0.008) * s, gold()))
		if cls == "cleric":
			panel(r, hem - fwd * 0.1 * s + up * 0.01 * s, Vector3(0.14, 0.02, 0.2) * s, m)   # train
		if cls == "shaman":
			for i in 3:
				blob(r, chest + fwd * 0.056 * s + Vector3((i - 1) * 0.03 * s, -0.06 * s, 0), Vector3(0.008, 0.008, 0.004) * s, glow(GOLD, 0.6))
	if legend and item == "starweave_robe":
		for i in 9:
			var a := i * 2.3
			var hgt := 0.1 + fmod(i * 0.37, 0.5) * 0.6
			var p := chest.lerp(hem, hgt)
			blob(r, p + Vector3(cos(a), 0, sin(a)) * (0.07 * s + hgt * 0.06 * s), Vector3(0.006, 0.006, 0.006) * s, glow(GOLD, 1.6))
	if cls == "shaman" and ti >= 1:
		for i in 2:
			blob(r, waist + fwd * 0.07 * s + Vector3((i - 0.5) * 0.04 * s, -0.04 * s, 0), Vector3(0.01, 0.014, 0.006) * s, cloth(house))

# ---------------------------------------------------------------- gear: head pieces

static func _head_piece(r: Node3D, j: Dictionary, item: String, ctx: Dictionary) -> void:
	var fam: String = Defs.GEAR.get(item, {}).get("family", "hood")
	var tier := _tier(item)
	var legend := tier == "legendary"
	var t := "silver" if legend else tier
	var ti := 0 if t == "iron" else (1 if t == "steel" else 2)
	var cls: String = ctx["cls"]
	var s: float = j["s"]
	var head: Vector3 = j["head"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var house := _house(item)
	var hr := 0.05 * s
	if gothic and GothicHeroes.head_piece(r, j, item, cls):
		return
	if fam == "helm":
		var m := tier_metal(t) if not legend else metal(_legend_color(item), 0.9)
		match cls:
			"brigand":
				# Horned helm: small horns, big curled horns, gold-capped horns.
				blob(r, head + up * 0.02 * s, Vector3(0.054, 0.04, 0.056) * s, metal(IRON.lightened(0.1 * ti), 0.3))
				var hl := 0.05 + 0.025 * ti
				for side: float in [-1.0, 1.0]:
					var base := head + up * 0.035 * s + Vector3(side * 0.045 * s, 0, 0)
					var mid := base + Vector3(side * hl * 0.6 * s, hl * 0.5 * s, 0.01)
					var tip := mid + Vector3(side * hl * 0.15 * s, hl * 0.6 * s, (0.02 + 0.01 * ti) * s)
					tube(r, base, mid, 0.014 * s, 0.011 * s, cloth(Color("e8dcc0"), 0.5))
					tube(r, mid, tip, 0.011 * s, 0.002 * s, cloth(Color("e8dcc0"), 0.5))
					if ti >= 2 or legend:
						blob(r, tip, Vector3(0.008, 0.012, 0.008) * s, gold())
			"fighter":
				# Bare head, steel cap, crested half-helm.
				if ti >= 1:
					blob(r, head + up * 0.022 * s, Vector3(0.053, 0.04, 0.055) * s, m)
				if ti >= 2 or legend:
					tube(r, head + up * 0.02 * s, head + up * 0.05 * s - fwd * 0.01, 0.052 * s, 0.03 * s, m)
					panel(r, head + up * 0.07 * s, Vector3(0.012, 0.035, 0.08) * s, cloth(house))
			"pegasus_knight":
				if ti == 0:
					tube(r, head + up * 0.015 * s, head + up * 0.03 * s, 0.052 * s, 0.051 * s, cloth(house))
				else:
					blob(r, head + up * 0.025 * s, Vector3(0.054, 0.038, 0.056) * s, m)
					for side: float in [-1.0, 1.0]:
						var wm := m if ti == 1 else gold()
						panel(r, head + up * 0.035 * s + Vector3(side * 0.055 * s, 0.015 * s, -0.01 * s), Vector3(0.008, 0.035 + 0.012 * ti, 0.05) * s, wm, Vector3(-20, side * 10, side * -25))
			_:
				# Dome, visored helm, plumed helm (Knight, Cavalier, Wyvern Rider, General...).
				var horned := cls == "wyvern_rider"
				if ti == 0:
					blob(r, head + up * 0.02 * s, Vector3(0.055, 0.044, 0.057) * s, m)
					tube(r, head + up * 0.002 * s, head + up * 0.01 * s, 0.058 * s, 0.057 * s, m)
				else:
					tube(r, head - up * 0.04 * s, head + up * 0.035 * s, 0.056 * s, 0.054 * s, m)
					blob(r, head + up * 0.035 * s, Vector3(0.054, 0.03, 0.054) * s, m)
					if cls != "cavalier" or ti >= 1:
						# The visor: a dark slit across the face.
						blob(r, head + fwd * 0.053 * s + up * 0.005 * s, Vector3(0.035, 0.006, 0.006) * s, cloth(Color("101014"), 0.4))
					if ti == 1:
						panel(r, head + up * 0.07 * s - fwd * 0.01 * s, Vector3(0.01, 0.03, 0.07) * s, cloth(house))   # crest
				if ti >= 2 or legend:
					tube(r, head + up * 0.012 * s, head + up * 0.026 * s, 0.058 * s, 0.058 * s, gold())
					var plume_c := Color("d82e2a") if not legend else _legend_color(item).lightened(0.1)
					if item == "lionmane_helm":
						# A golden mane spilling down the back.
						for i in 5:
							blob(r, head - fwd * (0.035 + i * 0.008) * s + up * (0.04 - i * 0.025) * s + Vector3((i % 2 - 0.5) * 0.02 * s, 0, 0), Vector3(0.04, 0.03, 0.025) * s, cloth(Color("e0a830"), 0.9))
					else:
						var pb := head + up * 0.06 * s
						tube(r, pb, pb + up * 0.06 * s - fwd * 0.03 * s, 0.014 * s, 0.024 * s, cloth(plume_c, 0.9))
						blob(r, pb + up * 0.07 * s - fwd * 0.05 * s, Vector3(0.022, 0.03, 0.05) * s, cloth(plume_c, 0.9), Vector3(-30, 0, 0))
				if horned:
					var hl := 0.04 + 0.015 * ti
					for side: float in [-1.0, 1.0]:
						var base := head + up * 0.04 * s + Vector3(side * 0.04 * s, 0, -0.01)
						tube(r, base, base + Vector3(side * 0.02 * s, hl * s, -0.03 * s), 0.011 * s, 0.002 * s, gold() if ti >= 2 else cloth(Color("d8ccb0"), 0.5))
		if legend:
			blob(r, head + fwd * 0.05 * s + up * 0.03 * s, Vector3(0.01, 0.01, 0.005) * s, glow(_legend_color(item).lightened(0.3), 1.5))
		return
	# Hoods, hats, headbands, bandanas, circlets and veils.
	var c_house := cloth(house)
	match cls:
		"mage":
			var hat := cloth(Color(["6a4a32", "2f5cc8", "6a2a9a"][ti]) if not legend else _legend_color(item), 0.8)
			if ti == 0:
				blob(r, head + up * 0.035 * s, Vector3(0.05, 0.03, 0.052) * s, hat)
			else:
				var hh := (0.16 if ti == 1 else 0.22) * s
				var bend := -fwd * (0.02 if ti == 1 else 0.04) * s
				tube(r, head + up * 0.025 * s, head + up * 0.025 * s + up * hh + bend, 0.055 * s, 0.004 * s, hat, 20)
				tube(r, head + up * 0.02 * s, head + up * 0.03 * s, 0.09 * s, 0.085 * s, hat, 24)
				if ti >= 2:
					tube(r, head + up * 0.035 * s, head + up * 0.05 * s, 0.05 * s, 0.047 * s, gold())
					blob(r, head + up * 0.045 * s + fwd * 0.05 * s, Vector3(0.012, 0.012, 0.008) * s, glow(Color("6fe0ff"), 1.0))
		"myrmidon":
			# Headband: a short strip, a long trailing band, a gold-clasped band with long tails.
			tube(r, head + up * 0.018 * s, head + up * 0.03 * s, 0.051 * s, 0.05 * s, c_house if ti >= 1 else cloth(Color("d8ccb0")))
			var tail := 0.04 + 0.06 * ti
			for k in 2:
				limb(r, head - fwd * 0.05 * s + up * 0.025 * s, head - fwd * (0.06 + tail) * s + up * (0.01 - 0.03 * k) * s + Vector3((k - 0.5) * 0.02 * s, 0, 0), 0.007 * s, c_house if ti >= 1 else cloth(Color("d8ccb0")))
			if ti >= 2 or legend:
				_bold(blob(r, head - fwd * 0.05 * s + up * 0.025 * s, Vector3(0.012, 0.012, 0.008) * s, gold()))
		"pirate":
			if ti < 2:
				if gothic:
					# A bandana tied flat to the skull, not a ball on top of it.
					GothicForms.loft(r, Transform3D(Basis(Vector3.RIGHT, up, fwd), head), [[0.012 * s, 0.054 * s, 0.056 * s], [0.034 * s, 0.05 * s, 0.053 * s], [0.05 * s, 0.036 * s, 0.04 * s], [0.057 * s, 0.014 * s, 0.016 * s]], cloth(Color("d63a3a") if ti == 0 else house), 14)
				else:
					blob(r, head + up * 0.025 * s, Vector3(0.053, 0.035, 0.055) * s, cloth(Color("d63a3a") if ti == 0 else house))
				if ti == 1:
					for k in 2:
						limb(r, head - fwd * 0.05 * s + up * 0.01 * s, head - fwd * 0.1 * s - up * (0.03 + 0.02 * k) * s, 0.008 * s, c_house)
			else:
				var tri := cloth(Color("1f1c22") if not legend else _legend_color(item), 0.75)
				tube(r, head + up * 0.03 * s, head + up * 0.075 * s, 0.054 * s, 0.045 * s, tri, 3)
				tube(r, head + up * 0.025 * s, head + up * 0.035 * s, 0.1 * s, 0.1 * s, tri, 3)
				tube(r, head + up * 0.035 * s, head + up * 0.039 * s, 0.1 * s, 0.1 * s, gold(), 3)
		"thief":
			if ti == 0:
				tube(r, j["neck"] - up * 0.01 * s, j["neck"] + up * 0.03 * s, 0.04 * s, 0.035 * s, cloth(Color("4a4438")))   # scarf
			else:
				_hood(r, j, cloth(Color("2d2f3a") if not legend else _legend_color(item)), 1.0)
				blob(r, head + fwd * 0.04 * s - up * 0.015 * s, Vector3(0.042, 0.02, 0.02) * s, cloth(Color("15161c")))   # mask
				if ti >= 2 or legend:
					blob(r, head + Vector3(0.05 * s, -0.02 * s, 0), Vector3(0.008, 0.008, 0.008) * s, gold())
		"dancer", "troubadour":
			if ti == 0:
				tube(r, head + up * 0.025 * s, head + up * 0.035 * s, 0.051 * s, 0.05 * s, c_house)   # ribbon
				blob(r, head + up * 0.03 * s + Vector3(0.045 * s, 0, 0), Vector3(0.015, 0.012, 0.01) * s, c_house)
			else:
				var cm := metal(SILVER, 0.9) if ti == 1 else gold()
				tube(r, head + up * 0.028 * s, head + up * 0.04 * s, 0.052 * s, 0.051 * s, cm)
				if cls == "dancer" and ti == 1:
					for i in 5:
						blob(r, head + up * 0.045 * s + fwd * 0.035 * s + Vector3((i - 2) * 0.018 * s, 0, 0), Vector3(0.006, 0.006, 0.006) * s, glow(Color("ff7aa8"), 0.6))
				if ti >= 2 or legend:
					blob(r, head + up * 0.04 * s + fwd * 0.05 * s, Vector3(0.01, 0.012, 0.006) * s, glow(Color("ff4f6a") if not legend else _legend_color(item), 1.0))
					if cls == "dancer":
						panel(r, head - fwd * 0.03 * s - up * 0.02 * s, Vector3(0.11, 0.14, 0.01) * s, cloth(Color(1, 0.95, 0.9, 0.55)), Vector3(10, 0, 0))   # veil
		"cleric":
			if ti == 1:
				_hood(r, j, cloth(Color("f6f2ea")), 0.9)
			elif ti >= 2:
				var mitre := cloth(Color("fbf8f0") if not legend else _legend_color(item))
				tube(r, head + up * 0.02 * s, head + up * 0.14 * s, 0.05 * s, 0.03 * s, mitre, 16)
				tube(r, head + up * 0.02 * s, head + up * 0.035 * s, 0.052 * s, 0.05 * s, gold())
				panel(r, head + up * 0.08 * s + fwd * 0.045 * s, Vector3(0.012, 0.09, 0.005) * s, gold())
		"monk":
			if ti == 0:
				blob(r, j["neck"] - fwd * 0.04 * s, Vector3(0.06, 0.03, 0.04) * s, cloth(Color("c8b894")))   # hood down
			else:
				_hood(r, j, cloth(Color("f2eee4") if not legend else _legend_color(item)), 1.0)
				tube(r, head + up * 0.0 * s + fwd * 0.03 * s, head + up * 0.008 * s + fwd * 0.03 * s, 0.03 * s, 0.03 * s, c_house)
				if ti >= 2 or legend:
					tube(r, head + up * 0.04 * s, head + up * 0.05 * s, 0.056 * s, 0.055 * s, gold())
		"shaman":
			var hc := cloth(Color(["6a6670", "2e2838", "15121c"][ti]) if not legend else _legend_color(item))
			_hood(r, j, hc, 1.0 + 0.6 * ti)
			blob(r, head + fwd * 0.044 * s + up * 0.008 * s + Vector3(0.017 * s, 0, 0), Vector3(0.008, 0.006, 0.004) * s, glow(Color("b066ff"), 1.6))
			blob(r, head + fwd * 0.044 * s + up * 0.008 * s - Vector3(0.017 * s, 0, 0), Vector3(0.008, 0.006, 0.004) * s, glow(Color("b066ff"), 1.6))
			if ti >= 2 or legend:
				tube(r, head + up * 0.05 * s, head + up * 0.062 * s, 0.054 * s, 0.05 * s, gold())
				tube(r, head + up * 0.06 * s + Vector3(0.02 * s, 0, 0), head + up * 0.17 * s + Vector3(0.04 * s, 0, -0.03 * s), 0.02 * s, 0.002 * s, hc)
		_:
			# Archer hood: plain cowl, hood with a feather, gold clasp and a long feather.
			var hood_c := cloth(Color(["5a4a32", "3f5a2a", "2f4a22"][ti]) if not legend else _legend_color(item))
			if item == "owlsight_hood":
				hood_c = cloth(Color("a5713c"))
			_hood(r, j, hood_c, 1.0)
			if item == "owlsight_hood":
				for side: float in [-1.0, 1.0]:
					tube(r, head + up * 0.05 * s + Vector3(side * 0.035 * s, 0, 0), head + up * 0.09 * s + Vector3(side * 0.05 * s, 0, -0.01), 0.014 * s, 0.002 * s, hood_c)
			if ti >= 1:
				var fl := 0.07 if ti == 1 else 0.12
				var f0 := head + up * 0.04 * s + Vector3(0.04 * s, 0, -0.02 * s)
				var fm := limb(r, f0, f0 + up * fl * s - fwd * 0.04 * s + Vector3(0.02 * s, 0, 0), 0.008 * s, cloth(house if ti == 1 else Color("f2ead8")))
				if ti >= 2:
					_bold(fm)
			if ti >= 2 or legend:
				_bold(blob(r, j["neck"] + fwd * 0.04 * s, Vector3(0.014, 0.014, 0.008) * s, gold()))

## A hood over the head and shoulders; height stretches the point (Shamans get tall hoods).
static func _hood(r: Node3D, j: Dictionary, m: Material, height := 1.0) -> void:
	if gothic:
		GothicGarb.hood(r, j, m, height)
		return
	var s: float = j["s"]
	var head: Vector3 = j["head"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	blob(r, head + up * 0.012 * s - fwd * 0.012 * s, Vector3(0.06, 0.062, 0.062) * s, m)
	tube(r, head + up * 0.03 * s - fwd * 0.02 * s, head + up * (0.03 + 0.06 * height) * s - fwd * (0.04 + 0.02 * height) * s, 0.04 * s, 0.003 * s, m)
	blob(r, j["neck"] - up * 0.015 * s, Vector3(0.075, 0.03, 0.06) * s, m)

# ---------------------------------------------------------------- gear: extra pieces

static func _extra_piece(r: Node3D, j: Dictionary, item: String, ctx: Dictionary) -> void:
	var fam: String = Defs.GEAR.get(item, {}).get("family", "")
	var tier := _tier(item)
	var legend := tier == "legendary"
	var t := "silver" if legend else tier
	var ti := 0 if t == "iron" else (1 if t == "steel" else 2)
	var s: float = j["s"]
	var w: float = j["w"]
	var up: Vector3 = j["up"]
	var fwd: Vector3 = j["fwd"]
	var house := _house(item)
	if gothic and GothicHeroes.extra_piece(r, j, item, String(ctx["cls"])):
		return
	match fam:
		"shield":
			# Board, kite, tower; held on the left arm, facing out.
			var at: Vector3 = j["hand_l"] + Vector3(-0.04 * s, 0.03 * s, 0.03 * s)
			var holder := Node3D.new()
			holder.position = at
			holder.rotation_degrees = Vector3(0, -40, 0)
			r.add_child(holder)
			var sw := sqrt(w)
			match ti:
				0:
					panel(holder, Vector3.ZERO, Vector3(0.2, 0.22, 0.025) * s * sw, cloth(WOOD, 0.85))
					for k in 2:
						panel(holder, Vector3(0, (k - 0.5) * 0.11 * s * sw, 0.012 * s), Vector3(0.2, 0.02, 0.01) * s * sw, metal(IRON, 0.2))
				1:
					var kite := blob(holder, Vector3(0, -0.02 * s, 0), Vector3(0.11, 0.17, 0.016) * s * sw, metal(STEEL, 0.6))
					kite.rotation_degrees = Vector3.ZERO
					blob(holder, Vector3(0, -0.02 * s, 0.006 * s), Vector3(0.095, 0.15, 0.014) * s * sw, cloth(house))
				_:
					var face := cloth(house) if not legend else cloth(_legend_color(item))
					panel(holder, Vector3(0, 0.0, 0), Vector3(0.24, 0.36, 0.03) * s * sw, gold())
					panel(holder, Vector3(0, 0.0, 0.006 * s), Vector3(0.21, 0.33, 0.028) * s * sw, face)
					blob(holder, Vector3(0, 0.02 * s, 0.022 * s), Vector3(0.035, 0.035, 0.02) * s * sw, gold())
					if item == "hearthward_aegis":
						for i in 8:
							var a := i * TAU / 8.0
							limb(holder, Vector3(0, 0.02 * s, 0.024 * s), Vector3(cos(a) * 0.07, 0.02 + sin(a) * 0.07, 0.024) * s * sw, 0.005 * s, gold())
						blob(holder, Vector3(0, 0.02 * s, 0.03 * s), Vector3(0.02, 0.02, 0.01) * s, glow(Color("ffb040"), 1.4))
		"quiver":
			var back: Vector3 = j["chest"] - fwd * 0.07 * s + Vector3(-0.03 * s, 0.01 * s, 0)
			var tip := back + up * 0.16 * s + Vector3(0.04 * s, 0, -0.02 * s)
			var qc := cloth(LEATHER, 0.7) if not legend else cloth(_legend_color(item))
			var q := tube(r, back - up * 0.06 * s, tip, 0.028 * s, 0.032 * s, qc)
			var n_arrows := 3 if ti == 0 else 7
			for i in n_arrows:
				var off := Vector3(((i % 3) - 1) * 0.014 * s, 0, ((i / 3) - 1) * 0.012 * s)
				limb(r, tip + off, tip + off + up * 0.06 * s + Vector3(0.01 * s, 0, 0), 0.0035 * s, cloth(Color("d8ccb0")))
				blob(r, tip + off + up * 0.06 * s, Vector3(0.008, 0.016, 0.004) * s, cloth(house if ti >= 2 else Color("f2ead8")))
			if ti >= 2 or legend:
				_bold(q)
				for k in 2:
					var p := (back - up * 0.06 * s).lerp(tip, 0.2 + 0.55 * k)
					_bold(tube(r, p, p + up * 0.012 * s, 0.031 * s, 0.031 * s, gold()))
		"scarves":
			var col := cloth(house, 0.6) if not legend else cloth(_legend_color(item), 0.6)
			var length := (0.12 + 0.1 * ti) * s
			for side: float in [-1.0, 1.0]:
				var hd: Vector3 = j["hand_l" if side < 0 else "hand_r"]
				var a := hd
				var b := hd + Vector3(side * 0.06 * s, -length, -0.04 * s)
				limb(r, a, a.lerp(b, 0.5) + Vector3(side * 0.03 * s, 0, 0), 0.01 * s, col)
				limb(r, a.lerp(b, 0.5) + Vector3(side * 0.03 * s, 0, 0), b, 0.009 * s, col)
				if ti >= 2 or legend:
					blob(r, b, Vector3(0.014, 0.008, 0.01) * s, gold())

# ---------------------------------------------------------------- weapons

static func _weapon(r: Node3D, j: Dictionary, cls: String, weapon: String, ctx: Dictionary) -> void:
	if gothic and GothicHeroes.weapon(r, j, cls, weapon):
		return
	var s: float = j["s"]
	var hand: Vector3 = j["hand_r"]
	var d: Dictionary = Defs.WEAPONS.get(weapon, {})
	var wtype: String = d.get("type", "")
	if cls == "monarch":
		wtype = "sword"
	elif wtype == "":
		var ws: Array = Defs.HERO_CLASSES.get(cls, {}).get("weapons", [])
		wtype = String(ws[0]) if not ws.is_empty() else ""
	var tier: String = d.get("tier", "iron")
	if cls == "monarch":
		tier = "silver"
	var legend := tier == "legendary"
	var t := tier
	if t == "keen":
		t = "steel"
	if legend:
		t = "silver"
	var pose: String = ctx.get("pose", "")
	var c_cls: String = ctx["cls"]
	match wtype:
		"lance":
			var heavy := 1.25 if c_cls == "wyvern_rider" else 1.0
			var slim := 0.8 if c_cls == "pegasus_knight" else 1.0
			var dir := Vector3(0.05, 0.95, 0.3).normalized() if c_cls != "knight" else Vector3(0.12, 1.0, 0.25).normalized()
			if c_cls in ["cavalier", "wyvern_rider", "pegasus_knight"]:
				dir = Vector3(0.05, 0.45, 1.0).normalized()
			var butt := hand - dir * 0.2 * s
			var tip := hand + dir * 0.68 * s * heavy
			j["w_dir"] = dir
			if gothic:
				GothicArms.lance(r, hand, dir, s, t, heavy, slim, c_cls in ["cavalier", "wyvern_rider", "pegasus_knight"])
				return
			var shaft := cloth(WOOD, 0.6) if t == "iron" else (cloth(Color("4a3a2a"), 0.5) if t == "steel" else cloth(HOUSE, 0.5))
			tube(r, butt, tip, 0.014 * s * heavy * slim, 0.011 * s * heavy * slim, shaft)
			tube(r, tip, tip + dir * 0.13 * s, 0.022 * s * heavy, 0.0, metal(STEEL if t != "iron" else IRON, 0.7 if t != "iron" else 0.2), 12)
			if t != "iron":
				# Hand guard (vamplate) and a pennant.
				tube(r, hand + dir * 0.05 * s, hand + dir * 0.13 * s, 0.045 * s * heavy, 0.012 * s, metal(STEEL if t == "steel" else GOLD, 0.8))
				var pen := tip - dir * 0.1 * s
				var pen_c := cloth(HOUSE if t == "steel" else Color("f6f0e0"))
				var side := _side(dir)
				var flat := Basis(side, dir, side.cross(dir).normalized())
				var pm := blob(r, Vector3.ZERO, Vector3.ONE, pen_c)
				pm.transform = Transform3D(flat * Basis.from_scale(Vector3(0.06, 0.03, 0.004) * s), pen + side * 0.06 * s)
				if t == "silver":
					for k in 2:   # swallowtail
						var tail := blob(r, Vector3.ZERO, Vector3.ONE, cloth(HOUSE))
						tail.transform = Transform3D(flat * Basis(Vector3.BACK, (k - 0.5) * 0.5) * Basis.from_scale(Vector3(0.045, 0.012, 0.004) * s), pen + side * 0.13 * s + dir * (k - 0.5) * 0.03 * s)
					for k in 3:
						tube(r, butt.lerp(tip, 0.3 + 0.2 * k), butt.lerp(tip, 0.32 + 0.2 * k), 0.016 * s, 0.016 * s, gold())
		"sword":
			var curved := c_cls in ["myrmidon"]
			var dir := Vector3(0.65, 0.35, 0.4).normalized() if pose == "lunge" or c_cls == "myrmidon" else Vector3(0.1, 0.6, 0.8).normalized()
			if c_cls == "monarch":
				dir = Vector3(0.05, 0.98, 0.1).normalized()
			var blade_len := 0.32 * s if c_cls != "thief" else 0.2 * s
			j["w_dir"] = dir
			j["w_edge"] = _basis_y(dir).z
			if gothic:
				GothicArms.sword(r, hand, dir, _basis_y(dir).z, s, t, "sabre" if curved else ("dagger" if c_cls == "thief" else "arming"))
				return
			var bc := metal(STEEL if t != "iron" else IRON.lightened(0.2), 0.75 if t != "iron" else 0.35)
			if t == "silver":
				bc = metal(SILVER, 1.0)
			var p0 := hand + dir * 0.02 * s
			var p1 := p0 + dir * blade_len * 0.5 + (Vector3(0, 0.02 * s, 0) if curved else Vector3.ZERO)
			var p2 := p0 + dir * blade_len + (Vector3(-0.01, 0.05 * s, 0) if curved else Vector3.ZERO)
			var bl := blob(r, (p0 + p1) * 0.5, Vector3(0.009, blade_len * 0.26, 0.022 * (0.7 if curved else 1.0)) * Vector3(s, 1, s), bc)
			bl.transform = Transform3D(_basis_y(p1 - p0) * Basis.from_scale(Vector3(0.007 * s, blade_len * 0.27, 0.02 * s)), (p0 + p1) * 0.5)
			var bl2 := blob(r, (p1 + p2) * 0.5, Vector3.ONE, bc)
			bl2.transform = Transform3D(_basis_y(p2 - p1) * Basis.from_scale(Vector3(0.008 * s, blade_len * 0.27, 0.017 * s)), (p1 + p2) * 0.5)
			var guard_c := cloth(LEATHER, 0.5) if t == "iron" else (metal(STEEL, 0.6) if t == "steel" else gold())
			if t != "iron" or not curved:
				tube(r, hand - _side(dir) * 0.035 * s, hand + _side(dir) * 0.035 * s, 0.008 * s, 0.008 * s, guard_c)
			if gothic:
				GothicGarb.sword_detail(r, hand, dir, p0, p2, s, t, guard_c)
			if t == "silver" and c_cls == "myrmidon":
				_bold(limb(r, hand - dir * 0.03 * s, hand - dir * 0.03 * s + Vector3(0, -0.07 * s, 0), 0.006 * s, cloth(HOUSE)))   # tassel
				_bold(bl)
				_bold(bl2)
		"axe":
			var size := 1.0
			if c_cls == "brigand":
				size = 1.35
			elif c_cls == "pirate":
				size = 0.8 if not gothic else 0.72
			var dir := Vector3(-0.55, 0.75, 0.3).normalized() if pose in ["axe_across", "great_axe"] else Vector3(0.1, 0.9, 0.35).normalized()
			if c_cls == "pirate":
				dir = Vector3(0.3, 0.9, 0.3).normalized()
			if ctx.get("off_hand", false):
				dir.x = -dir.x
			if gothic:
				j["w_dir"] = dir
				j["w_edge"] = _side(dir)
				GothicArms.axe(r, hand, dir, _side(dir), s, t, size * (1.25 if c_cls == "pirate" else 1.0), c_cls == "brigand" or t == "silver" and c_cls != "pirate")
				return
			var butt := hand - dir * 0.12 * s * size
			var top := hand + dir * 0.4 * s * size
			tube(r, butt, top, 0.011 * s * size, 0.011 * s * size, cloth(WOOD, 0.6))
			var head_c := metal(IRON, 0.25) if t == "iron" else (metal(STEEL, 0.7) if t == "steel" else metal(SILVER, 1.0))
			var bw := (0.045 if t == "iron" else (0.055 if t == "steel" else 0.065)) * s * size
			if gothic and c_cls == "pirate":
				bw *= 1.2   # short hafts, heavy heads: boarding axes
			var side := _side(dir)
			j["w_dir"] = dir
			j["w_edge"] = side
			var flat := Basis(side, dir, side.cross(dir).normalized())
			var blade := blob(r, Vector3.ZERO, Vector3.ONE, head_c)
			blade.transform = Transform3D(flat * Basis.from_scale(Vector3(bw * 0.9, bw * 1.1, 0.009 * s)), top - dir * 0.05 * s + side * bw * 0.8)
			if t == "silver" or c_cls == "brigand":
				var b2 := blob(r, Vector3.ZERO, Vector3.ONE, head_c)   # double-bit
				b2.transform = Transform3D(flat * Basis.from_scale(Vector3(bw * 0.75, bw * 0.95, 0.009 * s)), top - dir * 0.05 * s - side * bw * 0.65)
			if t == "silver":
				for k in 2:
					tube(r, butt.lerp(top, 0.4 + 0.3 * k), butt.lerp(top, 0.43 + 0.3 * k), 0.014 * s, 0.014 * s, gold())
			if gothic:
				GothicGarb.axe_detail(r, hand, dir, butt, top, side, bw, s * size, t, head_c)
		"bow":
			var hl: Vector3 = j["hand_l"]
			var length := (0.5 if t == "iron" else (0.6 if t == "steel" else 0.72)) * s
			var aim := Vector3(0, 0, 1)
			if gothic:
				j["w_dir"] = Vector3.UP
				j["w_edge"] = aim
				j["bow"] = GothicArms.bow(r, hl, s, t)
				return
			var top := hl + Vector3(0, length * 0.5, -0.02)
			var bot := hl + Vector3(0, -length * 0.5, -0.02)
			var wood := cloth(WOOD.lightened(0.1), 0.55) if t != "silver" else cloth(Color("3a2a1a"), 0.4)
			var segs := 6
			var prev := bot
			for i in range(1, segs + 1):
				var f := float(i) / segs
				var curve := sin(f * PI) * 0.07 * s
				if t != "iron":
					curve -= sin(f * TAU) * 0.0 + (0.025 * s if f < 0.12 or f > 0.88 else 0.0)
				var p := bot.lerp(top, f) + aim * curve
				var lm := limb(r, prev, p, 0.009 * s, wood)
				if t == "silver" and c_cls == "archer":
					_bold(lm)
				prev = p
			limb(r, bot, top, 0.002 * s, cloth(Color("f2ead8"), 0.4)).set_meta("bowstring", true)
			j["w_dir"] = Vector3.UP
			j["w_edge"] = aim
			j["bow"] = [top, bot]
			if gothic:
				GothicGarb.bow_detail(r, hl, top, bot, s, t)
			if t != "iron":
				tube(r, hl - Vector3(0, 0.025 * s, 0), hl + Vector3(0, 0.025 * s, 0), 0.013 * s, 0.013 * s, cloth(HOUSE if t == "steel" else LEATHER_DARK))
			if t == "silver":
				_bold(blob(r, top, Vector3(0.01, 0.016, 0.01) * s, gold()))
				_bold(blob(r, bot, Vector3(0.01, 0.016, 0.01) * s, gold()))
		"anima", "light", "dark":
			# A tome in the off hand, and magic in the casting hand that grows with the tier.
			var hl: Vector3 = j["hand_l"]
			var book := Node3D.new()
			book.position = hl + Vector3(0, 0.02 * s, 0.02 * s)
			book.rotation_degrees = Vector3(-40, 15, 0)
			r.add_child(book)
			var cover := {"anima": "8a2a1a", "light": "e8d8a0", "dark": "2a1a3a"}
			panel(book, Vector3.ZERO, Vector3(0.07, 0.09, 0.02) * s, cloth(Color(String(cover[wtype])), 0.6))
			panel(book, Vector3(0, 0, 0.004), Vector3(0.062, 0.084, 0.018) * s, cloth(Color("f2ead8")))
			var col := {"anima": Color("ff7a2a"), "light": Color("fff2a0"), "dark": Color("b066ff")}
			var gc: Color = col[wtype]
			var at: Vector3 = j["hand_r"] + Vector3(0, 0.045 * s, 0.02 * s)
			if c_cls in ["monk", "shaman"]:
				at = (j["hand_l"] + j["hand_r"]) * 0.5 + Vector3(0, 0.08 * s, 0.04 * s)
			var size := (0.025 if t == "iron" else (0.04 if t == "steel" else 0.05)) * s
			if legend:
				size = 0.058 * s
			if wtype == "anima":
				blob(r, at, Vector3(size, size * 1.4, size), glow(gc, 1.8))
				blob(r, at + Vector3(0, size * 0.5, 0), Vector3(size, size * 1.1, size) * 0.55, glow(Color("fff0a0"), 2.0))
				if t == "silver":
					for i in 8:
						var a := i * TAU / 8.0
						blob(r, at + Vector3(cos(a), 0, sin(a)) * size * 1.6, Vector3(0.012, 0.022, 0.012) * s, glow(gc, 1.6))
			elif wtype == "light":
				blob(r, at, Vector3(size, size, size) * 0.8, glow(gc, 1.6))
				if t != "iron":
					var ring := tube(r, at - Vector3(0, 0.002, 0), at + Vector3(0, 0.002, 0), size * 1.8, size * 1.8, glow(gc, 1.2), 24)
					ring.rotation_degrees = Vector3(70, 0, 0)
			else:
				blob(r, at, Vector3(size, size, size), cloth(Color("120a1a"), 0.2))
				blob(r, at, Vector3(size, size, size) * 1.25, glow(Color(gc, 0.45), 0.9))
		"staff":
			var top := hand + Vector3(0.0, 0.42 * s, 0.03 * s)
			var bot := hand + Vector3(0.0, -0.3 * s, -0.02 * s)
			if c_cls == "troubadour":
				bot = hand + Vector3(0, -0.15 * s, 0)
			tube(r, bot, top, 0.009 * s, 0.011 * s, cloth(Color("e8dcc0") if t != "iron" else WOOD, 0.55))
			j["w_dir"] = (top - bot).normalized()
			if t != "iron" or legend:
				var disc := (0.035 if t == "steel" else 0.06) * s
				var dm := tube(r, top, top + Vector3(0, 0.006 * s, 0), disc, disc, gold(), 24)
				dm.rotation_degrees = Vector3(90, 0, 0)
				blob(r, top, Vector3(disc, disc, disc) * 0.45, glow(Color("fff2a0"), 1.4 if t == "steel" else 2.0))
			else:
				blob(r, top, Vector3(0.016, 0.016, 0.016) * s, cloth(WOOD.darkened(0.2)))

static func _side(dir: Vector3) -> Vector3:
	var x := Vector3.UP.cross(dir)
	return x.normalized() if x.length() > 0.001 else Vector3.RIGHT

# ---------------------------------------------------------------- the Captain and promotions

static func _royal(r: Node3D, j: Dictionary) -> void:
	# The Captain: a campaign-worn steel breastplate, the company's red cape, a fur-lined
	# collar and a headband instead of a crown. Mercenaries don't do crowns.
	var s: float = j["s"]
	var head: Vector3 = j["head"]
	var up: Vector3 = j["up"]
	var fwd: Vector3 = j["fwd"]
	blob(r, j["chest"], Vector3(0.084 * j["w"], 0.078, 0.056) * s, metal(Color("9aa4b0"), 0.6))
	tube(r, j["waist"] - up * 0.02 * s, j["pelvis"] - up * 0.14 * s, 0.064 * s * j["w"], 0.09 * s * j["w"], cloth(Color("2f4fb8")))
	tube(r, j["waist"] + up * 0.005 * s, j["waist"] - up * 0.02 * s, 0.07 * s * j["w"], 0.07 * s * j["w"], cloth(Color("5a3a22")))   # sword belt
	blob(r, j["waist"] + fwd * 0.06 * s * j["w"] - up * 0.008 * s, Vector3(0.016, 0.014, 0.006) * s, gold())                        # buckle
	_cape(r, j, HOUSE, 1.05, 1.0, HOUSE_DARK)
	blob(r, j["neck"] - up * 0.02 * s, Vector3(0.1 * j["w"], 0.03, 0.07) * s, cloth(Color("6a4a30"), 0.95))   # fur collar
	tube(r, head + up * 0.03 * s, head + up * 0.05 * s, 0.054 * s, 0.054 * s, cloth(HOUSE))                   # headband
	blob(r, head + up * 0.04 * s - fwd * 0.055 * s, Vector3(0.012, 0.03, 0.01) * s, cloth(HOUSE))              # its knot
	var at: Vector3 = j["hand_l"] + Vector3(-0.03 * s, 0.02 * s, 0.02 * s)
	var holder := Node3D.new()
	holder.position = at
	holder.rotation_degrees = Vector3(0, -70, 0)
	r.add_child(holder)
	panel(holder, Vector3.ZERO, Vector3(0.17, 0.24, 0.025) * s, metal(Color("9aa4b0"), 0.6))
	panel(holder, Vector3(0, 0, 0.005 * s), Vector3(0.15, 0.22, 0.024) * s, cloth(HOUSE))

## Promoted heroes: a cape and a few class touches from the roster (only the look changes).
static func _promoted(r: Node3D, j: Dictionary, ctx: Dictionary) -> void:
	var cls: String = ctx["cls"]
	var s: float = j["s"]
	var head: Vector3 = j["head"]
	var up: Vector3 = j["up"]
	if not j.get("caped", false):
		_cape(r, j, HOUSE_DARK, 1.0)
	match cls:
		"monk":
			var ring := tube(r, head - j["fwd"] * 0.07 * s - Vector3(0, 0.002, 0), head - j["fwd"] * 0.07 * s + Vector3(0, 0.002, 0), 0.075 * s, 0.075 * s, glow(Color("fff2a0"), 1.4), 28)
			ring.rotation_degrees = Vector3(90, 0, 0)
		"shaman":
			for side: float in [-1.0, 1.0]:
				var b0 := head + up * 0.06 * s + Vector3(side * 0.03 * s, 0, 0)
				var b1 := b0 + Vector3(side * 0.05 * s, 0.07 * s, -0.02 * s)
				tube(r, b0, b1, 0.008 * s, 0.004 * s, cloth(Color("8a6a4a")))
				tube(r, b1, b1 + Vector3(side * 0.03 * s, 0.03 * s, 0.02 * s), 0.004 * s, 0.002 * s, cloth(Color("8a6a4a")))
		"thief":
			blob(r, head + j["fwd"] * 0.035 * s - up * 0.01 * s, Vector3(0.046, 0.04, 0.03) * s, cloth(Color("15161c")))
		"mage":
			var at: Vector3 = j["hand_l"] + Vector3(-0.06 * s, 0.12 * s, 0.02 * s)
			panel(r, at, Vector3(0.07, 0.09, 0.02) * s, glow(Color("ffb070"), 0.4), Vector3(-20, 30, 0))

# ---------------------------------------------------------------- mounts

## Builds a mount and returns the saddle point for the rider's pelvis.
static func _mount(root: Node3D, kind: String, barding: String, promoted: bool, cls: String) -> Vector3:
	var tier := _tier(barding) if barding != "" else "iron"
	var legend := tier == "legendary"
	var ti := 0 if tier == "iron" else (1 if tier == "steel" else 2)
	if legend:
		ti = 2
	var house := _house(barding)
	match kind:
		"wyvern":
			var seat := _wyvern(root, ti, legend, house, promoted)
			if gothic:
				GothicHeroes.mount_detail(root, kind, ti, house, 1.15 if promoted else 1.0)
			return seat
	var coat := Color("7a4b26")
	if kind == "white_horse" or kind == "pegasus" or (promoted and cls == "cavalier"):
		coat = Color("ece8e0")
	var m := cloth(coat, 0.55)
	var dark := cloth(coat.darkened(0.25), 0.6)
	var mane_c := cloth(Color("2a1d10") if coat.v < 0.7 else Color("d8d0c0"), 0.9)
	# Barrel, chest and rump.
	if gothic:
		# One shaped trunk: haunches, a tucked belly, a deep girth and a breast, then a
		# long wedge of a head.
		# The neck is a blade: narrow from side to side, deep from crest to throat.
		GothicForms.barrel(root, Vector3(0, 0.5, 0), Vector3(0, 0, 1), GothicForms.HORSE_TRUNK, 1.0, m, 2.0, 10, true)
		GothicForms.barrel(root, GothicForms.HORSE_NECK_AT, GothicForms.HORSE_NECK_AXIS, GothicForms.HORSE_NECK, 1.0, m, 1.6, 8, true)
		GothicForms.barrel(root, GothicForms.HORSE_HEAD_AT, GothicForms.HORSE_HEAD_AXIS, GothicForms.HORSE_HEAD, 1.0, m, 1.7, 8, true)
	else:
		blob(root, Vector3(0, 0.5, 0), Vector3(0.12, 0.13, 0.28), m)
		blob(root, Vector3(0, 0.52, 0.2), Vector3(0.115, 0.13, 0.12), m)
		blob(root, Vector3(0, 0.53, -0.2), Vector3(0.12, 0.13, 0.12), m)
		# Neck and head.
		tube(root, Vector3(0, 0.58, 0.26), Vector3(0, 0.82, 0.42), 0.07, 0.05, m)
		blob(root, Vector3(0, 0.84, 0.47), Vector3(0.05, 0.06, 0.07), m, Vector3(35, 0, 0))
		blob(root, Vector3(0, 0.79, 0.55), Vector3(0.038, 0.04, 0.06), m, Vector3(35, 0, 0))
	for side: float in [-1.0, 1.0]:
		tube(root, Vector3(side * 0.025, 0.89, 0.44), Vector3(side * 0.03, 0.95, 0.42), 0.012, 0.002, m)
		blob(root, Vector3(side * 0.04, 0.85, 0.5), Vector3(0.008, 0.008, 0.006), cloth(Color("101010"), 0.2))
	tube(root, Vector3(0, 0.66, 0.27), Vector3(0, 0.9, 0.43), 0.02, 0.015, mane_c)
	# Tail.
	if gothic:
		GothicForms.taper(root, Vector3(0, 0.6, -0.31), Vector3(0, 0.35, -0.42), 0.032, 0.012, mane_c, 0.0, 6, 2.0, true)
	else:
		tube(root, Vector3(0, 0.6, -0.31), Vector3(0, 0.35, -0.42), 0.035, 0.015, mane_c)
	# Legs with knees and hooves.
	for p: Vector3 in [Vector3(-0.07, 0, 0.2), Vector3(0.07, 0, 0.2), Vector3(-0.07, 0, -0.2), Vector3(0.07, 0, -0.2)]:
		var hip := Vector3(p.x, 0.46, p.z)
		var knee := Vector3(p.x, 0.24, p.z + (0.02 if p.z > 0 else -0.03))
		if gothic:
			# A muscled forearm or gaskin, a thin cannon bone, and a hoof like a cut cone.
			var fet := Vector3(p.x, 0.075, p.z + (0.004 if p.z > 0 else -0.008))
			GothicForms.taper(root, hip, knee, 0.037 if p.z > 0 else 0.042, 0.019, m, 0.1, 6, 2.0, true)
			GothicForms.taper(root, knee, fet, 0.018, 0.0135, dark, 0.0, 6, 2.0, true)
			GothicForms.taper(root, fet, Vector3(p.x, 0.04, p.z + 0.012), 0.014, 0.017, dark, 0.0, 6, 2.0, true)
			GothicForms.barrel(root, Vector3(p.x, 0.02, p.z + 0.018), Vector3(0, -1, 0.0001), [[-0.02, 0.019, 0.019], [0.02, 0.027, 0.029]], 1.0, cloth(Color("2a1d10"), 0.5), 2.0, 6, true)
			continue
		limb(root, hip, knee, 0.032, m)
		limb(root, knee, Vector3(p.x, 0.05, p.z), 0.022, dark)
		blob(root, Vector3(p.x, 0.03, p.z + 0.01), Vector3(0.028, 0.03, 0.032), cloth(Color("2a1d10"), 0.5))
	if kind == "pegasus":
		if gothic:
			for side: float in [-1.0, 1.0]:
				GothicForms.feather_wing(root, Vector3(0, 0.62, 0.05), side, 1.0, Color("f6f8ff"), cloth(Color("f6f8ff"), 0.6) if ti < 2 else metal(SILVER, 0.9))
		else:
			_wings(root, Vector3(0, 0.62, 0.05), Color("f6f8ff"), 1.0 + 0.0 * ti, ti >= 2)
	# Barding: bare saddle, house saddle cloth, armour under a gold-edged caparison.
	var saddle := Vector3(0, 0.66, -0.02)
	var leather := cloth(LEATHER, 0.55)
	blob(root, Vector3(0, 0.625, -0.02), Vector3(0.1, 0.03, 0.12), leather)
	if ti >= 1:
		var cap := cloth(house if not (kind == "white_horse" and ti >= 2) else Color("f8f4ec"), 0.8)
		if gothic and ti == 1:
			GothicForms.barrel(root, Vector3(0, 0.515, 0), Vector3(0, 0, 1), GothicForms.cut(GothicForms.HORSE_TRUNK, -0.18, 0.08, 0.009, -0.03), 1.0, cap, 2.0, 10, true)
		elif gothic:
			# The caparison follows the horse and hangs below the belly; it does not balloon.
			GothicForms.barrel(root, Vector3(0, 0.5, 0), Vector3(0, 0, 1), GothicForms.cut(GothicForms.HORSE_TRUNK, -0.27, 0.285, 0.01, 0.07), 1.0, cap, 2.0, 10, true)
		elif ti == 1:
			blob(root, Vector3(0, 0.56, -0.02), Vector3(0.128, 0.07, 0.14), cap)   # saddle cloth
		else:
			blob(root, Vector3(0, 0.49, 0.0), Vector3(0.135, 0.13, 0.33), cap)     # full caparison
			for side: float in [-1.0, 1.0]:
				tube(root, Vector3(side * 0.1, 0.39, -0.24), Vector3(side * 0.1, 0.39, 0.26), 0.006, 0.006, gold())
	if ti >= 2:
		if kind != "pegasus" and gothic:
			# Neck and face plates that follow the horse, faceted.
			GothicForms.barrel(root, GothicForms.HORSE_NECK_AT, GothicForms.HORSE_NECK_AXIS, GothicForms.cut(GothicForms.HORSE_NECK, 0.05, 0.32, 0.008), 1.0, tier_metal("silver"), 1.5, 8, true)
			GothicForms.barrel(root, GothicForms.HORSE_HEAD_AT + Vector3(0, 0.006, 0.004), GothicForms.HORSE_HEAD_AXIS, GothicForms.cut(GothicForms.HORSE_HEAD, -0.06, 0.095, 0.004), 1.0, tier_metal("silver"), 1.5, 8, true)
		elif kind != "pegasus":
			blob(root, Vector3(0, 0.72, 0.36), Vector3(0.065, 0.1, 0.07), tier_metal("silver"), Vector3(35, 0, 0))   # crinet
			blob(root, Vector3(0, 0.84, 0.5), Vector3(0.04, 0.05, 0.075), tier_metal("silver"), Vector3(35, 0, 0))   # chanfron
		if kind == "pegasus":
			for side: float in [-1.0, 1.0]:
				tube(root, Vector3(side * 0.03, 0.9, 0.44), Vector3(side * 0.05, 1.02, 0.4), 0.015, 0.004, cloth(house))   # plumes
	if legend:
		blob(root, Vector3(0, 0.84, 0.56), Vector3(0.015, 0.015, 0.01), glow(house.lightened(0.3), 1.4))
	if gothic:
		GothicHeroes.mount_detail(root, kind, ti, house, 1.0, coat)
	return saddle + Vector3(0, -0.4 * 0.0, 0)

## Feathered wings: layered sheets sweeping out and up from each shoulder, each row a
## little shorter, like coverts over flight feathers.
static func _wings(root: Node3D, at: Vector3, c: Color, size: float, armoured: bool) -> void:
	for side: float in [-1.0, 1.0]:
		var sh := at + Vector3(side * 0.08, 0, 0)
		var tip := sh + Vector3(side * 0.42, 0.26, -0.1) * size
		var span := tip - sh
		var back := Vector3(0, -0.1, -1.0).normalized()
		var nrm := span.cross(back).normalized()
		for i in 3:
			var f := 1.0 - i * 0.22
			var sheet := blob(root, Vector3.ZERO, Vector3.ONE, cloth(c.darkened(0.06 * (2 - i)), 0.7))
			sheet.transform = Transform3D(Basis(span * 0.5 * f, nrm * 0.012 * size, back * (0.17 - i * 0.03) * size), sh + span * 0.5 * f + back * (0.13 - i * 0.04) * size + nrm * 0.006 * i * side)
		limb(root, sh, tip, 0.018 * size, cloth(c, 0.6) if not armoured else metal(SILVER, 0.9))

static func _wyvern(root: Node3D, ti: int, legend: bool, house: Color, promoted: bool, wild := false) -> Vector3:
	var big := 1.15 if promoted else 1.0
	var scale_c := cloth(Color("4f7a3a") if not gothic else Color("2a7a72"), 0.5)
	var belly := cloth(Color("c9b27a") if not gothic else Color("d8b070"), 0.6)
	var dark := cloth(Color("3a5a2a") if not gothic else Color("1c4a48"), 0.55)
	var S := func(v: Vector3) -> Vector3: return v * big
	if gothic:
		# A ridge-backed trunk, narrow at the hips and deep at the chest, over a pale belly.
		GothicForms.barrel(root, S.call(Vector3(0, 0.5, 0)), Vector3(0, 0, 1), [[-0.35, 0.05, 0.055, 0.0], [-0.24, 0.105, 0.11, 0.0], [-0.08, 0.142, 0.14, 0.0],
			[0.08, 0.142, 0.15, 0.01], [0.2, 0.115, 0.13, 0.04], [0.29, 0.078, 0.09, 0.08], [0.335, 0.04, 0.05, 0.1]], big, scale_c, 1.5, 10, true)
		GothicForms.barrel(root, S.call(Vector3(0, 0.44, 0.02)), Vector3(0, 0, 1), [[-0.26, 0.03, 0.03, 0.0], [-0.12, 0.1, 0.085, 0.0], [0.1, 0.1, 0.09, 0.01], [0.24, 0.06, 0.07, 0.05], [0.3, 0.02, 0.03, 0.09]], big, belly, 2.0, 8, true)
	else:
		blob(root, S.call(Vector3(0, 0.5, 0)), Vector3(0.17, 0.16, 0.32) * big, scale_c)
		blob(root, S.call(Vector3(0, 0.44, 0.04)), Vector3(0.13, 0.11, 0.28) * big, belly)
	# Long neck curving up, and a horned head.
	var n0: Vector3 = S.call(Vector3(0, 0.58, 0.26))
	var n1: Vector3 = S.call(Vector3(0, 0.78, 0.4))
	var n2: Vector3 = S.call(Vector3(0, 0.92, 0.5))
	if gothic:
		# A sinewy, ridge-backed neck in two lengths.
		GothicForms.barrel(root, n0, n1 - n0, [[-0.06, 0.07, 0.085], [0.1, 0.058, 0.07], [0.25, 0.046, 0.054], [0.27, 0.03, 0.036]], big, scale_c, 1.5, 8, true)
		GothicForms.barrel(root, n1, n2 - n1, [[-0.03, 0.04, 0.048], [0.0, 0.046, 0.054], [0.17, 0.036, 0.042], [0.2, 0.026, 0.03]], big, scale_c, 1.5, 8, true)
	else:
		tube(root, n0, n1, 0.08 * big, 0.06 * big, scale_c)
		tube(root, n1, n2, 0.06 * big, 0.05 * big, scale_c)
	if gothic:
		# A long faceted skull, wide at the brow and narrow at the snout, over a thin jaw.
		GothicForms.barrel(root, n2 + Vector3(0, 0.02, 0.08) * big, Vector3(0, -0.26, 0.97), [[-0.11, 0.026, 0.024], [-0.06, 0.06, 0.044], [0.0, 0.046, 0.036],
			[0.07, 0.032, 0.024], [0.12, 0.024, 0.018], [0.14, 0.008, 0.008]], big, scale_c, 1.5, 8, true)
		GothicForms.barrel(root, n2 + Vector3(0, -0.018, 0.11) * big, Vector3(0, -0.26, 0.97), [[-0.075, 0.02, 0.01], [-0.02, 0.036, 0.016], [0.05, 0.026, 0.013],
			[0.1, 0.01, 0.006]], big, belly, 2.3, 8, true)
	else:
		blob(root, n2 + Vector3(0, 0.02, 0.08) * big, Vector3(0.06, 0.05, 0.11) * big, scale_c, Vector3(15, 0, 0))
		blob(root, n2 + Vector3(0, -0.02, 0.12) * big, Vector3(0.04, 0.025, 0.08) * big, belly, Vector3(15, 0, 0))
	for side: float in [-1.0, 1.0]:
		tube(root, n2 + Vector3(side * 0.035, 0.05, 0.02) * big, n2 + Vector3(side * 0.05, 0.13, -0.07) * big, 0.014 * big, 0.002, cloth(Color("e8e2d0"), 0.4))
		blob(root, n2 + Vector3(side * 0.045, 0.035, 0.12) * big, Vector3(0.01, 0.008, 0.008) * big, glow(Color("ffd040"), 0.8))
		# Legs.
		var hip: Vector3 = S.call(Vector3(side * 0.1, 0.42, -0.06))
		var knee: Vector3 = S.call(Vector3(side * 0.14, 0.24, 0.04))
		if gothic:
			# A heavy thigh, a lean shank and a splayed, flat foot.
			var ankle: Vector3 = S.call(Vector3(side * 0.13, 0.065, -0.03))
			GothicForms.taper(root, hip, knee, 0.052 * big, 0.027 * big, scale_c, 0.14, 6, 2.0, true)
			GothicForms.taper(root, knee, ankle, 0.025 * big, 0.016 * big, dark, 0.06, 6, 2.0, true)
			GothicForms.barrel(root, S.call(Vector3(side * 0.13, 0.03, 0.02)), Vector3(0, 0, 1), [[-0.06, 0.018, 0.018], [-0.02, 0.03, 0.028], [0.04, 0.036, 0.016], [0.075, 0.03, 0.008]], big, dark, 2.3, 8, true)
		else:
			limb(root, hip, knee, 0.045 * big, scale_c)
			limb(root, knee, S.call(Vector3(side * 0.13, 0.05, -0.02)), 0.03 * big, dark)
			blob(root, S.call(Vector3(side * 0.13, 0.03, 0.03)), Vector3(0.04, 0.025, 0.06) * big, dark)
		if gothic:
			GothicForms.bat_wing(root, side, big, dark, cloth(Color("b02a3a"), 0.7), cloth(Color("e8e2d0"), 0.4))
			continue
		# Bat wings: arm bones and a membrane.
		var shoulder: Vector3 = S.call(Vector3(side * 0.12, 0.62, 0.08))
		var elbow: Vector3 = S.call(Vector3(side * 0.42, 0.82, -0.02))
		var tip: Vector3 = S.call(Vector3(side * 0.78, 0.7, -0.18))
		limb(root, shoulder, elbow, 0.02 * big, dark)
		limb(root, elbow, tip, 0.014 * big, dark)
		var mem := cloth(Color("8a3a2a") if not gothic else Color("b02a3a"), 0.7)
		# The membrane: a thin sheet from shoulder to wingtip, hanging back toward the tail.
		var span := tip - shoulder
		var back := Vector3(0, -0.15, -1.0).normalized()
		var nrm := span.cross(back).normalized()
		var sheet := blob(root, Vector3.ZERO, Vector3.ONE, mem)
		sheet.transform = Transform3D(Basis(span * 0.5, nrm * 0.01 * big, back * 0.2 * big), shoulder + span * 0.5 + back * 0.12 * big + Vector3(0, -0.02, 0))
		var sheet2 := blob(root, Vector3.ZERO, Vector3.ONE, mem)
		var span2 := elbow - shoulder
		sheet2.transform = Transform3D(Basis(span2 * 0.55, nrm * 0.01 * big, back * 0.24 * big), shoulder + span2 * 0.5 + back * 0.16 * big)
	# Tail tapering behind.
	var prev: Vector3 = S.call(Vector3(0, 0.48, -0.3))
	for i in 5:
		var nxt: Vector3 = prev + Vector3(0, -0.06 + i * 0.01, -0.13) * big
		if gothic:
			GothicForms.taper(root, prev, nxt, (0.07 - i * 0.013) * big, (0.057 - i * 0.012) * big, scale_c, 0.0, 6, 2.0, true)
		else:
			tube(root, prev, nxt, (0.07 - i * 0.013) * big, (0.057 - i * 0.012) * big, scale_c)
		prev = nxt
	if gothic:
		# A barbed spade on the tail's end.
		GothicForms.barrel(root, prev, Vector3(0, -0.05, -1), [[-0.01, 0.01, 0.008], [0.05, 0.055, 0.007], [0.075, 0.03, 0.006], [0.14, 0.003, 0.003]], big, dark, 2.0, 4, true)
	# Barding: bare, a face plate, head and neck plates with gold edges.
	if ti >= 1:
		if gothic:
			GothicForms.barrel(root, n2 + Vector3(0, 0.05, 0.075) * big, Vector3(0, -0.26, 0.97), [[-0.075, 0.03, 0.008], [-0.03, 0.05, 0.012], [0.05, 0.03, 0.01], [0.09, 0.012, 0.006]], big, tier_metal("steel" if ti == 1 else "silver"), 1.5, 6, true)
		else:
			blob(root, n2 + Vector3(0, 0.045, 0.09) * big, Vector3(0.05, 0.02, 0.08) * big, tier_metal("steel" if ti == 1 else "silver"), Vector3(15, 0, 0))
	if ti >= 2:
		for k in 3:
			var p := n0.lerp(n2, 0.2 + 0.3 * k)
			if gothic:
				GothicForms.barrel(root, p + Vector3(0, 0.04, -0.01) * big, n2 - n0, [[-0.045, 0.04, 0.012], [0.0, 0.056, 0.018], [0.045, 0.036, 0.012]], big, tier_metal("silver"), 1.5, 6, true)
			else:
				blob(root, p + Vector3(0, 0.05, 0) * big, Vector3(0.06, 0.025, 0.06) * big, tier_metal("silver"))
			tube(root, p + Vector3(0, 0.03, 0) * big, p + Vector3(0, 0.036, 0) * big, 0.058 * big, 0.058 * big, gold())
	if not wild:
		blob(root, S.call(Vector3(0, 0.665, -0.02)), Vector3(0.11, 0.03, 0.13) * big, cloth(LEATHER, 0.55))
	if ti >= 1:
		for side: float in [-1.0, 1.0]:
			panel(root, S.call(Vector3(side * 0.16, 0.56, -0.02)), Vector3(0.012, 0.16, 0.24) * big, cloth(house))
	if legend:
		blob(root, n2 + Vector3(0, 0.06, 0.13) * big, Vector3(0.015, 0.015, 0.01) * big, glow(house.lightened(0.3), 1.4))
	return S.call(Vector3(0, 0.71, -0.02))
