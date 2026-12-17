class_name GothicFaces
## Heads for the gothic look: a shaped skull with jaw, cheekbones and brow; eyes with
## whites, coloured irises and lids; a bridged nose, lips and ears; and hair built from
## locks, cut and bearded differently for each class.

const EYES := [Color("5a3a1e"), Color("3a6ea8"), Color("4a8a4a"), Color("7a8a94"), Color("b07a2a")]

## Hair and beard per class. soft: a finer jaw and lashes. stern: lowered brows.
const LOOKS := {
	"knight": {"hair": "crop", "beard": "moustache", "stern": true, "jaw": 1.12},
	"cavalier": {"hair": "crop", "beard": "moustache", "jaw": 1.05},
	"wyvern_rider": {"hair": "crop", "beard": "stubble", "stern": true, "scar": true, "jaw": 1.1},
	"pegasus_knight": {"hair": "pony", "soft": true},
	"myrmidon": {"hair": "pony", "beard": "stubble", "stern": true},
	"fighter": {"hair": "crop", "beard": "full", "jaw": 1.12},
	"brigand": {"hair": "wild", "beard": "braided", "stern": true, "jaw": 1.18, "scar": true},
	"pirate": {"hair": "crop", "beard": "full", "stern": true, "jaw": 1.2, "big_beard": true},
	"archer": {"hair": "braid"},
	"thief": {"hair": "fringe", "beard": "stubble"},
	"dancer": {"hair": "long", "soft": true},
	"mage": {"hair": "long", "beard": "goatee"},
	"monk": {"hair": "tonsure", "beard": "stubble"},
	"shaman": {"hair": "straggly", "beard": "goatee", "stern": true},
	"cleric": {"hair": "long", "soft": true},
	"troubadour": {"hair": "curls", "soft": true},
	"monarch": {"hair": "shoulder", "beard": "full", "jaw": 1.08},
	# Foes (see GothicFoes).
	"goblin": {"hair": "none", "stern": true, "jaw": 1.2},
	"ghoul": {"hair": "none", "stern": true, "jaw": 1.22},
	"bandit": {"hair": "crop", "beard": "stubble", "stern": true, "scar": true},
	"raider": {"hair": "wild", "beard": "full", "stern": true, "jaw": 1.15, "scar": true},
	"captain": {"hair": "fringe", "stern": true},
	"marshal": {"hair": "wild", "beard": "braided", "stern": true, "jaw": 1.2, "scar": true},
	"steward": {"hair": "tonsure", "beard": "goatee", "stern": true},
}

static func head(root: Node3D, j: Dictionary, b: Dictionary, skin: Material, cls: String) -> void:
	var first := root.get_child_count()
	var s: float = j["s"]
	var c: Vector3 = j["head"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var right := up.cross(fwd).normalized()
	var lean := Vector3(float(j.get("lean", 0.0)), 0, 0)
	var look: Dictionary = LOOKS.get(cls, {"hair": "crop"})
	var soft: bool = look.get("soft", false)
	var jaw_w: float = look.get("jaw", 0.9 if soft else 1.0)
	var skin_c: Color = j["skin"]
	var hair_c: Color = j["hair"]
	var seed_f: float = j["rng_beard"]
	var P := func(x: float, y: float, z: float) -> Vector3: return c + (right * x + up * y + fwd * z) * s
	var B := func(x: float, y: float, z: float, r: Vector3, m: Material, rz := 0.0) -> MeshInstance3D:
		return HeroModels.blob(root, P.call(x, y, z), r * s, m, lean + Vector3(0, 0, rz))
	var shade := HeroModels.cloth(skin_c.darkened(0.28), 0.7)
	var deep := HeroModels.cloth(skin_c.darkened(0.5), 0.8)
	var hair := HeroModels.cloth(hair_c, 0.7)
	var hair_dk := HeroModels.cloth(hair_c.darkened(0.25), 0.75)

	# Skull, jaw and chin, cheekbones and brow ridge.
	(B.call(0.0, 0.004, 0.0, Vector3(0.045, 0.052, 0.05), skin) as MeshInstance3D).set_meta("head", true)
	B.call(0.0, -0.022, 0.008, Vector3(0.036 * jaw_w, 0.034, 0.04), skin)
	B.call(0.0, -0.043, 0.026, Vector3(0.016 * jaw_w, 0.012, 0.014) * (0.85 if soft else 1.0), skin)
	B.call(0.0, 0.017, 0.038, Vector3(0.034, 0.008, 0.012), skin)
	for sd: float in [-1.0, 1.0]:
		B.call(sd * 0.026, -0.006, 0.029, Vector3(0.013, 0.011, 0.012), skin)
		B.call(sd * 0.027, -0.02, 0.026, Vector3(0.008, 0.012, 0.01), shade)   # hollow of the cheek
		# Ears.
		B.call(sd * 0.0455, 0.0, -0.002, Vector3(0.006, 0.014, 0.01), skin)
		B.call(sd * 0.048, -0.001, 0.0, Vector3(0.003, 0.008, 0.005), shade)

	# Eyes: socket, white, iris, pupil and a glint, under a lid and a brow.
	var iris := HeroModels.cloth(EYES[int(seed_f * 97.0) % EYES.size()], 0.25)
	var white := HeroModels.cloth(Color("f4efe6"), 0.35)
	var dark := HeroModels.cloth(Color("15121a"), 0.3)
	var stern: bool = look.get("stern", false)
	for sd: float in [-1.0, 1.0]:
		B.call(sd * 0.0172, 0.006, 0.0405, Vector3(0.0125, 0.0095, 0.006), deep)
		B.call(sd * 0.0172, 0.0055, 0.0438, Vector3(0.0088, 0.0056, 0.004), white)
		B.call(sd * 0.0176, 0.0055, 0.0462, Vector3(0.0044, 0.0048, 0.0022), iris)
		B.call(sd * 0.0176, 0.0055, 0.0476, Vector3(0.0021, 0.0023, 0.0012), dark)
		B.call(sd * 0.0176 + 0.0014, 0.0072, 0.0484, Vector3(0.0009, 0.0009, 0.0006), HeroModels.glow(Color.WHITE, 0.6))
		B.call(sd * 0.0172, 0.0112 - (0.001 if stern else 0.0), 0.0442, Vector3(0.0098, 0.0022, 0.005), shade)   # upper lid
		if soft:
			B.call(sd * 0.0185, 0.0092, 0.0462, Vector3(0.0092, 0.0013, 0.003), dark, sd * 8.0)   # lashes
		var slant := (16.0 if stern else (-6.0 if soft else 4.0)) * sd
		B.call(sd * 0.0182, 0.0178 - (0.0015 if stern else 0.0), 0.0455, Vector3(0.0112, 0.0026 if soft else 0.0034, 0.0042), hair_dk, slant)

	# Nose: a bridge down to a tip with nostrils.
	HeroModels.tube(root, P.call(0.0, 0.012, 0.045), P.call(0.0, -0.008, 0.056), 0.0048 * s, 0.0062 * s, skin, 8)
	B.call(0.0, -0.0095, 0.0555, Vector3(0.0072, 0.0064, 0.0072) * (0.85 if soft else 1.0), skin)
	for sd: float in [-1.0, 1.0]:
		B.call(sd * 0.0062, -0.012, 0.05, Vector3(0.0044, 0.004, 0.005), skin)
		B.call(sd * 0.0045, -0.0145, 0.0525, Vector3(0.002, 0.0012, 0.002), deep)

	# Mouth: two lips and the line between them.
	var lip := HeroModels.cloth(skin_c.lerp(Color("b0463a"), 0.55 if soft else 0.32), 0.5)
	B.call(0.0, -0.0232, 0.0462, Vector3(0.0105, 0.0026, 0.004), lip)
	B.call(0.0, -0.0276, 0.0456, Vector3(0.0086, 0.003, 0.004), lip)
	B.call(0.0, -0.0254, 0.0472, Vector3(0.0098, 0.0009, 0.003), deep)
	if look.get("scar", false):
		HeroModels.limb(root, P.call(0.024, 0.024, 0.04), P.call(0.03, -0.014, 0.036), 0.0014 * s, HeroModels.cloth(skin_c.lightened(0.3).lerp(Color("d08a8a"), 0.4), 0.5))

	var h0 := root.get_child_count()
	_hair(root, j, b, String(look.get("hair", "crop")), P, hair, hair_dk, s)
	for i in range(h0, root.get_child_count()):
		root.get_child(i).set_meta("hair", true)
	var want: float = b.get("beard", 0.12)
	var kind: String = look.get("beard", "")
	if soft:
		kind = ""
	elif seed_f >= want and kind in ["full", "braided", "goatee"]:
		kind = "stubble"   # the clean-shaven of a bearded trade still show a shadow
	_beard(root, kind, P, B, hair, hair_dk, HeroModels.cloth(skin_c.lerp(hair_c, 0.35), 0.8), s, look.get("big_beard", false))
	for i in range(first, root.get_child_count()):
		root.get_child(i).set_meta("bone", "head")
		root.get_child(i).set_meta("face", true)

## Once the helm, hood or hat is on: hides hair that would poke through it, and the whole
## face behind a mask of shadow. cover: [first, end) child indices of the headgear.
static func tuck(root: Node3D, cover: Array, s: float) -> void:
	var boxes: Array[AABB] = []
	var masked := false
	for i in range(int(cover[0]), int(cover[1])):
		var mi := root.get_child(i) as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		masked = masked or mi.has_meta("mask")
		var box := mi.transform * mi.mesh.get_aabb()
		if box.size.y > 0.035 * s:   # a band or circlet covers nothing
			boxes.append(box.grow(0.003 * s))
	for n in root.get_children():
		if not n.has_meta("face") or n.has_meta("head"):
			continue
		var part := n as Node3D
		if masked:
			part.visible = false
		elif part.has_meta("hair") and not part.has_meta("cap"):
			for box: AABB in boxes:
				if box.has_point(part.position):
					part.visible = false
					break

## A tapering lock of hair through the given points (in head space).
static func _lock(root: Node3D, P: Callable, pts: Array, r: float, m: Material, s: float) -> void:
	var n := pts.size()
	for i in n - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var ra := r * (1.0 - 0.75 * float(i) / (n - 1))
		var rb := r * (1.0 - 0.75 * float(i + 1) / (n - 1))
		HeroModels.tube(root, P.call(a.x, a.y, a.z), P.call(b.x, b.y, b.z), ra * s, rb * s, m, 7)
		HeroModels.blob(root, P.call(a.x, a.y, a.z), Vector3(ra, ra, ra) * s, m)

static func _hair(root: Node3D, j: Dictionary, b: Dictionary, style: String, P: Callable, hair: Material, hair_dk: Material, s: float) -> void:
	var cap := func(r: Vector3, y := 0.016, z := -0.008) -> void:
		HeroModels.blob(root, P.call(0.0, y, z), r * s, hair, Vector3(float(j.get("lean", 0.0)), 0, 0)).set_meta("cap", true)
	var variant: int = j["rng_style"]
	match style:
		"tonsure":
			# A shaved crown inside a ring of hair.
			for i in 20:
				var a := deg_to_rad(58.0 + i * 244.0 / 19.0)
				HeroModels.blob(root, P.call(sin(a) * 0.043, 0.012, cos(a) * 0.047 - 0.004), Vector3(0.01, 0.015, 0.01) * s, hair if i % 2 == 0 else hair_dk)
			return
		"crop":
			cap.call(Vector3(0.0475, 0.046, 0.051))
			# A short, uneven hairline and sideburns.
			for i in 7:
				var x := (i - 3) * 0.0105
				_lock(root, P, [Vector3(x, 0.047 - absf(x) * 0.25, 0.026), Vector3(x * 1.05, 0.032 - absf(x) * 0.2, 0.043 - absf(x) * 0.25)], 0.0075, hair if i % 2 == 0 else hair_dk, s)
			for sd: float in [-1.0, 1.0]:
				_lock(root, P, [Vector3(sd * 0.041, 0.02, 0.012), Vector3(sd * 0.0415, -0.008, 0.014)], 0.0065, hair_dk, s)
		"fringe":
			cap.call(Vector3(0.048, 0.047, 0.052))
			# A ragged fringe falling over one eye.
			for i in 6:
				var x := (i - 2.5) * 0.013
				_lock(root, P, [Vector3(x, 0.048, 0.022), Vector3(x + 0.006, 0.03, 0.046), Vector3(x + 0.012, 0.012 + 0.004 * (i % 2), 0.05)], 0.0085, hair if i % 2 == 0 else hair_dk, s)
			for sd: float in [-1.0, 1.0]:
				_lock(root, P, [Vector3(sd * 0.042, 0.02, 0.008), Vector3(sd * 0.044, -0.018, 0.012)], 0.008, hair, s)
		"pony":
			cap.call(Vector3(0.048, 0.047, 0.052))
			# Swept back to a tied tail, with two loose strands at the temples.
			for i in 5:
				var x := (i - 2) * 0.014
				_lock(root, P, [Vector3(x, 0.03, 0.044 - absf(x) * 0.3), Vector3(x * 1.1, 0.052, 0.012), Vector3(x * 0.7, 0.044, -0.036)], 0.0085, hair if i % 2 == 0 else hair_dk, s)
			for sd: float in [-1.0, 1.0]:
				_lock(root, P, [Vector3(sd * 0.036, 0.03, 0.034), Vector3(sd * 0.043, 0.0, 0.03), Vector3(sd * 0.04, -0.03, 0.026)], 0.006, hair, s)
			_lock(root, P, [Vector3(0, 0.034, -0.05), Vector3(0, 0.03, -0.085), Vector3(0, -0.01, -0.115), Vector3(0, -0.06, -0.12), Vector3(0, -0.1, -0.105)], 0.017, hair, s)
			HeroModels.tube(root, P.call(0, 0.033, -0.054), P.call(0, 0.032, -0.064), 0.014 * s, 0.014 * s, HeroModels.cloth(HeroModels.HOUSE, 0.6), 8)
		"braid":
			cap.call(Vector3(0.048, 0.047, 0.052))
			for i in 5:
				var x := (i - 2) * 0.014
				_lock(root, P, [Vector3(x, 0.03, 0.044 - absf(x) * 0.3), Vector3(x * 1.1, 0.05, 0.012)], 0.0085, hair if i % 2 == 0 else hair_dk, s)
			# A plait over one shoulder.
			var sd := -1.0 if variant == 0 else 1.0
			for k in 8:
				var f := k / 7.0
				HeroModels.blob(root, P.call(sd * (0.036 + 0.008 * sin(f * PI)), 0.0 - f * 0.11, -0.02 + f * 0.05), Vector3(0.0105, 0.0095, 0.0105) * (1.0 - f * 0.35) * s, hair if k % 2 == 0 else hair_dk)
			HeroModels.blob(root, P.call(sd * 0.036, -0.118, 0.032), Vector3(0.006, 0.006, 0.006) * s, HeroModels.cloth(HeroModels.HOUSE, 0.6))
			_lock(root, P, [Vector3(-sd * 0.04, 0.02, 0.01), Vector3(-sd * 0.045, -0.02, 0.004), Vector3(-sd * 0.042, -0.05, -0.006)], 0.009, hair, s)
			HeroModels.blob(root, P.call(0, -0.012, -0.04), Vector3(0.04, 0.036, 0.022) * s, hair_dk)
		"curls":
			cap.call(Vector3(0.049, 0.048, 0.053))
			for i in 22:
				var a := deg_to_rad(28.0 + i * 304.0 / 21.0)
				var row := i % 3
				HeroModels.blob(root, P.call(sin(a) * (0.046 + 0.003 * row), 0.024 - row * 0.03, cos(a) * 0.05 - 0.008), Vector3(0.0125, 0.0125, 0.0125) * s, hair if i % 2 == 0 else hair_dk)
			for i in 5:
				var x := (i - 2) * 0.014
				HeroModels.blob(root, P.call(x, 0.04 - absf(x) * 0.3, 0.036 - absf(x) * 0.2), Vector3(0.011, 0.01, 0.011) * s, hair if i % 2 == 1 else hair_dk)
		"wild", "straggly":
			var big := style == "wild"
			cap.call(Vector3(0.05, 0.049, 0.054) if big else Vector3(0.0475, 0.046, 0.051))
			# A mane in thick, uneven locks down the neck and over the shoulders.
			for i in 11:
				var a := deg_to_rad(70.0 + i * 220.0 / 10.0)
				var out := 0.046 + (0.012 if big else 0.004) * (i % 2)
				var drop := 0.07 + 0.03 * ((i * 7) % 3) * 0.5 + (0.0 if big else 0.04)
				_lock(root, P, [Vector3(sin(a) * 0.04, 0.03, cos(a) * 0.044 - 0.006), Vector3(sin(a) * out, -0.01, cos(a) * out - 0.008), Vector3(sin(a) * (out + (0.012 if big else -0.004)), -drop, cos(a) * (out + 0.004) - 0.012)], 0.012 if big else 0.0085, hair if i % 2 == 0 else hair_dk, s)
			for i in 5:
				var x := (i - 2) * 0.015
				_lock(root, P, [Vector3(x, 0.048, 0.02), Vector3(x * 1.2, 0.034, 0.044 - absf(x) * 0.3)], 0.009, hair if i % 2 == 1 else hair_dk, s)
		_:
			# Long or shoulder-length, parted in the middle.
			var length := 0.075 if style == "shoulder" else 0.14
			cap.call(Vector3(0.0485, 0.047, 0.052))
			for sd: float in [-1.0, 1.0]:
				_lock(root, P, [Vector3(sd * 0.004, 0.05, 0.022), Vector3(sd * 0.03, 0.036, 0.04), Vector3(sd * 0.044, 0.004, 0.028), Vector3(sd * 0.046, -0.04, 0.02), Vector3(sd * 0.042, -length, 0.022)], 0.012, hair, s)
				_lock(root, P, [Vector3(sd * 0.02, 0.05, 0.0), Vector3(sd * 0.048, 0.01, 0.0), Vector3(sd * 0.05, -length * 0.8, -0.006)], 0.013, hair_dk, s)
			for i in 6:
				var a := deg_to_rad(125.0 + i * 22.0)
				_lock(root, P, [Vector3(sin(a) * 0.04, 0.03, cos(a) * 0.046 - 0.004), Vector3(sin(a) * 0.047, -0.02, cos(a) * 0.05 - 0.006), Vector3(sin(a) * 0.045, -length * (0.95 + 0.1 * (i % 2)), cos(a) * 0.05 - 0.004)], 0.0135, hair if i % 2 == 0 else hair_dk, s)
	if b.get("ponytail", false) and style != "pony":
		_lock(root, P, [Vector3(0, 0.03, -0.05), Vector3(0, 0.0, -0.1), Vector3(0, -0.07, -0.12)], 0.015, hair, s)

static func _beard(root: Node3D, kind: String, P: Callable, B: Callable, hair: Material, hair_dk: Material, shadow: Material, s: float, big: bool) -> void:
	var m := 1.25 if big else 1.0
	match kind:
		"stubble":
			B.call(0.0, -0.029, 0.014, Vector3(0.0355, 0.027, 0.038), shadow)
		"moustache":
			for sd: float in [-1.0, 1.0]:
				_lock(root, P, [Vector3(sd * 0.002, -0.019, 0.05), Vector3(sd * 0.012, -0.022, 0.047), Vector3(sd * 0.02, -0.03, 0.04)], 0.0052, hair, s)
		"goatee":
			for sd: float in [-1.0, 1.0]:
				_lock(root, P, [Vector3(sd * 0.002, -0.019, 0.05), Vector3(sd * 0.012, -0.023, 0.046), Vector3(sd * 0.013, -0.036, 0.04)], 0.0045, hair, s)
			_lock(root, P, [Vector3(0, -0.034, 0.043), Vector3(0, -0.055, 0.04), Vector3(0, -0.082, 0.034)], 0.0105, hair, s)
		"full", "braided":
			# Cheeks, chin and moustache in separate masses so the beard has a shape.
			B.call(0.0, -0.04, 0.024, Vector3(0.03, 0.024, 0.024) * m, hair)
			for sd: float in [-1.0, 1.0]:
				B.call(sd * 0.027, -0.026, 0.016, Vector3(0.014, 0.024, 0.024) * m, hair_dk)
				_lock(root, P, [Vector3(sd * 0.042, 0.004, 0.01), Vector3(sd * 0.04, -0.02, 0.014)], 0.008, hair_dk, s)
				_lock(root, P, [Vector3(sd * 0.002, -0.019, 0.05), Vector3(sd * 0.013, -0.022, 0.047), Vector3(sd * 0.022, -0.032, 0.039)], 0.0058 * m, hair, s)
			for i in 5:
				var x := (i - 2) * 0.011 * m
				_lock(root, P, [Vector3(x, -0.046, 0.034 - absf(x) * 0.4), Vector3(x * 1.1, -0.064 * m, 0.032 - absf(x) * 0.4), Vector3(x * 0.8, -0.08 * m + absf(x) * 0.4, 0.028)], 0.0095 * m, hair if i % 2 == 0 else hair_dk, s)
			if kind == "braided":
				for sd: float in [-1.0, 1.0]:
					for k in 5:
						HeroModels.blob(root, P.call(sd * 0.012, -0.075 - k * 0.012, 0.03), Vector3(0.0062, 0.0068, 0.0062) * (1.0 - k * 0.1) * s, hair if k % 2 == 0 else hair_dk)
					HeroModels.blob(root, P.call(sd * 0.012, -0.136, 0.03), Vector3(0.0045, 0.005, 0.0045) * s, HeroModels.metal(HeroModels.GOLD, 0.8))
