class_name GothicArms
## Weapons for the gothic look, built as real blades rather than blobs: flat, ridged steel
## with a true edge and point. Each tier reads at a glance: Iron is dull grey and plain,
## Steel is broader, blue-grey and fullered, Silver is bright with gilt fittings.

const BLADE := {"iron": Color("7b7e86"), "steel": Color("9db0c8"), "silver": Color("eaf6f4")}
const SHINE := {"iron": 0.3, "steel": 0.75, "silver": 1.0}

static var _mats := {}

## Blade steel. Flat facets go dark as plain metal with nothing to reflect, so blades carry
## their own colour: a little metal, a little glow of their own.
static func _steel(t: String) -> StandardMaterial3D:
	if _mats.has(t):
		return _mats[t]
	var m := StandardMaterial3D.new()
	var c: Color = BLADE[t]
	m.albedo_color = c
	m.metallic = 0.3
	m.roughness = 1.0 - 0.6 * float(SHINE[t])
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = {"iron": 0.05, "steel": 0.14, "silver": 0.2}[t]
	_mats[t] = m
	return m

static func _fit(t: String) -> StandardMaterial3D:
	# Fittings: blackened iron, polished steel, gilt.
	if t == "iron":
		return HeroModels.metal(Color("4a4b52"), 0.25)
	return HeroModels.metal(Color("c79a48"), 0.75) if t == "steel" else HeroModels.gold()

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length() < 0.0000001:
		n = (c - a).cross(d - a)
	if n.dot(out) > 0.0:   # front faces wind clockwise
		var tmp := b
		b = d
		d = tmp
		n = -n
	var nn := -n.normalized()
	for v: Vector3 in [a, b, c, a, c, d]:
		st.set_normal(nn)
		st.add_vertex(v)

## A ridged blade. Runs along +y from the origin; x is the edge direction. Each station is
## [y, width toward -x, width toward +x, half thickness, sideways shift].
static func blade(parent: Node3D, at: Vector3, along: Vector3, edge: Vector3, stations: Array, look: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: Array = []
	for s: Array in stations:
		var y: float = s[0]
		var sh: float = s[4] if s.size() > 4 else 0.0
		var mid := (float(s[2]) - float(s[1])) * 0.5 + sh
		ring.append([Vector3(-float(s[1]) + sh, y, 0), Vector3(mid, y, float(s[3])), Vector3(float(s[2]) + sh, y, 0), Vector3(mid, y, -float(s[3]))])
	for i in ring.size() - 1:
		var a: Array = ring[i]
		var b: Array = ring[i + 1]
		for k in 4:
			var k2 := (k + 1) % 4
			var out: Vector3 = (Vector3(a[k]) + Vector3(a[k2]) + Vector3(b[k]) + Vector3(b[k2])) * 0.25 - (Vector3(a[1]) + Vector3(a[3]) + Vector3(b[1]) + Vector3(b[3])) * 0.25
			_quad(st, a[k], a[k2], b[k2], b[k], out)
	var first: Array = ring[0]
	_quad(st, first[0], first[1], first[2], first[3], Vector3(0, -1, 0))
	var last: Array = ring[ring.size() - 1]
	_quad(st, last[0], last[1], last[2], last[3], Vector3(0, 1, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = look
	var y := along.normalized()
	var x := (edge - y * edge.dot(y)).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), at)
	parent.add_child(mi)
	return mi

static func _scaled(stations: Array, k: float) -> Array:
	var out: Array = []
	for s: Array in stations:
		var row: Array = []
		for v: float in s:
			row.append(v * k)
		out.append(row)
	return out

# ---------------------------------------------------------------- swords

## kind: "arming" (straight, two-edged), "sabre" (curved, one edge) or "dagger".
static func sword(r: Node3D, hand: Vector3, dir: Vector3, edge: Vector3, s: float, t: String, kind: String) -> void:
	var length := (0.34 if t != "silver" else 0.37) * s
	var width := {"iron": 0.0135, "steel": 0.0175, "silver": 0.0155}[t] as float
	if kind == "dagger":
		length = 0.19 * s
		width *= 0.85
	var w := width * s
	var th := 0.0042 * s
	var g0 := 0.014 * s   # the blade starts above the guard
	var st: Array = []
	if kind == "sabre":
		# One cutting edge on +x, a flat spine, a clipped point, and a gentle curve.
		for i in 9:
			var f := i / 8.0
			var bend := 0.05 * s * f * f
			var wide := w * (0.85 + 0.35 * sin(f * PI * 0.85))
			st.append([g0 + f * length, w * 0.55 - (w * 0.5 * maxf(0.0, f - 0.8) / 0.2), wide * (1.0 - maxf(0.0, f - 0.82) / 0.18), th * (1.0 - 0.6 * f), -bend])
		st[8][1] = 0.0
		st[8][2] = 0.0
	else:
		st = [[g0, w, w, th], [g0 + length * 0.08, w, w, th], [g0 + length * 0.6, w * 0.86, w * 0.86, th * 0.9],
			[g0 + length * 0.86, w * 0.66, w * 0.66, th * 0.7], [g0 + length, 0.0, 0.0, th * 0.15]]
	blade(r, hand, dir, edge, st, _steel(t))
	if t != "iron" and kind != "sabre":
		# A fuller: a dark channel down the middle of the flat.
		for side: float in [-1.0, 1.0]:
			blade(r, hand + edge.cross(dir).normalized() * side * th * 0.72, dir, edge,
				[[g0 + length * 0.04, w * 0.2, w * 0.2, th * 0.3], [g0 + length * 0.55, w * 0.14, w * 0.14, th * 0.3], [g0 + length * 0.62, 0.0, 0.0, th * 0.1]],
				HeroModels.metal((BLADE[t] as Color).darkened(0.35), 0.5))
	# Guard, grip and pommel.
	var fit := _fit(t)
	var e := edge.normalized()
	var gw := ({"iron": 0.036, "steel": 0.047, "silver": 0.052}[t] as float) * s * (0.7 if kind == "dagger" else 1.0)
	blade(r, hand + dir * 0.006 * s - e * gw, e, dir, [[0.0, 0.0045 * s, 0.0045 * s, 0.0045 * s], [gw, 0.007 * s, 0.007 * s, 0.006 * s], [gw * 2.0, 0.0045 * s, 0.0045 * s, 0.0045 * s]], fit)
	if t != "iron":
		for side: float in [-1.0, 1.0]:
			HeroModels.blob(r, hand + dir * 0.006 * s + e * side * gw, Vector3(0.0065, 0.0065, 0.0065) * s, fit)
	var grip := HeroModels.cloth(Color("3a2416") if t != "silver" else Color("5a2a72"), 0.7)
	HeroModels.tube(r, hand - dir * 0.05 * s, hand + dir * 0.004 * s, 0.0075 * s, 0.0085 * s, grip, 8)
	for k in 3:
		HeroModels.tube(r, hand - dir * (0.012 + 0.013 * k) * s, hand - dir * (0.009 + 0.013 * k) * s, 0.0092 * s, 0.0092 * s, HeroModels.cloth(Color("1e120a"), 0.6), 8)
	HeroModels.blob(r, hand - dir * 0.056 * s, Vector3(0.0105, 0.0105, 0.0105) * s * (1.0 if t == "iron" else 1.15), fit)
	if t == "silver":
		HeroModels.blob(r, hand + dir * 0.006 * s + edge.cross(dir).normalized() * 0.006 * s, Vector3(0.005, 0.005, 0.003) * s, HeroModels.glow(Color("ff4a5a"), 1.3))
		HeroModels.blob(r, hand + dir * 0.006 * s - edge.cross(dir).normalized() * 0.006 * s, Vector3(0.005, 0.005, 0.003) * s, HeroModels.glow(Color("ff4a5a"), 1.3))

# ---------------------------------------------------------------- axes

## A bearded axe: a wedge that flares from the socket to a long curved edge.
static func _axe_bit(r: Node3D, at: Vector3, dir: Vector3, side: Vector3, k: float, look: Material) -> void:
	# Stations run outward from the haft (along `side`); widths are up / down the haft.
	var st := [[0.004, 0.015, 0.017, 0.0085], [0.022, 0.016, 0.018, 0.0075], [0.042, 0.021, 0.032, 0.0055],
		[0.058, 0.03, 0.052, 0.0035], [0.068, 0.036, 0.062, 0.002], [0.075, 0.03, 0.054, 0.0012], [0.079, 0.016, 0.034, 0.0008]]
	# x of this blade is -dir, so "toward -x" is up the haft... the beard hangs down.
	blade(r, at, side, -dir, _scaled(st, k), look)

static func axe(r: Node3D, hand: Vector3, dir: Vector3, side: Vector3, s: float, t: String, size: float, double: bool) -> void:
	var k := s * size
	var butt := hand - dir * 0.12 * k
	var top := hand + dir * 0.4 * k
	var wood := HeroModels.cloth(Color("6a4526") if t != "silver" else Color("3a2418"), 0.6)
	HeroModels.tube(r, butt, top, 0.0105 * k, 0.012 * k, wood, 10)
	var look := _steel(t)
	var fit := _fit(t)
	var head := top - dir * 0.055 * k
	var big := {"iron": 1.05, "steel": 1.2, "silver": 1.3}[t] as float
	_axe_bit(r, head + side * 0.006 * k, dir, side, k * big, look)
	if double:
		_axe_bit(r, head - side * 0.006 * k, dir, -side, k * big * 0.92, look)
	elif t != "iron":
		# A back spike balances the bit.
		blade(r, head - side * 0.008 * k, -side, dir, _scaled([[0.0, 0.012, 0.012, 0.007], [0.02, 0.008, 0.008, 0.005], [0.05, 0.0, 0.0, 0.001]], k * big), look)
	else:
		HeroModels.tube(r, head - side * 0.008 * k, head - side * 0.022 * k, 0.013 * k, 0.011 * k, look, 8)   # a blunt poll
	# Socket, langets and a top spike or cap.
	HeroModels.tube(r, head - dir * 0.022 * k, head + dir * 0.022 * k, 0.0155 * k, 0.0155 * k, fit if t == "silver" else look, 10)
	if t == "iron":
		HeroModels.blob(r, top, Vector3(0.0125, 0.008, 0.0125) * k, wood)
	else:
		HeroModels.tube(r, top - dir * 0.012 * k, top + dir * (0.045 if t == "steel" else 0.06) * k, 0.011 * k, 0.0, look, 8)
	for i in 3:
		var p := butt.lerp(top, 0.08 + 0.07 * i)
		HeroModels.tube(r, p, p + dir * 0.014 * k, 0.0128 * k, 0.0128 * k, HeroModels.cloth(Color("2a1a10") if t != "silver" else Color("2a4a9a"), 0.7), 8)
	HeroModels.tube(r, butt - dir * 0.008 * k, butt + dir * 0.006 * k, 0.0135 * k, 0.012 * k, fit, 8)
	if t == "silver":
		for i in 2:
			var p := butt.lerp(top, 0.45 + 0.2 * i)
			HeroModels.tube(r, p, p + dir * 0.01 * k, 0.0135 * k, 0.0135 * k, fit, 10)

# ---------------------------------------------------------------- lances

## A spear for footmen, a heavier lance with a hand guard for riders.
static func lance(r: Node3D, hand: Vector3, dir: Vector3, s: float, t: String, heavy: float, slim: float, rider: bool) -> void:
	var butt := hand - dir * 0.2 * s
	var tip := hand + dir * 0.68 * s * heavy
	var shaft_c := {"iron": Color("a8622a"), "steel": Color("7a4a26"), "silver": Color("cfe6e0")}[t] as Color
	var thick := 0.0125 * s * heavy * slim
	HeroModels.tube(r, butt, tip, thick, thick * 0.9, HeroModels.cloth(shaft_c, 0.55), 10)
	var look := _steel(t)
	var fit := _fit(t)
	var side := HeroModels._side(dir)
	var k := s * heavy * ({"iron": 1.25, "steel": 1.45, "silver": 1.55}[t] as float)
	# A leaf-shaped head on a socket.
	blade(r, tip, dir, side, _scaled([[0.0, 0.007, 0.007, 0.007], [0.02, 0.011, 0.011, 0.007], [0.05, 0.024, 0.024, 0.0065],
		[0.085, 0.019, 0.019, 0.005], [0.13, 0.009, 0.009, 0.003], [0.155, 0.0, 0.0, 0.0008]], k), look)
	HeroModels.tube(r, tip - dir * 0.04 * k, tip + dir * 0.012 * k, thick * 1.25, thick * 1.05, fit if t == "silver" else look, 10)
	if t != "iron":
		# Lugs below the head stop it running too deep.
		blade(r, tip - dir * 0.012 * k - side * 0.034 * k, side, dir, _scaled([[0.0, 0.0, 0.004, 0.001], [0.016, 0.004, 0.009, 0.004], [0.034, 0.006, 0.007, 0.005], [0.052, 0.004, 0.009, 0.004], [0.068, 0.0, 0.004, 0.001]], k), look)
	HeroModels.tube(r, butt - dir * 0.03 * s, butt + dir * 0.01 * s, 0.002, thick * 1.1, fit, 8)   # butt spike
	if rider and t != "iron":
		HeroModels.tube(r, hand + dir * 0.05 * s, hand + dir * 0.13 * s, 0.045 * s * heavy, 0.012 * s, fit, 14)   # vamplate
	if t != "iron":
		# A pennant below the head.
		var pen := tip - dir * 0.09 * s
		var flat := Basis(side, dir, side.cross(dir).normalized())
		var pc := HeroModels.cloth(HeroModels.HOUSE if t == "steel" else Color("f6f0e0"))
		var pm := HeroModels.blob(r, Vector3.ZERO, Vector3.ONE, pc)
		pm.transform = Transform3D(flat * Basis.from_scale(Vector3(0.055, 0.026, 0.004) * s), pen + side * 0.058 * s)
		if t == "silver":
			for i in 2:
				var tail := HeroModels.blob(r, Vector3.ZERO, Vector3.ONE, HeroModels.cloth(HeroModels.HOUSE))
				tail.transform = Transform3D(flat * Basis(Vector3.BACK, (i - 0.5) * 0.5) * Basis.from_scale(Vector3(0.042, 0.011, 0.004) * s), pen + side * 0.125 * s + dir * (i - 0.5) * 0.028 * s)
			for i in 3:
				HeroModels.tube(r, butt.lerp(tip, 0.3 + 0.2 * i), butt.lerp(tip, 0.315 + 0.2 * i), thick * 1.2, thick * 1.2, fit, 10)

# ---------------------------------------------------------------- bows

## A bow in one smooth curve, thick at the grip and fine at the tips: a plain wooden
## self bow, a steel-limbed recurve, a pale recurve with gilt tips. Returns [top, bottom].
static func bow(r: Node3D, hl: Vector3, s: float, t: String) -> Array:
	var length := ({"iron": 0.5, "steel": 0.58, "silver": 0.68}[t] as float) * s
	var limb_c := {"iron": Color("7a5430"), "steel": Color("8ea0b8"), "silver": Color("f1ede2")}[t] as Color
	var limb := HeroModels.cloth(limb_c, 0.55) if t != "steel" else HeroModels.metal(limb_c, 0.7)
	var recurve := {"iron": 0.0, "steel": 0.028, "silver": 0.04}[t] as float
	var belly := {"iron": 0.075, "steel": 0.07, "silver": 0.075}[t] as float
	var n := 16
	var pts: Array[Vector3] = []
	for i in n + 1:
		var f := float(i) / n
		var u := absf(f * 2.0 - 1.0)   # 0 at the grip, 1 at a tip
		var fwd := (belly * (1.0 - u * u) + recurve * pow(u, 5.0)) * s
		pts.append(hl + Vector3(0, (f - 0.5) * length, -0.02 + fwd))
	for i in n:
		var u0 := absf(float(i) / n * 2.0 - 1.0)
		var u1 := absf(float(i + 1) / n * 2.0 - 1.0)
		HeroModels.tube(r, pts[i], pts[i + 1], (0.0105 - 0.0065 * u0) * s, (0.0105 - 0.0065 * u1) * s, limb, 8)
		HeroModels.blob(r, pts[i + 1], Vector3.ONE * (0.0105 - 0.0065 * u1) * s, limb)
	var top := pts[n]
	var bot := pts[0]
	var mid := pts[n / 2]
	# A wrapped grip with an arrow shelf, and nocks at the tips.
	HeroModels.tube(r, mid - Vector3(0, 0.03 * s, 0), mid + Vector3(0, 0.03 * s, 0), 0.0125 * s, 0.0125 * s, HeroModels.cloth(Color("2e1c10") if t != "silver" else Color("2a4a9a"), 0.7), 10)
	var fit := _fit(t)
	if t != "iron":
		for y: float in [-0.036, 0.036]:
			HeroModels.tube(r, mid + Vector3(0, (y - 0.004) * s, 0), mid + Vector3(0, (y + 0.004) * s, 0), 0.014 * s, 0.014 * s, fit, 10)
	for p: Vector3 in [top, bot]:
		HeroModels.blob(r, p, Vector3(0.006, 0.009, 0.006) * s * (1.0 if t == "iron" else 1.3), fit if t != "iron" else HeroModels.cloth(Color("e8dcc0"), 0.5))
	HeroModels.limb(r, bot, top, 0.002 * s, HeroModels.cloth(Color("f2ead8"), 0.4)).set_meta("bowstring", true)
	return [top, bot]

# ---------------------------------------------------------------- tomes

## Cover and spell-light of each school.
const TOME := {
	"anima": [Color("8a1f1a"), Color("ff7a2a")],
	"light": [Color("e2d4a4"), Color("ffe680")],
	"dark": [Color("3a2262"), Color("a070ff")],
}

## An open book held flat on the palm. `normal` is the way the pages face and `spine` the
## way the gutter runs. Iron is plain leather; Steel has bronze corners, a ribbon and a
## mark on the page; Silver is gilt, with the spell itself turning above the pages.
static func tome(r: Node3D, hand: Vector3, normal: Vector3, spine: Vector3, s: float, t: String, school: String, legend := false) -> void:
	var y := normal.normalized()
	var z := (spine - y * spine.dot(y)).normalized()
	var x := y.cross(z)
	var book := Node3D.new()
	book.transform = Transform3D(Basis(x, y, z), hand + y * 0.032 * s)
	r.add_child(book)
	var looks: Array = TOME.get(school, TOME["anima"])
	var cover_c: Color = looks[0]
	var spell: Color = looks[1]
	var cover := HeroModels.cloth(cover_c.darkened(0.3) if t == "iron" else cover_c, 0.6)
	var paper := HeroModels.cloth(Color("efe2c0") if t != "silver" else Color("fbf4dc"), 0.9)
	var ink := HeroModels.cloth(Color("4a3a2a"), 0.9)
	var fit := _fit(t)
	for side: float in [-1.0, 1.0]:
		# Each half rises a little from the gutter.
		var half := Node3D.new()
		half.rotation = Vector3(0, 0, side * deg_to_rad(10.0))
		book.add_child(half)
		GothicHeroes.slab(half, Vector3(side * 0.052, 0.0, 0.0) * s, Vector3(0.104, 0.008, 0.146) * s, cover)
		GothicHeroes.slab(half, Vector3(side * 0.049, 0.009, 0.0) * s, Vector3(0.09, 0.012, 0.132) * s, paper)
		for k in 5:
			GothicHeroes.slab(half, Vector3(side * 0.049, 0.0155, (k - 2) * 0.021) * s, Vector3(0.066, 0.001, 0.005) * s, ink)
		if t != "iron":
			for end: float in [-1.0, 1.0]:
				GothicHeroes.slab(half, Vector3(side * 0.096, 0.0, end * 0.065) * s, Vector3(0.018, 0.011, 0.018) * s, fit)
	HeroModels.tube(book, Vector3(0, -0.004, -0.073) * s, Vector3(0, -0.004, 0.073) * s, 0.0075 * s, 0.0075 * s, cover, 8)
	if t == "iron":
		return
	# A ribbon marker down the gutter and over the near edge, and the school's mark.
	GothicHeroes.slab(book, Vector3(0, 0.012, 0.05) * s, Vector3(0.007, 0.002, 0.075) * s, HeroModels.cloth(spell.darkened(0.35), 0.7))
	if t == "steel":
		HeroModels.blob(book, Vector3(0, 0.03, 0) * s, Vector3(0.011, 0.014, 0.011) * s, HeroModels.glow(spell, 1.4))
		return
	var size := (0.026 if legend else 0.02) * s
	var at := Vector3(0, 0.075, 0) * s
	HeroModels.blob(book, at, Vector3(size, size * 1.25, size), HeroModels.glow(spell, 2.0))
	HeroModels.blob(book, at, Vector3(size, size, size) * 0.5, HeroModels.glow(Color("fff6d8"), 2.4))
	GothicHeroes._ring(book, at, Vector3(0.3, 1, 0.2).normalized(), size * 1.9, 0.0022 * s, HeroModels.glow(spell, 1.5))
	if legend:
		GothicHeroes._ring(book, at, Vector3(-0.6, 0.5, 0.4).normalized(), size * 2.4, 0.002 * s, HeroModels.glow(spell, 1.5))

# ---------------------------------------------------------------- staves

## A healer's staff. Iron is a wooden rod with a small stone in a fork; Steel a pale rod
## with a bronze ring round a brighter stone; Silver a white rod, banded, with gilt wings
## beside the ring.
static func staff(r: Node3D, hand: Vector3, dir: Vector3, s: float, t: String, legend := false) -> void:
	var d := dir.normalized()
	var butt := hand - d * 0.38 * s
	var top := hand + d * 0.4 * s
	var shaft_c := {"iron": Color("6a4526"), "steel": Color("d8cba8"), "silver": Color("f4f0e6")}[t] as Color
	var shaft := HeroModels.cloth(shaft_c, 0.55)
	var fit := _fit(t)
	HeroModels.tube(r, butt, top, 0.0095 * s, 0.011 * s, shaft, 10)
	HeroModels.tube(r, butt - d * 0.02 * s, butt + d * 0.012 * s, 0.004 * s, 0.012 * s, fit, 8)
	HeroModels.tube(r, hand - d * 0.035 * s, hand + d * 0.035 * s, 0.0125 * s, 0.0125 * s, HeroModels.cloth(Color("2e1c10") if t != "silver" else Color("2a4a9a"), 0.7), 8)
	var side := HeroModels._side(d)
	var stone := Color("9adcff")
	if t == "iron":
		for sg: float in [-1.0, 1.0]:
			HeroModels.tube(r, top - d * 0.004 * s, top + d * 0.05 * s + side * sg * 0.026 * s, 0.007 * s, 0.004 * s, shaft, 8)
		HeroModels.blob(r, top + d * 0.045 * s, Vector3.ONE * 0.016 * s, HeroModels.glow(stone, 1.0))
		return
	var big := 1.0 if t == "steel" else 1.2
	var mid := top + d * 0.05 * s * big
	HeroModels.tube(r, top - d * 0.02 * s, top + d * 0.012 * s, 0.014 * s, 0.012 * s, fit, 10)
	GothicHeroes._ring(r, mid, side.cross(d).normalized(), 0.04 * s * big, 0.006 * s, fit)
	HeroModels.blob(r, mid, Vector3.ONE * 0.021 * s * big, HeroModels.glow(stone, 1.5 if t == "steel" else 2.0))
	if t == "silver":
		for sg: float in [-1.0, 1.0]:
			# A wing sweeping up and out from the collar.
			blade(r, top + side * sg * 0.012 * s, (d * 0.75 + side * sg).normalized(), d,
				_scaled([[0.0, 0.006, 0.006, 0.004], [0.035, 0.013, 0.005, 0.004], [0.075, 0.009, 0.003, 0.003], [0.115, 0.0, 0.0, 0.001]], s), fit)
		HeroModels.blob(r, mid + d * 0.052 * s, Vector3(0.008, 0.014, 0.008) * s, fit)
		for i in 3:
			var p := butt.lerp(top, 0.62 + 0.1 * i)
			HeroModels.tube(r, p, p + d * 0.01 * s, 0.013 * s, 0.013 * s, fit, 10)
	if legend:
		GothicHeroes._ring(r, mid, d, 0.058 * s, 0.002 * s, HeroModels.glow(stone, 1.6))
