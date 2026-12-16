class_name GothicHeroes
## PROTOTYPE: a gothic, late-90s pre-rendered look for heroes, in the spirit of the dark
## isometric action RPGs of that era but with brighter, jewel-toned colours. Only the Knight
## and the Mage have gothic kits so far; every other class keeps its classic pieces.
## Turned on with HeroModels.gothic. Each function returns true when it drew the piece, so
## the classic code can fall through for classes it doesn't cover.

const CLASSES := ["knight", "mage"]

const BLACKSTEEL := Color("34323a")
const BRONZE := Color("c8822e")
const CRIMSON := Color("d42a2a")
const SAPPHIRE := Color("2f63e8")
const AMETHYST := Color("8a2ee0")
const EMBER := Color("ff8a2a")
const RUNE := Color("7ff0ff")

static var _grit: ImageTexture

## A tileable grain texture (soft blotches plus fine speckle), so surfaces read as worn,
## painted and hammered rather than smooth plastic, as the old pre-rendered sprites did.
static func grit() -> ImageTexture:
	if _grit != null:
		return _grit
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.045
	n.fractal_octaves = 3
	var fine := FastNoiseLite.new()
	fine.noise_type = FastNoiseLite.TYPE_CELLULAR
	fine.frequency = 0.25
	var a := n.get_seamless_image(128, 128)
	var b := fine.get_seamless_image(128, 128)
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var v := 0.76 + a.get_pixel(x, y).r * 0.2 + (b.get_pixel(x, y).r - 0.5) * 0.12
			v = clampf(v, 0.62, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	_grit = ImageTexture.create_from_image(img)
	return _grit

## Adds the grain to a material (in place). Cloth gets it in the colour, metal in the colour
## and the shine, so plates look beaten rather than chromed.
static func roughen(m: StandardMaterial3D, metal := false) -> void:
	m.albedo_texture = grit()
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(14, 14, 14)
	m.rim = 0.12
	if metal:
		m.roughness_texture = grit()
		m.roughness = clampf(m.roughness + 0.15, 0.0, 1.0)

static func _ctx(item: String) -> Dictionary:
	var tier := HeroModels._tier(item)
	var legend := tier == "legendary"
	var t := "silver" if legend else tier
	return {"legend": legend, "t": t, "ti": 0 if t == "iron" else (1 if t == "steel" else 2), "house": HeroModels._house(item)}

static func _plate(t: String) -> StandardMaterial3D:
	match t:
		"iron": return HeroModels.metal(Color("6a6670"), 0.25)
		"steel": return HeroModels.metal(Color("9aa6b8"), 0.55)
	return HeroModels.metal(Color("dfe6f0"), 0.85)

static func _ring(parent: Node3D, at: Vector3, axis: Vector3, radius: float, thick: float, look: Material) -> MeshInstance3D:
	var tm := TorusMesh.new()
	tm.inner_radius = radius - thick
	tm.outer_radius = radius + thick
	tm.rings = 24
	tm.ring_segments = 8
	var mi := MeshInstance3D.new()
	mi.mesh = tm
	mi.material_override = look
	parent.add_child(mi)
	mi.transform = Transform3D(HeroModels._basis_y(axis), at)
	return mi

## A cape whose hem is torn into uneven strips.
static func _tattered_cape(r: Node3D, j: Dictionary, c: Color, length := 1.0, trim := Color(0, 0, 0, 0)) -> void:
	j["caped"] = true
	var s: float = j["s"]
	var w: float = j["w"]
	var fwd: Vector3 = j["fwd"]
	var neck: Vector3 = j["neck"]
	var top := neck - fwd * 0.055 * s * sqrt(w)
	var hang := 0.24 * s * length
	var bottom := Vector3(top.x, top.y - hang, top.z - 0.05 * s)
	var ang := rad_to_deg(atan2(bottom.z - top.z, top.y - bottom.y))
	var cm := HeroModels.cloth(c, 0.9)
	HeroModels.panel(r, (top + bottom) * 0.5, Vector3(0.2 * w * s, hang, 0.016 * s), cm, Vector3(-ang, 0, 0))
	var lens := [0.12, 0.07, 0.15, 0.05, 0.11]
	for i in lens.size():
		var x := (i - 2) * 0.034 * w * s
		var l: float = lens[i] * s * length
		var a := Vector3(bottom.x + x, bottom.y + 0.03 * s, bottom.z - 0.004 * s)
		var b := a + Vector3(x * 0.15, -l, -l * 0.3)
		HeroModels.panel(r, (a + b) * 0.5, Vector3(0.036 * w * s, l + 0.02 * s, 0.012 * s), cm, Vector3(-ang - 8, 0, (i - 2) * 3.0))
	if trim.a > 0.0:
		HeroModels.tube(r, top + Vector3(-0.08 * s * w, 0, 0), top + Vector3(0.08 * s * w, 0, 0), 0.012 * s, 0.012 * s, HeroModels.metal(trim, 0.8))

# ---------------------------------------------------------------- body pieces

static func body_piece(r: Node3D, j: Dictionary, item: String, cls: String) -> bool:
	if cls == "knight":
		_knight_armor(r, j, item)
		return true
	if cls == "mage":
		_mage_robe(r, j, item)
		return true
	return false

static func _knight_armor(r: Node3D, j: Dictionary, item: String) -> void:
	var c := _ctx(item)
	var ti: int = c["ti"]
	var legend: bool = c["legend"]
	var house: Color = c["house"]
	var s: float = j["s"]
	var w: float = j["w"]
	var sw := sqrt(w)
	var chest: Vector3 = j["chest"]
	var waist: Vector3 = j["waist"]
	var pelvis: Vector3 = j["pelvis"]
	var neck: Vector3 = j["neck"]
	var lean: float = j["lean"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var m := _plate(c["t"]) if not legend else HeroModels.metal(house.lightened(0.2), 0.9)
	var mail := HeroModels.metal(Color("8a8a94"), 0.4)
	var trim := HeroModels.metal(BRONZE if ti == 1 else HeroModels.GOLD, 0.8)
	# A mail hauberk under everything, hanging to mid-thigh.
	HeroModels.tube(r, pelvis - up * 0.11 * s, chest, 0.078 * s * w, 0.068 * s * w, mail, 18)
	# Breastplate with a raised centre ridge, and a gorget at the neck.
	HeroModels.blob(r, chest + fwd * 0.006, Vector3(0.09 * w, 0.08, 0.064 * sw) * s, m, Vector3(lean, 0, 0))
	HeroModels.limb(r, chest + fwd * 0.062 * s * sw + up * 0.04 * s, chest + fwd * 0.066 * s * sw - up * 0.05 * s, 0.007 * s, m)
	HeroModels.tube(r, neck - up * 0.035 * s, neck + up * 0.012 * s, 0.062 * s * sw, 0.042 * s, m)
	# Three overlapping lames below the breastplate.
	for k in 3:
		var y0 := 0.005 + 0.028 * k
		HeroModels.tube(r, waist - up * y0 * s, waist - up * (y0 + 0.03) * s, (0.068 + 0.005 * k) * s * w, (0.074 + 0.006 * k) * s * w, m)
		if ti >= 1:
			HeroModels.tube(r, waist - up * (y0 + 0.027) * s, waist - up * (y0 + 0.031) * s, (0.075 + 0.006 * k) * s * w, (0.075 + 0.006 * k) * s * w, trim)
	# Layered pauldrons that grow with the tier, spiked at Silver.
	var lames := 2 if ti == 0 else 3
	var pr := (0.05 + 0.008 * ti) * s * sw
	for side: float in [-1.0, 1.0]:
		var sh: Vector3 = j["shoulder_l" if side < 0 else "shoulder_r"]
		for k in lames:
			var at := sh + up * (0.02 - 0.02 * k) * s + Vector3(side * 0.01 * k * s, 0, 0)
			HeroModels.blob(r, at, Vector3(1.15, 0.6, 1.05) * pr * (1.0 - 0.1 * k), m, Vector3(0, 0, side * (-15 - 12 * k)))
			if ti >= 1 and k == 0:
				HeroModels._bold(HeroModels.tube(r, at + up * 0.012 * s, at + up * 0.018 * s, pr * 1.08, pr * 0.95, trim))
		if ti >= 2 or legend:
			var base := sh + up * 0.03 * s + Vector3(side * 0.01 * s, 0, 0)
			HeroModels.tube(r, base, base + Vector3(side * 0.035 * s, 0.065 * s, -0.01 * s), 0.014 * s, 0.0, m, 10)
		var el: Vector3 = j["elbow_l" if side < 0 else "elbow_r"]
		var hd: Vector3 = j["hand_l" if side < 0 else "hand_r"]
		HeroModels.limb(r, sh.lerp(el, 0.3), el, 0.031 * s * sw, m)
		HeroModels.blob(r, el, Vector3(0.034, 0.03, 0.034) * s * sw, m)   # couter
		HeroModels.tube(r, el.lerp(hd, 0.2), el.lerp(hd, 0.85), 0.029 * s * sw, 0.034 * s * sw, m)   # flared vambrace
		HeroModels.blob(r, hd, Vector3(0.028, 0.03, 0.028) * s, m)   # gauntlet
		if j.has("knee_l"):
			var kn: Vector3 = j["knee_l" if side < 0 else "knee_r"]
			var hp: Vector3 = j["hip_l" if side < 0 else "hip_r"]
			var ft: Vector3 = j["foot_l" if side < 0 else "foot_r"]
			HeroModels.limb(r, hp.lerp(kn, 0.35), kn, 0.036 * s * sw, m)
			HeroModels.tube(r, kn, kn.lerp(ft, 0.8), 0.033 * s * sw, 0.03 * s * sw, m)
			HeroModels.blob(r, kn + Vector3(0, 0, 0.01 * s), Vector3(0.034, 0.036, 0.034) * s * sw, m)
			if ti >= 2:
				HeroModels.tube(r, kn + Vector3(0, 0, 0.02 * s), kn + Vector3(0, 0.006 * s, 0.05 * s), 0.01 * s, 0.0, m, 8)   # knee spike
			HeroModels.blob(r, ft + Vector3(0, 0.005 * s, 0.03 * s), Vector3(0.034 * sw, 0.026, 0.066) * s, m)   # sabaton
	# Belt with a big buckle.
	HeroModels.tube(r, waist - up * 0.02 * s, waist + up * 0.0 * s, 0.07 * s * w, 0.07 * s * w, HeroModels.cloth(HeroModels.LEATHER_DARK, 0.7))
	var buckle := waist - up * 0.01 * s + fwd * 0.072 * s * w
	HeroModels.blob(r, buckle, Vector3(0.018, 0.016, 0.008) * s, trim if ti >= 1 else HeroModels.metal(BLACKSTEEL, 0.3))
	if ti >= 2 or legend:
		HeroModels.blob(r, buckle + fwd * 0.006 * s, Vector3(0.008, 0.008, 0.005) * s, HeroModels.glow(CRIMSON.lightened(0.2) if not legend else house.lightened(0.3), 1.6))
	if ti == 0:
		# Iron: a cross-strap and a scrap of sackcloth, nothing else.
		HeroModels.limb(r, j["shoulder_l"] + fwd * 0.04 * s, waist + Vector3(0.06 * s * w, -0.06 * s, 0.06 * s), 0.009 * s, HeroModels.cloth(HeroModels.LEATHER, 0.7))
		HeroModels.panel(r, pelvis + fwd * 0.08 * s * sw - up * 0.08 * s, Vector3(0.06, 0.11, 0.01) * s, HeroModels.cloth(Color("9a7a52"), 0.95), Vector3(lean + 6, 0, 4))
	else:
		# A long, narrow house surcoat panel front and back, with a ragged hem.
		var tab := HeroModels.cloth(house if ti == 1 or legend else CRIMSON, 0.85)
		for dir: float in [1.0, -1.0]:
			var face := waist + fwd * dir * 0.09 * s * w - up * 0.09 * s
			HeroModels.panel(r, face, Vector3(0.075 * w, 0.24, 0.012) * s, tab, Vector3(lean - dir * 4, 0, 0))
			for k in 3:
				HeroModels.panel(r, face - up * (0.13 + 0.015 * (k % 2)) * s + Vector3((k - 1) * 0.024 * s * w, 0, 0), Vector3(0.024 * w, 0.05 + 0.02 * (k % 2), 0.01) * s, tab, Vector3(lean - dir * 6, 0, (k - 1) * 6.0))
			if ti >= 2:
				# A gold cross on the chest panel.
				if dir > 0:
					HeroModels._bold(HeroModels.panel(r, face + fwd * 0.008 * s + up * 0.03 * s, Vector3(0.014, 0.12, 0.006) * s, trim, Vector3(lean, 0, 0)))
					HeroModels._bold(HeroModels.panel(r, face + fwd * 0.008 * s + up * 0.06 * s, Vector3(0.06, 0.014, 0.006) * s, trim, Vector3(lean, 0, 0)))
	if ti >= 2 or legend:
		_tattered_cape(r, j, house if legend else CRIMSON.darkened(0.15), 1.15, HeroModels.GOLD)

static func _mage_robe(r: Node3D, j: Dictionary, item: String) -> void:
	var c := _ctx(item)
	var ti: int = c["ti"]
	var legend: bool = c["legend"]
	var house: Color = c["house"]
	var s: float = j["s"]
	var w: float = j["w"]
	var chest: Vector3 = j["chest"]
	var waist: Vector3 = j["waist"]
	var pelvis: Vector3 = j["pelvis"]
	var neck: Vector3 = j["neck"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var col: Color = [Color("a0622e"), SAPPHIRE, AMETHYST][ti]
	if legend:
		col = house
	var m := HeroModels.cloth(col, 0.85)
	var under := HeroModels.cloth([Color("5a3a22"), Color("16285e"), Color("2a0f4a")][ti], 0.9)
	var trim := HeroModels.metal(HeroModels.GOLD if ti >= 2 else BRONZE, 0.8)
	var hem_y := (pelvis.y - 0.16 * s) if j.get("seated", false) else 0.02 * s
	var hem := Vector3(pelvis.x, hem_y, pelvis.z + 0.01)
	var flare := (0.12 + 0.02 * ti) * s * sqrt(w)
	# Dark under-robe, then an open coat over it so a dark band shows down the front.
	HeroModels.blob(r, chest + fwd * 0.003, Vector3(0.082 * w, 0.074, 0.055) * s, m)
	HeroModels.tube(r, waist, chest, 0.066 * s * w, 0.075 * s * w, m, 20)
	var knee_c := Vector3(waist.x, lerpf(waist.y, hem.y, 0.55), waist.z + 0.01)
	HeroModels.tube(r, waist, knee_c, 0.07 * s * w, 0.092 * s, m, 22)
	HeroModels.tube(r, knee_c, hem, 0.092 * s, flare, m, 22)
	var front_top := chest + fwd * 0.05 * s
	var front_bot := hem + fwd * (flare * 0.95)
	HeroModels.limb(r, front_top, front_bot, 0.022 * s, under)
	if ti >= 1:
		# Embroidered edges either side of the opening.
		for side: float in [-1.0, 1.0]:
			var off := Vector3(side * 0.026 * s, 0, 0)
			HeroModels.limb(r, front_top + off + fwd * 0.004 * s, front_bot + off * 1.6 + fwd * 0.004 * s, 0.005 * s, trim)
	# Sleeves that bell out at the wrist.
	for side: float in [-1.0, 1.0]:
		var sh: Vector3 = j["shoulder_l" if side < 0 else "shoulder_r"]
		var el: Vector3 = j["elbow_l" if side < 0 else "elbow_r"]
		var hd: Vector3 = j["hand_l" if side < 0 else "hand_r"]
		HeroModels.limb(r, sh, el, 0.03 * s, m)
		HeroModels.tube(r, el, el.lerp(hd, 0.85), 0.03 * s, 0.052 * s, m, 14)
		if ti >= 1:
			HeroModels.tube(r, el.lerp(hd, 0.8), el.lerp(hd, 0.86), 0.05 * s, 0.053 * s, trim, 14)
	# Belt with pouches and a dangling charm.
	HeroModels.tube(r, waist - up * 0.03 * s, waist - up * 0.012 * s, 0.071 * s * w, 0.071 * s * w, HeroModels.cloth(HeroModels.LEATHER_DARK, 0.7))
	for k in 2:
		HeroModels.blob(r, waist + Vector3((0.05 + 0.025 * k) * s, -0.05 * s, (0.04 - 0.04 * k) * s), Vector3(0.018, 0.022, 0.014) * s, HeroModels.cloth(HeroModels.LEATHER, 0.75))
	HeroModels.limb(r, waist + Vector3(-0.04 * s, -0.03 * s, 0.06 * s), waist + Vector3(-0.045 * s, -0.1 * s, 0.065 * s), 0.003 * s, trim)
	HeroModels.blob(r, waist + Vector3(-0.045 * s, -0.11 * s, 0.066 * s), Vector3(0.009, 0.012, 0.006) * s, HeroModels.glow(EMBER, 1.2) if ti >= 1 else HeroModels.cloth(Color("e8dcc0"), 0.5))
	# A shoulder mantle whose edge hangs in points.
	var mantle := HeroModels.cloth(col.darkened(0.25) if ti >= 1 else Color("6a4a2a"), 0.85)
	HeroModels.blob(r, neck - up * 0.035 * s, Vector3(0.1 * w, 0.042, 0.075) * s, mantle)
	for i in 9:
		var a := -PI * 0.95 + i * (PI * 1.9 / 8.0)
		var p := neck - up * 0.05 * s + Vector3(sin(a) * 0.098 * w, 0, cos(a) * 0.072) * s
		HeroModels.tube(r, p, p - up * (0.04 + 0.01 * (i % 2)) * s, 0.016 * s, 0.0, mantle, 8)
	if ti >= 2 or legend:
		HeroModels._bold(HeroModels.tube(r, hem + up * 0.006 * s, hem + up * 0.022 * s, flare * 1.01, flare * 0.97, trim, 22))
		# Glowing runes around the hem.
		for i in 8:
			var a := i * TAU / 8.0 + 0.3
			HeroModels.blob(r, hem + up * 0.05 * s + Vector3(sin(a), 0, cos(a)) * flare * 0.93, Vector3(0.008, 0.014, 0.004) * s, HeroModels.glow(RUNE, 1.6))
		_tattered_cape(r, j, CRIMSON, 1.25, HeroModels.GOLD)

# ---------------------------------------------------------------- head pieces

static func head_piece(r: Node3D, j: Dictionary, item: String, cls: String) -> bool:
	if cls == "knight":
		_great_helm(r, j, item)
		return true
	if cls == "mage":
		_cowl(r, j, item)
		return true
	return false

static func _great_helm(r: Node3D, j: Dictionary, item: String) -> void:
	var c := _ctx(item)
	var ti: int = c["ti"]
	var legend: bool = c["legend"]
	var house: Color = c["house"]
	var s: float = j["s"]
	var head: Vector3 = j["head"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var m := _plate(c["t"]) if not legend else HeroModels.metal(house.lightened(0.2), 0.9)
	var slit := HeroModels.cloth(Color("0c0a10"), 0.4)
	var trim := HeroModels.metal(BRONZE if ti == 1 else HeroModels.GOLD, 0.8)
	if ti == 0:
		# A round-topped barbute with a T-shaped opening.
		HeroModels.tube(r, head - up * 0.045 * s, head + up * 0.02 * s, 0.06 * s, 0.058 * s, m)
		HeroModels.blob(r, head + up * 0.02 * s, Vector3(0.058, 0.045, 0.058) * s, m)
		HeroModels.blob(r, head + fwd * 0.058 * s + up * 0.006 * s, Vector3(0.034, 0.007, 0.005) * s, slit)
		HeroModels.blob(r, head + fwd * 0.058 * s - up * 0.02 * s, Vector3(0.008, 0.024, 0.005) * s, slit)
		return
	# A flat-topped great helm: a tall drum with an eye slit and breaths.
	var top := head + up * 0.058 * s
	HeroModels.tube(r, head - up * 0.05 * s, top, 0.061 * s, 0.056 * s, m, 18)
	HeroModels.tube(r, top, top + up * 0.008 * s, 0.056 * s, 0.045 * s, m, 18)
	HeroModels.blob(r, head + fwd * 0.06 * s + up * 0.012 * s, Vector3(0.042, 0.006, 0.006) * s, slit)
	for k in 3:
		HeroModels.blob(r, head + fwd * 0.06 * s - up * (0.02 + 0.012 * k) * s + Vector3(0.024 * s, 0, 0), Vector3(0.004, 0.004, 0.004) * s, slit)
	# A raised cross on the face, bronze at Steel and gold at Silver.
	HeroModels._bold(HeroModels.panel(r, head + fwd * 0.061 * s - up * 0.01 * s, Vector3(0.012, 0.09, 0.008) * s, trim))
	HeroModels.panel(r, head + fwd * 0.06 * s + up * 0.026 * s, Vector3(0.09, 0.01, 0.008) * s, trim)
	if ti == 1:
		# A short house mantling down the back.
		HeroModels.panel(r, head - fwd * 0.055 * s - up * 0.04 * s, Vector3(0.08, 0.1, 0.01) * s, HeroModels.cloth(house, 0.85), Vector3(-12, 0, 0))
		return
	# Silver: a crown band and swept-back horns with gold tips.
	HeroModels._bold(HeroModels.tube(r, top - up * 0.012 * s, top, 0.059 * s, 0.057 * s, trim, 18))
	for side: float in [-1.0, 1.0]:
		var base := head + up * 0.035 * s + Vector3(side * 0.055 * s, 0, -0.01 * s)
		var mid := base + Vector3(side * 0.05 * s, 0.03 * s, -0.02 * s)
		var tip := mid + Vector3(side * 0.01 * s, 0.06 * s, -0.04 * s)
		HeroModels.tube(r, base, mid, 0.017 * s, 0.012 * s, HeroModels.cloth(Color("efe4c8"), 0.5))
		HeroModels.tube(r, mid, tip, 0.012 * s, 0.002 * s, HeroModels.cloth(Color("efe4c8"), 0.5))
		HeroModels.blob(r, base, Vector3(0.016, 0.016, 0.016) * s, trim)
	if legend:
		HeroModels.blob(r, head + fwd * 0.062 * s + up * 0.026 * s, Vector3(0.01, 0.01, 0.006) * s, HeroModels.glow(house.lightened(0.3), 1.5))

static func _cowl(r: Node3D, j: Dictionary, item: String) -> void:
	var c := _ctx(item)
	var ti: int = c["ti"]
	var legend: bool = c["legend"]
	var s: float = j["s"]
	var head: Vector3 = j["head"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var col: Color = [Color("a0622e"), SAPPHIRE, AMETHYST][ti]
	if legend:
		col = c["house"]
	var hood := HeroModels.cloth(col.darkened(0.1), 0.85)
	# A deep cowl set back from the face, so the face sits in its shadow, with a point
	# (a liripipe) trailing down the back.
	HeroModels.blob(r, head + up * 0.014 * s - fwd * 0.022 * s, Vector3(0.07, 0.074, 0.068) * s, hood)
	HeroModels.blob(r, j["neck"] - up * 0.005 * s - fwd * 0.01 * s, Vector3(0.075, 0.04, 0.07) * s, hood)   # where the hood drapes onto the shoulders
	var tail_a := head - fwd * 0.07 * s + up * 0.01 * s
	var tail_b := tail_a - fwd * (0.05 + 0.02 * ti) * s - up * (0.1 + 0.04 * ti) * s
	HeroModels.tube(r, tail_a, tail_b, 0.03 * s, 0.003 * s, hood, 12)
	if ti >= 1:
		var rim := HeroModels.metal(HeroModels.GOLD if ti >= 2 else BRONZE, 0.8)
		HeroModels._bold(_ring(r, head + fwd * 0.036 * s + up * 0.008 * s, fwd, 0.056 * s, 0.005 * s, rim))
		# A circlet gem glowing on the brow.
		HeroModels.blob(r, head + fwd * 0.046 * s + up * 0.034 * s, Vector3(0.01, 0.01, 0.006) * s, HeroModels.glow(RUNE if ti == 1 else EMBER, 1.5))
	if ti >= 2 or legend:
		# Two rune-stones orbiting the head.
		for side: float in [-1.0, 1.0]:
			HeroModels.blob(r, head + up * 0.1 * s + Vector3(side * 0.09 * s, 0, -0.01 * s), Vector3(0.012, 0.018, 0.012) * s, HeroModels.glow(RUNE, 1.8))

# ---------------------------------------------------------------- extra pieces

static func extra_piece(r: Node3D, j: Dictionary, item: String, cls: String) -> bool:
	if cls != "knight" or Defs.GEAR.get(item, {}).get("family", "") != "shield":
		return false
	var c := _ctx(item)
	var ti: int = c["ti"]
	var legend: bool = c["legend"]
	var house: Color = c["house"]
	var s: float = j["s"]
	var sw := sqrt(float(j["w"]))
	var holder := Node3D.new()
	holder.position = j["hand_l"] + Vector3(-0.045 * s, 0.03 * s, 0.03 * s)
	holder.rotation_degrees = Vector3(0, -40, 0)
	r.add_child(holder)
	var trim := HeroModels.metal(BRONZE if ti == 1 else HeroModels.GOLD, 0.8)
	match ti:
		0:
			# A battered wooden heater with an iron rim and boss.
			HeroModels.blob(holder, Vector3(0, -0.01 * s, 0), Vector3(0.11, 0.15, 0.016) * s * sw, HeroModels.metal(BLACKSTEEL.lightened(0.12), 0.2))
			HeroModels.blob(holder, Vector3(0, -0.01 * s, 0.005 * s), Vector3(0.1, 0.138, 0.015) * s * sw, HeroModels.cloth(HeroModels.WOOD, 0.9))
			HeroModels.blob(holder, Vector3(0, 0.01 * s, 0.016 * s), Vector3(0.025, 0.025, 0.014) * s * sw, HeroModels.metal(BLACKSTEEL.lightened(0.12), 0.2))
		_:
			# A kite shield in the house colour with a cross; a gem boss at Silver.
			var big := 1.0 if ti == 1 else 1.18
			HeroModels.blob(holder, Vector3(0, -0.02 * s, 0), Vector3(0.115, 0.18, 0.018) * s * sw * big, trim)
			HeroModels.blob(holder, Vector3(0, -0.02 * s, 0.006 * s), Vector3(0.102, 0.166, 0.017) * s * sw * big, HeroModels.cloth(house if ti == 1 or legend else SAPPHIRE, 0.75))
			HeroModels._bold(HeroModels.panel(holder, Vector3(0, -0.02 * s, 0.022 * s), Vector3(0.022, 0.28, 0.008) * s * sw * big, trim))
			HeroModels._bold(HeroModels.panel(holder, Vector3(0, 0.03 * s, 0.022 * s), Vector3(0.17, 0.022, 0.008) * s * sw * big, trim))
			if ti >= 2 or legend:
				HeroModels.blob(holder, Vector3(0, 0.03 * s, 0.03 * s), Vector3(0.02, 0.02, 0.012) * s, HeroModels.glow(CRIMSON.lightened(0.25) if not legend else house.lightened(0.3), 1.6))
	return true
