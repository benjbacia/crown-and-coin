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
const AMETHYST := Color("6a32e0")
const EMBER := Color("ff8a2a")
const RUNE := Color("7ff0ff")

static var _grit: ImageTexture
static var _grit_n: ImageTexture
static var _mail_tex: ImageTexture
static var _mail_n: ImageTexture
static var _mats: Dictionary = {}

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
	var bump := img.duplicate() as Image
	bump.bump_map_to_normal_map(3.0)
	_grit_n = ImageTexture.create_from_image(bump)
	return _grit

## Interlocking rings for mail: bright rings on dark gaps, with relief.
static func _mail_textures() -> void:
	if _mail_tex != null:
		return
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var v := 0.35
			for cy: int in [-1, 0, 1, 2]:
				for cx: int in [-1, 0, 1, 2]:
					var ox := cx * 32 + (16 if cy % 2 != 0 else 0)
					var oy := cy * 32
					for k in 2:
						for l in 2:
							var px := float(ox + k * 16 + 8)
							var py := float(oy + l * 16 + 8)
							var d := Vector2(x - px, y - py).length()
							if d > 4.0 and d < 8.0:
								v = maxf(v, 1.0 - absf(d - 6.0) * 0.18)
			img.set_pixel(x, y, Color(v, v, v))
	_mail_tex = ImageTexture.create_from_image(img)
	var bump := img.duplicate() as Image
	bump.bump_map_to_normal_map(6.0)
	_mail_n = ImageTexture.create_from_image(bump)

## Mail: a ring texture on dull steel.
static func mail(c := Color("9a9aa4")) -> StandardMaterial3D:
	var key := "mail-%s" % c.to_html()
	if _mats.has(key):
		return _mats[key]
	_mail_textures()
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.albedo_texture = _mail_tex
	m.normal_enabled = true
	m.normal_texture = _mail_n
	m.metallic = 0.7
	m.roughness = 0.45
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(40, 40, 40)
	_mats[key] = m
	return m

## A flat-edged plate or strip (a box), for cloth panels, straps and trim that need hard edges.
static func slab(parent: Node3D, at: Vector3, size: Vector3, look: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = look
	mi.position = at
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi

## Small domed rivets at each point.
static func rivets(r: Node3D, pts: Array, size: float, look: Material) -> void:
	for p: Vector3 in pts:
		HeroModels.blob(r, p, Vector3(size, size, size), look)

## Points on an arc around a centre in the horizontal plane (angle 0 = straight ahead).
static func arc(c: Vector3, rx: float, rz: float, from: float, to: float, n: int) -> Array:
	var out := []
	for i in n:
		var a := deg_to_rad(lerpf(from, to, float(i) / maxf(n - 1, 1)))
		out.append(c + Vector3(sin(a) * rx, 0, cos(a) * rz))
	return out

## Adds the grain to a material (in place). Cloth gets it in the colour, metal in the colour
## and the shine, so plates look beaten rather than chromed.
static func roughen(m: StandardMaterial3D, metal := false) -> void:
	m.albedo_texture = grit()
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(14, 14, 14)
	m.rim = 0.12
	m.normal_enabled = true
	m.normal_texture = _grit_n
	m.normal_scale = 0.6 if metal else 1.0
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

## Plate kits per armoured class: plate tint (null = plain), surcoat at Steel and Silver,
## trim at Steel, and from which tier the spikes appear (3 = never).
const PLATE_STYLE := {
	"knight": {"tint": null, "coat": ["house", "d42a2a"], "spikes": 2, "lames": 3},
	"cavalier": {"tint": null, "coat": ["house", "1f9a5a"], "spikes": 3, "lames": 2},
	"pegasus_knight": {"tint": "e4ecf8", "coat": ["3ab0f0", "3ab0f0"], "spikes": 3, "lames": 2},
	"wyvern_rider": {"tint": "4a4458", "coat": ["8a1a2a", "d42a2a"], "spikes": 1, "lames": 3},
}

static func body_piece(r: Node3D, j: Dictionary, item: String, cls: String) -> bool:
	if PLATE_STYLE.has(cls) and Defs.GEAR.get(item, {}).get("family", "") == "armor":
		_knight_armor(r, j, item, cls)
		return true
	if ROBE_STYLE.has(cls) and Defs.GEAR.get(item, {}).get("family", "") == "robe":
		_mage_robe(r, j, item, cls)
		return true
	if Defs.GEAR.get(item, {}).get("family", "") == "garb":
		return GothicGarb.garb(r, j, item, cls)
	return false

static func _knight_armor(r: Node3D, j: Dictionary, item: String, cls := "knight") -> void:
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
	var st: Dictionary = PLATE_STYLE[cls]
	var m := _plate(c["t"]) if not legend else HeroModels.metal(house.lightened(0.2), 0.9)
	if st["tint"] != null and not legend:
		var tc := Color(String(st["tint"]))
		m = HeroModels.metal(tc.darkened(0.25 - 0.12 * ti) if ti < 2 else tc.lightened(0.1), [0.25, 0.6, 0.85][ti])
	var coat_c := house
	if ti >= 1 and not legend:
		var cc: String = st["coat"][ti - 1]
		coat_c = house if cc == "house" else Color(cc)
	var spikes_from: int = st["spikes"]
	var mm := mail()
	var trim := HeroModels.metal(BRONZE if ti <= 1 else HeroModels.GOLD, 0.8)
	var rivet := HeroModels.metal(BRONZE, 0.7) if ti >= 1 else HeroModels.metal(Color("8a8890"), 0.5)
	var strap := HeroModels.cloth(HeroModels.LEATHER, 0.7)
	var strap_dk := HeroModels.cloth(HeroModels.LEATHER_DARK, 0.7)
	# Mail hauberk to mid-thigh, with a mail collar showing above the gorget and a padded
	# arming coat peeking out at the hem.
	HeroModels.tube(r, pelvis - up * 0.13 * s, pelvis - up * 0.11 * s, 0.082 * s * w, 0.08 * s * w, HeroModels.cloth(Color("b8a47a"), 0.95), 18)
	HeroModels.tube(r, pelvis - up * 0.11 * s, chest, 0.08 * s * w, 0.068 * s * w, mm, 18)
	HeroModels.tube(r, neck - up * 0.01 * s, neck + up * 0.025 * s, 0.04 * s, 0.032 * s, mm)
	for side: float in [-1.0, 1.0]:   # mail sleeves under the arm plates
		var sh: Vector3 = j["shoulder_l" if side < 0 else "shoulder_r"]
		var el: Vector3 = j["elbow_l" if side < 0 else "elbow_r"]
		HeroModels.limb(r, sh, el, 0.029 * s * sw, mm)
	# Breastplate: a peascod shape with a centre ridge, rolled and trimmed neck and arm
	# openings, and a rivet line along the lower edge.
	HeroModels.blob(r, chest + fwd * 0.006, Vector3(0.09 * w, 0.08, 0.064 * sw) * s, m, Vector3(lean, 0, 0))
	HeroModels.limb(r, chest + fwd * 0.062 * s * sw + up * 0.04 * s, chest + fwd * 0.066 * s * sw - up * 0.05 * s, 0.006 * s, m)
	var neckline := chest + up * 0.05 * s
	for p: Vector3 in arc(neckline, 0.05 * s * w, 0.046 * s * sw, -70, 70, 7):
		HeroModels.blob(r, p, Vector3(0.012, 0.009, 0.012) * s, trim if ti >= 1 else m)
	rivets(r, arc(chest - up * 0.055 * s, 0.084 * s * w, 0.058 * s * sw, -80, 80, 9), 0.0055 * s, rivet)
	if ti >= 1:
		# Engraved bands down the breastplate either side of the ridge.
		for side: float in [-1.0, 1.0]:
			HeroModels.limb(r, chest + fwd * 0.058 * s * sw + up * 0.035 * s + Vector3(side * 0.03 * s * w, 0, 0), chest + fwd * 0.06 * s * sw - up * 0.045 * s + Vector3(side * 0.022 * s * w, 0, 0), 0.0035 * s, trim)
	# Gorget in two lames.
	HeroModels.tube(r, neck - up * 0.04 * s, neck - up * 0.015 * s, 0.065 * s * sw, 0.052 * s, m)
	HeroModels.tube(r, neck - up * 0.018 * s, neck + up * 0.004 * s, 0.052 * s, 0.042 * s, m)
	HeroModels.tube(r, neck - up * 0.019 * s, neck - up * 0.015 * s, 0.054 * s, 0.054 * s, trim)
	# Overlapping lames below the breastplate, each edged and riveted.
	for k in 3:
		var y0 := 0.005 + 0.028 * k
		var rr := (0.074 + 0.006 * k) * s * w
		HeroModels.tube(r, waist - up * y0 * s, waist - up * (y0 + 0.03) * s, (0.068 + 0.005 * k) * s * w, rr, m)
		HeroModels.tube(r, waist - up * (y0 + 0.027) * s, waist - up * (y0 + 0.031) * s, rr + 0.002 * s, rr + 0.002 * s, trim if ti >= 1 else m)
		rivets(r, arc(waist - up * (y0 + 0.015) * s, rr * 0.99, rr * 0.99, -70, 70, 5), 0.0045 * s, rivet)
	# Tassets: two hanging plates over the thighs.
	for side: float in [-1.0, 1.0]:
		var at := pelvis + Vector3(side * 0.06 * s * w, -0.07 * s, 0.045 * s * sw)
		var tp := slab(r, at, Vector3(0.06 * sw, 0.075, 0.008) * s, m, Vector3(lean - 12, side * 18, side * 8))
		tp.set_meta("tasset", true)
		rivets(r, [at + Vector3(side * 0.003 * s, 0.03 * s, 0.006 * s)], 0.005 * s, rivet)
	# Layered pauldrons with riveted, trimmed edges; a spike at Silver.
	var lames := 2 if ti == 0 else int(st["lames"])
	var pr := (0.05 + 0.008 * ti) * s * sw
	for side: float in [-1.0, 1.0]:
		var sh: Vector3 = j["shoulder_l" if side < 0 else "shoulder_r"]
		for k in lames:
			var at := sh + up * (0.02 - 0.02 * k) * s + Vector3(side * 0.01 * k * s, 0, 0)
			var sz := pr * (1.0 - 0.1 * k)
			HeroModels.blob(r, at, Vector3(1.15, 0.6, 1.05) * sz, m, Vector3(0, 0, side * (-15 - 12 * k)))
			HeroModels.blob(r, at - up * 0.004 * s, Vector3(1.18, 0.12, 1.08) * sz, trim if ti >= 1 else m, Vector3(0, 0, side * (-15 - 12 * k)))
			rivets(r, [at + fwd * sz * 0.95 + up * 0.002 * s, at - fwd * sz * 0.95 + up * 0.002 * s, at + Vector3(side * sz * 1.05, -0.006 * s, 0)], 0.0045 * s, rivet)
		if ti >= spikes_from or legend:
			var base := sh + up * 0.03 * s + Vector3(side * 0.01 * s, 0, 0)
			HeroModels.tube(r, base, base + Vector3(side * 0.035 * s, 0.065 * s, -0.01 * s), 0.014 * s, 0.0, m, 10)
			if cls == "wyvern_rider":
				HeroModels.tube(r, base - up * 0.02 * s + Vector3(side * 0.02 * s, 0, 0), base + Vector3(side * 0.06 * s, 0.03 * s, -0.01 * s), 0.01 * s, 0.0, m, 8)
			HeroModels.tube(r, base, base + up * 0.008 * s, 0.017 * s, 0.015 * s, trim, 10)
		var el: Vector3 = j["elbow_l" if side < 0 else "elbow_r"]
		var hd: Vector3 = j["hand_l" if side < 0 else "hand_r"]
		HeroModels.limb(r, sh.lerp(el, 0.35), el.lerp(sh, 0.08), 0.031 * s * sw, m)   # rerebrace
		HeroModels.blob(r, el, Vector3(0.034, 0.03, 0.034) * s * sw, m)   # couter
		HeroModels.blob(r, el + Vector3(side * 0.02 * s, 0, -0.012 * s), Vector3(0.006, 0.026, 0.024) * s * sw, m, Vector3(0, side * 30, 0))   # couter wing
		HeroModels.tube(r, el.lerp(hd, 0.2), el.lerp(hd, 0.78), 0.028 * s * sw, 0.033 * s * sw, m)   # vambrace
		HeroModels.tube(r, el.lerp(hd, 0.74), el.lerp(hd, 0.8), 0.036 * s * sw, 0.036 * s * sw, trim if ti >= 1 else m)
		# Gauntlet: a flared cuff, a plated back and knuckle ridge.
		HeroModels.tube(r, el.lerp(hd, 0.8), el.lerp(hd, 0.92), 0.036 * s * sw, 0.026 * s, m)
		HeroModels.blob(r, hd, Vector3(0.027, 0.03, 0.027) * s, m)
		HeroModels.limb(r, hd + Vector3(-0.012 * s, 0.012 * s, 0.022 * s), hd + Vector3(0.012 * s, 0.012 * s, 0.022 * s), 0.006 * s, m)
		if j.has("knee_l"):
			var kn: Vector3 = j["knee_l" if side < 0 else "knee_r"]
			var hp: Vector3 = j["hip_l" if side < 0 else "hip_r"]
			var ft: Vector3 = j["foot_l" if side < 0 else "foot_r"]
			HeroModels.limb(r, hp.lerp(kn, 0.35), kn, 0.036 * s * sw, m)   # cuisse
			HeroModels.tube(r, kn, kn.lerp(ft, 0.8), 0.033 * s * sw, 0.03 * s * sw, m)   # greave
			HeroModels.limb(r, kn.lerp(ft, 0.15) + Vector3(0, 0, 0.03 * s * sw), kn.lerp(ft, 0.7) + Vector3(0, 0, 0.028 * s * sw), 0.004 * s, m)   # shin ridge
			HeroModels.blob(r, kn + Vector3(0, 0, 0.01 * s), Vector3(0.034, 0.036, 0.034) * s * sw, m)   # poleyn
			HeroModels.blob(r, kn + Vector3(side * 0.024 * s, 0, 0.0), Vector3(0.008, 0.028, 0.026) * s * sw, m)   # poleyn wing
			rivets(r, [kn + Vector3(0, 0.018 * s, 0.036 * s * sw)], 0.005 * s, rivet)
			if ti >= maxi(spikes_from, 2):
				HeroModels.tube(r, kn + Vector3(0, 0, 0.02 * s), kn + Vector3(0, 0.006 * s, 0.05 * s), 0.01 * s, 0.0, m, 8)   # knee spike
			# Sabaton in lames, with a buckled strap.
			for k in 3:
				HeroModels.blob(r, ft + Vector3(0, 0.012 * s - 0.003 * k * s, (0.0 + 0.022 * k) * s), Vector3(0.033 * sw, 0.022, 0.03) * s * (1.0 - 0.08 * k), m)
			HeroModels.tube(r, ft + Vector3(0, 0.03 * s, 0), ft + Vector3(0, 0.036 * s, 0), 0.034 * s * sw, 0.034 * s * sw, strap_dk)
	# Sword belt slung across the hips: a strap, a buckle, a pouch and a sheathed sidearm.
	var belt_c := waist - up * 0.1 * s
	HeroModels.tube(r, belt_c - up * 0.006 * s, belt_c + up * 0.01 * s, 0.084 * s * w, 0.082 * s * w, strap)
	rivets(r, arc(belt_c + up * 0.002 * s, 0.085 * s * w, 0.085 * s * w, -150, 150, 13), 0.0035 * s, rivet)
	var buckle := belt_c + fwd * 0.085 * s * w
	slab(r, buckle, Vector3(0.026, 0.024, 0.006) * s, trim if ti >= 1 else HeroModels.metal(Color("6a6670"), 0.3), Vector3(lean, 0, 0))
	if ti >= 2 or legend:
		HeroModels.blob(r, buckle + fwd * 0.005 * s, Vector3(0.008, 0.008, 0.005) * s, HeroModels.glow(CRIMSON.lightened(0.2) if not legend else house.lightened(0.3), 1.6))
	var pouch := belt_c + Vector3(0.07 * s * w, -0.025 * s, 0.045 * s)
	HeroModels.blob(r, pouch, Vector3(0.018, 0.024, 0.014) * s, strap)
	HeroModels.blob(r, pouch + up * 0.016 * s + fwd * 0.004 * s, Vector3(0.019, 0.008, 0.015) * s, strap_dk)
	# The sidearm hangs at the left hip, angled back.
	var hilt := belt_c + Vector3(-0.088 * s * w, 0.02 * s, 0.02 * s)
	var sdir := Vector3(-0.15, -1.0, -0.55).normalized()
	HeroModels.tube(r, hilt, hilt + sdir * 0.3 * s, 0.012 * s, 0.009 * s, HeroModels.cloth(HeroModels.LEATHER_DARK, 0.5), 10)   # scabbard
	HeroModels.tube(r, hilt + sdir * 0.29 * s, hilt + sdir * 0.31 * s, 0.012 * s, 0.006 * s, trim, 10)   # chape
	HeroModels.limb(r, hilt + Vector3(0, 0, 0.03 * s), hilt + Vector3(0, 0, -0.03 * s), 0.005 * s, trim if ti >= 1 else m)   # crossguard
	HeroModels.limb(r, hilt, hilt - sdir * 0.05 * s, 0.006 * s, strap_dk)   # grip
	HeroModels.blob(r, hilt - sdir * 0.058 * s, Vector3(0.01, 0.01, 0.01) * s, trim if ti >= 1 else m)   # pommel
	if ti == 0:
		# Iron: a cross-strap and a scrap of sackcloth over the hip.
		HeroModels.limb(r, j["shoulder_l"] + fwd * 0.045 * s, waist + Vector3(0.07 * s * w, -0.06 * s, 0.07 * s), 0.009 * s, strap)
		slab(r, pelvis + fwd * 0.085 * s * w - up * 0.07 * s, Vector3(0.07, 0.12, 0.006) * s, HeroModels.cloth(Color("9a7a52"), 0.95), Vector3(lean + 6, 0, 4))
	else:
		# A house surcoat front and back: a hard-edged panel with a border, a ragged hem and
		# a heraldic charge.
		var tab_c := coat_c
		var tab := HeroModels.cloth(tab_c, 0.85)
		var border := HeroModels.cloth(tab_c.darkened(0.35), 0.85) if ti == 1 else trim
		for dir: float in [1.0, -1.0]:
			var face := waist + fwd * dir * 0.09 * s * w - up * 0.1 * s
			var rot := Vector3(lean - dir * 4, 0, 0)
			slab(r, face, Vector3(0.08 * w, 0.22, 0.006) * s, tab, rot)
			for side: float in [-1.0, 1.0]:
				slab(r, face + Vector3(side * 0.04 * w * s, 0, dir * 0.002 * s), Vector3(0.008, 0.22, 0.006) * s, border, rot)
			for k in 4:
				var lk := 0.045 + 0.02 * ((k * 7) % 3)
				slab(r, face - up * (0.11 + lk * 0.5) * s + Vector3((k - 1.5) * 0.02 * s * w, 0, 0), Vector3(0.018 * w, lk, 0.006) * s, tab, Vector3(lean - dir * 6, 0, (k - 1.5) * 5.0))
			if dir > 0:
				var ch := face + fwd * 0.006 * s + up * 0.035 * s
				if ti >= 2:
					slab(r, ch, Vector3(0.014, 0.11, 0.004) * s, trim, rot)
					slab(r, ch + up * 0.02 * s, Vector3(0.06, 0.014, 0.004) * s, trim, rot)
					HeroModels.blob(r, ch + up * 0.02 * s + fwd * 0.004 * s, Vector3(0.01, 0.01, 0.005) * s, HeroModels.glow(Color("ffd070"), 1.2))
				else:
					# A plain chevron.
					for side: float in [-1.0, 1.0]:
						slab(r, ch + Vector3(side * 0.016 * s, 0, 0), Vector3(0.01, 0.05, 0.004) * s, HeroModels.cloth(Color("f2ead8"), 0.8), Vector3(lean, 0, side * -40))
	if ti >= 2 or legend:
		_tattered_cape(r, j, house if legend else coat_c.darkened(0.15), 1.15 if not j.get("seated", false) else 0.8, HeroModels.GOLD)
		# Cape clasps: two lion-head bosses on the shoulders.
		for side: float in [-1.0, 1.0]:
			var sh: Vector3 = j["shoulder_l" if side < 0 else "shoulder_r"]
			HeroModels.blob(r, sh.lerp(neck, 0.45) + fwd * 0.04 * s + up * 0.01 * s, Vector3(0.014, 0.014, 0.008) * s, trim)

## Robe kits per caster: robe and under-robe colours by tier, the band down the front,
## whether the mantle hangs in points, the gem colour, what hangs at the belt, and the
## Silver cape (tattered, a cope, or none).
const ROBE_STYLE := {
	"mage": {"col": ["a0622e", "2f63e8", "6a32e0"], "under": ["5a3a22", "16285e", "2a0f4a"], "band": "", "points": true,
		"gem": ["ff8a2a", "7ff0ff", "ff4a8a"], "belt": "scholar", "cape": "tattered", "cape_c": "d42a2a", "rune": "7ff0ff"},
	"monk": {"col": ["a8946a", "e6dcc4", "f4ecd8"], "under": ["6a5a40", "9a8a6a", "b8a070"], "band": "e89a20", "points": false,
		"gem": ["c8a878", "e89a20", "ffcf40"], "belt": "rope", "cape": "", "cape_c": "", "rune": "ffd060"},
	"shaman": {"col": ["5a5664", "3a2a62", "241640"], "under": ["2a2830", "160e2a", "0c0818"], "band": "", "points": true,
		"gem": ["9a8aa8", "b066ff", "d070ff"], "belt": "bones", "cape": "tattered", "cape_c": "2a0f3a", "rune": "c070ff"},
	"cleric": {"col": ["c8c0b0", "f4f0e8", "fbf8f0"], "under": ["8a8070", "c8b8a0", "e0cc90"], "band": "house", "points": false,
		"gem": ["e8dcc0", "ffe070", "ffe070"], "belt": "scholar", "cape": "cope", "cape_c": "house", "rune": "ffe890"},
	"troubadour": {"col": ["a07a50", "e8dcc8", "f4ecdc"], "under": ["6a4a30", "a89070", "c8a870"], "band": "house", "points": false,
		"gem": ["e8dcc0", "ff7aa8", "ff4f6a"], "belt": "scholar", "cape": "cope", "cape_c": "house", "rune": "ffd0e0"},
}

static func _mage_robe(r: Node3D, j: Dictionary, item: String, cls := "mage") -> void:
	var st: Dictionary = ROBE_STYLE[cls]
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
	var col := Color(String(st["col"][ti]))
	if legend:
		col = house
	var m := HeroModels.cloth(col, 0.85)
	var under := HeroModels.cloth(Color(String(st["under"][ti])), 0.9)
	var band_s: String = st["band"]
	var band := under if band_s == "" or ti == 0 else HeroModels.cloth(house if band_s == "house" else Color(band_s), 0.8)
	var gem := Color(String(st["gem"][ti]))
	var rune_c := Color(String(st["rune"]))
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
	# Heavy folds running down the skirt.
	var fold := HeroModels.cloth(col.darkened(0.1), 0.9)
	for i in 10:
		var a3 := deg_to_rad(-150 + i * 33.0)
		var d3 := Vector3(sin(a3), 0, cos(a3))
		var k0 := waist + d3 * 0.062 * s * w - up * 0.03 * s
		var k1 := Vector3(knee_c.x, knee_c.y, knee_c.z) + d3 * 0.084 * s
		var k2 := hem + d3 * flare * 0.92 + up * 0.01 * s
		HeroModels.limb(r, k0, k1, 0.01 * s, fold)
		HeroModels.limb(r, k1, k2, 0.012 * s, fold)
	var front_top := chest + fwd * 0.05 * s
	var front_bot := hem + fwd * (flare * 0.95)
	HeroModels.limb(r, front_top, front_bot, 0.022 * s, band)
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
	var belt_kind: String = st["belt"]
	if belt_kind == "bones":
		# Bone charms and feathers on cords.
		for k in 3:
			var top := waist + Vector3((-0.05 + 0.035 * k) * s, -0.03 * s, 0.065 * s)
			HeroModels.limb(r, top, top - up * (0.05 + 0.02 * k) * s, 0.002 * s, HeroModels.cloth(HeroModels.LEATHER_DARK, 0.6))
			HeroModels.blob(r, top - up * (0.06 + 0.02 * k) * s, Vector3(0.008, 0.016, 0.006) * s, HeroModels.cloth(Color("e8dcc0"), 0.5))
	elif belt_kind == "rope":
		HeroModels.limb(r, waist + Vector3(0.03 * s, -0.03 * s, 0.065 * s), waist + Vector3(0.035 * s, -0.16 * s, 0.075 * s), 0.006 * s, HeroModels.cloth(Color("c8b080"), 0.9))
		HeroModels.blob(r, waist + Vector3(0.035 * s, -0.165 * s, 0.075 * s), Vector3(0.01, 0.012, 0.01) * s, HeroModels.cloth(Color("c8b080"), 0.9))
	else:
		HeroModels.limb(r, waist + Vector3(-0.04 * s, -0.03 * s, 0.06 * s), waist + Vector3(-0.045 * s, -0.1 * s, 0.065 * s), 0.003 * s, trim)
		HeroModels.blob(r, waist + Vector3(-0.045 * s, -0.11 * s, 0.066 * s), Vector3(0.009, 0.012, 0.006) * s, HeroModels.glow(gem, 1.2) if ti >= 1 else HeroModels.cloth(Color("e8dcc0"), 0.5))
	# A shoulder mantle; for some casters its edge hangs in points.
	var mantle := HeroModels.cloth(col.darkened(0.25) if ti >= 1 else col.darkened(0.35), 0.85)
	if cls in ["cleric", "troubadour"] and ti >= 1:
		mantle = HeroModels.cloth(house, 0.8)
	HeroModels.blob(r, neck - up * 0.035 * s, Vector3(0.1 * w, 0.042, 0.075) * s, mantle)
	for i in (9 if st["points"] else 0):
		var a := -PI * 0.95 + i * (PI * 1.9 / 8.0)
		var p := neck - up * 0.05 * s + Vector3(sin(a) * 0.098 * w, 0, cos(a) * 0.072) * s
		HeroModels.tube(r, p, p - up * (0.04 + 0.01 * (i % 2)) * s, 0.016 * s, 0.0, mantle, 8)
	# Inner cuffs in the under-robe colour.
	for side: float in [-1.0, 1.0]:
		var el2: Vector3 = j["elbow_l" if side < 0 else "elbow_r"]
		var hd2: Vector3 = j["hand_l" if side < 0 else "hand_r"]
		HeroModels.tube(r, el2.lerp(hd2, 0.84), el2.lerp(hd2, 0.92), 0.03 * s, 0.026 * s, under, 12)
	# Clasps that close the mantle, joined by a chain, and an amulet on a cord.
	var clasp := HeroModels.metal(HeroModels.GOLD if ti >= 2 else BRONZE, 0.8)
	for side: float in [-1.0, 1.0]:
		HeroModels.blob(r, neck - up * 0.05 * s + fwd * 0.06 * s + Vector3(side * 0.03 * s, 0, 0), Vector3(0.011, 0.011, 0.006) * s, clasp)
	HeroModels.limb(r, neck - up * 0.05 * s + fwd * 0.064 * s + Vector3(-0.03 * s, 0, 0), neck - up * 0.058 * s + fwd * 0.066 * s, 0.002 * s, clasp)
	HeroModels.limb(r, neck - up * 0.058 * s + fwd * 0.066 * s, neck - up * 0.05 * s + fwd * 0.064 * s + Vector3(0.03 * s, 0, 0), 0.002 * s, clasp)
	var amulet := chest + fwd * 0.062 * s - up * 0.01 * s
	for side: float in [-1.0, 1.0]:
		HeroModels.limb(r, neck - up * 0.06 * s + fwd * 0.05 * s + Vector3(side * 0.02 * s, 0, 0), amulet + up * 0.012 * s, 0.0018 * s, HeroModels.cloth(HeroModels.LEATHER_DARK, 0.6))
	HeroModels.blob(r, amulet, Vector3(0.014, 0.018, 0.006) * s, clasp)
	HeroModels.blob(r, amulet + fwd * 0.004 * s, Vector3(0.008, 0.011, 0.004) * s, HeroModels.glow(gem, 1.4))
	if cls == "monk":
		# Prayer beads looped over the amulet cord.
		for k in 9:
			var a4 := -PI * 0.7 + k * (PI * 1.4 / 8.0)
			HeroModels.blob(r, chest + fwd * 0.062 * s + Vector3(sin(a4) * 0.035, cos(a4) * 0.03 + 0.01, 0) * s, Vector3(0.006, 0.006, 0.006) * s, HeroModels.cloth(Color("6a3a1a"), 0.4))
	if cls == "cleric" and ti >= 1:
		# A sun disc behind the gem.
		_ring(r, amulet + fwd * 0.002 * s, fwd, 0.02 * s, 0.003 * s, clasp)
		for k in 8:
			var a5 := k * TAU / 8.0
			HeroModels.blob(r, amulet + fwd * 0.002 * s + Vector3(cos(a5), sin(a5), 0) * 0.026 * s, Vector3(0.004, 0.004, 0.003) * s, clasp)
	# A scroll case and a potion at the belt, and a buckle.
	var belt := waist - up * 0.02 * s
	slab(r, belt + fwd * 0.072 * s * w, Vector3(0.022, 0.02, 0.005) * s, clasp)
	var case_top := belt + Vector3(-0.07 * s, -0.01 * s, 0.03 * s)
	HeroModels.tube(r, case_top, case_top + Vector3(-0.012 * s, -0.09 * s, 0.01 * s), 0.012 * s, 0.012 * s, HeroModels.cloth(HeroModels.LEATHER, 0.6), 10)
	HeroModels.tube(r, case_top + up * 0.004 * s, case_top - up * 0.004 * s, 0.014 * s, 0.014 * s, clasp, 10)
	var vial := belt + Vector3(0.025 * s, -0.035 * s, 0.07 * s)
	HeroModels.blob(r, vial, Vector3(0.011, 0.014, 0.011) * s, HeroModels.glow(Color("e83a5a"), 0.9))
	HeroModels.tube(r, vial + up * 0.01 * s, vial + up * 0.022 * s, 0.004 * s, 0.004 * s, HeroModels.cloth(Color("cfe8f0"), 0.2), 8)
	HeroModels.blob(r, vial + up * 0.024 * s, Vector3(0.005, 0.004, 0.005) * s, HeroModels.cloth(HeroModels.WOOD, 0.8))
	# Embroidered motifs in a band above the hem from Steel up.
	if ti >= 1:
		for i in 14:
			var a2 := i * TAU / 14.0
			var p2 := hem + up * 0.04 * s + Vector3(sin(a2), 0, cos(a2)) * flare * 0.9
			var rot := Vector3(0, rad_to_deg(a2), 45)
			slab(r, p2 + Vector3(sin(a2), 0, cos(a2)) * 0.004 * s, Vector3(0.012, 0.012, 0.002) * s, clasp, rot)
		HeroModels.tube(r, hem + up * 0.06 * s, hem + up * 0.064 * s, flare * 0.87, flare * 0.87, clasp, 22)
	if ti >= 2 or legend:
		HeroModels._bold(HeroModels.tube(r, hem + up * 0.006 * s, hem + up * 0.022 * s, flare * 1.01, flare * 0.97, trim, 22))
		# Glowing runes around the hem.
		for i in 8:
			var a := i * TAU / 8.0 + 0.3
			HeroModels.blob(r, hem + up * 0.05 * s + Vector3(sin(a), 0, cos(a)) * flare * 0.93, Vector3(0.008, 0.014, 0.004) * s, HeroModels.glow(rune_c, 1.6))
		var cape_s: String = st["cape_c"]
		var cape_c := house if cape_s == "house" or legend else (Color(cape_s) if cape_s != "" else house)
		var seated: bool = j.get("seated", false)
		match String(st["cape"]):
			"tattered":
				_tattered_cape(r, j, cape_c, 1.25 if not seated else 0.8, HeroModels.GOLD)
			"cope":
				HeroModels._cape(r, j, cape_c, 1.0 if not seated else 0.75, 1.15, HeroModels.GOLD)

# ---------------------------------------------------------------- head pieces

static func head_piece(r: Node3D, j: Dictionary, item: String, cls: String) -> bool:
	if PLATE_STYLE.has(cls) and Defs.GEAR.get(item, {}).get("family", "") == "helm":
		_great_helm(r, j, item, cls)
		return true
	if Defs.GEAR.get(item, {}).get("family", "") != "hood":
		return false
	var ti: int = _ctx(item)["ti"]
	match cls:
		"mage", "shaman":
			_cowl(r, j, item, cls)
			return true
		"monk":
			if ti == 0:
				return false   # hood down, as before
			_cowl(r, j, item, cls)
			return true
		"cleric":
			if ti == 1:
				_cowl(r, j, item, cls)
				return true
			if ti >= 2:
				_mitre(r, j, item)
				return true
			return false
	return false

static func _great_helm(r: Node3D, j: Dictionary, item: String, cls := "knight") -> void:
	var c := _ctx(item)
	var ti: int = c["ti"]
	var legend: bool = c["legend"]
	var house: Color = c["house"]
	var s: float = j["s"]
	var head: Vector3 = j["head"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var m := _plate(c["t"]) if not legend else HeroModels.metal(house.lightened(0.2), 0.9)
	var st: Dictionary = PLATE_STYLE[cls]
	if st["tint"] != null and not legend:
		var tc := Color(String(st["tint"]))
		m = HeroModels.metal(tc.darkened(0.25 - 0.12 * ti) if ti < 2 else tc.lightened(0.1), [0.25, 0.6, 0.85][ti])
	var slit := HeroModels.cloth(Color("0c0a10"), 0.4)
	var trim := HeroModels.metal(BRONZE if ti == 1 else HeroModels.GOLD, 0.8)
	if ti == 0:
		# A round-topped barbute with a T-shaped opening.
		HeroModels.tube(r, head - up * 0.045 * s, head + up * 0.02 * s, 0.06 * s, 0.058 * s, m)
		HeroModels.blob(r, head + up * 0.02 * s, Vector3(0.058, 0.045, 0.058) * s, m)
		HeroModels.blob(r, head + fwd * 0.058 * s + up * 0.006 * s, Vector3(0.034, 0.007, 0.005) * s, slit)
		HeroModels.blob(r, head + fwd * 0.058 * s - up * 0.02 * s, Vector3(0.008, 0.024, 0.005) * s, slit)
		HeroModels.limb(r, head + up * 0.06 * s - fwd * 0.05 * s, head + up * 0.064 * s + fwd * 0.04 * s, 0.005 * s, m)   # comb
		rivets(r, arc(head - up * 0.03 * s, 0.06 * s, 0.06 * s, -160, 160, 10), 0.004 * s, HeroModels.metal(Color("8a8890"), 0.5))
		HeroModels.tube(r, head - up * 0.075 * s, head - up * 0.045 * s, 0.07 * s, 0.06 * s, mail())   # aventail
		return
	# A flat-topped great helm: a tall drum with an eye slit and breaths.
	var top := head + up * 0.058 * s
	var rv := HeroModels.metal(BRONZE, 0.7)
	HeroModels.tube(r, head - up * 0.078 * s, head - up * 0.05 * s, 0.072 * s, 0.062 * s, mail())   # aventail
	HeroModels.tube(r, head - up * 0.05 * s, top, 0.061 * s, 0.056 * s, m, 18)
	# Riveted bands where the plates join, around the brow and the base.
	for y: float in [-0.044, 0.03]:
		HeroModels.tube(r, head + up * (y - 0.004) * s, head + up * (y + 0.004) * s, 0.0625 * s, 0.062 * s, m, 18)
		rivets(r, arc(head + up * y * s, 0.063 * s, 0.063 * s, -170, 170, 14), 0.0038 * s, rv)
	# Rows of breaths on the right cheek.
	for k in 3:
		for l in 2:
			HeroModels.blob(r, head + fwd * 0.059 * s - up * (0.012 + 0.012 * k) * s + Vector3((0.022 + 0.01 * l) * s, 0, -0.002 * l * s), Vector3(0.0035, 0.0035, 0.004) * s, slit)
	HeroModels.tube(r, top, top + up * 0.008 * s, 0.056 * s, 0.045 * s, m, 18)
	HeroModels.blob(r, head + fwd * 0.06 * s + up * 0.012 * s, Vector3(0.042, 0.006, 0.006) * s, slit)
	# A raised cross on the face, bronze at Steel and gold at Silver.
	HeroModels._bold(HeroModels.panel(r, head + fwd * 0.061 * s - up * 0.01 * s, Vector3(0.012, 0.09, 0.008) * s, trim))
	HeroModels.panel(r, head + fwd * 0.06 * s + up * 0.026 * s, Vector3(0.09, 0.01, 0.008) * s, trim)
	if ti == 1 and cls in ["knight", "cavalier"]:
		# A short house mantling down the back.
		var mant := HeroModels.cloth(house, 0.85)
		slab(r, head - fwd * 0.064 * s - up * 0.02 * s, Vector3(0.075, 0.07, 0.006) * s, mant, Vector3(-14, 0, 0))
		for k in 3:
			slab(r, head - fwd * 0.07 * s - up * (0.07 + 0.012 * (k % 2)) * s + Vector3((k - 1) * 0.024 * s, 0, 0), Vector3(0.022, 0.05 + 0.02 * (k % 2), 0.006) * s, mant, Vector3(-14, 0, (k - 1) * 8.0))
		HeroModels.limb(r, top + up * 0.004 * s - fwd * 0.04 * s, top + up * 0.004 * s + fwd * 0.04 * s, 0.008 * s, m)   # ridge
	if ti >= 2:
		HeroModels._bold(HeroModels.tube(r, top - up * 0.012 * s, top, 0.059 * s, 0.057 * s, trim, 18))   # crown band
	var bone := HeroModels.cloth(Color("efe4c8"), 0.5)
	var dark_horn := HeroModels.metal(Color("2a2430"), 0.5) if ti < 2 else trim
	match cls:
		"knight":
			if ti >= 2:
				# Swept-back horns with gilded roots.
				for side: float in [-1.0, 1.0]:
					var base := head + up * 0.035 * s + Vector3(side * 0.055 * s, 0, -0.01 * s)
					var mid := base + Vector3(side * 0.05 * s, 0.03 * s, -0.02 * s)
					var tip := mid + Vector3(side * 0.01 * s, 0.06 * s, -0.04 * s)
					HeroModels.tube(r, base, mid, 0.017 * s, 0.012 * s, bone)
					HeroModels.tube(r, mid, tip, 0.012 * s, 0.002 * s, bone)
					HeroModels.blob(r, base, Vector3(0.016, 0.016, 0.016) * s, trim)
		"cavalier":
			if ti >= 2:
				# A tall crest of plumes rising from a gilded socket.
				var pb := top + up * 0.008 * s
				HeroModels.tube(r, pb, pb + up * 0.02 * s, 0.014 * s, 0.018 * s, trim)
				for k in 3:
					var tip := pb + up * (0.07 + 0.015 * k) * s - fwd * (0.05 + 0.02 * k) * s + Vector3((k - 1) * 0.012 * s, 0, 0)
					HeroModels.tube(r, pb + up * 0.02 * s, tip, 0.016 * s, 0.004 * s, HeroModels.cloth(Color("1f9a5a").lightened(0.1 * k), 0.9), 10)
		"pegasus_knight":
			# Wings on the helm's cheeks: feathered at Steel, gilded at Silver.
			for side: float in [-1.0, 1.0]:
				var wbase := head + up * 0.02 * s + Vector3(side * 0.06 * s, 0, -0.01 * s)
				for k in 2 + ti:
					var tip := wbase + Vector3(side * (0.03 + 0.006 * k) * s, (0.03 + 0.022 * k) * s, -(0.02 + 0.012 * k) * s)
					HeroModels.tube(r, wbase, tip, 0.009 * s, 0.002 * s, trim if ti >= 2 else HeroModels.cloth(Color("f6f4ee"), 0.6), 8)
		"wyvern_rider":
			# Horns curving forward like a wyvern's, and a spined crest.
			for side: float in [-1.0, 1.0]:
				var base := head + up * 0.04 * s + Vector3(side * 0.05 * s, 0, -0.02 * s)
				var mid := base + Vector3(side * 0.03 * s, (0.04 + 0.01 * ti) * s, -0.03 * s)
				var tip := mid + Vector3(0, (0.02 + 0.01 * ti) * s, 0.04 * s)
				HeroModels.tube(r, base, mid, 0.013 * s, 0.009 * s, dark_horn)
				HeroModels.tube(r, mid, tip, 0.009 * s, 0.0, dark_horn)
			for k in 2 + ti:
				var p := top + up * 0.006 * s - fwd * (0.03 - 0.025 * k) * s
				HeroModels.tube(r, p, p + up * (0.03 - 0.004 * k) * s - fwd * 0.012 * s, 0.008 * s, 0.0, m, 8)
	if legend:
		HeroModels.blob(r, head + fwd * 0.062 * s + up * 0.026 * s, Vector3(0.01, 0.01, 0.006) * s, HeroModels.glow(house.lightened(0.3), 1.5))

static func _cowl(r: Node3D, j: Dictionary, item: String, cls := "mage") -> void:
	var c := _ctx(item)
	var ti: int = c["ti"]
	var legend: bool = c["legend"]
	var s: float = j["s"]
	var head: Vector3 = j["head"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var col := Color(String(ROBE_STYLE[cls]["col"][ti]))
	if legend:
		col = c["house"]
	var hood := HeroModels.cloth(col.darkened(0.1) if cls != "cleric" else Color("fbf8f2"), 0.85)
	var shaman := cls == "shaman"
	# A deep cowl set back from the face, so the face sits in its shadow, with a point
	# (a liripipe) trailing down the back.
	HeroModels.blob(r, head + up * 0.008 * s - fwd * 0.018 * s, Vector3(0.06, 0.066, 0.062) * s, hood)
	# The cowl's brim juts forward over the brow and droops at the sides of the face.
	if cls != "cleric":
		HeroModels.blob(r, head + up * 0.04 * s + fwd * 0.02 * s, Vector3(0.05, 0.026, 0.04) * s, hood, Vector3(-20, 0, 0))
	for side: float in [-1.0, 1.0]:
		HeroModels.blob(r, head + fwd * 0.018 * s - up * 0.008 * s + Vector3(side * 0.046 * s, 0, 0), Vector3(0.016, 0.05, 0.034) * s, hood)
	HeroModels.blob(r, j["neck"] - up * 0.005 * s - fwd * 0.01 * s, Vector3(0.075, 0.04, 0.07) * s, hood)   # where the hood drapes onto the shoulders
	# The inside of the hood, in shadow around the face.
	HeroModels.blob(r, head - fwd * 0.004 * s + up * 0.008 * s, Vector3(0.056, 0.064, 0.05) * s, HeroModels.cloth(col.darkened(0.75), 0.9))
	if shaman:
		# No face at all: darkness, and two eyes burning in it. A tall crooked point.
		HeroModels.blob(r, head + fwd * 0.012 * s + up * 0.004 * s, Vector3(0.05, 0.058, 0.05) * s, HeroModels.cloth(Color("0a0610"), 0.95)).set_meta("mask", true)
		for side: float in [-1.0, 1.0]:
			HeroModels.blob(r, head + fwd * 0.058 * s + up * 0.01 * s + Vector3(side * 0.017 * s, 0, 0), Vector3(0.009, 0.005, 0.004) * s, HeroModels.glow(Color("c070ff"), 2.0))
		var p0 := head + up * 0.05 * s - fwd * 0.02 * s
		var p1 := p0 + up * (0.06 + 0.03 * ti) * s - fwd * 0.03 * s
		var p2 := p1 + up * (0.04 + 0.02 * ti) * s - fwd * 0.05 * s + Vector3(0.02 * s, 0, 0)
		HeroModels.tube(r, p0, p1, 0.04 * s, 0.022 * s, hood, 12)
		HeroModels.tube(r, p1, p2, 0.022 * s, 0.002 * s, hood, 10)
		if ti >= 2 or legend:
			HeroModels.tube(r, head + up * 0.045 * s, head + up * 0.056 * s, 0.058 * s, 0.054 * s, HeroModels.metal(HeroModels.GOLD, 0.8))
			for k in 5:
				var a6 := deg_to_rad(-60 + 30 * k)
				HeroModels.tube(r, head + up * 0.055 * s + Vector3(sin(a6), 0, cos(a6)) * 0.054 * s, head + up * 0.08 * s + Vector3(sin(a6), 0, cos(a6)) * 0.058 * s, 0.004 * s, 0.0, HeroModels.cloth(Color("e8dcc0"), 0.5), 6)   # bone crown
		return
	if cls == "cleric":
		# A veil falling to the shoulders, held by a gold band with a jewel.
		HeroModels.tube(r, head + up * 0.035 * s, head + up * 0.046 * s, 0.062 * s, 0.06 * s, HeroModels.metal(HeroModels.GOLD, 0.8))
		HeroModels.blob(r, head + up * 0.04 * s + fwd * 0.06 * s, Vector3(0.01, 0.012, 0.006) * s, HeroModels.glow(Color("ffe070"), 1.4))
		HeroModels.blob(r, head - fwd * 0.03 * s - up * 0.04 * s, Vector3(0.068, 0.07, 0.05) * s, hood)
		return
	if cls != "mage":
		if ti >= 2 or legend:
			HeroModels.tube(r, head + up * 0.05 * s, head + up * 0.06 * s, 0.06 * s, 0.058 * s, HeroModels.metal(HeroModels.GOLD, 0.8))
		var tail_m := head - fwd * 0.07 * s + up * 0.01 * s
		HeroModels.tube(r, tail_m, tail_m - fwd * 0.04 * s - up * 0.08 * s, 0.03 * s, 0.003 * s, hood, 12)
		return
	# A long beard, greying with rank, forked at Silver.
	var beard_c: Color = Color(j["hair"]).lerp(Color("e8e4dc"), 0.3 + 0.3 * ti)
	var bm := HeroModels.cloth(beard_c, 0.9)
	var chin := head + fwd * 0.03 * s - up * 0.035 * s
	HeroModels.blob(r, chin, Vector3(0.034, 0.026, 0.022) * s, bm)
	if ti >= 2:
		for side: float in [-1.0, 1.0]:
			HeroModels.tube(r, chin, chin - up * 0.1 * s + fwd * 0.03 * s + Vector3(side * 0.014 * s, 0, 0), 0.016 * s, 0.003 * s, bm, 10)
	else:
		HeroModels.tube(r, chin, chin - up * (0.06 + 0.03 * ti) * s + fwd * 0.025 * s, 0.024 * s, 0.004 * s, bm, 10)
	HeroModels.limb(r, chin + up * 0.03 * s + Vector3(-0.016 * s, 0, 0.008 * s), chin + up * 0.03 * s + Vector3(0.016 * s, 0, 0.008 * s), 0.006 * s, bm)   # moustache
	var tail_a := head - fwd * 0.07 * s + up * 0.01 * s
	var tail_b := tail_a - fwd * (0.05 + 0.02 * ti) * s - up * (0.1 + 0.04 * ti) * s
	HeroModels.tube(r, tail_a, tail_b, 0.03 * s, 0.003 * s, hood, 12)
	if ti >= 1:
		var rim := HeroModels.metal(HeroModels.GOLD if ti >= 2 else BRONZE, 0.8)
		# A trimmed edge along the brim.
		HeroModels.limb(r, head + up * 0.05 * s + fwd * 0.045 * s + Vector3(-0.035 * s, -0.012 * s, 0), head + up * 0.054 * s + fwd * 0.05 * s, 0.005 * s, rim)
		HeroModels.limb(r, head + up * 0.054 * s + fwd * 0.05 * s, head + up * 0.05 * s + fwd * 0.045 * s + Vector3(0.035 * s, -0.012 * s, 0), 0.005 * s, rim)
		# A circlet gem glowing on the brow.
		HeroModels.blob(r, head + fwd * 0.058 * s + up * 0.05 * s, Vector3(0.01, 0.01, 0.006) * s, HeroModels.glow(RUNE if ti == 1 else EMBER, 1.5))
	if ti >= 2 or legend:
		# Two rune-stones orbiting the head.
		for side: float in [-1.0, 1.0]:
			HeroModels.blob(r, head + up * 0.1 * s + Vector3(side * 0.09 * s, 0, -0.01 * s), Vector3(0.012, 0.018, 0.012) * s, HeroModels.glow(RUNE, 1.8))

## The Cleric's Silver mitre: tall, white, banded and edged in gold, with a jewelled front
## and lappets hanging behind.
static func _mitre(r: Node3D, j: Dictionary, item: String) -> void:
	var c := _ctx(item)
	var s: float = j["s"]
	var head: Vector3 = j["head"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var white := HeroModels.cloth(Color("fbf8f0") if not c["legend"] else c["house"], 0.8)
	var gold := HeroModels.metal(HeroModels.GOLD, 0.8)
	HeroModels.tube(r, head + up * 0.02 * s, head + up * 0.15 * s, 0.054 * s, 0.026 * s, white, 16)
	HeroModels.blob(r, head + up * 0.15 * s, Vector3(0.026, 0.03, 0.02) * s, white)
	HeroModels._bold(HeroModels.tube(r, head + up * 0.02 * s, head + up * 0.036 * s, 0.056 * s, 0.054 * s, gold))
	HeroModels.limb(r, head + up * 0.036 * s + fwd * 0.05 * s, head + up * 0.16 * s + fwd * 0.016 * s, 0.006 * s, gold)
	HeroModels.limb(r, head + up * 0.1 * s + fwd * 0.04 * s + Vector3(-0.025 * s, 0, 0), head + up * 0.1 * s + fwd * 0.04 * s + Vector3(0.025 * s, 0, 0), 0.005 * s, gold)
	HeroModels.blob(r, head + up * 0.1 * s + fwd * 0.044 * s, Vector3(0.01, 0.012, 0.006) * s, HeroModels.glow(Color("ff4a5a"), 1.4))
	for side: float in [-1.0, 1.0]:
		slab(r, head - fwd * 0.05 * s - up * 0.03 * s + Vector3(side * 0.02 * s, 0, 0), Vector3(0.016, 0.1, 0.004) * s, white, Vector3(-10, 0, 0))
		slab(r, head - fwd * 0.053 * s - up * 0.075 * s + Vector3(side * 0.02 * s, 0, 0), Vector3(0.017, 0.01, 0.004) * s, gold, Vector3(-10, 0, 0))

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
	var rv := HeroModels.metal(BRONZE, 0.7) if ti >= 1 else HeroModels.metal(Color("8a8890"), 0.5)
	var rim_pts := func(cy: float, rx: float, ry: float, z: float, n: int) -> Array:
		var out := []
		for i in n:
			var an := TAU * i / n
			out.append(Vector3(sin(an) * rx, cy + cos(an) * ry, z))
		return out
	match ti:
		0:
			# A battered wooden heater: planks, an iron rim and boss, and a gouge.
			var iron := HeroModels.metal(Color("6a6670"), 0.25)
			HeroModels.blob(holder, Vector3(0, -0.01 * s, 0), Vector3(0.11, 0.15, 0.016) * s * sw, iron)
			HeroModels.blob(holder, Vector3(0, -0.01 * s, 0.005 * s), Vector3(0.1, 0.138, 0.015) * s * sw, HeroModels.cloth(HeroModels.WOOD, 0.9))
			for k in 4:
				slab(holder, Vector3((k - 1.5) * 0.045 * s * sw, -0.01 * s, 0.016 * s * sw), Vector3(0.003, 0.22, 0.003) * s * sw, HeroModels.cloth(HeroModels.WOOD.darkened(0.45), 0.9))
			for k in 2:
				slab(holder, Vector3(0, (0.06 - 0.1 * k) * s * sw, 0.017 * s * sw), Vector3(0.19, 0.012, 0.004) * s * sw, iron)
				rivets(holder, [Vector3(-0.07, 0.06 - 0.1 * k, 0.02) * s * sw, Vector3(0.07, 0.06 - 0.1 * k, 0.02) * s * sw, Vector3(0, 0.06 - 0.1 * k, 0.02) * s * sw], 0.005 * s, iron)
			HeroModels.blob(holder, Vector3(0, 0.01 * s, 0.016 * s), Vector3(0.025, 0.025, 0.014) * s * sw, iron)
			slab(holder, Vector3(0.03, -0.06, 0.017) * s * sw, Vector3(0.04, 0.004, 0.003) * s, HeroModels.cloth(Color("2a1a10"), 0.9), Vector3(0, 0, 35))
		_:
			# A kite shield, quartered in the house colour and a jewel colour, with a cross,
			# a riveted rim, and charges in the quarters; a gem boss at Silver.
			var big := 1.0 if ti == 1 else 1.18
			var rx := 0.102 * s * sw * big
			var ry := 0.166 * s * sw * big
			var zf := 0.02 * s * sw * big
			var field_a := HeroModels.cloth(house if ti == 1 or legend else SAPPHIRE, 0.75)
			var field_b := HeroModels.cloth(Color("f2ead8") if ti == 1 else CRIMSON, 0.75)
			HeroModels.blob(holder, Vector3(0, -0.02 * s, 0), Vector3(0.115, 0.18, 0.018) * s * sw * big, trim)
			HeroModels.blob(holder, Vector3(0, -0.02 * s, 0.006 * s), Vector3(0.102, 0.166, 0.017) * s * sw * big, field_a)
			# A bordure in the second colour around the field.
			HeroModels.blob(holder, Vector3(0, -0.02 * s, 0.009 * s), Vector3(0.086, 0.148, 0.017) * s * sw * big, field_b)
			HeroModels.blob(holder, Vector3(0, -0.02 * s, 0.012 * s), Vector3(0.07, 0.128, 0.017) * s * sw * big, field_a)
			HeroModels._bold(slab(holder, Vector3(0, -0.02 * s, zf * 1.05), Vector3(0.022 * s * sw * big, ry * 1.85, 0.006 * s), trim))
			HeroModels._bold(slab(holder, Vector3(0, 0.03 * s, zf * 1.05), Vector3(rx * 1.85, 0.022 * s * sw * big, 0.006 * s), trim))
			rivets(holder, rim_pts.call(-0.02 * s, rx * 1.04, ry * 1.03, zf * 0.55, 18), 0.0045 * s, rv)
			# Charges: a small four-pointed star in each quarter.
			for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
				var at := Vector3(q.x * rx * 0.45, 0.03 * s + q.y * ry * (0.3 if q.y > 0 else 0.45), zf * 1.0)
				var star := trim if ti >= 2 else HeroModels.cloth(Color("f6e7a8"), 0.6)
				slab(holder, at, Vector3(0.004, 0.02, 0.002) * s, star)
				slab(holder, at, Vector3(0.02, 0.004, 0.002) * s, star)
			if ti >= 2 or legend:
				HeroModels.blob(holder, Vector3(0, 0.03 * s, zf * 1.2), Vector3(0.024, 0.024, 0.012) * s, trim)
				HeroModels.blob(holder, Vector3(0, 0.03 * s, zf * 1.5), Vector3(0.016, 0.016, 0.01) * s, HeroModels.glow(CRIMSON.lightened(0.25) if not legend else house.lightened(0.3), 1.6))
	return true

# ---------------------------------------------------------------- weapons

## The Mage's tome and fire: an iron-bound grimoire with a glowing sigil and a chain to
## the belt, and a flame in the casting hand that throws off embers.
static func weapon(r: Node3D, j: Dictionary, cls: String, weapon_key: String) -> bool:
	if cls != "mage":
		return false
	var d: Dictionary = Defs.WEAPONS.get(weapon_key, {})
	var tier: String = d.get("tier", "iron")
	var ti := 0 if tier == "iron" else (1 if tier in ["steel", "keen"] else 2)
	var s: float = j["s"]
	var trim := HeroModels.metal(HeroModels.GOLD if ti >= 2 else (BRONZE if ti == 1 else Color("6a6670")), 0.75)
	var hl: Vector3 = j["hand_l"]
	var book := Node3D.new()
	book.position = hl + Vector3(0, 0.025 * s, 0.025 * s)
	book.rotation_degrees = Vector3(-40, 15, 0)
	r.add_child(book)
	var cover := HeroModels.cloth([Color("6a2a1a"), Color("8a1a2a"), Color("2a1a4a")][ti], 0.6)
	slab(book, Vector3.ZERO, Vector3(0.075, 0.095, 0.024) * s, cover)
	slab(book, Vector3(0.004 * s, 0, 0), Vector3(0.07, 0.088, 0.02) * s, HeroModels.cloth(Color("efe2c0"), 0.9))   # page block
	slab(book, Vector3(-0.036 * s, 0, 0), Vector3(0.008, 0.097, 0.026) * s, cover)   # spine
	for cx: float in [-1.0, 1.0]:
		for cy: float in [-1.0, 1.0]:
			slab(book, Vector3(cx * 0.033 * s, cy * 0.043 * s, 0.0125 * s), Vector3(0.014, 0.014, 0.003) * s, trim, Vector3(0, 0, 45))   # corner guards
	slab(book, Vector3(0.036 * s, 0, 0.004 * s), Vector3(0.006, 0.02, 0.028) * s, trim)   # clasp
	var sig := [EMBER, RUNE, Color("ff4a8a")][ti] as Color
	_ring(book, Vector3(0, 0, 0.0135 * s), Vector3(0, 0, 1), 0.018 * s, 0.002 * s, HeroModels.glow(sig, 1.2) if ti >= 1 else trim)
	HeroModels.blob(book, Vector3(0, 0, 0.0135 * s), Vector3(0.006, 0.006, 0.002) * s, HeroModels.glow(sig, 1.4))
	# A chain from the spine down to the belt.
	var a := hl + Vector3(-0.03 * s, 0.0, 0.01 * s)
	var b: Vector3 = j["waist"] + Vector3(-0.06 * s, -0.03 * s, 0.05 * s)
	for k in 6:
		var p := a.lerp(b, (k + 0.5) / 6.0) - Vector3(0, sin(PI * (k + 0.5) / 6.0) * 0.02 * s, 0)
		_ring(r, p, Vector3(1, 0, 0) if k % 2 == 0 else Vector3(0, 0, 1), 0.005 * s, 0.0012 * s, trim).set_meta("bone", "torso")
	# The flame: a core, an outer lick and embers rising off it.
	var at: Vector3 = j["hand_r"] + Vector3(0, 0.045 * s, 0.02 * s)
	var size := (0.028 if ti == 0 else (0.04 if ti == 1 else 0.05)) * s
	HeroModels.blob(r, at, Vector3(size, size * 1.5, size), HeroModels.glow(EMBER, 1.8))
	HeroModels.tube(r, at + Vector3(0, size * 0.6, 0), at + Vector3(0.004 * s, size * 2.6, -0.006 * s), size * 0.7, 0.0, HeroModels.glow(Color("ffb040"), 1.9), 10)
	HeroModels.blob(r, at + Vector3(0, size * 0.4, 0), Vector3(size, size * 1.1, size) * 0.5, HeroModels.glow(Color("fff0a0"), 2.2))
	for i in 3 + 3 * ti:
		var an := i * 2.4
		var h := size * (1.5 + fmod(i * 0.83, 2.2))
		HeroModels.blob(r, at + Vector3(cos(an) * size * 0.9, h, sin(an) * size * 0.9), Vector3(0.004, 0.006, 0.004) * s, HeroModels.glow(Color("ffd060"), 2.0))
	return true

# ---------------------------------------------------------------- mounts

## Tack and detail over the classic mounts: a riveted saddle with stirrups and a fringed
## blanket, a bridle, a mane and tail in locks, feathered fetlocks; on the wyvern, spines
## down the back and tail, claws and a jawline of teeth.
static func mount_detail(root: Node3D, kind: String, ti: int, house: Color, big := 1.0, coat := Color("7a4b26")) -> void:
	var leather := HeroModels.cloth(HeroModels.LEATHER, 0.55)
	var leather_dk := HeroModels.cloth(HeroModels.LEATHER_DARK, 0.6)
	var trim := HeroModels.metal(HeroModels.GOLD if ti >= 2 else (BRONZE if ti == 1 else Color("8a8890")), 0.75)
	if kind == "wyvern":
		var spine := HeroModels.cloth(Color("e8dcc0"), 0.45)
		# Spines down the neck, back and tail.
		var path := [Vector3(0, 0.95, 0.48), Vector3(0, 0.86, 0.42), Vector3(0, 0.76, 0.36), Vector3(0, 0.66, 0.28), Vector3(0, 0.66, 0.14),
			Vector3(0, 0.65, -0.16), Vector3(0, 0.6, -0.3), Vector3(0, 0.55, -0.43), Vector3(0, 0.5, -0.56), Vector3(0, 0.46, -0.69)]
		for i in path.size():
			if i == 4:
				continue   # the saddle sits here
			var p: Vector3 = path[i] * big
			var h := (0.05 - 0.003 * i) * big
			HeroModels.tube(root, p, p + Vector3(0, h, -h * 0.6), 0.014 * big, 0.0, spine, 8)
		# Claws on each foot and a row of teeth.
		for side: float in [-1.0, 1.0]:
			for k in 3:
				var f := Vector3(side * (0.11 + 0.02 * k), 0.02, 0.08) * big
				HeroModels.tube(root, f, f + Vector3(0, -0.01, 0.03) * big, 0.007 * big, 0.0, spine, 6)
			for k in 4:
				var t := Vector3(side * 0.03, 0.89, 0.58 + 0.015 * k) * big
				HeroModels.tube(root, t, t + Vector3(0, -0.018, 0) * big, 0.004 * big, 0.0, spine, 6)
		# Reins from the jaw back to the saddle.
		for side: float in [-1.0, 1.0]:
			HeroModels.limb(root, Vector3(side * 0.045, 0.9, 0.56) * big, Vector3(side * 0.05, 0.76, 0.12) * big, 0.004 * big, leather_dk)
		_saddle(root, Vector3(0, 0.665, -0.02) * big, big, ti, house, trim, leather, leather_dk, 0.16)
		return
	var mane_c := HeroModels.cloth(Color("2a1d10") if coat.v < 0.7 else Color("e0d8c8"), 0.9)
	# Mane in locks down the neck, a forelock, and a tail in strands.
	for i in 6:
		var a := Vector3(0, 0.66, 0.27).lerp(Vector3(0, 0.9, 0.43), i / 5.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		HeroModels.limb(root, a + Vector3(0, 0.02, 0), a + Vector3(side * 0.035, -0.05, -0.02), 0.012, mane_c)
	HeroModels.limb(root, Vector3(0, 0.9, 0.46), Vector3(0, 0.86, 0.52), 0.01, mane_c)
	for k in 4:
		var t0 := Vector3(0, 0.6, -0.31)
		HeroModels.limb(root, t0, t0 + Vector3((k - 1.5) * 0.02, -0.3 + 0.02 * (k % 2), -0.12 - 0.02 * k), 0.012, mane_c)
	# Feathered fetlocks.
	for p: Vector3 in [Vector3(-0.07, 0, 0.2), Vector3(0.07, 0, 0.2), Vector3(-0.07, 0, -0.2), Vector3(0.07, 0, -0.2)]:
		HeroModels.tube(root, Vector3(p.x, 0.1, p.z), Vector3(p.x, 0.035, p.z + 0.005), 0.022, 0.032, mane_c, 10)
	# Bridle: brow band, noseband, cheek straps, and reins to the saddle.
	var browc := HeroModels.metal(BRONZE, 0.7) if ti >= 1 else leather_dk
	HeroModels.tube(root, Vector3(0, 0.875, 0.47), Vector3(0, 0.885, 0.475), 0.05, 0.05, leather_dk)
	HeroModels.tube(root, Vector3(0, 0.79, 0.55), Vector3(0, 0.8, 0.555), 0.041, 0.041, leather_dk)
	for side: float in [-1.0, 1.0]:
		HeroModels.limb(root, Vector3(side * 0.045, 0.88, 0.47), Vector3(side * 0.04, 0.795, 0.55), 0.005, leather_dk)
		HeroModels.blob(root, Vector3(side * 0.042, 0.795, 0.56), Vector3(0.008, 0.008, 0.008), browc)   # bit ring
		HeroModels.limb(root, Vector3(side * 0.042, 0.795, 0.56), Vector3(side * 0.05, 0.72, 0.12), 0.004, leather_dk)
	_saddle(root, Vector3(0, 0.625, -0.02), 1.0, ti, house, trim, leather, leather_dk, 0.13)
	if ti >= 2 and kind != "pegasus":
		# Rivets along the crinet and a spike on the chanfron.
		for k in 4:
			HeroModels.blob(root, Vector3(0, 0.66 + 0.04 * k, 0.33 + 0.025 * k), Vector3(0.006, 0.006, 0.006), trim)
		HeroModels.tube(root, Vector3(0, 0.88, 0.5), Vector3(0, 0.95, 0.56), 0.012, 0.0, HeroModels.metal(Color("dfe6f0"), 0.85), 8)

static func _saddle(root: Node3D, at: Vector3, big: float, ti: int, house: Color, trim: Material, leather: Material, leather_dk: Material, half_w: float) -> void:
	# Blanket with a fringe, raised pommel and cantle, girth and stirrups.
	var blanket := HeroModels.cloth(house if ti >= 1 else Color("8a6a40"), 0.85)
	slab(root, at + Vector3(0, -0.035, 0) * big, Vector3(half_w * 2.1, 0.012, 0.22) * big, blanket)
	for k in 7:
		for side: float in [-1.0, 1.0]:
			slab(root, at + Vector3(side * half_w * 1.07, -0.06, -0.09 + 0.03 * k) * big, Vector3(0.004, 0.04, 0.012) * big, blanket)
	HeroModels.blob(root, at + Vector3(0, 0.02, 0.1) * big, Vector3(0.04, 0.035, 0.02) * big, leather)
	HeroModels.blob(root, at + Vector3(0, 0.025, -0.11) * big, Vector3(0.07, 0.04, 0.02) * big, leather)
	if ti >= 1:
		HeroModels.tube(root, at + Vector3(0, 0.04, -0.11) * big, at + Vector3(0, 0.046, -0.11) * big, 0.06 * big, 0.06 * big, trim)
	for side: float in [-1.0, 1.0]:
		var top := at + Vector3(side * half_w * 0.85, -0.01, 0.0) * big
		var low := at + Vector3(side * (half_w + 0.01), -0.22, 0.03) * big
		HeroModels.limb(root, top, low, 0.004 * big, leather_dk)
		HeroModels._bold(_ring(root, low + Vector3(0, -0.012, 0) * big, Vector3(0, 0, 1), 0.014 * big, 0.003 * big, trim))
