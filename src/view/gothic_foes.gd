class_name GothicFoes
## Monsters and bosses in the gothic look. The two-legged ones are built on a hero class's
## frame (HeroModels.hero with a spec), so they get the same lean bodies, gear, rig and
## attack moves, then they are dressed and recoloured as themselves. The beasts (wolf, rat,
## dragon) are faceted lofts with a small rig of their own, played by animate().

const BONE := Color("e2dcc8")
const BOSSES := ["warlord", "raider_captain", "warmarshal", "steward", "dragon"]

static var _remat: Dictionary = {}

## The model for a monster type, or null for one this look does not draw.
static func monster(type_id: String) -> Node3D:
	match type_id:
		"wolf": return _wolf()
		"cellar_rat": return _rat()
		"dragon": return _dragon()
	return _person(type_id)

# ---------------------------------------------------------------- helpers

## A point in the head's own space (x to its right, y up, z out of the face), in body units.
static func _hp(j: Dictionary, x: float, y: float, z: float) -> Vector3:
	var s: float = j["s"]
	var up: Vector3 = j["up"]
	var fwd: Vector3 = j["fwd"]
	var head: Vector3 = j["head"]
	return head + (up.cross(fwd).normalized() * x + up * y + fwd * z) * s

static func _tag(r: Node3D, from: int, bone: String) -> void:
	for i in range(from, r.get_child_count()):
		r.get_child(i).set_meta("bone", bone)

static func _cloth(c: Color, rough := 0.8) -> StandardMaterial3D:
	return HeroModels.cloth(c, rough)

static func _lean(j: Dictionary) -> Vector3:
	return Vector3(float(j.get("lean", 0.0)), 0, 0)

## Eyes that burn in the dark of a hood or a skull.
static func _eyes(r: Node3D, j: Dictionary, c: Color, size := 1.0, energy := 2.2) -> void:
	var s: float = j["s"]
	var k := r.get_child_count()
	for sd: float in [-1.0, 1.0]:
		HeroModels.blob(r, _hp(j, sd * 0.0176, 0.0055, 0.0482), Vector3(0.006, 0.0048, 0.0022) * size * s, HeroModels.glow(c, energy), _lean(j))
	_tag(r, k, "head")

## A pair of horns that sweep out and up from the sides of a helm or a skull.
static func _horns(r: Node3D, j: Dictionary, length: float, sweep: float, y := 0.03, look: Material = null) -> void:
	var s: float = j["s"]
	var m := look if look != null else _cloth(BONE, 0.45)
	var k := r.get_child_count()
	for sd: float in [-1.0, 1.0]:
		var a := _hp(j, sd * 0.044, y, -0.004)
		var b := _hp(j, sd * (0.05 + length * 0.55 * sweep), y + length * 0.3, -0.008)
		var c := _hp(j, sd * (0.052 + length * 0.75 * sweep), y + length, 0.004)
		GothicForms.taper(r, a, b, 0.014 * s, 0.01 * s, m, 0.0, 6, 2.0, true)
		GothicForms.taper(r, b, c, 0.01 * s, 0.0015 * s, m, 0.0, 6, 2.0, true)
	_tag(r, k, "head")

## A wide-brimmed hat with a low crown and a band.
static func _wide_hat(r: Node3D, j: Dictionary, c: Color, brim: float, crown: float, band: Material = null) -> void:
	var s: float = j["s"]
	var up: Vector3 = j["up"]
	var m := _cloth(c, 0.85)
	var base := _hp(j, 0.0, 0.034, -0.004)
	HeroModels.tube(r, base - up * 0.004 * s, base + up * 0.004 * s, brim * s, brim * 0.94 * s, m, 10)
	HeroModels.tube(r, base, base + up * crown * s, 0.05 * s, 0.04 * s, m, 10)
	HeroModels.tube(r, base + up * crown * s, base + up * (crown + 0.008) * s, 0.04 * s, 0.03 * s, m, 10)
	if band != null:
		HeroModels.tube(r, base + up * 0.005 * s, base + up * 0.016 * s, 0.052 * s, 0.05 * s, band, 10)

## An iron kettle helm: a dome over a flat brim.
static func _kettle(r: Node3D, j: Dictionary, m: Material) -> void:
	var s: float = j["s"]
	var up: Vector3 = j["up"]
	var base := _hp(j, 0.0, 0.026, -0.002)
	HeroModels.tube(r, base - up * 0.003 * s, base + up * 0.005 * s, 0.082 * s, 0.07 * s, m, 10)
	HeroModels.tube(r, base + up * 0.005 * s, base + up * 0.034 * s, 0.054 * s, 0.044 * s, m, 10)
	HeroModels.tube(r, base + up * 0.034 * s, base + up * 0.05 * s, 0.044 * s, 0.014 * s, m, 10)
	HeroModels.tube(r, base + up * 0.004 * s, base + up * 0.009 * s, 0.056 * s, 0.056 * s, HeroModels.metal(Color("3a3a40"), 0.2), 10)

## A cloth mask over the nose and mouth.
static func _mask(r: Node3D, j: Dictionary, c: Color) -> void:
	var s: float = j["s"]
	var k := r.get_child_count()
	HeroModels.blob(r, _hp(j, 0.0, -0.024, 0.02), Vector3(0.04, 0.026, 0.037) * s, _cloth(c, 0.9), _lean(j))
	HeroModels.blob(r, _hp(j, 0.0, -0.012, 0.047), Vector3(0.012, 0.012, 0.012) * s, _cloth(c, 0.9), _lean(j))
	_tag(r, k, "head")

## A sash wound round the waist with its ends hanging at the hip.
static func _sash(r: Node3D, j: Dictionary, c: Color, side := 1.0) -> void:
	var s: float = j["s"]
	var w: float = j["w"]
	var m := _cloth(c, 0.85)
	GothicForms.torso(r, j, m, 0.03, 0.068, 0.007)
	var hip: Vector3 = (j["pelvis"] as Vector3) + Vector3(side * 0.058 * w * s, 0.04 * s, 0.03 * s)
	for i in 2:
		var mi := GothicForms.sheet(r, hip + Vector3(side * 0.006 * i * s, -0.05 * s - 0.012 * i * s, 0.004 * i * s), Vector3(0.03, 0.1 + 0.03 * i, 0.008) * s, m, Vector3(6, 0, side * (8.0 + 6.0 * i)))
		mi.set_meta("bone", "torso")

## Three claws on a hand.
static func _claws(r: Node3D, j: Dictionary, hand: String, length: float) -> void:
	var s: float = j["s"]
	var at: Vector3 = j["hand_" + hand]
	var el: Vector3 = j["elbow_" + hand]
	var dir := (at - el).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var m := _cloth(BONE.darkened(0.1), 0.4)
	for i in 3:
		var off := side * (i - 1) * 0.012 * s
		var a := at + dir * 0.012 * s + off
		var mi := GothicForms.taper(r, a, a + (dir + Vector3(0, -0.35, 0.25)).normalized() * length * s + off * 0.6, 0.006 * s, 0.0008 * s, m, 0.0, 4, 2.0, true)
		mi.set_meta("bone", "farm_" + hand)

## A bare skull in place of a face.
static func _skull(r: Node3D, j: Dictionary) -> void:
	var s: float = j["s"]
	var ln := _lean(j)
	var bone := _cloth(BONE, 0.55)
	var dark := _cloth(Color("140f12"), 0.95)
	var B := func(x: float, y: float, z: float, rad: Vector3, m: Material) -> MeshInstance3D:
		return HeroModels.blob(r, _hp(j, x, y, z), rad * s, m, ln)
	(B.call(0.0, 0.008, -0.002, Vector3(0.043, 0.047, 0.049), bone) as MeshInstance3D).set_meta("head", true)
	B.call(0.0, 0.016, 0.036, Vector3(0.034, 0.009, 0.012), bone)            # brow
	B.call(0.0, -0.03, 0.02, Vector3(0.026, 0.016, 0.026), bone)             # jaw
	B.call(0.0, -0.02, 0.035, Vector3(0.022, 0.008, 0.012), dark)            # the gap behind the teeth
	for sd: float in [-1.0, 1.0]:
		B.call(sd * 0.027, -0.008, 0.028, Vector3(0.011, 0.008, 0.013), bone)   # cheekbone
		B.call(sd * 0.0176, 0.0045, 0.041, Vector3(0.012, 0.0115, 0.008), dark)  # socket
		B.call(sd * 0.03, -0.02, 0.022, Vector3(0.004, 0.014, 0.012), dark)      # hollow cheek
	B.call(0.0, -0.01, 0.047, Vector3(0.0055, 0.008, 0.004), dark)           # nose
	for i in 5:
		var x := (i - 2) * 0.0072
		B.call(x, -0.0185, 0.0455 - absf(x) * 0.25, Vector3(0.003, 0.0042, 0.0026), bone)
		B.call(x, -0.0262, 0.044 - absf(x) * 0.25, Vector3(0.0028, 0.0036, 0.0024), bone)

# ---------------------------------------------------------------- two-legged foes

static func _person(type_id: String) -> Node3D:
	var cls := ""
	var gear := {}
	var weapon := ""
	var spec := {}
	var rule := {}
	var seed_v := 3
	var red := Models.ENEMY
	var red_dk := Models.ENEMY_DARK
	match type_id:
		"goblin":
			cls = "fighter"
			gear = {"body": "iron_garb", "head": ""}
			weapon = "iron_axe"
			spec = {"face": "goblin", "build": {"h": 0.76, "w": 1.2, "skin": "7fae3a", "hair": "20301a", "shirt": "4a3320", "legs": "33261a", "beard": 0.0},
				"deco": func(r: Node3D, j: Dictionary) -> void:
					_kit(r, j, "goblin")
					var s: float = j["s"]
					var skin := _cloth(Color("7fae3a"), 0.6)
					var k := r.get_child_count()
					for sd: float in [-1.0, 1.0]:
						# Long ears that stand out sideways, and a tusk at each corner of the mouth.
						GothicForms.taper(r, _hp(j, sd * 0.042, 0.004, -0.004), _hp(j, sd * 0.118, 0.034, -0.03), 0.017 * s, 0.002 * s, skin, 0.0, 4, 2.0, true)
						GothicForms.taper(r, _hp(j, sd * 0.013, -0.028, 0.043), _hp(j, sd * 0.016, -0.012, 0.05), 0.0036 * s, 0.0006 * s, _cloth(BONE, 0.4), 0.0, 4, 2.0, true)
					HeroModels.blob(r, _hp(j, 0.0, -0.01, 0.058), Vector3(0.0095, 0.0085, 0.011) * s, skin, _lean(j))   # a heavy nose
					_tag(r, k, "head")
					_eyes(r, j, Color("ffdd33"), 1.15, 1.8)}
			rule = {"house": red_dk}
		"skeleton":
			cls = "knight"
			gear = {"body": "", "head": "", "extra": "iron_shield"}
			weapon = "iron_lance"
			spec = {"build": {"h": 1.0, "w": 0.86, "skin": BONE.to_html(false), "shirt": "24202a", "legs": "cfc8b2", "bare_arms": true, "limb": 0.6, "head_fn": _skull},
				"head": func(r: Node3D, j: Dictionary) -> void:
					_kettle(r, j, HeroModels.metal(Color("6a5a4c"), 0.1)),
				"deco": func(r: Node3D, j: Dictionary) -> void:
					_kit(r, j, "skeleton")
					var bone := _cloth(BONE, 0.55)
					# Ribs round a hollow chest, and a spine down the back.
					for i in 5:
						GothicForms.torso(r, j, bone, 0.118 + i * 0.03, 0.132 + i * 0.03, 0.004 + 0.0012 * i)
					GothicForms.torso(r, j, bone, 0.238, 0.262, 0.006)
					GothicForms.torso(r, j, bone, 0.02, 0.05, 0.005)
					var s: float = j["s"]
					var fwd: Vector3 = j["fwd"]
					GothicForms.taper(r, (j["pelvis"] as Vector3) - fwd * 0.036 * s, (j["neck"] as Vector3) - fwd * 0.03 * s, 0.012 * s, 0.01 * s, bone, 0.0, 6, 2.0, true).set_meta("bone", "torso")
					GothicForms.sheet(r, (j["pelvis"] as Vector3) + fwd * 0.045 * s - Vector3(0, 0.06 * s, 0), Vector3(0.07, 0.15, 0.008) * s, _cloth(Models.ENEMY_DARK, 0.95), Vector3(-4, 0, 0)).set_meta("bone", "torso")
					_eyes(r, j, Color("ff3322"), 1.0, 1.2)}
			rule = {"house": red_dk, "tint": Color(0.72, 0.66, 0.6)}
		"poacher":
			cls = "archer"
			gear = {"body": "iron_garb", "head": "", "extra": "iron_quiver"}
			weapon = "iron_bow"
			spec = {"face": "bandit", "build": {"shirt": "4a5a2a", "legs": "3a3024", "skin": "d9a066", "hair": "2a1d14", "beard": 1.0},
				"head": func(r: Node3D, j: Dictionary) -> void:
					_wide_hat(r, j, Color("4f3d28"), 0.105, 0.045, _cloth(Models.ENEMY_DARK, 0.8)),
				"deco": func(r: Node3D, j: Dictionary) -> void:
					_kit(r, j, "poacher")}
			rule = {"house": Color("6a2a1c"), "tint": Color(0.82, 0.8, 0.74)}
		"cutthroat":
			cls = "thief"
			gear = {"body": "iron_garb", "head": "iron_hood"}
			weapon = "iron_sword"
			spec = {"face": "bandit", "build": {"shirt": "3a2e26", "legs": "26201c", "skin": "d9a066", "hair": "1c1c22", "beard": 0.0},
				"deco": func(r: Node3D, j: Dictionary) -> void:
					_kit(r, j, "cutthroat")
					_mask(r, j, Color("1a1618"))
					GothicHeroes._tattered_cape(r, j, Models.ENEMY_DARK, 0.8)}
			rule = {"house": red_dk, "tint": Color(0.85, 0.8, 0.82)}
		"raider":
			cls = "brigand"
			gear = {"body": "iron_garb", "head": "steel_helm"}
			weapon = "iron_axe"
			spec = {"face": "raider", "build": {"h": 1.05, "w": 1.4, "shirt": "34343e", "legs": "26262c", "skin": "c99a6a", "hair": "1c1c22", "beard": 1.0},
				"deco": func(r: Node3D, j: Dictionary) -> void:
					_kit(r, j, "raider")
					_sash(r, j, Models.ENEMY)
					var m := HeroModels.metal(Color("3c3c46"), 0.35)
					for sd: float in [-1.0, 1.0]:
						GothicForms.pauldron(r, j["shoulder_r"] if sd > 0.0 else j["shoulder_l"], j["up"], j["fwd"], sd, 0.04 * float(j["s"]) * sqrt(float(j["w"])), 0.03 * float(j["s"]), m, 2)}
			rule = {"house": red, "tint": Color(0.8, 0.78, 0.84)}
		"marsh_raider":
			cls = "fighter"
			gear = {"body": "iron_garb", "head": ""}
			weapon = "iron_axe"
			spec = {"face": "bandit", "build": {"h": 1.0, "w": 1.2, "shirt": "3e4a2e", "legs": "2c3222", "skin": "d9a066", "hair": "2a1d14", "beard": 0.0, "bare_arms": false},
				"head": func(r: Node3D, j: Dictionary) -> void:
					GothicGarb.hood(r, j, _cloth(Color("2e3a22"), 0.9)),
				"deco": func(r: Node3D, j: Dictionary) -> void:
					_kit(r, j, "marsh_raider")
					_sash(r, j, Models.ENEMY, -1.0)
					# A net of reeds over one shoulder.
					var s: float = j["s"]
					var reed := _cloth(Color("6a7a3a"), 0.9)
					for i in 4:
						var a: Vector3 = (j["shoulder_l"] as Vector3) + Vector3(0.012 * i * s, 0.02 * s, -0.03 * s)
						GothicForms.taper(r, a, a + Vector3(-0.01 * s, -0.11 * s - 0.012 * i * s, -0.035 * s), 0.006 * s, 0.002 * s, reed, 0.0, 4, 2.0, true).set_meta("bone", "torso")}
			rule = {"house": Color("55602c"), "tint": Color(0.72, 0.78, 0.66), "dye": [Color("3e4a2e"), 0.5]}
		"kharrow_pike":
			cls = "knight"
			gear = {"body": "iron_armor", "head": "", "extra": "iron_shield"}
			weapon = "steel_lance"
			spec = {"face": "raider", "build": {"h": 1.0, "w": 1.3, "skin": "e8c39e", "hair": "8c5a2b", "beard": 1.0, "pose": "staff"},
				"head": func(r: Node3D, j: Dictionary) -> void:
					_kettle(r, j, HeroModels.metal(Color("8a8f99"), 0.45)),
				"deco": func(r: Node3D, j: Dictionary) -> void:
					_kit(r, j, "kharrow_pike")
					GothicForms.mantle(r, j, _cloth(Color("d8d0c0"), 1.0), 0.05, 0.98, 1.4).set_meta("bone", "torso")}
			rule = {"house": red_dk, "tint": Color(0.86, 0.88, 0.94)}
		"warlord":
			# Varga Blackspire: half again as tall as anyone, in black plate under a red cloak.
			cls = "knight"
			gear = {"body": "silver_armor", "head": "silver_helm", "extra": "steel_shield"}
			weapon = "silver_lance"
			seed_v = 11
			spec = {"build": {"h": 1.5, "w": 1.7, "skin": "b88a5a", "hair": "1c1c22"},
				"deco": func(r: Node3D, j: Dictionary) -> void:
					_kit(r, j, "warlord")
					var s: float = j["s"]
					var k := r.get_child_count()
					_horns(r, j, 0.11, 0.9, 0.035)
					GothicHeroes._ring(r, _hp(j, 0.0, 0.05, -0.004), j["up"], 0.047 * s, 0.006 * s, HeroModels.gold())
					HeroModels.blob(r, _hp(j, 0.0, 0.006, 0.056), Vector3(0.03, 0.004, 0.004) * s, HeroModels.glow(Color("ff3322"), 3.0), _lean(j))
					_tag(r, k, "head")
					GothicHeroes._tattered_cape(r, j, Models.ENEMY_DARK, 1.5, HeroModels.GOLD),
				"arm": func(r: Node3D, j: Dictionary) -> void:
					# A crimson binding and tassels under the lance head.
					var s: float = j["s"]
					var d: Vector3 = j.get("w_dir", Vector3.UP)
					var at: Vector3 = (j["hand_r"] as Vector3) + d * 0.46 * s
					var red_m := _cloth(SPIRE_RED, 0.85)
					HeroModels.tube(r, at, at + d * 0.03 * s, 0.011 * s, 0.009 * s, red_m, 6).set_meta("kit", true)
					var x := d.cross(Vector3(0.3, 0.1, 1.0)).normalized()
					for i in 4:
						var out := x.rotated(d, TAU * i / 4.0)
						GothicForms.taper(r, at + out * 0.008 * s, at - d * 0.045 * s + out * 0.02 * s, 0.005 * s, 0.001 * s, red_m, 0.0, 4, 2.0, true).set_meta("kit", true)}
			rule = {"house": red, "tint": Color(0.3, 0.3, 0.37)}
		"raider_captain":
			# Sable Merrow: tall and lean, a long black coat, a red sash and a wide hat.
			cls = "myrmidon"
			gear = {"body": "silver_garb", "head": ""}
			weapon = "silver_sword"
			seed_v = 5
			spec = {"face": "captain", "build": {"h": 1.4, "w": 1.0, "pose": "swagger", "shirt": "1e2420", "legs": "16181a", "skin": "d9a066", "hair": "1c1c22", "beard": 0.0, "ponytail": false},
				"head": func(r: Node3D, j: Dictionary) -> void:
					_wide_hat(r, j, Color("1c1c24"), 0.125, 0.055, HeroModels.gold()),
				"deco": func(r: Node3D, j: Dictionary) -> void:
					_kit(r, j, "raider_captain")
					var s: float = j["s"]
					var coat := _cloth(Color("1c1c24"), 0.85)
					_mask(r, j, Color("101012"))
					_sash(r, j, Models.ENEMY)
					# Coat tails to the calf, split up the back, and a high collar.
					var fwd: Vector3 = j["fwd"]
					var pelvis: Vector3 = j["pelvis"]
					for sd: float in [-1.0, 1.0]:
						GothicForms.sheet(r, pelvis + Vector3(sd * 0.036 * s, -0.11 * s, -0.05 * s), Vector3(0.066, 0.3, 0.01) * s, coat, Vector3(9, sd * -14.0, sd * 3.0)).set_meta("bone", "torso")
						GothicForms.sheet(r, pelvis + Vector3(sd * 0.068 * s, -0.09 * s, 0.0), Vector3(0.01, 0.26, 0.08) * s, coat, Vector3(0, 0, sd * 5.0)).set_meta("bone", "torso")
					HeroModels.tube(r, (j["neck"] as Vector3) - fwd * 0.012 * s, (j["neck"] as Vector3) - fwd * 0.014 * s + Vector3(0, 0.04 * s, 0), 0.034 * s, 0.046 * s, coat, 8).set_meta("bone", "torso")}
			rule = {"house": red, "dye": [Color("1e1e26"), 0.42]}
		"warmarshal":
			# Hrodna Kell: a broad mountain warrior in grey plate and white fur, with a great axe.
			cls = "brigand"
			gear = {"body": "silver_garb", "head": "silver_helm"}
			weapon = "silver_axe"
			seed_v = 9
			spec = {"face": "marshal", "build": {"h": 1.5, "w": 1.6, "shirt": "50555f", "legs": "3a3e46", "skin": "e8c39e", "hair": "d8d0c0", "beard": 1.0, "bare_arms": false},
				"deco": func(r: Node3D, j: Dictionary) -> void:
					_kit(r, j, "warmarshal")
					var s: float = j["s"]
					var plate := HeroModels.metal(Color("6c727e"), 0.5)
					GothicForms.torso(r, j, plate, 0.1, 0.25, 0.012, 1.75)
					for sd: float in [-1.0, 1.0]:
						GothicForms.pauldron(r, j["shoulder_r"] if sd > 0.0 else j["shoulder_l"], j["up"], j["fwd"], sd, 0.046 * s * sqrt(float(j["w"])), 0.034 * s, plate, 3, HeroModels.gold())
					GothicForms.mantle(r, j, _cloth(Color("e6e0d4"), 1.0), 0.045, 1.02, 1.5).set_meta("bone", "torso")}
			rule = {"house": red_dk}
		"cinder_sworn":
			cls = "shaman"
			gear = {"body": "steel_robe", "head": "steel_hood"}
			weapon = "iron_dark"
			spec = {"build": {"skin": "4a3a34", "hair": "1a1210", "beard": 0.0},
				"deco": func(r: Node3D, j: Dictionary) -> void:
					_kit(r, j, "cinder_sworn")
					_eyes(r, j, Color("ff7a1a"), 1.3, 2.0)
					# Embers smouldering along the hem.
					var s: float = j["s"]
					for i in 5:
						var a := TAU * (i + 0.3) / 5.0
						HeroModels.blob(r, Vector3(cos(a) * 0.085, 0.03 + 0.012 * (i % 2), sin(a) * 0.075) * s, Vector3(0.007, 0.01, 0.007) * s, HeroModels.glow(Color("ff5a1a"), 2.4)).set_meta("bone", "torso")}
			rule = {"house": Color("ff6a1a"), "dye": [Color("2a2226"), 0.5], "glow": Color("ff6a1a")}
		"steward":
			# Lord-Steward Corvane Dell: robes of state, a chain of office, and a stolen crown set with embers.
			cls = "shaman"
			gear = {"body": "silver_robe", "head": ""}
			weapon = "silver_staff"
			seed_v = 4
			spec = {"face": "steward", "wtype": "staff", "moves": "cleric", "build": {"h": 1.4, "w": 1.05, "pose": "staff", "skin": "e8c8a8", "hair": "8a8a8a", "beard": 1.0},
				"head": func(r: Node3D, j: Dictionary) -> void:
					var s: float = j["s"]
					var up: Vector3 = j["up"]
					var gold := HeroModels.gold()
					var base := _hp(j, 0.0, 0.03, -0.002)
					HeroModels.tube(r, base, base + up * 0.02 * s, 0.049 * s, 0.051 * s, gold, 12)
					for i in 6:
						var a := TAU * i / 6.0
						var at := base + Vector3(cos(a) * 0.05, 0, sin(a) * 0.05) * s
						GothicForms.taper(r, at + up * 0.018 * s, at + up * (0.05 if i % 2 == 0 else 0.036) * s, 0.008 * s, 0.001 * s, gold, 0.0, 4, 2.0, true)
						if i % 2 == 0:
							HeroModels.blob(r, at + up * 0.01 * s + Vector3(cos(a), 0, sin(a)) * 0.004 * s, Vector3.ONE * 0.007 * s, HeroModels.glow(Color("ff6a1a"), 3.0)),
				"deco": func(r: Node3D, j: Dictionary) -> void:
					_kit(r, j, "steward")
					var s: float = j["s"]
					# The chain of office across the chest, with its seal.
					GothicForms.torso(r, j, HeroModels.gold(), 0.2, 0.214, 0.008)
					HeroModels.blob(r, (j["chest"] as Vector3) + (j["fwd"] as Vector3) * 0.07 * s + Vector3(0, 0.012 * s, 0), Vector3(0.014, 0.014, 0.005) * s, HeroModels.gold()).set_meta("bone", "torso")
					GothicHeroes._tattered_cape(r, j, Color("26142f"), 1.6, HeroModels.GOLD)}
			rule = {"house": Color("ff6a1a"), "dye": [Color("3a1f4a"), 0.6], "glow": Color("ff6a1a")}
		"sump_lurker":
			# Something pale and hunched that has lived in the dark under the town for a long time.
			cls = "fighter"
			gear = {"body": "", "head": ""}
			spec = {"face": "ghoul", "unarmed": true, "wtype": "axe", "build": {"h": 1.18, "w": 1.55, "pose": "crouch", "skin": "8f9a7e", "hair": "7f8a70", "shirt": "8f9a7e", "legs": "3c4636", "beard": 0.0, "bare_arms": true},
				"deco": func(r: Node3D, j: Dictionary) -> void:
					_kit(r, j, "sump_lurker")
					var s: float = j["s"]
					var up: Vector3 = j["up"]
					var fwd: Vector3 = j["fwd"]
					var hide := _cloth(Color("8f9a7e").darkened(0.25), 0.7)
					_eyes(r, j, Color("b8ff6a"), 1.5, 2.2)
					_claws(r, j, "l", 0.05)
					_claws(r, j, "r", 0.05)
					# A ridge of knuckled spine down a hunched back, and a rag at the hips.
					for i in 5:
						var at: Vector3 = (j["waist"] as Vector3).lerp(j["neck"], 0.12 + i * 0.2) - fwd * 0.05 * s
						GothicForms.taper(r, at, at - fwd * 0.03 * s + up * 0.012 * s, 0.012 * s, 0.002 * s, hide, 0.0, 4, 2.0, true).set_meta("bone", "torso")
					GothicForms.torso(r, j, _cloth(Color("2c3226"), 0.95), -0.045, 0.045, 0.006)
					# The puddle it stands in.
					var pud := HeroModels.tube(r, Vector3(0, 0.014, 0), Vector3(0, 0.02, 0), 0.2, 0.16, Models.mat(Color(0.2, 0.25, 0.18, 0.7)), 10)
					pud.set_meta("bone", "torso")
					pud.set_meta("ground", true)}
		_:
			return null
	var root := HeroModels.hero(cls, false, gear, weapon, seed_v, spec)
	# The puddle stays on the ground while the body moves.
	for n in root.find_children("*", "MeshInstance3D", true, false):
		if n.has_meta("ground"):
			var keep: Transform3D = (n as Node3D).global_transform if n.is_inside_tree() else Transform3D(Basis.IDENTITY, Vector3(0, 0.017, 0))
			n.get_parent().remove_child(n)
			root.add_child(n)
			(n as Node3D).transform = keep
	if not rule.is_empty():
		recolor(root, rule)
	return root

# ---------------------------------------------------------------- faction kits

const SPIRE_RED := Color("b01c1c")
const MARSH_TEAL := Color("2f8a7a")
const REED := Color("7f8a44")
const CLAN_BLUE := Color("3f5f96")
const CLAN_WHITE := Color("dcd6c8")
const EMBER := Color("ff6a1a")
const VERDIGRIS := Color("4f9a84")

## A point on the front of the trunk: x from -1 (its left edge) to 1, y in body heights
## above the pelvis, `lift` how far it stands off the bare body. back: the same behind.
static func _trunk(j: Dictionary, x: float, y: float, lift := 0.016, back := false) -> Vector3:
	var s: float = j["s"]
	var w: float = j["w"]
	var r := GothicForms._torso_at(y)
	var hw := r.x * w + lift
	var hd := r.y * sqrt(w) + lift
	var z := hd * pow(maxf(0.0, 1.0 - pow(absf(x), 2.4)), 1.0 / 2.4)
	return GothicForms.frame(j) * (Vector3(x * hw, y, r.z + (-z if back else z)) * s)

## A strap lying on the trunk from one point to another. Returns the points along it.
static func _strap(r: Node3D, j: Dictionary, looks: Array, x0: float, y0: float, x1: float, y1: float, wid: float, back := false, lift := 0.017) -> Array[Vector3]:
	var s: float = j["s"]
	var pts: Array[Vector3] = []
	var n := 8
	for i in n + 1:
		var t := float(i) / n
		pts.append(_trunk(j, lerpf(x0, x1, t), lerpf(y0, y1, t), lift, back))
	for i in n:
		GothicForms.taper(r, pts[i], pts[i + 1], wid * s, wid * s, looks[i % looks.size()], 0.0, 4, 2.0, true)
	return pts

## A flat shape (a badge's device) from 2D points: quads are [a, b, c, d], triangles [a, b, c],
## each point (u, v) in units of `size` on the plane at `at` spanned by `right` and `up`.
static func _device(r: Node3D, at: Vector3, right: Vector3, up: Vector3, size: float, shapes: Array, look: Material) -> void:
	for sh: Array in shapes:
		var p: Array[Vector3] = []
		for uv: Vector2 in sh:
			p.append(at + right * uv.x * size + up * uv.y * size)
		var rows: Array = [PackedVector3Array([p[0], p[1]]), PackedVector3Array([p[2], p[3] if p.size() > 3 else p[2]])]
		GothicForms.shell(r, rows, look)

const DEVICES := {
	# A black tower between two lesser ones.
	"spire": [[Vector2(-0.3, -0.7), Vector2(0.3, -0.7), Vector2(0, 0.95)], [Vector2(-0.8, -0.7), Vector2(-0.36, -0.7), Vector2(-0.58, 0.15)], [Vector2(0.36, -0.7), Vector2(0.8, -0.7), Vector2(0.58, 0.15)]],
	# Three mountain peaks.
	"peaks": [[Vector2(-0.42, -0.6), Vector2(0.42, -0.6), Vector2(0, 0.8)], [Vector2(-0.9, -0.6), Vector2(-0.2, -0.6), Vector2(-0.55, 0.25)], [Vector2(0.2, -0.6), Vector2(0.9, -0.6), Vector2(0.55, 0.25)]],
	# Three reeds, the middle one tallest.
	"reeds": [[Vector2(-0.07, -0.8), Vector2(0.07, -0.8), Vector2(-0.07, 0.5), Vector2(0.07, 0.5)], [Vector2(-0.14, 0.4), Vector2(0.14, 0.4), Vector2(0.0, 0.95)],
		[Vector2(-0.52, -0.8), Vector2(-0.4, -0.8), Vector2(-0.6, 0.1), Vector2(-0.48, 0.1)], [Vector2(-0.66, 0.05), Vector2(-0.42, 0.05), Vector2(-0.58, 0.5)],
		[Vector2(0.4, -0.8), Vector2(0.52, -0.8), Vector2(0.48, 0.1), Vector2(0.6, 0.1)], [Vector2(0.42, 0.05), Vector2(0.66, 0.05), Vector2(0.58, 0.5)]],
	# A flame.
	"flame": [[Vector2(-0.45, -0.3), Vector2(0.45, -0.3), Vector2(0.05, 0.95)], [Vector2(-0.45, -0.3), Vector2(0.45, -0.3), Vector2(0, -0.8)], [Vector2(-0.7, 0.0), Vector2(-0.3, -0.5), Vector2(-0.4, 0.5)]],
}

## A round badge on the chest carrying the faction's device.
static func _badge(r: Node3D, j: Dictionary, device: String, field: Material, look: Material, size := 0.026, y := 0.178) -> void:
	var s: float = j["s"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var at := _trunk(j, 0.0, y, 0.02)
	HeroModels.tube(r, at - fwd * 0.004 * s, at + fwd * 0.004 * s, size * 1.25 * s, size * 1.15 * s, field, 8)
	_device(r, at + fwd * 0.0055 * s, up.cross(fwd).normalized(), up, size * s, DEVICES[device], look)

## Short spikes standing out of each shoulder.
static func _spikes(r: Node3D, j: Dictionary, look: Material, n := 2, length := 0.045) -> void:
	var s: float = j["s"]
	var up: Vector3 = j["up"]
	var sw := sqrt(float(j["w"]))
	for sd: float in [-1.0, 1.0]:
		var sh: Vector3 = j["shoulder_r"] if sd > 0.0 else j["shoulder_l"]
		for i in n:
			var lean := (float(i) - (n - 1) * 0.5) * 0.7
			var dir := (up * 0.8 + Vector3(sd * 0.75, 0, lean * 0.5)).normalized()
			var a := sh + up * 0.03 * s * sw + Vector3(sd * 0.012 * s, 0, lean * 0.022 * s)
			GothicForms.taper(r, a, a + dir * (0.028 * sw + length) * s, 0.009 * s, 0.001 * s, look, 0.0, 4, 2.0, true)

## A small skull hung as a trophy, facing `out`.
static func _trophy(r: Node3D, at: Vector3, out: Vector3, size: float) -> void:
	var bone := _cloth(BONE.darkened(0.06), 0.55)
	var dark := _cloth(Color("140f12"), 0.95)
	var side := out.cross(Vector3.UP).normalized()
	HeroModels.limb(r, at + Vector3(0, size * 2.2, 0), at + Vector3(0, size * 0.8, 0), size * 0.12, _cloth(Color("3b2615"), 0.8))
	HeroModels.blob(r, at, Vector3(size, size * 1.05, size), bone)
	HeroModels.blob(r, at + Vector3(0, -size * 0.85, 0) + out * size * 0.25, Vector3(size * 0.62, size * 0.5, size * 0.62), bone)
	for sd: float in [-1.0, 1.0]:
		HeroModels.blob(r, at + out * size * 0.82 + side * sd * size * 0.4 + Vector3(0, size * 0.05, 0), Vector3.ONE * size * 0.3, dark)

## Tufts of fur standing round a limb (a boot top or a bracer).
static func _fur_ring(r: Node3D, at: Vector3, axis: Vector3, rad: float, look: Material, bone: String, n := 7) -> void:
	var ax := axis.normalized()
	var x := ax.cross(Vector3(0.3, 0.2, 1.0)).normalized()
	var z := ax.cross(x)
	for i in n:
		var a := TAU * i / n
		var out := x * cos(a) + z * sin(a)
		GothicForms.taper(r, at + out * rad * 0.75, at + out * rad * 1.35 - ax * rad * 0.9, rad * 0.42, rad * 0.06, look, 0.0, 4, 2.0, true).set_meta("bone", bone)

## Beads or chain links strung through the points.
static func _beads(r: Node3D, pts: Array[Vector3], size: float, look: Material, every := 1) -> void:
	for i in range(0, pts.size(), every):
		HeroModels.blob(r, pts[i], Vector3.ONE * size, look)

## A band round the upper arm.
static func _armband(r: Node3D, j: Dictionary, side: String, look: Material) -> void:
	var s: float = j["s"]
	var a: Vector3 = j["shoulder_" + side]
	var b: Vector3 = j["elbow_" + side]
	var d := (b - a).normalized()
	var at := a.lerp(b, 0.62)
	var rad := 0.027 * s * sqrt(float(j["w"])) * float(j.get("limb", 1.0))
	HeroModels.tube(r, at - d * 0.008 * s, at + d * 0.008 * s, rad, rad * 0.96, look, 8).set_meta("bone", "uarm_" + side)

## Where things hang from the belt behind the hip, clear of the hands and thighs.
static func _hip(j: Dictionary, side: float, back := true) -> Vector3:
	var s: float = j["s"]
	var w: float = j["w"]
	if back:
		return GothicForms.frame(j) * (Vector3(side * 0.036 * w, 0.012, -(0.047 * sqrt(w) + 0.02)) * s)
	return GothicForms.frame(j) * (Vector3(side * 0.03 * w, 0.004, 0.045 * sqrt(w) + 0.024) * s)

## A dagger sheathed on a strap: hilt up, lying flat to the body.
static func _knife(r: Node3D, at: Vector3, out: Vector3, s: float) -> void:
	var a := at + out * 0.006 * s
	GothicForms.taper(r, a + Vector3(0, 0.004 * s, 0), a + Vector3(0, -0.03 * s, 0), 0.0055 * s, 0.002 * s, _cloth(Color("2a1d14"), 0.7), 0.0, 4, 2.0, true)
	GothicForms.taper(r, a + Vector3(0, 0.004 * s, 0), a + Vector3(0, 0.02 * s, 0), 0.0032 * s, 0.0032 * s, HeroModels.metal(HeroModels.STEEL, 0.6), 0.0, 4, 2.0, true)

## A mushroom growing out of a body.
static func _mushroom(r: Node3D, at: Vector3, dir: Vector3, size: float, bone: String) -> void:
	var d := dir.normalized()
	GothicForms.taper(r, at, at + d * size, size * 0.2, size * 0.16, _cloth(Color("cfc8a8"), 0.8), 0.0, 5, 2.0, true).set_meta("bone", bone)
	HeroModels.tube(r, at + d * size * 0.9, at + d * size * 1.35, size * 0.55, size * 0.12, _cloth(Color("7a9a3a"), 0.7), 7).set_meta("bone", bone)

## Bare muscle on the trunk: chest, stomach and collarbones.
static func _brawn(r: Node3D, j: Dictionary, skin: Material) -> void:
	var s: float = j["s"]
	var w: float = j["w"]
	var ln := _lean(j)
	for sd: float in [-1.0, 1.0]:
		HeroModels.blob(r, _trunk(j, sd * 0.42, 0.192, -0.004), Vector3(0.034 * w, 0.024, 0.014) * s, skin, ln)
		GothicForms.taper(r, _trunk(j, sd * 0.1, 0.24, 0.0), _trunk(j, sd * 0.8, 0.236, 0.0), 0.006 * s, 0.005 * s, skin, 0.0, 4, 2.0, true)
		for i in 3:
			HeroModels.blob(r, _trunk(j, sd * 0.24, 0.07 + i * 0.034, -0.005), Vector3(0.016 * w, 0.014, 0.009) * s, skin, ln)

## The detail that marks a foe as its faction's: device, colours, signature gear, trophies.
static func _kit(r: Node3D, j: Dictionary, type_id: String) -> void:
	var first := r.get_child_count()
	var s: float = j["s"]
	var w: float = j["w"]
	var up: Vector3 = j["up"]
	var fwd: Vector3 = j["fwd"]
	var iron := HeroModels.metal(Color("2c2c34"), 0.3)
	var leather := _cloth(Color("4a3220"), 0.7)
	var gold := HeroModels.gold()
	var heads: Array[Node] = []
	match type_id:
		# Blackspire: black iron, spikes, crimson, the three black towers, and trophies.
		"raider", "warlord":
			var boss := type_id == "warlord"
			_badge(r, j, "spire", _cloth(SPIRE_RED, 0.8), gold if boss else _cloth(Color("121014"), 0.6), 0.03 if boss else 0.026)
			_spikes(r, j, iron, 3 if boss else 2, 0.05 if boss else 0.035)
			var pts := _strap(r, j, [leather], 0.75, 0.225, -0.8, 0.07, 0.008)
			_beads(r, pts, 0.005 * s, iron, 2)
			_armband(r, j, "l", _cloth(SPIRE_RED, 0.85))
			_armband(r, j, "r", _cloth(SPIRE_RED, 0.85))
			if boss:
				for sd: float in [-1.0, 1.0]:
					_trophy(r, _hip(j, sd * 1.6, false) - Vector3(0, 0.03 * s, 0), fwd, 0.016 * s)
					# Chains from the pauldrons to the breastplate.
					var chain: Array[Vector3] = []
					for i in 6:
						var t := i / 5.0
						chain.append(_trunk(j, sd * lerpf(0.85, 0.2, t), lerpf(0.235, 0.2, t) - sin(t * PI) * 0.02, 0.02))
					_beads(r, chain, 0.0045 * s, gold)
			else:
				_trophy(r, _hip(j, -1.0) - Vector3(0, 0.03 * s, 0), -fwd, 0.015 * s)
				for sd: float in [-1.0, 1.0]:
					var k := r.get_child_count()
					HeroModels.blob(r, _hp(j, sd * 0.025, -0.008, 0.036), Vector3(0.009, 0.003, 0.004) * s, _cloth(SPIRE_RED, 0.6), _lean(j) + Vector3(0, 0, sd * 30.0))
					heads.append(r.get_child(k))
		# Reedmarsh: river folk in reed capes, with rope, knives, charms of fishbone and heron feathers.
		"marsh_raider", "raider_captain":
			var boss := type_id == "raider_captain"
			var teal := _cloth(MARSH_TEAL, 0.8)
			if boss:
				_badge(r, j, "reeds", teal, gold, 0.024, 0.2)
				var pts := _strap(r, j, [leather], 0.7, 0.23, -0.85, 0.075, 0.009)
				for i in [2, 4, 6]:
					_knife(r, pts[i], fwd, s)
				# A heron's feather in the hat.
				var k := r.get_child_count()
				var base := _hp(j, 0.045, 0.05, -0.01)
				GothicForms._feather(r, base, (up * 0.8 - fwd * 0.7 + Vector3(0.25, 0, 0)).normalized(), Vector3(1, 0, 0), 0.13 * s, 0.03 * s, _cloth(Color("e8eef0"), 0.6))
				heads.append(r.get_child(k))
			else:
				# A cape of cut reeds down the back.
				for i in 9:
					var x := (i - 4) / 4.0
					var top := _trunk(j, x * 0.85, 0.232, 0.018, true)
					var len := (0.2 + 0.05 * sin(i * 2.3)) * s
					GothicForms.sheet(r, top - Vector3(0, len * 0.5, 0) - fwd * 0.012 * s * (1.0 - absf(x)), Vector3(0.024 * w * s, len, 0.006 * s), _cloth(REED.darkened(0.12 * (i % 3)), 0.95), Vector3(7, 0, -x * 7.0))
				var pts := _strap(r, j, [_cloth(Color("b8a878"), 0.9)], -0.6, 0.235, 0.6, 0.235, 0.0035, false, 0.02)
				for i in [3, 4, 5]:
					GothicForms.taper(r, pts[i], pts[i] - up * 0.022 * s + fwd * 0.004 * s, 0.004 * s, 0.0008 * s, _cloth(BONE, 0.4), 0.0, 4, 2.0, true)
			_armband(r, j, "l", teal)
			# A coil of rope on the front of the belt, on the side away from the sash ends.
			var hip := _hip(j, -1.5 if boss else 1.5, false)
			GothicHeroes._ring(r, hip - Vector3(0, 0.022 * s, 0), fwd, 0.017 * s, 0.005 * s, _cloth(Color("a8946a"), 0.95))
		# Kharrow: mountain clans in steel and white fur, clan plaid, three peaks.
		"kharrow_pike", "warmarshal":
			var boss := type_id == "warmarshal"
			var plaid: Array = [_cloth(CLAN_BLUE, 0.85), _cloth(CLAN_BLUE, 0.85), _cloth(CLAN_WHITE, 0.85), _cloth(CLAN_BLUE.darkened(0.35), 0.85)]
			_strap(r, j, plaid, -0.78, 0.215, 0.8, 0.06, 0.013, false, 0.019)
			_strap(r, j, plaid, -0.78, 0.215, 0.8, 0.06, 0.013, true, 0.019)
			var k0 := r.get_child_count()
			_badge(r, j, "peaks", _cloth(CLAN_BLUE, 0.8), gold if boss else _cloth(CLAN_WHITE, 0.6), 0.022 if boss else 0.018, 0.118)
			var fur := _cloth(CLAN_WHITE, 1.0)
			for side: String in ["l", "r"]:
				if j.has("knee_" + side):
					var knee: Vector3 = j["knee_" + side]
					var foot: Vector3 = j["foot_" + side]
					_fur_ring(r, knee.lerp(foot + Vector3(0, 0.03 * s, 0), 0.42), knee - foot, 0.03 * s * sqrt(w), fur, "shin_" + side)
				var el: Vector3 = j["elbow_" + side]
				var hand: Vector3 = j["hand_" + side]
				_fur_ring(r, el.lerp(hand, 0.45), el - hand, 0.021 * s * sqrt(w), fur, "farm_" + side, 6)
			if boss:
				# A braid bead of gold either side of the beard.
				for sd: float in [-1.0, 1.0]:
					var k := r.get_child_count()
					HeroModels.blob(r, _hp(j, sd * 0.02, -0.062, 0.03), Vector3.ONE * 0.006 * s, gold)
					heads.append(r.get_child(k))
		# The Cinder-sworn: ash and iron, chains, censers, and fire showing through the cracks.
		"cinder_sworn", "steward":
			var boss := type_id == "steward"
			var ember := HeroModels.glow(EMBER, 2.2)
			_badge(r, j, "flame", iron, ember, 0.022 if not boss else 0.02, 0.15 if not boss else 0.13)
			# A chain belt, and a censer smouldering on a chain at the hip.
			var belt: Array[Vector3] = []
			for i in 14:
				var a := TAU * i / 14.0
				belt.append(GothicForms.frame(j) * (Vector3(sin(a) * (0.064 * w + 0.016), 0.058, cos(a) * (0.046 * sqrt(w) + 0.016)) * s))
			_beads(r, belt, 0.0055 * s, iron)
			for sd: float in ([-1.0, 1.0] if boss else [-1.0]):
				var top := GothicForms.frame(j) * (Vector3(sd * (0.064 * w + 0.02), 0.055, -0.012) * s)
				var links: Array[Vector3] = []
				for i in 5:
					links.append(top - Vector3(0, 0.014 * i * s, 0))
				_beads(r, links, 0.0045 * s, iron)
				var c := top - Vector3(0, 0.082 * s, 0)
				HeroModels.tube(r, c - Vector3(0, 0.014 * s, 0), c + Vector3(0, 0.004 * s, 0), 0.011 * s, 0.016 * s, iron, 6)
				HeroModels.tube(r, c + Vector3(0, 0.004 * s, 0), c + Vector3(0, 0.02 * s, 0), 0.016 * s, 0.003 * s, iron, 6)
				HeroModels.blob(r, c + Vector3(0, 0.003 * s, 0), Vector3(0.0175, 0.004, 0.0175) * s, ember)
			# Cracks of fire across the chest.
			for crack: Array in [[-0.55, 0.215, -0.3, 0.19, -0.42, 0.165], [0.5, 0.2, 0.3, 0.172, 0.46, 0.148], [-0.2, 0.105, -0.05, 0.085, -0.22, 0.07]]:
				for i in 2:
					GothicForms.taper(r, _trunk(j, crack[i * 2], crack[i * 2 + 1], 0.0165), _trunk(j, crack[i * 2 + 2], crack[i * 2 + 3], 0.0165), 0.0028 * s, 0.0012 * s, ember, 0.0, 4, 2.0, true)
			_spikes(r, j, _cloth(Color("1a1416"), 0.9), 2, 0.02 if not boss else 0.03)
		# Goblins: scrap and bone, and red paint.
		"goblin":
			var pts: Array[Vector3] = []
			for i in 7:
				var t := i / 6.0
				pts.append(_trunk(j, lerpf(-0.6, 0.6, t), 0.235 - sin(t * PI) * 0.045, 0.02))
			for p: Vector3 in pts:
				GothicForms.taper(r, p, p - up * 0.02 * s + fwd * 0.003 * s, 0.0045 * s, 0.0008 * s, _cloth(BONE, 0.4), 0.0, 4, 2.0, true)
			GothicForms.pauldron(r, j["shoulder_l"], up, fwd, -1.0, 0.036 * s * sqrt(w), 0.028 * s, HeroModels.metal(Color("7a4a2c"), 0.12), 1)
			_armband(r, j, "r", _cloth(SPIRE_RED, 0.85))
			_trophy(r, _hip(j, 1.0) - Vector3(0, 0.03 * s, 0), -fwd, 0.013 * s)
			for sd: float in [-1.0, 1.0]:
				var k := r.get_child_count()
				HeroModels.blob(r, _hp(j, sd * 0.026, -0.01, 0.035), Vector3(0.01, 0.0032, 0.004) * s, _cloth(SPIRE_RED, 0.6), _lean(j) + Vector3(0, 0, sd * -35.0))
				heads.append(r.get_child(k))
		# The crypt: green bronze, a shroud in strips, the arrow that did it.
		"skeleton":
			var bronze := HeroModels.metal(VERDIGRIS, 0.2)
			GothicForms.pauldron(r, j["shoulder_r"], up, fwd, 1.0, 0.03 * s, 0.026 * s, bronze, 2)
			for i in 6:
				var x := (i - 2.5) / 2.5
				var top := _trunk(j, x * 0.8, 0.24, 0.012, true)
				var len := (0.13 + 0.07 * absf(sin(i * 1.9))) * s
				GothicForms.sheet(r, top - Vector3(0, len * 0.5, 0), Vector3(0.022 * s, len, 0.005 * s), _cloth(Color("8a8478").darkened(0.1 * (i % 2)), 0.95), Vector3(6, 0, -x * 5.0))
			var a := _trunk(j, -0.45, 0.17, 0.0, true)
			var shaft := (Vector3(-0.3, 0.35, -1.0)).normalized()
			HeroModels.limb(r, a + shaft * 0.02 * s, a + shaft * 0.11 * s, 0.003 * s, _cloth(Color("6a4a2a"), 0.7))
			for q in 2:
				GothicForms.sheet(r, a + shaft * 0.098 * s, Vector3(0.02, 0.022, 0.002) * s, _cloth(Color("b8b0a0"), 0.8), Vector3(70, q * 90.0, 0))
			GothicHeroes._ring(r, (j["neck"] as Vector3) - up * 0.004 * s, up, 0.027 * s, 0.005 * s, bronze)
		# Outlaws of the wood: pelts, feathers, snares and too many knives.
		"poacher":
			var k := r.get_child_count()
			GothicForms._feather(r, _hp(j, 0.05, 0.046, 0.0), (up * 0.85 - fwd * 0.5 + Vector3(0.3, 0, 0)).normalized(), Vector3(1, 0, 0), 0.1 * s, 0.022 * s, _cloth(Color("b0522a"), 0.6))
			heads.append(r.get_child(k))
			GothicForms.mantle(r, j, _cloth(Color("6a5238"), 1.0), 0.03, 0.72, 1.3)
			for sd: float in [-1.0, 1.0]:
				# A brace of rabbits at the back of the belt.
				var hip := _hip(j, sd * 1.2)
				var pelt := _cloth(Color("9a8a74") if sd > 0.0 else Color("7a6a58"), 1.0)
				GothicForms.taper(r, hip - Vector3(0, 0.01 * s, 0), hip - Vector3(0, 0.085 * s, 0), 0.012 * s, 0.017 * s, pelt, 0.0, 5, 2.0, true)
				GothicForms.taper(r, hip - Vector3(0, 0.085 * s, 0), hip - Vector3(sd * 0.006 * s, 0.125 * s, 0), 0.006 * s, 0.002 * s, pelt, 0.0, 4, 2.0, true)
			GothicHeroes._ring(r, _hip(j, 0.0) - Vector3(0, 0.02 * s, 0.004 * s), fwd, 0.018 * s, 0.004 * s, _cloth(Color("a8946a"), 0.95))
		"cutthroat":
			var pts := _strap(r, j, [leather], 0.7, 0.225, -0.8, 0.075, 0.008)
			for i in [2, 4, 6]:
				_knife(r, pts[i], fwd, s)
			GothicForms.torso(r, j, _cloth(SPIRE_RED.darkened(0.2), 0.85), 0.236, 0.262, 0.008)
			var purse := _hip(j, -1.0, false) - Vector3(0.02 * s * w, 0.03 * s, 0)
			HeroModels.blob(r, purse, Vector3(0.014, 0.017, 0.012) * s, _cloth(Color("6a4a2a"), 0.8))
			HeroModels.blob(r, purse + Vector3(0, 0.017 * s, 0), Vector3(0.006, 0.004, 0.006) * s, gold)
		# The undercroft: pale muscle, fungus, and the irons it once wore.
		"sump_lurker":
			_brawn(r, j, _cloth(Color("8f9a7e").darkened(0.08), 0.6))
			for spot: Array in [[-0.6, 0.235, 0.03], [0.35, 0.24, 0.024], [0.7, 0.2, 0.02], [-0.2, 0.19, 0.022], [0.1, 0.13, 0.018]]:
				_mushroom(r, _trunk(j, spot[0], spot[1], 0.0, true), up * 0.6 - fwd, float(spot[2]) * s, "torso")
			for side: String in ["l", "r"]:
				var el: Vector3 = j["elbow_" + side]
				var hand: Vector3 = j["hand_" + side]
				var at := el.lerp(hand, 0.72)
				GothicHeroes._ring(r, at, hand - el, 0.019 * s * sqrt(w), 0.005 * s, HeroModels.metal(Color("5a4a40"), 0.1)).set_meta("bone", "farm_" + side)
				for i in 3:
					HeroModels.blob(r, at + (el - hand).normalized().cross(fwd).normalized() * 0.0 + Vector3(0, -(0.026 + 0.011 * i) * s, -0.012 * s), Vector3.ONE * 0.0048 * s, HeroModels.metal(Color("5a4a40"), 0.1)).set_meta("bone", "farm_" + side)
	for n in heads:
		n.set_meta("bone", "head")
	for i in range(first, r.get_child_count()):
		var n := r.get_child(i)
		n.set_meta("kit", true)
		n.set_meta("shaped", true)
		if not n.has_meta("bone"):
			n.set_meta("bone", "torso")

# ---------------------------------------------------------------- recolouring

## Repaints a finished model. rule: "house" (what the kingdom's red becomes), "tint" (a
## colour multiplied into everything but skin, gold and lights), "dye" ([colour, strength]:
## pulls dyed cloth toward one colour). Shared materials are copied, never changed.
static func recolor(root: Node, rule: Dictionary) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var m := mi.material_override as StandardMaterial3D
		if m == null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mi.has_meta("kit"):
			continue
		var c := m.albedo_color
		var out := c
		if m.emission_enabled:
			# Lights (orbs, staff heads, eyes) all burn the one colour.
			if rule.has("glow") and c.s > 0.15:
				out = rule["glow"]
		else:
			out = _repaint(c, m.metallic, rule)
		if out.is_equal_approx(c):
			continue
		var key := "%d|%s" % [m.get_instance_id(), out.to_html(false)]
		if not _remat.has(key):
			var copy := m.duplicate() as StandardMaterial3D
			copy.albedo_color = out
			if copy.emission_enabled:
				copy.emission = out
			_remat[key] = copy
		mi.material_override = _remat[key]

static func _repaint(c: Color, metallic: float, rule: Dictionary) -> Color:
	var house := HeroModels.HOUSE
	if rule.has("map"):
		var swaps: Dictionary = rule["map"]
		if swaps.has(c.to_html(false)):
			return swaps[c.to_html(false)]
	var reddish := c.s > 0.55 and (c.h < 0.035 or c.h > 0.965)
	if reddish and rule.has("house"):
		var to: Color = rule["house"]
		return Color.from_hsv(to.h, to.s, clampf(to.v * c.v / house.v, 0.0, 1.0))
	var is_gold := metallic > 0.4 and c.h > 0.08 and c.h < 0.15 and c.s > 0.45
	var is_skin := metallic < 0.1 and c.h > 0.04 and c.h < 0.12 and c.s > 0.2 and c.s < 0.62 and c.v > 0.55
	if is_gold or is_skin or reddish:
		return c
	var out := c
	if rule.has("dye") and metallic < 0.3 and c.s > 0.22:
		var dye: Array = rule["dye"]
		var to: Color = dye[0]
		var k: float = dye[1]
		out = Color.from_hsv(to.h, lerpf(c.s, to.s, 0.8), lerpf(c.v, c.v * k + to.v * 0.3, 0.85))
	if rule.has("tint"):
		var t: Color = rule["tint"]
		out = Color(out.r * t.r, out.g * t.g, out.b * t.b)
	return out

# ---------------------------------------------------------------- beasts

static func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var p := Node3D.new()
	parent.add_child(p)
	p.position = at
	return p

## A leg hanging from a pivot at the hip: thigh, shank and paw, all in the pivot's space.
static func _beast_leg(body: Node3D, hip: Vector3, knee: Vector3, paw: Vector3, r: float, fur: Material, dark: Material) -> Node3D:
	var p := _pivot(body, hip)
	GothicForms.taper(p, Vector3.ZERO, knee - hip, r, r * 0.52, fur, 0.12, 6, 2.0, true)
	GothicForms.taper(p, knee - hip, paw + Vector3(0, r * 0.5, 0) - hip, r * 0.5, r * 0.38, dark, 0.0, 6, 2.0, true)
	GothicForms.barrel(p, paw + Vector3(0, r * 0.3, r * 0.3) - hip, Vector3(0, 0, 1), [[-r * 0.8, r * 0.4, r * 0.34], [0.0, r * 0.62, r * 0.4], [r * 0.9, r * 0.5, r * 0.2]], 1.0, dark, 2.3, 6, true)
	return p

static func _wolf() -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var trunk := Node3D.new()      # everything but the legs, set lower than first drawn
	trunk.position.y = -0.055
	body.add_child(trunk)
	var fur_c := Color("5c5e68")
	var fur := _cloth(fur_c, 0.9)
	var pale := _cloth(fur_c.lightened(0.22), 0.9)
	var dark := _cloth(fur_c.darkened(0.4), 0.85)
	# A deep chest, a tucked belly and narrow hips; a ruff of pale fur round the neck.
	GothicForms.barrel(trunk, Vector3(0, 0.31, 0), Vector3(0, 0, 1), [[-0.24, 0.02, 0.03, 0.02], [-0.18, 0.062, 0.075, 0.01], [-0.05, 0.062, 0.07, 0.022],
		[0.08, 0.08, 0.108, 0.0], [0.17, 0.076, 0.1, 0.012], [0.235, 0.04, 0.055, 0.035]], 1.0, fur, 1.5, 8, true)
	GothicForms.barrel(trunk, Vector3(0, 0.345, 0.13), Vector3(0, 0.4, 1), [[-0.07, 0.07, 0.085], [0.0, 0.096, 0.118], [0.065, 0.07, 0.085], [0.1, 0.035, 0.045]], 1.0, pale, 1.5, 8, true)
	# Hackles along the spine.
	for i in 5:
		var z := 0.1 - i * 0.075
		GothicForms.taper(trunk, Vector3(0, 0.39 - i * 0.004, z), Vector3(0, 0.425 - i * 0.006, z - 0.045), 0.013, 0.002, dark, 0.0, 4, 2.0, true)
	# Head: a wedge of a skull, a long muzzle, a jaw that drops, upright ears.
	var head := _pivot(trunk, Vector3(0, 0.385, 0.2))
	var ax := Vector3(0, -0.2, 1)
	GothicForms.barrel(head, Vector3(0, 0.035, 0.09), ax, [[-0.08, 0.04, 0.045], [-0.03, 0.066, 0.06], [0.02, 0.052, 0.048], [0.055, 0.03, 0.03], [0.15, 0.023, 0.021], [0.168, 0.009, 0.009]], 1.0, fur, 1.6, 8, true)
	HeroModels.blob(head, Vector3(0, 0.012, 0.258), Vector3(0.011, 0.009, 0.01), _cloth(Color("15121a"), 0.4))
	var jaw := _pivot(head, Vector3(0, 0.0, 0.11))
	GothicForms.barrel(jaw, Vector3(0, -0.012, 0.03), ax, [[-0.04, 0.03, 0.012], [0.03, 0.024, 0.012], [0.1, 0.016, 0.008], [0.118, 0.005, 0.004]], 1.0, dark, 2.3, 6, true)
	for sd: float in [-1.0, 1.0]:
		GothicForms.taper(head, Vector3(sd * 0.036, 0.075, 0.06), Vector3(sd * 0.048, 0.13, 0.045), 0.02, 0.002, dark, 0.0, 4, 2.0, true)
		HeroModels.blob(head, Vector3(sd * 0.034, 0.05, 0.135), Vector3(0.008, 0.006, 0.006), HeroModels.glow(Color("ff3a1c"), 1.0))
		GothicForms.taper(head, Vector3(sd * 0.014, -0.002, 0.225), Vector3(sd * 0.014, -0.028, 0.228), 0.004, 0.0006, _cloth(BONE, 0.4), 0.0, 4, 2.0, true)
		GothicForms.taper(jaw, Vector3(sd * 0.012, -0.012, 0.12), Vector3(sd * 0.012, 0.01, 0.124), 0.0034, 0.0006, _cloth(BONE, 0.4), 0.0, 4, 2.0, true)
	var legs: Array = []
	for sd: float in [-1.0, 1.0]:
		legs.append(_beast_leg(body, Vector3(sd * 0.06, 0.225, 0.15), Vector3(sd * 0.062, 0.115, 0.165), Vector3(sd * 0.062, 0.0, 0.15), 0.034, fur, dark))
	for sd: float in [-1.0, 1.0]:
		legs.append(_beast_leg(body, Vector3(sd * 0.058, 0.225, -0.15), Vector3(sd * 0.064, 0.125, -0.2), Vector3(sd * 0.064, 0.0, -0.17), 0.042, fur, dark))
	var tail := _pivot(trunk, Vector3(0, 0.33, -0.22))
	GothicForms.taper(tail, Vector3.ZERO, Vector3(0, -0.07, -0.13), 0.026, 0.034, fur, 0.0, 6, 2.0, true)
	GothicForms.taper(tail, Vector3(0, -0.07, -0.13), Vector3(0, -0.1, -0.25), 0.034, 0.004, pale, 0.0, 6, 2.0, true)
	root.set_meta("beast", {"kind": "wolf", "body": body, "legs": legs, "head": head, "jaw": jaw, "tail": tail, "gait": 13.0, "reach": 0.1})
	return root

static func _rat() -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var fur_c := Color("564a40")
	var fur := _cloth(fur_c, 0.9)
	var dark := _cloth(fur_c.darkened(0.35), 0.85)
	var pink := _cloth(Color("c98686"), 0.6)
	# A humped back over a low belly.
	GothicForms.barrel(body, Vector3(0, 0.14, -0.02), Vector3(0, 0, 1), [[-0.2, 0.02, 0.025, -0.02], [-0.13, 0.085, 0.085, 0.0], [-0.02, 0.105, 0.115, 0.03],
		[0.09, 0.085, 0.088, 0.008], [0.16, 0.05, 0.055, -0.012]], 1.0, fur, 1.6, 8, true)
	for i in 4:
		var z := 0.06 - i * 0.06
		GothicForms.taper(body, Vector3(0, 0.258 - absf(i - 1.2) * 0.018, z), Vector3(0, 0.282 - absf(i - 1.2) * 0.02, z - 0.03), 0.01, 0.002, dark, 0.0, 4, 2.0, true)
	var head := _pivot(body, Vector3(0, 0.16, 0.13))
	var ax := Vector3(0, -0.12, 1)
	GothicForms.barrel(head, Vector3(0, 0.01, 0.06), ax, [[-0.06, 0.045, 0.045], [0.0, 0.058, 0.052], [0.06, 0.034, 0.032], [0.125, 0.014, 0.013], [0.14, 0.006, 0.006]], 1.0, fur, 1.7, 8, true)
	HeroModels.blob(head, Vector3(0, -0.006, 0.2), Vector3(0.009, 0.008, 0.008), pink)
	var jaw := _pivot(head, Vector3(0, -0.012, 0.07))
	GothicForms.barrel(jaw, Vector3(0, -0.012, 0.02), ax, [[-0.03, 0.026, 0.01], [0.04, 0.02, 0.01], [0.09, 0.008, 0.005]], 1.0, dark, 2.3, 6, true)
	for sd: float in [-1.0, 1.0]:
		GothicForms.taper(head, Vector3(sd * 0.04, 0.045, 0.04), Vector3(sd * 0.068, 0.1, 0.03), 0.03, 0.016, pink, 0.0, 5, 2.0, true)
		HeroModels.blob(head, Vector3(sd * 0.03, 0.03, 0.1), Vector3(0.007, 0.007, 0.006), HeroModels.glow(Color("ff3a1c"), 1.0))
		GothicForms.taper(head, Vector3(sd * 0.005, -0.012, 0.185), Vector3(sd * 0.005, -0.04, 0.186), 0.0045, 0.002, _cloth(Color("e8d8a0"), 0.4), 0.0, 4, 2.0, true)
		# Whiskers.
		HeroModels.limb(head, Vector3(sd * 0.012, -0.004, 0.18), Vector3(sd * 0.07, 0.004, 0.17), 0.001, dark)
		HeroModels.limb(head, Vector3(sd * 0.012, -0.008, 0.18), Vector3(sd * 0.066, -0.024, 0.165), 0.001, dark)
	var legs: Array = []
	for sd: float in [-1.0, 1.0]:
		legs.append(_beast_leg(body, Vector3(sd * 0.075, 0.1, 0.1), Vector3(sd * 0.082, 0.05, 0.115), Vector3(sd * 0.082, 0.0, 0.11), 0.024, fur, pink))
	for sd: float in [-1.0, 1.0]:
		legs.append(_beast_leg(body, Vector3(sd * 0.08, 0.11, -0.1), Vector3(sd * 0.09, 0.055, -0.07), Vector3(sd * 0.09, 0.0, -0.09), 0.034, fur, pink))
	# A long bare tail that trails on the ground.
	var tail := _pivot(body, Vector3(0, 0.12, -0.2))
	var prev := Vector3.ZERO
	for i in 5:
		var nxt := prev + Vector3(0.012 * sin(i * 1.3), -0.022 if i < 3 else 0.004, -0.085)
		GothicForms.taper(tail, prev, nxt, 0.016 - i * 0.003, 0.013 - i * 0.003, pink, 0.0, 5, 2.0, true)
		prev = nxt
	root.set_meta("beast", {"kind": "rat", "body": body, "legs": legs, "head": head, "jaw": jaw, "tail": tail, "gait": 18.0, "reach": 0.07})
	return root

## Morvaunt, the Hoard-Mother: an old red-gold dragon, coins still stuck in her scales.
static func _dragon() -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.scale = Vector3.ONE * 2.6
	root.add_child(body)
	HeroModels._shape = true
	HeroModels._wyvern(body, 0, false, Models.ENEMY, false, true)
	HeroModels._shape = false
	var horn := _cloth(Color("2a1a16"), 0.45)
	var gold := HeroModels.gold()
	var n0 := Vector3(0, 0.58, 0.26)
	var n1 := Vector3(0, 0.78, 0.4)
	var n2 := Vector3(0, 0.92, 0.5)
	# A crown of horns: two long ones swept back, two short ones at the jaw.
	for sd: float in [-1.0, 1.0]:
		GothicForms.taper(body, n2 + Vector3(sd * 0.04, 0.05, 0.0), n2 + Vector3(sd * 0.075, 0.13, -0.1), 0.02, 0.012, horn, 0.0, 5, 2.0, true)
		GothicForms.taper(body, n2 + Vector3(sd * 0.075, 0.13, -0.1), n2 + Vector3(sd * 0.085, 0.24, -0.16), 0.012, 0.001, horn, 0.0, 5, 2.0, true)
		GothicForms.taper(body, n2 + Vector3(sd * 0.05, 0.0, 0.02), n2 + Vector3(sd * 0.1, -0.01, -0.06), 0.012, 0.001, horn, 0.0, 4, 2.0, true)
		HeroModels.blob(body, n2 + Vector3(sd * 0.046, 0.037, 0.12), Vector3(0.013, 0.01, 0.01), HeroModels.glow(Color("ffb020"), 1.3))
	# A sawtooth crest from the skull to the tail.
	var crest: Array[Vector3] = []
	for i in 5:
		crest.append((n2.lerp(n1, i / 4.0) if i < 3 else n1.lerp(n0, (i - 2) / 3.0)) + Vector3(0, 0.05, -0.03))
	for i in 6:
		crest.append(Vector3(0, 0.655 - 0.004 * i * i, 0.18 - i * 0.1))
	for i in crest.size():
		var h := 0.06 + 0.03 * sin(i * 1.1)
		GothicForms.taper(body, crest[i] - Vector3(0, 0.02, 0), crest[i] + Vector3(0, h, -0.045), 0.022, 0.001, horn, 0.0, 4, 2.0, true)
	# Coins from the hoard, wedged between her scales.
	for p: Vector3 in [Vector3(0.135, 0.52, 0.1), Vector3(-0.13, 0.55, -0.08), Vector3(0.12, 0.57, -0.16), Vector3(-0.125, 0.5, 0.15), Vector3(0.1, 0.61, 0.02), Vector3(-0.09, 0.62, -0.2)]:
		var coin := HeroModels.tube(body, p, p + Vector3(signf(p.x) * 0.006, 0.002, 0), 0.022, 0.022, gold, 8)
		coin.rotate_object_local(Vector3.RIGHT, p.z * 2.0)
	var m := HeroRig._rig_mount(body, null, "wyvern")
	# Fire, hidden until she breathes it.
	var fire := _pivot(body, n2 + Vector3(0, -0.005, 0.2))
	fire.rotation_degrees.x = 14.0
	for i in 3:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.1 - i * 0.025
		cm.bottom_radius = 0.012
		cm.height = 0.62 - i * 0.12
		cm.radial_segments = 7
		cm.rings = 1
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.albedo_color = [Color(1.0, 0.35, 0.08, 0.55), Color(1.0, 0.62, 0.15, 0.7), Color(1.0, 0.92, 0.55, 0.85)][i]
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = fm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fire.add_child(mi)
		mi.transform = Transform3D(Basis(Vector3.RIGHT, Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(0, 0, cm.height * 0.5))
	fire.visible = false
	recolor(body, {"map": {"2a7a72": Color("8a2e1a"), "d8b070": Color("e8b83a"), "1c4a48": Color("5a1a10"), "b02a3a": Color("6a1612")}})
	root.set_meta("beast", {"kind": "dragon", "body": body, "legs": [], "wings": m["wings"], "fire": fire, "gait": 0.0, "reach": 0.12})
	return root

# ---------------------------------------------------------------- beast animation

## Poses a beast for this moment. attack: 0..1 through a bite, or below 0 for none.
## Returns how far to lift the whole model off the ground.
static func animate(root: Node3D, moving: bool, attack: float, t: float, phase: float) -> float:
	if not root.has_meta("beast"):
		return 0.0
	var rig: Dictionary = root.get_meta("beast")
	var tt := t + phase
	var body: Node3D = rig["body"]
	var gait: float = rig["gait"]
	var legs: Array = rig["legs"]
	for i in legs.size():
		var off := 0.0 if i in [0, 3] else PI
		(legs[i] as Node3D).rotation.x = deg_to_rad(sin(tt * gait + off) * 32.0) if moving else 0.0
	# A bite: draw back, snap forward with the jaw open, then settle.
	var back := 0.0
	var snap := 0.0
	if attack >= 0.0:
		back = smoothstep(0.0, 0.3, attack) * (1.0 - smoothstep(0.3, 0.45, attack))
		snap = smoothstep(0.3, 0.45, attack) * (1.0 - smoothstep(0.55, 0.95, attack))
	var reach: float = rig["reach"]
	var k := body.scale.x
	body.position = Vector3(0, 0, (snap * reach - back * reach * 0.4) * k)
	if rig.has("head"):
		var head: Node3D = rig["head"]
		head.rotation = Vector3(deg_to_rad(sin(tt * 1.3) * 3.0 + back * 16.0 - snap * 10.0), deg_to_rad(sin(tt * 0.6) * 8.0) * (1.0 - snap), 0)
		(rig["jaw"] as Node3D).rotation.x = deg_to_rad(4.0 + back * 26.0 + snap * 10.0 + (maxf(0.0, sin(tt * 2.1)) * 5.0 if not moving else 0.0))
		(rig["tail"] as Node3D).rotation = Vector3(deg_to_rad(-back * 20.0), deg_to_rad(sin(tt * (7.0 if moving else 2.4)) * 16.0), 0)
		body.rotation.x = deg_to_rad(snap * 5.0 - back * 4.0)
		return absf(sin(tt * gait)) * 0.02 if moving else 0.0
	# The dragon: wings always working, a lunge of the whole neck and a gout of fire.
	var beat := sin(tt * 7.0) * 26.0 - 4.0 if moving else sin(tt * 1.8) * 9.0
	beat = lerpf(beat, 34.0, back) - snap * 22.0
	for wing: Node3D in rig["wings"]:
		var side: float = wing.get_meta("side", 1.0)
		wing.rotation.z = side * deg_to_rad(beat)
	body.rotation.x = deg_to_rad(snap * 9.0 - back * 7.0 + sin(tt * 1.4) * 0.8)
	var fire: Node3D = rig["fire"]
	var burn := smoothstep(0.34, 0.46, attack) * (1.0 - smoothstep(0.62, 0.9, attack)) if attack >= 0.0 else 0.0
	fire.visible = burn > 0.02
	fire.scale = Vector3(0.6 + burn * 0.5 + sin(tt * 40.0) * 0.06, 0.6 + burn * 0.5 + cos(tt * 33.0) * 0.06, burn * (1.0 + sin(tt * 27.0) * 0.08))
	return absf(sin(tt * 7.0)) * 0.05 if moving else 0.0
