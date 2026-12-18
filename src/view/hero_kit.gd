class_name HeroKit
## What a sculpted hero wears on top of the sculpt, so gear and rank show on the figure.
##
## A sculpt (assets/heroes/<class>.glb) is one fixed mesh, so better gear can't swap its
## parts. Instead each gear slot adds pieces of its own, fitted to that sculpt from the
## measurements in assets/heroes/fit.json (made by tools/fit_heroes.py), and re-dyes the
## sculpt's own materials:
##   head   plumes, crests, bands, horns, hats and haloes: nothing at Iron, a piece at Steel,
##          a grander one with gold at Silver
##   body   plate and mail from dull iron to polished silver, cloth dyed richer, and
##          pauldrons, mantles, belts and hems
##   extra  the shield's face and boss, the quiver's arrows, the dancer's streamers, the
##          mount's barding
##   promotion  a gold-bordered cape, a standing collar and a chain of office
## Pieces ride the rig's bones like any other (HeroRig reads each holder's "bone").

const DIR := "res://assets/heroes/"

const PURPLE := Color("5b2a86")        # the promoted cape
const PURPLE_DARK := Color("3a1a5c")
const IVORY := Color("e8dcc0")
const WHITE := Color("f4f1ea")

static var _fit: Dictionary = {}
static var _loaded := false
static var _dyed: Dictionary = {}

static func _data(cls: String) -> Dictionary:
	if not _loaded:
		_loaded = true
		var f := FileAccess.open(DIR + "fit.json", FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_fit = parsed
	var out: Dictionary = _fit.get(cls, {})
	return out

static func _v(a: Variant) -> Vector3:
	var arr: Array = a
	return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))

## 0 iron, 1 steel, 2 silver, 3 legendary. A missing piece is iron.
static func tier_of(gear: Dictionary, slot: String) -> int:
	var key: String = gear.get(slot, "")
	if key == "":
		return 0
	var tier: String = Defs.GEAR.get(key, {}).get("tier", "iron")
	var ranks := {"iron": 0, "steel": 1, "silver": 2, "legendary": 3}
	return int(ranks.get(tier, 0))

## A legendary piece's own colour, or `plain` for any other piece.
static func _hue(gear: Dictionary, slot: String, plain: Color) -> Color:
	var key: String = gear.get(slot, "")
	if Defs.LEGENDARY_GEAR.has(key):
		return Color(String((Defs.LEGENDARY_GEAR[key] as Dictionary).get("color", "c8302b")))
	return plain

# ---------------------------------------------------------------- the sculpt's own materials

## Which slot governs a material of the sculpt, and how: "plate" and "trim" are metal,
## "cloth" is the main garment, "headcloth"/"headtrim" a hat or halo, "extra" a shield face
## or saddlecloth. Anything unlisted (skin, hair, boots, straps) is left alone.
const GARMENTS := {
	"myrmidon": ["cloth-#3a3438", "cloth-#2c2a30"],
	"fighter": ["leather-#4a3020", "fur-#4a3a2c"],
	"brigand": ["fur-#3a2e24", "leather-#2e2218"],
	"pirate": ["shirt-stripe", "cloth-#3a3c44"],
	"archer": ["green", "hoodgreen", "cloth-#2e3226"],
	"thief": ["cloth-#1e1e22", "hoodblack", "blackleather"],
	"dancer": ["silk", "gauze"],
	"mage": ["navy", "navyhood"],
	"monk": ["ochre"],
	"shaman": ["umber", "fur-#3a3026", "fur-#4a3e30"],
	"cleric": ["ivory"],
	"troubadour": ["ivory"],
}
## The colour a class's main garment leans toward at Silver (none: just a richer dye).
const SILVER_DYE := {
	"myrmidon": Color("27408f"), "pirate": Color("1c2f6e"), "archer": Color("1d6632"), "thief": Color("2c2458"),
	"dancer": Color("d21f3c"), "mage": Color("3a4fd0"), "monk": Color("f0c060"), "shaman": Color("4a2f66"),
	"fighter": Color("7a4a2a"), "brigand": Color("6a4630"),
}
const HEAD_CLOTH := {"mage": ["hat-felt"], "cleric": ["coif"], "pirate": ["cloth-#8a1c18"]}
const HEAD_TRIM := {"mage": ["hat-band"], "monk": ["halo-gold"]}

static func _role(cls: String, name: String, armoured: bool, helmed: bool) -> String:
	if name in (HEAD_CLOTH.get(cls, []) as Array):
		return "headcloth"
	if name in (HEAD_TRIM.get(cls, []) as Array):
		return "headtrim"
	if name == "shieldface" or name == "saddlecloth":
		return "extra"
	if name.begins_with("metal-#a8823a"):
		return "trim"
	if name.begins_with("metal-") or name.begins_with("mail-"):
		# A fighter's or brigand's only steel is the helm and what goes with it.
		return "plate" if armoured or not helmed else "headplate"
	if name in (GARMENTS.get(cls, []) as Array):
		return "cloth"
	return ""

## Re-dyes the sculpt's materials for the gear worn. Materials are shared between heroes of
## a class, so each look gets its own copies, made once.
static func tint(model: Node3D, cls: String, gear: Dictionary, promoted: bool) -> void:
	var body := tier_of(gear, "body")
	var head := tier_of(gear, "head")
	var extra := tier_of(gear, "extra")
	var fams := Defs.class_gear(cls)
	var armoured := String(fams.get("body", "")) == "armor"
	var helmed := String(fams.get("head", "")) == "helm"
	var hues := [_hue(gear, "body", Color.TRANSPARENT), _hue(gear, "head", Color.TRANSPARENT), _hue(gear, "extra", Color.TRANSPARENT)]
	var tag := "%s|%d%d%d%s|%s%s%s" % [cls, body, head, extra, "p" if promoted else "", (hues[0] as Color).to_html(), (hues[1] as Color).to_html(), (hues[2] as Color).to_html()]
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null:
				continue
			var role := _role(cls, mat.resource_name, armoured, helmed)
			if role == "":
				continue
			var key := "%d|%s" % [mat.get_instance_id(), tag]
			if not _dyed.has(key):
				var dup := mat.duplicate() as StandardMaterial3D
				_dye(dup, cls, role, body, head, extra, promoted, hues)
				if mat.next_pass is StandardMaterial3D:
					var lin := (mat.next_pass as StandardMaterial3D).duplicate() as StandardMaterial3D
					_dye(lin, cls, role, body, head, extra, promoted, hues)
					dup.next_pass = lin
				_dyed[key] = dup
			mi.set_surface_override_material(i, _dyed[key] as Material)

static func _grey(c: Color) -> float:
	return (c.r + c.g + c.b) / 3.0

static func _sat(c: Color, k: float, gain := 1.0) -> Color:
	var g := _grey(c)
	return Color(clampf(lerpf(g, c.r, k) * gain, 0.0, 1.0), clampf(lerpf(g, c.g, k) * gain, 0.0, 1.0), clampf(lerpf(g, c.b, k) * gain, 0.0, 1.0), c.a)

static func _dye(m: StandardMaterial3D, cls: String, role: String, body: int, head: int, extra: int, promoted: bool, hues: Array) -> void:
	var c := m.albedo_color
	var a := c.a
	var g := _grey(c)
	match role:
		"plate", "headplate":
			var tier := mini(body if role == "plate" else head, 2)
			# Studio-lit metal goes black under the game's sky: lean on colour, not reflection.
			var shade := Color(0.33, 0.34, 0.38) if tier == 0 else (Color(0.5, 0.55, 0.64) if tier == 1 else Color(0.7, 0.74, 0.82))
			var k := 0.9 + 0.2 * g
			c = Color(shade.r * k, shade.g * k, shade.b * k)
			m.metallic = 0.25 + 0.15 * tier
			m.roughness = 0.7 if tier == 0 else (0.5 if tier == 1 else 0.3)
			var hue: Color = hues[0] if role == "plate" else hues[1]
			if hue.a > 0.0:
				c = c.lerp(hue, 0.3)
		"trim", "headtrim":
			var tier := body if role == "trim" else head
			if promoted and role == "trim":
				tier = maxi(tier, 2)
			if tier == 0:
				c = Color(g, g * 0.85, g * 0.6) * 0.62      # dull brass
			elif tier >= 2:
				c = c.lerp(Color("ffd56a"), 0.5)
				m.emission_enabled = true
				m.emission = Color("ffb938")
				m.emission_energy_multiplier = 0.35 if tier == 2 else 0.8
		"cloth", "headcloth":
			var tier := body if role == "cloth" else head
			var hue: Color = hues[0] if role == "cloth" else hues[1]
			if tier == 0:
				c = _sat(c, 0.5, 0.86)                     # worn and undyed
			elif tier >= 2:
				c = _sat(c, 1.2, 1.06)
				if SILVER_DYE.has(cls) and role == "cloth":
					# Keep the garment's own light and shade, lean its colour to the richer dye.
					var to: Color = SILVER_DYE[cls]
					var lum := clampf(_grey(c) / maxf(_grey(to), 0.05), 0.55, 1.5)
					c = c.lerp(Color(to.r * lum, to.g * lum, to.b * lum), 0.5)
			if hue.a > 0.0:
				c = c.lerp(hue, 0.5)
		"extra":
			var hue: Color = hues[2]
			if hue.a > 0.0:
				c = hue
			elif extra == 0:
				c = Color("6e4a2a")                         # bare board, plain leather
			elif extra == 1:
				c = HeroModels.HOUSE
			else:
				c = Color("d8342e")
	c.a = a
	m.albedo_color = c

# ---------------------------------------------------------------- building

## Everything the hero wears on top of the sculpt. Returns bone name -> a holder of pieces:
## the rig's own bones, plus "hips" (the pelvis) and "mount" (the animal, which stands still).
static func build(cls: String, gear: Dictionary, promoted: bool, j: Dictionary) -> Dictionary:
	var fit := _data(cls)
	if fit.is_empty():
		return {}
	var ctx := {"cls": cls, "j": j, "fit": fit, "h": {}, "gear": gear}
	ctx["cap"] = _cap(ctx)
	var fams := Defs.class_gear(cls)
	_head(ctx, String(fams.get("head", "")), tier_of(gear, "head"))
	_body(ctx, String(fams.get("body", "")), tier_of(gear, "body"))
	if fams.has("extra"):
		_extra(ctx, String(fams["extra"]), tier_of(gear, "extra"))
	if promoted:
		_rank(ctx)
	var out: Dictionary = ctx["h"]
	return out

static func _h(ctx: Dictionary, bone: String) -> Node3D:
	var hs: Dictionary = ctx["h"]
	if not hs.has(bone):
		var n := Node3D.new()
		n.name = "kit_" + bone
		n.set_meta("bone", bone)
		hs[bone] = n
	return hs[bone]

static func _parts(ctx: Dictionary, bone: String, mat := "") -> Array:
	var out: Array = []
	var all: Array = (ctx["fit"] as Dictionary).get("parts", [])
	for p: Dictionary in all:
		if String(p["b"]) == bone and (mat == "" or String(p["m"]).begins_with(mat)):
			out.append(p)
	return out

static func _part(ctx: Dictionary, bone: String, mat: String) -> Dictionary:
	var best := {}
	for p: Dictionary in _parts(ctx, bone, mat):
		if best.is_empty() or int(p["k"]) > int(best["k"]):
			best = p
	return best

static func _box(ctx: Dictionary, bone: String) -> AABB:
	var bones: Dictionary = (ctx["fit"] as Dictionary).get("bones", {})
	if not bones.has(bone):
		return AABB()
	var lo := _v((bones[bone] as Array)[0])
	return AABB(lo, _v((bones[bone] as Array)[1]) - lo)

## [x min, x max, z min, z max, y] of the trunk at "hem", "waist", "chest" or "collar".
static func _girth(ctx: Dictionary, level: String) -> Array:
	var g: Dictionary = (ctx["fit"] as Dictionary).get("girth", {})
	var out: Array = g.get(level, [])
	return out

## The skull or helm, without what stands on it (horns, antlers, a hat, a crest): its top,
## and its centre and half widths at the brow.
static func _cap(ctx: Dictionary) -> Dictionary:
	var j: Dictionary = ctx["j"]
	var head: Vector3 = j["head"]
	var m: Dictionary = (ctx["fit"] as Dictionary).get("head", {})
	var top := head.y + 0.07
	if m.has("top"):
		top = _v(m["top"]).y
	var b: Array = m.get("brow", [-0.05, 0.05, head.z - 0.06, head.z + 0.04, head.y + 0.016])
	var c: Array = m.get("crown", b)
	var x0 := float(b[0])
	var x1 := float(b[1])
	var rx := (x1 - x0) * 0.5
	var z0 := maxf(float(b[2]), head.z - 0.095)                 # long hair and ponytails aside
	var z1 := minf(float(b[3]), z0 + rx * 2.3)                  # a visor or a nose aside
	return {"top": top, "brow": float(b[4]), "rx": rx, "z0": z0, "z1": z1, "zc": (z0 + z1) * 0.5, "rz": (z1 - z0) * 0.5,
		"x": (x0 + x1) * 0.5, "crown": float(c[4]), "crx": (float(c[1]) - float(c[0])) * 0.5,
		"crz": (minf(float(c[3]), float(c[2]) + (float(c[1]) - float(c[0])) * 1.15) - float(c[2])) * 0.5,
		"czc": (float(c[2]) + minf(float(c[3]), float(c[2]) + (float(c[1]) - float(c[0])) * 1.15)) * 0.5}

# ---------------------------------------------------------------- shapes

static func _cloth(c: Color, rough := 0.8) -> StandardMaterial3D:
	return HeroModels.cloth(c, rough)

static func _gold() -> StandardMaterial3D:
	return HeroModels.gold()

static func _plate(ti: int) -> StandardMaterial3D:
	return GothicHeroes._plate("iron" if ti <= 0 else ("steel" if ti == 1 else "silver"))

## A flat leaf (feather, streamer, plate) from a to b: `half` wide to each side, `thick`
## through, lying flat to `face`.
static func _leaf(h: Node3D, a: Vector3, b: Vector3, half: float, thick: float, face: Vector3, look: Material) -> MeshInstance3D:
	var y := b - a
	var len := maxf(y.length(), 0.0001)
	var yn := y / len
	var z := face - yn * face.dot(yn)
	z = z.normalized() if z.length() > 0.001 else HeroModels._side(yn)
	var x := yn.cross(z).normalized()
	var mi := HeroModels.blob(h, (a + b) * 0.5, Vector3.ONE, look)
	mi.transform = Transform3D(Basis(x * half, yn * len * 0.5, z * thick), (a + b) * 0.5)
	return mi

## A flat ribbon through `pts`, `half` wide, lying flat to `face`.
static func _ribbon(h: Node3D, pts: Array, half: float, face: Vector3, look: Material, taper := 0.6) -> MeshInstance3D:
	var rows: Array = []
	for i in pts.size():
		var p: Vector3 = pts[i]
		var along: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := along.cross(face).normalized()
		var w := half * lerpf(1.0, taper, float(i) / maxf(pts.size() - 1, 1))
		rows.append(PackedVector3Array([p - side * w, p + side * w]))
	return GothicForms.shell(h, rows, look)

## Points along a curve from a, bowing through `via`, to b.
static func _curve(a: Vector3, via: Vector3, b: Vector3, n := 6) -> Array:
	var out: Array = []
	for i in n + 1:
		var t := float(i) / n
		out.append(a.lerp(via, t).lerp(via.lerp(b, t), t))
	return out

## An elliptical band lying level: rx to the sides, rz front to back.
static func _band(h: Node3D, at: Vector3, rx: float, rz: float, thick: float, look: Material, tilt := 0.0) -> MeshInstance3D:
	var rm := (rx + rz) * 0.5
	var tm := TorusMesh.new()
	tm.inner_radius = 1.0 - thick / rm
	tm.outer_radius = 1.0 + thick / rm
	tm.rings = 20
	tm.ring_segments = 6
	var mi := MeshInstance3D.new()
	mi.mesh = tm
	mi.material_override = look
	h.add_child(mi)
	mi.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(tilt)) * Basis(Vector3(rx, 0, 0), Vector3(0, rm, 0), Vector3(0, 0, rz)), at)
	return mi

## A feather plume rising from `base` and falling away behind.
static func _plume(h: Node3D, base: Vector3, length: float, look: Material, tip: Material = null, lean := 0.85) -> void:
	var n := 10
	for i in n:
		var t := float(i) / (n - 1)
		var a := t * 2.2
		var p := base + Vector3(0, sin(a) * length * 0.7, -(1.0 - cos(a)) * length * lean)
		var r := length * lerpf(0.22, 0.13, t) * (0.85 + 0.5 * sin(t * PI))
		HeroModels.blob(h, p, Vector3(r * 0.95, r, r), tip if (tip != null and t > 0.55) else look)

## A stiff brush or fin over the crown, front to back.
static func _crest(h: Node3D, cap: Dictionary, height: float, look: Material, wide := 0.012) -> void:
	var rz: float = cap["rz"]
	var at := Vector3(cap["x"], float(cap["top"]) - 0.012, float(cap["zc"]) - 0.006)
	HeroModels.blob(h, at, Vector3(wide, height + 0.012, rz * 1.02), look)

## Swept-back wings on the sides of a helm.
static func _wings(h: Node3D, cap: Dictionary, size: float, look: Material) -> void:
	for side: float in [-1.0, 1.0]:
		var at := Vector3(float(cap["x"]) + side * (float(cap["rx"]) + 0.002), float(cap["brow"]) + 0.012, float(cap["zc"]) - 0.004)
		for k in 3:
			var ang := deg_to_rad(18.0 + 24.0 * k)
			var dir := Vector3(side * 0.3, cos(ang), -sin(ang)).normalized()
			var l := size * (1.0 - 0.2 * k)
			_leaf(h, at, at + dir * l, l * 0.22, 0.005, Vector3(side, 0, 0), look)

## A horn curving out and up from the side of the head.
static func _horns(h: Node3D, cap: Dictionary, size: float, look: Material, tip: Material = null) -> void:
	for side: float in [-1.0, 1.0]:
		var base := Vector3(float(cap["x"]) + side * float(cap["rx"]) * 0.82, float(cap["top"]) - 0.035, float(cap["zc"]))
		var mid := base + Vector3(side * size * 0.62, size * 0.3, 0.0)
		var end := mid + Vector3(side * size * 0.2, size * 0.75, size * 0.14)
		HeroModels.tube(h, base, mid, size * 0.2, size * 0.15, look)
		HeroModels.tube(h, mid, end, size * 0.15, size * 0.02, look)
		if tip != null:
			HeroModels.tube(h, mid.lerp(end, 0.55), end, size * 0.09, size * 0.02, tip)

## Cloth tails hanging from the back of the head.
static func _tails(h: Node3D, cap: Dictionary, length: float, look: Material) -> void:
	for side: float in [-1.0, 1.0]:
		var a := Vector3(float(cap["x"]) + side * 0.01, float(cap["brow"]), float(cap["z0"]) - 0.002)
		var via := a + Vector3(side * 0.03, -length * 0.25, -length * 0.55)
		var b := a + Vector3(side * 0.05, -length, -length * 0.35)
		_ribbon(h, _curve(a, via, b), 0.012, Vector3(0, 0.3, -1), look)

## A feather stuck in a hood or hat band, on one side.
static func _feather(h: Node3D, cap: Dictionary, side: float, length: float, look: Material, sweep := 0.5) -> void:
	var a := Vector3(float(cap["x"]) + side * float(cap["rx"]) * 0.9, float(cap["brow"]) + 0.012, float(cap["zc"]) - 0.01)
	var b := a + Vector3(side * length * 0.25, length * 0.85, -length * sweep)
	_leaf(h, a, b, length * 0.17, 0.004, Vector3(side * 0.4, 0, 1), look)

## A circlet's points and jewel at the brow.
static func _tiara(h: Node3D, cap: Dictionary, points: int, height: float, look: Material, gem: Color) -> void:
	var y: float = cap["brow"]
	var front := Vector3(cap["x"], y, float(cap["z1"]) + 0.002)
	for i in points:
		var t := (i - (points - 1) * 0.5)
		var off := Vector3(t * 0.017, 0, -absf(t) * 0.008)
		var tall := height * (1.0 - 0.28 * absf(t))
		HeroModels.tube(h, front + off, front + off + Vector3(0, tall, -0.004), 0.007, 0.001, look)
	HeroModels.blob(h, front + Vector3(0, 0.004, 0.004), Vector3(0.008, 0.01, 0.006), HeroModels.glow(gem, 1.6))

## Cloth or fur over the shoulders, from the neck out past the arms.
static func _mantle(ctx: Dictionary, look: Material, drop := 0.06, pad := 0.0, edge: Material = null) -> void:
	var j: Dictionary = ctx["j"]
	var h := _h(ctx, "torso")
	var neck: Vector3 = j["neck"]
	var sl: Vector3 = j["shoulder_l"]
	var sr: Vector3 = j["shoulder_r"]
	var shy := (sl.y + sr.y) * 0.5
	var rx := (absf(sl.x) + absf(sr.x)) * 0.5 + 0.042 + pad
	var g := _girth(ctx, "collar")
	var z0 := neck.z - 0.06
	var z1 := neck.z + 0.07
	if g.size() >= 4:
		z0 = maxf(float(g[2]), neck.z - 0.09)
		z1 = minf(float(g[3]), neck.z + 0.1)
	var zc := (z0 + z1) * 0.5
	var rz := (z1 - z0) * 0.5 + 0.014 + pad
	var rings := [
		[shy - drop, rx * 1.05, rz * 1.08, 0.0, zc],
		[shy - drop * 0.4, rx * 1.0, rz * 1.02, 0.0, zc],
		[shy + 0.022, rx * 0.74, rz * 0.86, 0.0, zc],
		[neck.y - 0.004, 0.052, 0.052, 0.0, neck.z - 0.004],
	]
	GothicForms.loft(h, Transform3D.IDENTITY, rings, look, 10, 2.0)
	if edge != null:
		var rim := [[shy - drop - 0.004, rx * 1.07, rz * 1.1, 0.0, zc], [shy - drop + 0.012, rx * 1.06, rz * 1.09, 0.0, zc]]
		GothicForms.loft(h, Transform3D.IDENTITY, rim, edge, 10, 2.0)

## Shoulder guards over the sculpt's own shoulders. sides: "l", "r" or "lr".
static func _shoulders(ctx: Dictionary, sides: String, look: Material, size := 1.0, lames := 2, edge: Material = null) -> void:
	var j: Dictionary = ctx["j"]
	var h := _h(ctx, "torso")
	for side: String in ["l", "r"]:
		if not sides.contains(side):
			continue
		var sx := -1.0 if side == "l" else 1.0
		var sh: Vector3 = j["shoulder_" + side]
		var box := _box(ctx, "uarm_" + side)
		var reach := 0.045
		if box.size.x > 0.0:
			reach = (absf(box.position.x) if sx < 0.0 else absf(box.end.x)) - absf(sh.x) + 0.012
		reach = clampf(reach, 0.046, 0.075) * size
		GothicForms.pauldron(h, sh + Vector3(0, 0.006, 0), Vector3.UP, Vector3(0, 0, 1), sx, reach, 0.05 * size, look, lames, edge)

## A belt at the waist with a buckle in front.
static func _belt(ctx: Dictionary, look: Material, buckle: Material = null, thick := 0.008) -> void:
	var j: Dictionary = ctx["j"]
	var g := _girth(ctx, "waist")
	if g.size() < 5:
		return
	var waist: Vector3 = j["waist"]
	var rx := minf(minf(-float(g[0]), float(g[1])), 0.125) + 0.004
	var z0 := maxf(float(g[2]), waist.z - 0.095)
	var z1 := minf(float(g[3]), waist.z + 0.1)
	var h := _h(ctx, "hips")
	var at := Vector3(0, float(g[4]), (z0 + z1) * 0.5)
	_band(h, at, rx, (z1 - z0) * 0.5 + 0.004, thick, look)
	if buckle != null:
		HeroModels.blob(h, Vector3(0, at.y, z1 + 0.006), Vector3(0.016, 0.014, 0.007), buckle)

## A band round the hem of a robe or skirt.
static func _hem(ctx: Dictionary, look: Material, thick := 0.009) -> void:
	var g := _girth(ctx, "hem")
	if g.size() < 5 or float(g[4]) > 0.2:
		return                                              # only robes and skirts reach the ground
	var h := _h(ctx, "hips")
	var at := Vector3((float(g[0]) + float(g[1])) * 0.5, float(g[4]), (float(g[2]) + float(g[3])) * 0.5)
	_band(h, at, (float(g[1]) - float(g[0])) * 0.5 + 0.004, (float(g[3]) - float(g[2])) * 0.5 + 0.004, thick, look)

## A collar of plate round the neck.
static func _gorget(ctx: Dictionary, look: Material) -> void:
	var j: Dictionary = ctx["j"]
	var neck: Vector3 = j["neck"]
	_band(_h(ctx, "torso"), neck + Vector3(0, -0.012, -0.002), 0.047, 0.046, 0.012, look)

## A band close round the base of the neck: a neckerchief, a torc, a necklace.
static func _scarf(ctx: Dictionary, look: Material, thick: float, lift := 0.0, r := 0.038) -> void:
	var j: Dictionary = ctx["j"]
	var neck: Vector3 = j["neck"]
	_band(_h(ctx, "torso"), neck + Vector3(0, -0.018 + lift, 0.0), r, r, thick, look, 12.0)

## A jewel pinned at the breast.
static func _brooch(ctx: Dictionary, gem: Color) -> void:
	var j: Dictionary = ctx["j"]
	var g := _girth(ctx, "chest")
	var neck: Vector3 = j["neck"]
	var z := neck.z + 0.07
	var y := neck.y - 0.075
	if g.size() >= 5:
		z = minf(float(g[3]), neck.z + 0.1) + 0.012
	var h := _h(ctx, "torso")
	HeroModels.blob(h, Vector3(0, y, z), Vector3(0.016, 0.016, 0.008), _gold())
	HeroModels.blob(h, Vector3(0, y, z + 0.005), Vector3(0.009, 0.009, 0.006), HeroModels.glow(gem, 1.8))

## Bands round the upper arms.
static func _armbands(ctx: Dictionary, look: Material, lower := false) -> void:
	var j: Dictionary = ctx["j"]
	var girth := 1.4 if String(ctx["cls"]) in ["fighter", "brigand", "pirate"] else 1.0
	for side: String in ["l", "r"]:
		var a: Vector3 = j[("elbow_" if lower else "shoulder_") + side]
		var b: Vector3 = j[("hand_" if lower else "elbow_") + side]
		var at := a.lerp(b, 0.55 if not lower else 0.7)
		GothicHeroes._ring(_h(ctx, ("farm_" if lower else "uarm_") + side), at, (b - a).normalized(), (0.0155 if not lower else 0.012) * girth, 0.0035, look)

# ---------------------------------------------------------------- head

static func _head(ctx: Dictionary, fam: String, ti: int) -> void:
	if ti <= 0 or fam == "":
		return
	var cls: String = ctx["cls"]
	var cap: Dictionary = ctx["cap"]
	var h := _h(ctx, "head")
	var gear: Dictionary = ctx["gear"]
	var legend := ti >= 3
	var hi := ti >= 2                                       # silver and legendary
	var house := _hue(gear, "head", HeroModels.HOUSE)
	var gem := _hue(gear, "head", Color("58c8ff"))
	var gold := _gold()
	var red := _cloth(house, 0.7)
	var white := _cloth(WHITE, 0.7)
	var steel := _plate(ti)
	var top := Vector3(cap["x"], float(cap["top"]) - 0.008, float(cap["zc"]) - 0.004)
	var brow := Vector3(cap["x"], cap["brow"], cap["zc"])
	var rx: float = float(cap["rx"]) + 0.002
	var rz: float = float(cap["rz"]) + 0.002
	var crown := Vector3(cap["x"], cap["crown"], cap["czc"])
	var crx: float = float(cap["crx"]) + 0.002
	var crz: float = float(cap["crz"]) + 0.002
	match cls:
		"knight", "cavalier":
			# A tall plume; at Silver a gold crown band, wings and a white-tipped plume.
			_plume(h, top + Vector3(0, 0, -0.012), 0.15 if hi else 0.115, red, white if hi else null)
			if hi:
				_band(h, crown, crx, crz, 0.007, gold)
				_wings(h, cap, 0.095, gold)
		"pegasus_knight":
			_wings(h, cap, 0.085 if hi else 0.065, gold if hi else steel)
			if hi:
				_band(h, crown, crx, crz, 0.006, gold)
				_plume(h, top, 0.12, white, red)
		"wyvern_rider":
			_horns(h, cap, 0.075 if hi else 0.055, _plate(0) if not hi else HeroModels.metal(Color("2c2a30"), 0.5), gold if hi else null)
			if hi:
				_band(h, crown, crx, crz, 0.006, gold)
				_plume(h, top, 0.11, red)
		"fighter":
			# A brush crest; at Silver it stands tall over a gold band.
			_crest(h, cap, 0.05 if hi else 0.03, red)
			if hi:
				_band(h, crown, crx, crz, 0.007, gold)
		"brigand":
			_horns(h, cap, 0.1 if hi else 0.075, _cloth(IVORY, 0.5), gold if hi else null)
			if hi:
				_band(h, crown, crx, crz, 0.007, gold)
		"myrmidon":
			_band(h, brow, rx, rz, 0.007, gold if hi else red)
			_tails(h, cap, 0.2 if hi else 0.12, red)
			if hi:
				HeroModels.blob(h, Vector3(cap["x"], cap["brow"], float(cap["z1"]) + 0.004), Vector3(0.009, 0.009, 0.006), HeroModels.glow(gem, 1.6))
				_feather(h, cap, -1.0, 0.09, white, 0.8)
		"pirate":
			if hi:
				_tricorn(h, cap, gold, red)
			else:
				_tails(h, cap, 0.13, red)
				GothicHeroes._ring(h, Vector3(float(cap["x"]) - rx, float(cap["brow"]) - 0.045, float(cap["zc"])), Vector3(0, 0, 1), 0.012, 0.003, gold)
		"archer":
			_feather(h, cap, -1.0, 0.13 if hi else 0.1, red if hi else white)
			if hi:
				_feather(h, cap, -1.0, 0.1, white, 0.9)
				_band(h, crown, crx, crz, 0.006, gold)
		"thief":
			_band(h, brow + Vector3(0, 0.006, 0), rx, rz, 0.0075, gold if hi else _cloth(HeroModels.HOUSE_DARK, 0.8))
			_tails(h, cap, 0.16 if hi else 0.1, _cloth(house if hi else HeroModels.HOUSE_DARK, 0.8))
			if hi:
				HeroModels.blob(h, Vector3(cap["x"], float(cap["brow"]) + 0.006, float(cap["z1"]) + 0.004), Vector3(0.008, 0.008, 0.006), HeroModels.glow(Color("b070ff"), 1.6))
		"dancer", "troubadour":
			_band(h, brow, rx, rz, 0.005, gold if hi else steel)
			if hi:
				_tiara(h, cap, 5, 0.04, gold, gem if legend else Color("ff5a8a"))
				_tails(h, cap, 0.22, _cloth(Color("f2a0b8") if cls == "dancer" else WHITE, 0.6))
			else:
				_tiara(h, cap, 1, 0.022, steel, Color("9ad0ff"))
		"mage":
			_hat(ctx, h, hi, gem)
		"monk":
			_band(h, brow, rx, rz, 0.006, gold if hi else red)
			if hi:
				_tiara(h, cap, 3, 0.03, gold, Color("ffe08a"))
				# The halo behind the head burns.
				var halo := _part(ctx, "head", "halo-gold")
				if not halo.is_empty():
					GothicHeroes._ring(h, _v(halo["c"]) + Vector3(0, 0, -0.004), Vector3(0, 0, 1), 0.105, 0.005, HeroModels.glow(Color("ffc030"), 0.7))
		"shaman":
			_feather(h, cap, -1.0, 0.1, red)
			_feather(h, cap, 1.0, 0.1, white)
			if hi:
				_feather(h, cap, -1.0, 0.13, white, 0.9)
				_feather(h, cap, 1.0, 0.13, red, 0.9)
				HeroModels.blob(h, Vector3(cap["x"], float(cap["brow"]) + 0.012, float(cap["z1"]) + 0.004), Vector3(0.009, 0.011, 0.006), HeroModels.glow(Color("8aff9a") if not legend else gem, 1.8))
				var ant := _part(ctx, "head", "antler")
				if not ant.is_empty():
					var tipv := _v(ant["top"])
					for side: float in [-1.0, 1.0]:
						HeroModels.blob(h, Vector3(absf(tipv.x) * side, tipv.y, tipv.z), Vector3(0.011, 0.016, 0.011), gold)
		"cleric":
			_band(h, brow + Vector3(0, 0.004, 0), rx, rz, 0.0055, gold)
			var front := Vector3(cap["x"], float(cap["brow"]) + 0.004, float(cap["z1"]) + 0.004)
			HeroModels.blob(h, front + Vector3(0, 0.012, 0), Vector3(0.0045, 0.018, 0.004), gold)
			HeroModels.blob(h, front + Vector3(0, 0.016, 0), Vector3(0.012, 0.0045, 0.004), gold)
			if hi:
				GothicHeroes._ring(h, Vector3(cap["x"], float(cap["brow"]) + 0.02, float(cap["z0"]) - 0.012), Vector3(0, 0.25, 1).normalized(), 0.085, 0.005, HeroModels.glow(Color("ffc030") if not legend else gem, 0.7))

## A captain's hat: a wide brim turned up at the sides, gold braid and a feather.
static func _tricorn(h: Node3D, cap: Dictionary, braid: Material, feather: Material) -> void:
	var felt := _cloth(Color("1c1a22"), 0.85)
	var c := Vector3(cap["x"], float(cap["top"]) - 0.012, cap["zc"])
	var rx: float = cap["rx"]
	var rz: float = cap["rz"]
	HeroModels.blob(h, c + Vector3(0, 0.012, 0), Vector3(rx * 0.98, 0.036, rz * 0.98), felt)
	HeroModels.blob(h, c + Vector3(0, -0.004, 0.004), Vector3(rx * 1.75, 0.008, rz * 1.6), felt)
	for side: float in [-1.0, 1.0]:
		_leaf(h, c + Vector3(side * rx * 1.25, -0.002, rz * 1.2), c + Vector3(side * rx * 1.3, 0.004, -rz * 1.3), 0.026, 0.006, Vector3(side, 0.9, 0), felt)
		_leaf(h, c + Vector3(side * rx * 1.36, 0.02, rz * 1.05), c + Vector3(side * rx * 1.42, 0.024, -rz * 1.15), 0.004, 0.004, Vector3(side, 0.9, 0), braid)
	_band(h, c + Vector3(0, 0.006, 0), rx * 1.0, rz * 1.0, 0.005, braid)
	_leaf(h, c + Vector3(-rx * 0.9, 0.02, -0.01), c + Vector3(-rx * 1.5, 0.1, -rz * 1.6), 0.02, 0.005, Vector3(-1, 0.3, 0), feather)

## The mage's own hat, dressed up: a buckle at Steel; stars round it and a burning jewel at
## the tip at Silver.
static func _hat(ctx: Dictionary, h: Node3D, hi: bool, gem: Color) -> void:
	var band := _part(ctx, "head", "hat-band")
	var felt := _part(ctx, "head", "hat-felt")
	if band.is_empty() or felt.is_empty():
		return
	var gold := _gold()
	var blo := _v(band["lo"])
	var bhi := _v(band["hi"])
	var by := (blo.y + bhi.y) * 0.5
	HeroModels.blob(h, Vector3((blo.x + bhi.x) * 0.5, by, bhi.z + 0.003), Vector3(0.014, 0.014, 0.006), gold)
	if not hi:
		return
	var tip := _v(felt["top"])
	HeroModels.blob(h, tip + Vector3(0, 0.006, 0), Vector3(0.013, 0.017, 0.013), HeroModels.glow(gem, 1.6))
	_band(h, Vector3((blo.x + bhi.x) * 0.5, by, (blo.z + bhi.z) * 0.5), (bhi.x - blo.x) * 0.5 + 0.004, (bhi.z - blo.z) * 0.5 + 0.004, 0.008, gold)

# ---------------------------------------------------------------- body

static func _body(ctx: Dictionary, fam: String, ti: int) -> void:
	if ti <= 0 or fam == "":
		return
	var cls: String = ctx["cls"]
	var gear: Dictionary = ctx["gear"]
	var legend := ti >= 3
	var hi := ti >= 2
	var house := _hue(gear, "body", HeroModels.HOUSE)
	var gem := _hue(gear, "body", Color("58c8ff"))
	var gold := _gold()
	var plate := _plate(ti)
	var edge: Material = gold if hi else null
	match cls:
		"knight", "cavalier", "pegasus_knight", "wyvern_rider":
			var slim := 0.86 if cls == "pegasus_knight" else 1.0
			_shoulders(ctx, "lr", plate, (1.12 if hi else 0.98) * slim, 3 if hi else 2, edge)
			if hi:
				_gorget(ctx, gold)
				_belt(ctx, gold, gold)
		"fighter":
			_shoulders(ctx, "lr" if hi else "r", plate, 1.1 if hi else 0.95, 3 if hi else 2, edge)
			if hi:
				_armbands(ctx, gold, true)
		"brigand":
			# A heavier fur over the shoulders; at Silver it is a white pelt with gold rings.
			_mantle(ctx, _cloth(Color("ece6da") if hi else Color("7a6248"), 0.95), 0.075 if hi else 0.055, 0.008 if hi else 0.0)
			if hi:
				_armbands(ctx, gold)
				_armbands(ctx, gold, true)
		"myrmidon":
			_shoulders(ctx, "lr" if hi else "l", plate if hi else _cloth(HeroModels.LEATHER, 0.7), 0.92, 2, edge)
			if hi:
				_armbands(ctx, gold, true)
		"pirate":
			# Epaulettes; at Silver a captain's collar and gold braid.
			_shoulders(ctx, "lr" if hi else "l", gold if hi else _cloth(HeroModels.HOUSE_DARK, 0.7), 0.85, 1, edge)
			if hi:
				_armbands(ctx, gold, true)
		"archer":
			_shoulders(ctx, "l", _cloth(HeroModels.LEATHER, 0.7) if not hi else plate, 0.9, 2, edge)
			if hi:
				_armbands(ctx, gold, true)
		"thief":
			# A neckerchief in the house colour; gold at the wrists at Silver.
			_scarf(ctx, _cloth(house, 0.8), 0.012)
			if hi:
				_armbands(ctx, gold, true)
		"dancer":
			_armbands(ctx, gold)
			if hi:
				_armbands(ctx, gold, true)
				_scarf(ctx, gold, 0.0045, -0.014, 0.032)
		"mage", "cleric", "troubadour", "monk", "shaman":
			var over := {"mage": Color("27337e"), "cleric": WHITE, "troubadour": WHITE, "monk": Color("b5552a"), "shaman": Color("5a4a38")}
			var over_hi := {"mage": Color("3a4fd0"), "cleric": WHITE, "troubadour": WHITE, "monk": Color("e6a030"), "shaman": Color("ece6da")}
			var c: Color = over_hi[cls] if hi else over[cls]
			if legend:
				c = c.lerp(gem, 0.5)
			_mantle(ctx, _cloth(c, 0.85), 0.07 if hi else 0.05, 0.004 if hi else -0.004, gold if hi else (_cloth(house, 0.7) if cls in ["cleric", "troubadour"] else null))
			if cls != "troubadour":
				_hem(ctx, gold if hi else _cloth(house if cls != "shaman" else IVORY, 0.7), 0.008 if hi else 0.007)
			if hi:
				_brooch(ctx, gem if legend else {"mage": Color("58c8ff"), "cleric": Color("ffe08a"), "troubadour": Color("ffe08a"), "monk": Color("ffb040"), "shaman": Color("8aff9a")}[cls])

# ---------------------------------------------------------------- extra

static func _extra(ctx: Dictionary, fam: String, ti: int) -> void:
	var gear: Dictionary = ctx["gear"]
	var j: Dictionary = ctx["j"]
	var legend := ti >= 3
	var hi := ti >= 2
	var house := _hue(gear, "extra", HeroModels.HOUSE)
	var gold := _gold()
	match fam:
		"shield":
			# The sculpt carries the shield; its face is re-dyed (see tint). A boss and studs
			# mark the better ones.
			var face := _part(ctx, "farm_l", "shieldface")
			if face.is_empty():
				return
			var h := _h(ctx, "farm_l")
			var c := _v(face["c"])
			var n := _v(face["n"]).normalized()
			var up := (Vector3.UP - n * n.y).normalized()
			var side := up.cross(n).normalized()
			var half := (_v(face["hi"]) - _v(face["lo"]))
			var hy := half.y * 0.5
			var hx := Vector2(half.x, half.z).length() * 0.5
			# Iron: two iron straps across the board.
			if ti == 0:
				for k: float in [-0.45, 0.45]:
					_leaf(h, c + up * hy * k - side * hx * 0.8 + n * 0.004, c + up * hy * k + side * hx * 0.8 + n * 0.004, 0.012, 0.004, n, _plate(0))
				return
			# A boss under the device; at Silver it is gold, with studs at the upper corners.
			var boss := gold if hi else _plate(1)
			var bc := c - up * hy * 0.38 + n * 0.006
			_leaf(h, bc - up * 0.026, bc + up * 0.026, 0.026, 0.014, n, boss)
			if hi:
				HeroModels.tube(h, bc + n * 0.008, bc + n * 0.04, 0.008, 0.001, gold)
			if legend:
				HeroModels.blob(h, c + n * 0.022, Vector3(0.016, 0.016, 0.012), HeroModels.glow(house, 2.0))
		"quiver":
			var quiver := _part(ctx, "torso", "leather-#3a2418")
			var fletch := _part(ctx, "torso", "plain-#d8d0c0")
			if quiver.is_empty() or fletch.is_empty():
				return
			var h := _h(ctx, "torso")
			var qc := _v(quiver["c"])
			var mouth := _v(fletch["c"])
			var dir := (mouth - qc).normalized()
			var across := dir.cross(Vector3(0, 0, 1)).normalized()
			# More arrows in the better quivers, fletched in the house colour at Silver.
			var count := 0 if ti == 0 else (4 if ti == 1 else 7)
			var feather := _cloth(house if hi else WHITE, 0.7)
			for i in count:
				var off := across * ((i % 3) - 1) * 0.013 + Vector3(0, 0, -1) * (0.008 + 0.011 * (i / 3))
				var a := mouth + off - dir * 0.05
				var b := mouth + off + dir * (0.035 + 0.006 * (i % 2))
				HeroModels.limb(h, a, b, 0.003, _cloth(Color("b89868")))
				_leaf(h, b - dir * 0.03, b, 0.008, 0.003, Vector3(0, 0, 1), feather)
				_leaf(h, b - dir * 0.03, b, 0.008, 0.003, across, feather)
			if hi:
				var qlen := (_v(quiver["hi"]) - _v(quiver["lo"])).length()
				for k: float in [-0.3, 0.2]:
					GothicHeroes._ring(h, qc + dir * qlen * k, dir, 0.026, 0.005, gold)
				HeroModels.blob(h, qc - dir * qlen * 0.5, Vector3(0.022, 0.022, 0.022), gold)
		"scarves":
			# Streamers from the wrists, longer and gold-weighted on the better ones.
			var col := _cloth(house if ti > 0 else Color("b8787a"), 0.6)
			var length := 0.13 + 0.09 * mini(ti, 2)
			for side: String in ["l", "r"]:
				var sx := -1.0 if side == "l" else 1.0
				var h := _h(ctx, "farm_" + side)
				var hand: Vector3 = j["hand_" + side]
				var via := hand + Vector3(sx * 0.09, -length * 0.35, -0.07)
				var end := hand + Vector3(sx * 0.04, -length, -0.02)
				_ribbon(h, _curve(hand, via, end, 8), 0.016, Vector3(sx * 0.2, 0.2, -1), col, 0.5)
				if ti >= 1:
					var via2 := hand + Vector3(sx * 0.03, -length * 0.5, 0.06)
					var end2 := hand + Vector3(sx * 0.08, -length * 0.85, 0.0)
					_ribbon(h, _curve(hand, via2, end2, 8), 0.013, Vector3(sx * 0.2, 0.2, 1), _cloth(WHITE if not hi else Color("f2a0b8"), 0.6), 0.5)
				if hi:
					HeroModels.blob(h, end, Vector3(0.01, 0.012, 0.01), gold)
					GothicHeroes._ring(h, hand.lerp(j["elbow_" + side], 0.3), ((j["hand_" + side] as Vector3) - (j["elbow_" + side] as Vector3)).normalized(), 0.019, 0.0045, gold)
		"barding":
			_barding(ctx, ti, house)

## Armour for the mount: a plate down the face and one across the chest at Steel; at Silver
## they are polished and gold-edged, with a plume between the ears and a plate on the rump.
static func _barding(ctx: Dictionary, ti: int, house: Color) -> void:
	if ti <= 0:
		return
	var hi := ti >= 2
	var fit: Dictionary = ctx["fit"]
	var m: Dictionary = fit.get("mount", {})
	if m.is_empty():
		return
	var h := _h(ctx, "mount")
	var plate := _plate(ti)
	var gold := _gold()
	var eye := _v(m["eye"])
	var nose := _v(m["nose"])
	var poll := _v(m["poll"])
	var along := (nose - eye).normalized()
	var face := Vector3(0, along.z, -along.y).normalized()
	if face.y < 0.0:
		face = -face
	var ridge: float = m["ridge"]
	# Chamfron: from the forehead to above the nostrils, along the ridge of the face.
	var a := eye - along * 0.05 + face * (ridge + 0.006)
	var b := nose - along * 0.035 + face * (ridge * 0.55 + 0.006)
	_leaf(h, a, b, float(m["face_w"]) * 0.8, 0.008, face, plate)
	if hi:
		_leaf(h, a + face * 0.004, b + face * 0.004, 0.006, 0.006, face, gold)
		HeroModels.blob(h, a.lerp(b, 0.22) + face * 0.008, Vector3(0.014, 0.014, 0.014), gold)
		_plume(h, poll + Vector3(0, 0.0, -0.01), 0.1, _cloth(house, 0.7), _cloth(WHITE, 0.7))
	# Peytral: a plate wrapped round the front of the chest.
	var chest := _v(m["chest"])
	var cw: float = m["chest_w"]
	var rows: Array = []
	for step in 3:
		var y := chest.y + (step - 1) * 0.07
		var row := PackedVector3Array()
		for k in 7:
			var ang := deg_to_rad(-100.0 + 200.0 * k / 6.0)
			row.append(Vector3(sin(ang) * (cw + 0.012), y, chest.z - 0.06 + cos(ang) * 0.075 - absf(step - 1.0) * 0.006))
		rows.append(row)
	GothicForms.shell(h, rows, plate)
	if hi:
		var rim: Array = []
		for step in 2:
			var y := chest.y + 0.07 + step * 0.012
			var row := PackedVector3Array()
			for k in 7:
				var ang := deg_to_rad(-100.0 + 200.0 * k / 6.0)
				row.append(Vector3(sin(ang) * (cw + 0.016), y, chest.z - 0.06 + cos(ang) * 0.079 - 0.006))
			rim.append(row)
		GothicForms.shell(h, rim, gold)
		HeroModels.blob(h, chest + Vector3(0, 0.0, 0.02), Vector3(0.02, 0.02, 0.012), gold)
		# Crupper: a plate over the rump.
		var rump := _v(m["rump"])
		var rw: float = m["rump_w"]
		var crows: Array = []
		for step in 3:
			var z := rump.z + (step - 1) * 0.07
			var row := PackedVector3Array()
			for k in 7:
				var ang := deg_to_rad(-80.0 + 160.0 * k / 6.0)
				row.append(Vector3(sin(ang) * (rw + 0.01), rump.y - 0.085 + cos(ang) * 0.095 - absf(step - 1.0) * 0.004, z))
			crows.append(row)
		GothicForms.shell(h, crows, plate)
		HeroModels.blob(h, rump + Vector3(0, 0.014, 0), Vector3(0.018, 0.012, 0.018), gold)

# ---------------------------------------------------------------- promotion

## A promoted hero: a gold-bordered cape of rank, a collar standing behind the head and a
## chain of office across the chest.
static func _rank(ctx: Dictionary) -> void:
	var j: Dictionary = ctx["j"]
	var fit: Dictionary = ctx["fit"]
	var h := _h(ctx, "torso")
	var neck: Vector3 = j["neck"]
	var sl: Vector3 = j["shoulder_l"]
	var sr: Vector3 = j["shoulder_r"]
	var shy := (sl.y + sr.y) * 0.5
	var half := (absf(sl.x) + absf(sr.x)) * 0.5
	var seated: bool = j.get("seated", false)
	var gold := _gold()
	var cloth := _cloth(PURPLE, 0.75)
	# A little of its own light, so the cape stays purple on its shaded side.
	cloth.emission_enabled = true
	cloth.emission = PURPLE
	cloth.emission_energy_multiplier = 0.45
	var lining := _cloth(PURPLE_DARK, 0.85)
	# The cape hangs outside whatever the sculpt already wears on its back.
	var back := neck.z - 0.075
	var low := back - 0.06
	var hem := maxf(0.15, neck.y - 0.5) if not seated else neck.y - 0.4
	if fit.has("cape"):
		var cb: Array = fit["cape"]
		low = minf(low, _v(cb[0]).z - 0.018)
		back = minf(back, _v(cb[0]).z * 0.5 + back * 0.5)
		hem = minf(hem, _v(cb[0]).y - 0.02) if not seated else hem
		half = maxf(half, _v(cb[1]).x * 0.68)
	var g := _girth(ctx, "collar")
	if g.size() >= 4:
		back = minf(back, float(g[2]) - 0.014)
	hem = maxf(hem, 0.04)
	var rows: Array = []
	var steps := 6
	var cols := 9
	for i in steps:
		var t := float(i) / (steps - 1)
		var y := lerpf(shy + 0.035, hem, t)
		var z := lerpf(back, low, pow(t, 0.8)) - sin(t * PI) * 0.012
		var w := half * lerpf(1.25, 1.85, t)
		var row := PackedVector3Array()
		for k in cols:
			var u := (k - (cols - 1) * 0.5) / ((cols - 1) * 0.5)
			# Wrapped a little round the body, with folds that deepen toward the hem.
			var wrap := u * u * lerpf(0.05, 0.03, t)
			var fold := (0.011 * t) * (1.0 if k % 2 == 0 else -1.0)
			row.append(Vector3(u * w, y + u * u * 0.012 * (1.0 - t), z + wrap + fold))
		rows.append(row)
	GothicForms.shell(h, rows, cloth)
	# A gold border along the hem and down both edges.
	var last: PackedVector3Array = rows[steps - 1]
	for k in last.size() - 1:
		HeroModels.limb(h, last[k] + Vector3(0, 0, -0.002), last[k + 1] + Vector3(0, 0, -0.002), 0.007, gold)
	for i in steps - 1:
		var r0: PackedVector3Array = rows[i]
		var r1: PackedVector3Array = rows[i + 1]
		HeroModels.limb(h, r0[0], r1[0], 0.0055, gold)
		HeroModels.limb(h, r0[cols - 1], r1[cols - 1], 0.0055, gold)
	# The collar: a half ring standing behind the neck, up beside the head.
	var crow: Array = []
	for step in 3:
		var y := shy + 0.03 + step * 0.045
		var r := half * (0.86 + 0.07 * step)
		var row := PackedVector3Array()
		for k in 7:
			var ang := deg_to_rad(110.0 + 140.0 * k / 6.0)       # round the back, shoulder to shoulder
			row.append(Vector3(sin(ang) * r, y - absf(sin(ang)) * 0.02 * step, neck.z - 0.005 + cos(ang) * r * 0.8))
		crow.append(row)
	GothicForms.shell(h, crow, cloth)
	var toprow: PackedVector3Array = crow[2]
	for k in toprow.size() - 1:
		HeroModels.limb(h, toprow[k], toprow[k + 1], 0.006, gold)
	# Clasps on the shoulders and a chain between them.
	var z1 := neck.z + 0.07
	if g.size() >= 4:
		z1 = minf(float(g[3]), neck.z + 0.1) + 0.008
	var ca := Vector3(-half * 0.8, shy + 0.012, z1 - 0.012)
	var cb2 := Vector3(half * 0.8, shy + 0.012, z1 - 0.012)
	for p: Vector3 in [ca, cb2]:
		HeroModels.blob(h, p, Vector3(0.015, 0.015, 0.011), gold)
	if Defs.class_gear(String(ctx["cls"])).get("body", "") == "robe":
		return   # a robe's mantle already carries a brooch
	var prev := ca
	for i in range(1, 9):
		var t := i / 8.0
		var p := ca.lerp(cb2, t) + Vector3(0, -sin(t * PI) * 0.06, sin(t * PI) * 0.016)
		HeroModels.limb(h, prev, p, 0.0055, gold)
		prev = p
	HeroModels.blob(h, ca.lerp(cb2, 0.5) + Vector3(0, -0.066, 0.02), Vector3(0.016, 0.02, 0.01), HeroModels.glow(Color("ffd060"), 1.6))

