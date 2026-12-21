class_name GothicForms
## Shaped meshes for the gothic heroes: limbs that taper, a torso with a waist and shoulders,
## angular armour plates, wedge boots. They replace the spheres and sausages the classic
## look is assembled from, so a gothic hero reads as lean and hard-edged, not inflated.

## Torso cross-sections from the crotch to the collar, in body heights above the pelvis:
## [height, half width (scaled by build width), half depth (scaled by its root), forward shift].
const TORSO := [
	[-0.04, 0.04, 0.034, 0.0],
	[0.0, 0.064, 0.046, -0.002],
	[0.03, 0.061, 0.043, -0.001],
	[0.055, 0.055, 0.039, 0.0],
	[0.085, 0.058, 0.041, 0.001],
	[0.115, 0.066, 0.045, 0.002],
	[0.15, 0.076, 0.052, 0.005],
	[0.185, 0.083, 0.056, 0.007],
	[0.212, 0.087, 0.052, 0.003],
	[0.232, 0.088, 0.045, 0.0],
	[0.252, 0.055, 0.038, -0.002],
	[0.268, 0.03, 0.03, 0.0],
]

## Set while HeroKit builds: lofts and shells come out round and smooth-shaded, to sit on
## a sculpted figure without looking like a block.
static var soft := false

## A skin stretched over a stack of rings along the local Y axis. Each ring is
## [y, half width, half depth, x shift, z shift] (the shifts are optional). `pf` and `pb`
## set how square the front and back halves are: 2 is an ellipse, higher is boxier, lower
## comes to a ridge. `flat` gives hard facets instead of smooth shading.
static func loft(parent: Node3D, xf: Transform3D, rings: Array, look: Material, sides := 14, pf := 2.0, pb := -1.0, flat := false) -> MeshInstance3D:
	if pb <= 0.0:
		pb = pf
	# Every shape is cut in planes: fewer, larger faces with hard edges between them.
	# Pieces worn by the smooth sculpted heroes ask for `soft` instead (see HeroKit).
	if soft:
		flat = false
		sides = maxi(sides, 18)
	else:
		flat = true
		sides = mini(sides, 10)
	var rows: Array = []
	for ring: Array in rings:
		var y: float = ring[0]
		var rx: float = ring[1]
		var rz: float = ring[2]
		var cx: float = ring[3] if ring.size() > 3 else 0.0
		var cz: float = ring[4] if ring.size() > 4 else 0.0
		var row := PackedVector3Array()
		for k in sides:
			var a := TAU * k / sides
			var c := cos(a)
			var sn := sin(a)
			var e := 2.0 / (pf if c >= 0.0 else pb)
			row.append(Vector3(cx + rx * signf(sn) * pow(absf(sn), e), y, cz + rz * signf(c) * pow(absf(c), e)))
		rows.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1 if flat else 0)
	for i in rows.size() - 1:
		var lo: PackedVector3Array = rows[i]
		var hi: PackedVector3Array = rows[i + 1]
		for k in sides:
			var k2 := (k + 1) % sides
			_tri(st, lo[k], hi[k], hi[k2])
			_tri(st, lo[k], hi[k2], lo[k2])
	var first: PackedVector3Array = rows[0]
	var last: PackedVector3Array = rows[rows.size() - 1]
	var c0 := _mean(first)
	var c1 := _mean(last)
	for k in sides:
		var k2 := (k + 1) % sides
		_tri(st, c0, first[k], first[k2])
		_tri(st, c1, last[k2], last[k])
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = look
	parent.add_child(mi)
	mi.transform = xf
	return mi

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	if (b - a).cross(c - a).length_squared() < 1e-14:
		return
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

static func _mean(pts: PackedVector3Array) -> Vector3:
	var m := Vector3.ZERO
	for p in pts:
		m += p
	return m / maxf(pts.size(), 1)

## A limb from a to b that narrows from ra to rb, rounded at both ends so joints stay
## closed when they bend. `bulge` swells it a third of the way along (a muscle or a calf).
static func taper(parent: Node3D, a: Vector3, b: Vector3, ra: float, rb: float, look: Material, bulge := 0.0, sides := 12, power := 2.0, flat := false) -> MeshInstance3D:
	var d := b - a
	var h := maxf(d.length(), 0.001) * 0.5
	var rings: Array = []
	for t: float in [78.0, 52.0, 26.0]:
		var ang := deg_to_rad(t)
		rings.append([-h - ra * sin(ang), ra * cos(ang), ra * cos(ang)])
	rings.append([-h, ra, ra])
	if bulge > 0.0:
		var rm := lerpf(ra, rb, 0.3) * (1.0 + bulge)
		rings.append([-h + h * 0.3, lerpf(ra, rm, 0.75), lerpf(ra, rm, 0.75)])
		rings.append([-h + h * 0.6, rm, rm])
		rings.append([-h + h * 1.1, lerpf(rm, rb, 0.45), lerpf(rm, rb, 0.45)])
	rings.append([h, rb, rb])
	for t: float in [26.0, 52.0, 78.0]:
		var ang := deg_to_rad(t)
		rings.append([h + rb * sin(ang), rb * cos(ang), rb * cos(ang)])
	return loft(parent, Transform3D(HeroModels._basis_y(d), (a + b) * 0.5), rings, look, sides, power, -1.0, flat)

## A stretch of limb with anatomy to it: prof rows are [how far along 0..1, half width,
## half depth, forward shift], the last three in units of `r`. `hint` is the way the limb's
## front faces, so a bicep or kneecap sits forward and a calf or tricep behind. Both ends
## are closed with a blunt cap so joints stay shut when they bend.
static func muscle(parent: Node3D, a: Vector3, b: Vector3, hint: Vector3, prof: Array, r: float, look: Material, sides := 8) -> MeshInstance3D:
	var d := b - a
	var len := maxf(d.length(), 0.001)
	var y := d / len
	var z := hint - y * hint.dot(y)
	if z.length() < 0.01:
		z = Vector3.RIGHT.cross(y)
	z = z.normalized()
	var x := y.cross(z)
	var rings: Array = []
	var p0: Array = prof[0]
	var p1: Array = prof[prof.size() - 1]
	rings.append([-float(p0[1]) * r * 0.8, float(p0[1]) * r * 0.45, float(p0[2]) * r * 0.45, 0.0, float(p0[3]) * r])
	rings.append([-float(p0[1]) * r * 0.45, float(p0[1]) * r * 0.85, float(p0[2]) * r * 0.85, 0.0, float(p0[3]) * r])
	for row: Array in prof:
		rings.append([float(row[0]) * len, float(row[1]) * r, float(row[2]) * r, 0.0, float(row[3]) * r])
	rings.append([len + float(p1[1]) * r * 0.45, float(p1[1]) * r * 0.85, float(p1[2]) * r * 0.85, 0.0, float(p1[3]) * r])
	rings.append([len + float(p1[1]) * r * 0.8, float(p1[1]) * r * 0.45, float(p1[2]) * r * 0.45, 0.0, float(p1[3]) * r])
	return loft(parent, Transform3D(Basis(x, y, z), a), rings, look, sides, 2.0, -1.0, true)

## An arm from shoulder to wrist: a capped shoulder, a bicep and tricep, the point of the
## elbow, a forearm that flattens toward the wrist. `brawn` 0..1 swells the muscle.
static func arm(parent: Node3D, sh: Vector3, el: Vector3, hand: Vector3, fwd: Vector3, r: float, look: Material, brawn: float, side: String) -> void:
	var k := brawn
	var first := parent.get_child_count()
	muscle(parent, sh, el, fwd, [[0.0, 1.12 + k * 0.4, 1.1 + k * 0.3, 0.0], [0.16, 1.22 + k * 0.5, 1.16 + k * 0.4, 0.0], [0.34, 0.98 + k * 0.2, 1.0 + k * 0.2, 0.02],
		[0.55, 1.0 + k * 0.45, 1.08 + k * 0.6, 0.1 + k * 0.15], [0.82, 0.8, 0.84, 0.0], [1.0, 0.76, 0.78, 0.0]], r, look)
	var back := ((el - sh).normalized() + (el - hand).normalized()).normalized()
	muscle(parent, el, hand, fwd, [[0.0, 0.76, 0.78, 0.0], [0.2, 0.92 + k * 0.4, 0.84 + k * 0.3, 0.0], [0.45, 0.8 + k * 0.2, 0.72 + k * 0.15, 0.0],
		[0.8, 0.6, 0.48, 0.0], [1.0, 0.56, 0.42, 0.0]], r, look)
	cop(parent, el + back * r * 0.35, back, r * 0.62, r * 0.7, look)
	# Each piece names its bone: they are placed by their joint, not their middle.
	parent.get_child(first).set_meta("bone", "uarm_" + side)
	parent.get_child(first + 1).set_meta("bone", "farm_" + side)
	parent.get_child(first + 2).set_meta("bone", "farm_" + side)

## A leg from hip to ankle: a thigh with the quadriceps forward, a kneecap, a calf that
## swells behind the shin and a narrow ankle.
static func leg(parent: Node3D, hip: Vector3, knee: Vector3, ank: Vector3, r: float, look: Material, side: String) -> void:
	var fwd := Vector3(0, 0, 1)
	var first := parent.get_child_count()
	muscle(parent, hip, knee, fwd, [[0.0, 1.0, 1.02, 0.0], [0.22, 1.06, 1.12, 0.1], [0.55, 0.9, 0.98, 0.12], [0.85, 0.7, 0.74, 0.04], [1.0, 0.68, 0.7, 0.0]], r, look)
	muscle(parent, knee, ank, fwd, [[0.0, 0.68, 0.7, 0.0], [0.22, 0.78, 0.9, -0.16], [0.5, 0.64, 0.7, -0.1], [0.82, 0.46, 0.48, 0.0], [1.0, 0.46, 0.48, 0.0]], r, look)
	var out := ((knee - hip).normalized() + (knee - ank).normalized()).normalized()
	cop(parent, knee + out * r * 0.42, out, r * 0.56, r * 0.5, look)
	parent.get_child(first).set_meta("bone", "thigh_" + side)
	parent.get_child(first + 1).set_meta("bone", "shin_" + side)
	parent.get_child(first + 2).set_meta("bone", "shin_" + side)

## A hand closed on a grip: a squared palm, a knuckle ridge and a thumb across the front.
static func hand(parent: Node3D, at: Vector3, elbow: Vector3, r: float, look: Material, arm_side: String) -> void:
	var first := parent.get_child_count()
	var d := (at - elbow).normalized()
	var side := d.cross(Vector3.UP)
	if side.length() < 0.05:
		side = Vector3.RIGHT
	side = side.normalized()
	muscle(parent, at - d * r * 0.75, at + d * r * 0.9, side, [[0.0, 0.62, 0.5, 0.0], [0.3, 0.95, 0.72, 0.0], [0.7, 1.02, 0.78, 0.06], [1.0, 0.8, 0.62, 0.1]], r, look, 6)
	muscle(parent, at - d * r * 0.2 + side * r * 0.6, at + d * r * 0.75 + side * r * 0.95, d, [[0.0, 0.34, 0.34, 0.0], [1.0, 0.24, 0.24, 0.0]], r, look, 5)
	parent.get_child(first).set_meta("bone", "farm_" + arm_side)
	parent.get_child(first + 1).set_meta("bone", "farm_" + arm_side)

## A closed fist or gauntlet: a squared block along the forearm's line.
static func fist(parent: Node3D, hand: Vector3, elbow: Vector3, r: float, look: Material) -> MeshInstance3D:
	var d := (hand - elbow).normalized()
	var a := hand - d * r * 0.7
	var b := hand + d * r * 0.95
	var h := (b - a).length() * 0.5
	var rings := [[-h, r * 0.7, r * 0.7], [-h * 0.6, r, r], [h * 0.5, r * 0.95, r * 0.95], [h, r * 0.6, r * 0.6]]
	return loft(parent, Transform3D(HeroModels._basis_y(d), (a + b) * 0.5), rings, look, 10, 3.2)

## A boot's foot: flat-soled, high at the instep and narrowing to the toe. `foot` is the
## ankle point (0.03 body heights above the ground), toes forward along +Z.
static func foot(parent: Node3D, at: Vector3, s: float, wide: float, look: Material, big := 1.0, pointed := false) -> MeshInstance3D:
	var k := s * big
	var rings: Array = []
	var prof := [[-0.03, 0.017, 0.014], [-0.012, 0.022, 0.02], [0.012, 0.024, 0.019], [0.045, 0.025, 0.014], [0.072, 0.019, 0.011], [0.086, 0.011, 0.008]]
	if pointed:
		prof.append([0.105, 0.003, 0.004])
	for p: Array in prof:
		var hgt: float = p[2]
		var wid: float = p[1]
		var along: float = p[0]
		rings.append([along * k, wid * wide * k, hgt * k, 0.0, -hgt * k])
	# Local Y runs along the foot and local Z points down, so every ring rests on the sole.
	var ground := Vector3(at.x, at.y - 0.018 * s, at.z)   # the sole clears the team ring underfoot
	return loft(parent, Transform3D(Basis(Vector3.RIGHT, Vector3(0, 0, 1), Vector3.DOWN), ground), rings, look, 12, 3.0, 3.0)

## Part of the torso between two heights (in body heights above the pelvis), padded out by
## `pad` for clothing or plate. `pf` below 2 gives the front a centre ridge.
static func torso(parent: Node3D, j: Dictionary, look: Material, y0: float, y1: float, pad := 0.0, pf := 2.4, sides := 18) -> MeshInstance3D:
	var s: float = j["s"]
	var w: float = j["w"]
	var wf := sqrt(w)
	var rings: Array = []
	var ys: Array = [y0]
	for row: Array in TORSO:
		var ty: float = row[0]
		if ty > y0 + 0.004 and ty < y1 - 0.004:
			ys.append(ty)
	ys.append(y1)
	for y: float in ys:
		var r := _torso_at(y)
		rings.append([y * s, (r.x * w + pad) * s, (r.y * wf + pad) * s, 0.0, r.z * s])
	var mi := loft(parent, frame(j), rings, look, sides, pf, 2.4)
	mi.set_meta("shaped", true)
	return mi

## The torso's half width, half depth and forward shift at a height.
static func _torso_at(y: float) -> Vector3:
	var prev: Array = TORSO[0]
	for row: Array in TORSO:
		var ty: float = row[0]
		var py: float = prev[0]
		if y <= ty:
			var t := 0.0 if ty - py < 0.0001 else clampf((y - py) / (ty - py), 0.0, 1.0)
			return Vector3(lerpf(prev[1], row[1], t), lerpf(prev[2], row[2], t), lerpf(prev[3], row[3], t))
		prev = row
	return Vector3(prev[1], prev[2], prev[3])

## The upper body's own frame: origin at the pelvis, Y up the spine, Z out of the chest.
static func frame(j: Dictionary) -> Transform3D:
	var up: Vector3 = j["up"]
	var fwd: Vector3 = j["fwd"]
	var pelvis: Vector3 = j["pelvis"]
	return Transform3D(Basis(Vector3.RIGHT, up, fwd), pelvis)

## Cloth or fur lying over the shoulders: a shallow cone from the neck out to the shoulder
## line, where the classic look uses a fat disc.
static func mantle(parent: Node3D, j: Dictionary, look: Material, drop := 0.06, spread := 1.0, thick := 1.0) -> MeshInstance3D:
	var s: float = j["s"]
	var w: float = j["w"]
	var top := 0.272
	var rings := [
		[(top - drop - 0.012) * s, 0.094 * w * spread * s, 0.066 * spread * s],
		[(top - drop) * s, 0.102 * w * spread * s, 0.074 * spread * s],
		[(top - drop * 0.45) * s, 0.078 * w * spread * s, 0.058 * spread * s],
		[(top - 0.004) * s, (0.034 + 0.01 * thick) * s, (0.034 + 0.01 * thick) * s],
		[(top + 0.012 * thick) * s, (0.03 + 0.008 * thick) * s, (0.03 + 0.008 * thick) * s],
	]
	var mi := loft(parent, frame(j), rings, look, 18, 2.6)
	mi.set_meta("shaped", true)
	return mi

## A hood: close around the head and coming to a point that falls toward the back, where
## the classic look uses a ball.
static func cowl(parent: Node3D, j: Dictionary, look: Material) -> MeshInstance3D:
	var s: float = j["s"]
	var up: Vector3 = j["up"]
	var fwd: Vector3 = j["fwd"]
	var head: Vector3 = j["head"]
	var rings: Array = []
	for row: Array in [[-0.058, 0.044, 0.044, -0.01], [-0.03, 0.056, 0.058, -0.016], [0.008, 0.06, 0.063, -0.017], [0.038, 0.053, 0.059, -0.02],
			[0.06, 0.036, 0.044, -0.03], [0.076, 0.016, 0.022, -0.046], [0.086, 0.003, 0.004, -0.06]]:
		var y: float = row[0]
		var rx: float = row[1]
		var rz: float = row[2]
		var cz: float = row[3]
		rings.append([y * s, rx * s, rz * s, 0.0, cz * s])
	return loft(parent, Transform3D(Basis(Vector3.RIGHT, up, fwd), head), rings, look, 16, 2.0)

## An animal's trunk or head lying along `axis`: rings are [distance along, half width,
## half height, lift] times `k`. `spine` below 2 raises a ridge along the back.
static func barrel(parent: Node3D, at: Vector3, axis: Vector3, rings: Array, k: float, look: Material, spine := 2.3, sides := 16, flat := false) -> MeshInstance3D:
	var fwd := axis.normalized()
	var down := Vector3.RIGHT.cross(fwd).normalized()
	var out: Array = []
	for row: Array in rings:
		var along: float = row[0]
		var wid: float = row[1]
		var hgt: float = row[2]
		var lift: float = row[3] if row.size() > 3 else 0.0
		out.append([along * k, wid * k, hgt * k, 0.0, -lift * k])
	return loft(parent, Transform3D(Basis(Vector3.RIGHT, fwd, down), at), out, look, sides, 2.3, spine, flat)

## A horse's trunk from tail to breast, neck from withers to poll, and head from poll to
## nose, as barrel rings. Barding reuses them, padded, so it lies on the horse.
const HORSE_TRUNK := [[-0.32, 0.03, 0.04, 0.05], [-0.27, 0.085, 0.1, 0.035], [-0.18, 0.112, 0.132, 0.03], [-0.05, 0.104, 0.115, 0.012],
	[0.08, 0.1, 0.122, 0.006], [0.2, 0.098, 0.134, 0.03], [0.285, 0.072, 0.108, 0.06], [0.325, 0.032, 0.05, 0.085]]
const HORSE_NECK := [[-0.03, 0.058, 0.1], [0.08, 0.05, 0.088], [0.2, 0.04, 0.066], [0.31, 0.034, 0.05], [0.37, 0.028, 0.04]]
const HORSE_HEAD := [[-0.085, 0.024, 0.03], [-0.05, 0.045, 0.052], [0.0, 0.038, 0.044], [0.06, 0.029, 0.031], [0.09, 0.026, 0.026], [0.103, 0.012, 0.014]]
const HORSE_NECK_AT := Vector3(0, 0.57, 0.23)
const HORSE_NECK_AXIS := Vector3(0, 0.3, 0.2)
const HORSE_HEAD_AT := Vector3(0, 0.83, 0.49)
const HORSE_HEAD_AXIS := Vector3(0, -0.11, 0.17)

## The part of a ring stack between two distances, widened by `pad` and deepened downward
## by `drop` (for cloth that hangs below the belly).
static func cut(rings: Array, from: float, to: float, pad := 0.0, drop := 0.0) -> Array:
	var out: Array = []
	for i in rings.size():
		var row: Array = rings[i]
		var along: float = row[0]
		if along < from - 0.0001 or along > to + 0.0001:
			continue
		var wid: float = row[1]
		var hgt: float = row[2]
		var lift: float = row[3] if row.size() > 3 else 0.0
		out.append([along, wid + pad, hgt + pad + drop * 0.5, lift - drop * 0.5])
	return out

## A feathered wing for the pegasus: an arm out to a wrist, long pointed flight feathers
## fanning from the wrist, shorter ones hanging from the arm, and a row of coverts over
## their roots. Every piece is tagged "wing" for the rig.
static func feather_wing(root: Node3D, at: Vector3, side: float, size: float, c: Color, arm: Material) -> void:
	var sh := at + Vector3(side * 0.08, 0, 0)
	var wrist := sh + Vector3(side * 0.24, 0.3, 0.03) * size
	var hand := wrist + Vector3(side * 0.14, 0.06, -0.03) * size
	var parts: Array = []
	parts.append(HeroModels.tube(root, sh, wrist, 0.02 * size, 0.014 * size, arm, 8))
	parts.append(HeroModels.tube(root, wrist, hand, 0.014 * size, 0.006 * size, arm, 8))
	var looks: Array = [HeroModels.cloth(c, 0.7), HeroModels.cloth(c.darkened(0.1), 0.7), HeroModels.cloth(c.darkened(0.2), 0.75)]
	var nrm := Vector3(0, 0.35, 1).normalized()
	# Flight feathers: half hang from the arm, down and back; the rest fan out past the
	# hand until the last points along the wing. Broad enough to overlap their neighbours.
	var n := 16
	var d0 := Vector3(side * 0.05, -0.85, -0.5).normalized()
	var d1 := Vector3(side * 0.92, 0.22, -0.32).normalized()
	for i in n:
		var t := float(i) / (n - 1)
		var base := sh.lerp(wrist, minf(t * 1.7, 1.0)) if t < 0.59 else wrist.lerp(hand, (t - 0.59) / 0.41)
		var dir := d0.slerp(d1, pow(t, 1.5))
		var length := lerpf(0.24, 0.44, t) * size
		parts.append(_feather(root, base + nrm * 0.002 * i * size, dir, nrm, length, 0.075 * size, looks[i % 2]))
		if i % 2 == 0:
			parts.append(_feather(root, base + nrm * (0.012 + 0.002 * i) * size, dir, nrm, length * 0.5, 0.11 * size, looks[2]))
	for part: MeshInstance3D in parts:
		part.set_meta("wing", side)

## One feather: a narrow blade widest two thirds along and coming to a point.
static func _feather(root: Node3D, base: Vector3, dir: Vector3, nrm: Vector3, length: float, width: float, look: Material) -> MeshInstance3D:
	var across := dir.cross(nrm).normalized() * width * 0.5
	var rows: Array = [
		PackedVector3Array([base - across * 0.5, base + across * 0.5]),
		PackedVector3Array([base + dir * length * 0.65 - across, base + dir * length * 0.65 + across]),
		PackedVector3Array([base + dir * length * 0.9 - across * 0.6, base + dir * length * 0.9 + across * 0.6]),
		PackedVector3Array([base + dir * length - across * 0.05, base + dir * length + across * 0.05]),
	]
	return shell(root, rows, look)

## A bat's wing for the wyvern: an arm out to a wrist, a thumb claw, three long finger
## bones fanning back from the wrist, and skin stretched between them with a scalloped
## trailing edge that runs back to the flank. Every piece is tagged "wing" for the rig.
static func bat_wing(root: Node3D, side: float, big: float, bone: Material, skin: Material, claw: Material) -> void:
	var P := func(x: float, y: float, z: float) -> Vector3: return Vector3(side * x, y, z) * big
	var shoulder: Vector3 = P.call(0.12, 0.62, 0.08)
	var elbow: Vector3 = P.call(0.34, 0.8, -0.06)
	var wrist: Vector3 = P.call(0.56, 1.06, 0.06)
	var flank: Vector3 = P.call(0.11, 0.48, -0.28)
	var tips: Array = [P.call(1.06, 1.0, -0.1), P.call(0.98, 0.62, -0.3), P.call(0.64, 0.4, -0.44)]
	var parts: Array = []
	parts.append(HeroModels.tube(root, shoulder, elbow, 0.017 * big, 0.012 * big, bone, 8))
	parts.append(HeroModels.tube(root, elbow, wrist, 0.012 * big, 0.009 * big, bone, 8))
	parts.append(HeroModels.tube(root, wrist, wrist + Vector3(side * 0.03, 0.07, 0.07) * big, 0.01 * big, 0.0, claw, 6))
	for tip: Vector3 in tips:
		var knuckle := wrist.lerp(tip, 0.55) + Vector3(side * 0.03, 0.02, 0) * big   # fingers arch a little
		parts.append(HeroModels.tube(root, wrist, knuckle, 0.008 * big, 0.006 * big, bone, 6))
		parts.append(HeroModels.tube(root, knuckle, tip, 0.006 * big, 0.002 * big, bone, 6))
	# Membrane panels: wrist to each pair of fingers, then last finger to the flank, hung
	# from the arm. Each outer edge sags inward toward the panel's apex.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var fans: Array = [[wrist, tips[0], tips[1], 0.2], [wrist, tips[1], tips[2], 0.2], [elbow, tips[2], flank, 0.3], [elbow, wrist, tips[2], 0.0], [elbow, flank, shoulder, 0.0]]
	for fan: Array in fans:
		var apex: Vector3 = fan[0]
		var a: Vector3 = fan[1]
		var b: Vector3 = fan[2]
		var sag: float = fan[3]
		var prev := a
		var steps := 6 if sag > 0.0 else 1
		for i in range(1, steps + 1):
			var t := float(i) / steps
			var p := a.lerp(b, t)
			p += (apex - a.lerp(b, 0.5)) * sag * sin(PI * t)
			_tri(st, apex - wrist, prev - wrist, p - wrist)
			_tri(st, apex - wrist, p - wrist, prev - wrist)
			prev = p
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = skin
	root.add_child(mi)
	mi.position = wrist
	parts.append(mi)
	for part: MeshInstance3D in parts:
		part.set_meta("wing", side)

## A flat sheet (cape, tabard, hanging strip) that is a little narrower at the top, with
## squared edges, where the classic look uses a flattened ball.
static func sheet(parent: Node3D, at: Vector3, size: Vector3, look: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var h := size.y * 0.5
	var rings := [[-h, size.x * 0.5, size.z * 0.5], [h, size.x * 0.39, size.z * 0.5]]
	var mi := loft(parent, Transform3D(Basis(), at), rings, look, 12, 6.0)
	mi.rotation_degrees = rot
	return mi

## A faceted cap coming to a blunt point along `axis`: a knee or elbow cop.
static func cop(parent: Node3D, at: Vector3, axis: Vector3, r: float, h: float, look: Material) -> MeshInstance3D:
	var rings := [[-r * 0.5, r * 0.85, r * 0.85], [0.0, r, r], [h * 0.55, r * 0.62, r * 0.62], [h, r * 0.1, r * 0.1]]
	return loft(parent, Transform3D(HeroModels._basis_y(axis), at), rings, look, 6, 2.0, 2.0, true)

## A shoulder guard of overlapping angular plates with a raised centre ridge. `side` is -1
## for the left shoulder; `r` is how far the plates stand off the joint and `d` their half
## depth front to back. `edge` (optional) trims the lowest plate's rim.
static func pauldron(parent: Node3D, sh: Vector3, up: Vector3, fwd: Vector3, side: float, r: float, d: float, look: Material, lames := 2, edge: Material = null) -> void:
	var out := Vector3(side, 0, 0)
	for k in lames:
		var a0 := deg_to_rad(-22.0 + 34.0 * k)
		var a1 := deg_to_rad(24.0 + 34.0 * k)
		var rk := r * (1.0 + 0.07 * k)
		var rows: Array = []
		for step in 3:
			var a := lerpf(a0, a1, step * 0.5)
			var flare := 1.0 + 0.1 * step * 0.5
			var spoke := out * sin(a) + up * cos(a)
			var row := PackedVector3Array()
			for cross: Array in [[-1.0, 0.66], [-0.6, 0.93], [0.0, 1.08], [0.6, 0.93], [1.0, 0.66]]:
				var z: float = cross[0]
				var lift: float = cross[1]
				row.append(sh + spoke * rk * lift * flare + fwd * z * d * flare)
			rows.append(row)
		shell(parent, rows, look)
		if edge != null and k == lames - 1:
			var rim: Array = []
			for step in 2:
				var a := lerpf(a1 - deg_to_rad(7.0), a1 + deg_to_rad(1.0), float(step))
				var spoke := out * sin(a) + up * cos(a)
				var row := PackedVector3Array()
				for cross: Array in [[-1.0, 0.66], [-0.6, 0.93], [0.0, 1.08], [0.6, 0.93], [1.0, 0.66]]:
					var z: float = cross[0]
					var lift: float = cross[1]
					row.append(sh + spoke * rk * lift * 1.13 + fwd * z * d * 1.13)
				rim.append(row)
			shell(parent, rim, edge)

## A faceted, two-sided sheet through rows of points (every row the same length), placed
## at the first row's centre so the rig can tell which bone it belongs to.
static func shell(parent: Node3D, rows: Array, look: Material) -> MeshInstance3D:
	var origin := Vector3.ZERO
	var n := 0
	for row: PackedVector3Array in rows:
		for p in row:
			origin += p
			n += 1
	origin /= maxf(n, 1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in rows.size() - 1:
		var lo: PackedVector3Array = rows[i]
		var hi: PackedVector3Array = rows[i + 1]
		for k in lo.size() - 1:
			var p00 := lo[k] - origin
			var p01 := lo[k + 1] - origin
			var p10 := hi[k] - origin
			var p11 := hi[k + 1] - origin
			_tri(st, p00, p10, p11)
			_tri(st, p00, p11, p01)
			_tri(st, p00, p11, p10)
			_tri(st, p00, p01, p11)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = look
	parent.add_child(mi)
	mi.position = origin
	return mi

## Flattens the torso front to back. The classic garments are round barrels (as deep as
## they are wide); here everything on the trunk and skirts is drawn in toward the spine,
## while arms, legs and whatever they carry are left alone.
static func flatten_trunk(body_root: Node3D, j: Dictionary, ranges: Array) -> void:
	var s: float = j["s"]
	var w: float = j["w"]
	var k := clampf(0.72 / sqrt(w), 0.55, 0.8)
	var f := frame(j)
	var squash := f * Transform3D(Basis.from_scale(Vector3(1, 1, k)), Vector3.ZERO) * f.affine_inverse()
	var chest_y := 0.095 * s
	var neck_y := 0.24 * s
	var segs: Array = []
	for nm: Array in [["shoulder_l", "elbow_l"], ["elbow_l", "hand_l"], ["shoulder_r", "elbow_r"], ["elbow_r", "hand_r"], ["hip_l", "knee_l"], ["knee_l", "foot_l"], ["hip_r", "knee_r"], ["knee_r", "foot_r"]]:
		if j.has(nm[0]) and j.has(nm[1]):
			segs.append([j[nm[0]], j[nm[1]]])
	for rg: Array in ranges:
		for i in range(int(rg[0]), int(rg[1])):
			var mi := body_root.get_child(i) as MeshInstance3D
			if mi == null or mi.has_meta("face") or mi.has_meta("shaped"):
				continue
			var p := f.affine_inverse() * mi.position
			if p.y > neck_y:
				continue
			var upright: bool = absf(mi.transform.basis.y.normalized().dot(f.basis.y)) > 0.9
			var ring: bool = mi.mesh is CylinderMesh and upright and absf(p.x) < 0.012 * s and absf(p.z) < 0.03 * s
			if not ring:
				if p.y > chest_y or absf(p.x) > 0.11 * s * w:
					continue
				var near := false
				for seg: Array in segs:
					if HeroRig._seg_dist(mi.position, seg[0], seg[1]) < 0.05 * s:
						near = true
				if near and absf(p.x) > 0.02 * s:
					continue
			mi.transform = squash * mi.transform
