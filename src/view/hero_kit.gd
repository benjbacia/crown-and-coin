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
##   promotion  each class's own look for its promoted rank (a Paladin's white charger,
##          a Marauder's war banner, a Bishop's mitre...): new colours and its own pieces
## Pieces ride the rig's bones like any other (HeroRig reads each holder's "bone").

const DIR := "res://assets/heroes/"

const IVORY := Color("e8dcc0")
const WHITE := Color("f4f1ea")

static var _fit: Dictionary = {}
static var _loaded := false
static var _garb := {}   # class -> its main garment's material as last dyed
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
## What a promotion re-dyes, by the sculpt's material name: each rank has its own livery.
const PROMO_DYE := {
	"myrmidon": {"cloth-#3a3438": "ebe5d6", "cloth-#2c2a30": "8a1a1a", "sash": "c89a30"},                       # Swordmaster: white and crimson
	"cavalier": {"bay": "ece8e0", "black": "d8c890", "cloth-#8a1c18": "1e4aa8", "cloth-#5a120f": "c89a30", "shieldface": "1e4aa8"},   # Paladin: a white charger in blue and gold
	"fighter": {"leather-#4a3020": "6e1c16", "fur-#4a3a2c": "8c8c8a", "metal-#9aa2ac-0.3": "c08238", "mail-#6a6c70": "9a6a30"},   # Warrior: bronze and oxblood
	"knight": {"cloth-#8a1c18": "20305e", "cloth-#5a120f": "ece6da", "shieldface": "20305e"},                   # General: midnight and gold
	"archer": {"green": "3a4f6e", "hoodgreen": "2c3c56", "cloth-#2e3226": "6a5a44"},                            # Sniper: dusk blue
	"mage": {"navy": "ece6d8", "navyhood": "ece6d8", "hat-felt": "ece6d8", "cloth-#8a1c18": "1f8a8a"},          # Sage: white and teal
	"monk": {"ochre": "f4efe2", "wrap": "d8a830", "wraps": "d8a830", "rope": "d8a830"},                         # Lightbringer: white and gold
	"shaman": {"umber": "1a2a20", "fur-#3a3026": "141418", "fur-#4a3e30": "1c1c22", "antler": "e8e0cc"},        # Druid: black and moss
	"cleric": {"cloth-#8a1c18": "6a2a8a", "coif": "f4efe2"},                                                    # Bishop: white with violet
	"troubadour": {"ivory": "2a7f8f", "greymane": "e0c070", "cloth-#8a1c18": "e0c070"},                         # Valkyrie: teal and gold
	"thief": {"hoodblack": "6a0f14", "cloth-#1e1e22": "17171b", "cloth-#141416": "101014"},                     # Assassin: black and blood
	"pegasus_knight": {"cloth-#8a1c18": "3a8ad8", "saddlecloth": "3a8ad8", "feather": "f2d27a", "whitemane": "f2d27a"},   # Sky Knight: sky blue, golden wings
	"wyvern_rider": {"wyvernscale": "8e1c16", "wyvernbelly": "c8a040", "membrane": "2a1014", "cloth-#8a1c18": "1a1a20", "cloth-#5a120f": "101014", "saddlecloth": "1a1a20"},   # Dragoon: a red wyvern
	"pirate": {"shirt-stripe": "8a1410", "cloth-#3a3c44": "18181c", "sash": "18181c"},                          # Berserker: blood stripes
	"brigand": {"fur-#3a2e24": "151416", "leather-#2e2218": "5a1a14"},                                          # Marauder: black hide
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
			var livery: Dictionary = PROMO_DYE.get(cls, {}) if promoted else {}
			if role == "" and not livery.has(mat.resource_name):
				continue
			var key := "%d|%s" % [mat.get_instance_id(), tag]
			if not _dyed.has(key):
				var dup := mat.duplicate() as StandardMaterial3D
				if role != "":
					_dye(dup, cls, role, body, head, extra, promoted, hues)
				if livery.has(mat.resource_name):
					# The promoted rank's own colours, over whatever the gear dyed.
					var to := Color(String(livery[mat.resource_name]))
					to.a = dup.albedo_color.a
					dup.albedo_color = to
				if mat.next_pass is StandardMaterial3D:
					var lin := (mat.next_pass as StandardMaterial3D).duplicate() as StandardMaterial3D
					_dye(lin, cls, role, body, head, extra, promoted, hues)
					dup.next_pass = lin
				elif mat.next_pass is ShaderMaterial:
					dup.next_pass = HeroMeshes.lining(dup.albedo_color)   # the inside, in the dyed colour
				_dyed[key] = dup
			mi.set_surface_override_material(i, _dyed[key] as Material)
			if mat.resource_name == String((GARMENTS.get(cls, [""]) as Array)[0]):
				_garb[cls] = _dyed[key]   # the robe as dyed for this hero, for _waist

## A robed figure bends at the waist, and the sculpt's skirt is a stiff tube: stooped over a
## book, the back comes away from it and the body seems to stand in a cup. A soft fold of
## the same cloth, hung from the torso and tucked into the skirt, closes the gap.
static func _waist(ctx: Dictionary) -> void:
	var cls: String = ctx["cls"]
	var g := _girth(ctx, "waist")
	if g.size() < 5 or not _garb.has(cls):
		return
	var rx := (float(g[1]) - float(g[0])) * 0.5
	var rz := (float(g[3]) - float(g[2])) * 0.5
	var cx := (float(g[1]) + float(g[0])) * 0.5
	var cz := (float(g[3]) + float(g[2])) * 0.5
	var y: float = g[4]
	var rings := [
		[y - 0.05, rx * 0.9, rz * 0.9, cx, cz],
		[y - 0.012, rx * 0.99, rz * 1.0, cx, cz],
		[y + 0.02, rx * 0.98, rz * 0.99, cx, cz],
		[y + 0.06, rx * 0.9, rz * 0.9, cx, cz],
	]
	GothicForms.loft(_h(ctx, "torso"), Transform3D.IDENTITY, rings, _garb[cls], 18, 2.0)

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
	var ctx := {"cls": cls, "j": j, "fit": fit, "h": {}, "gear": gear, "promoted": promoted}
	ctx["cap"] = _cap(ctx)
	var fams := Defs.class_gear(cls)
	GothicForms.soft = true   # round, smooth pieces to match the sculpt
	_head(ctx, String(fams.get("head", "")), tier_of(gear, "head"))
	_body(ctx, String(fams.get("body", "")), tier_of(gear, "body"))
	if fams.has("extra"):
		_extra(ctx, String(fams["extra"]), tier_of(gear, "extra"))
	if promoted:
		_promo(ctx)
	if cls in ["mage", "cleric", "monk", "shaman"]:
		_waist(ctx)
	_face(ctx)
	GothicForms.soft = false
	var out: Dictionary = ctx["h"]
	return out

## Classes whose whole face is behind a helm, and those whose mouth is behind a beard, a mask
## or a helm's cheek plates.
const FACELESS := ["knight"]
const MOUTHLESS := ["thief", "pirate", "mage", "cavalier", "pegasus_knight", "wyvern_rider"]
## How each class holds its brows, in degrees: above zero the inner ends come down (stern),
## below it they lift (open, kind).
const BROW_TILT := {"fighter": 10.0, "brigand": 17.0, "myrmidon": 8.0, "pirate": 13.0, "archer": 5.0, "thief": 11.0,
	"dancer": 0.0, "mage": 4.0, "cleric": -2.0, "monk": 0.0, "shaman": 11.0, "cavalier": 8.0, "pegasus_knight": 3.0,
	"wyvern_rider": 13.0, "troubadour": -2.0}
## Classes with an open, friendly look: brows sit higher and the mouth turns up.
const WARM := ["dancer", "cleric", "monk", "troubadour"]

## Whether _face draws this class's features (then the sculpt's own are hidden, see HeroMeshes).
static func has_face(cls: String) -> bool:
	return not (cls in FACELESS) and (_data(cls).get("face", {}) as Dictionary).has("eye_l")

static func _rgb(a: Variant, fallback: Color) -> Color:
	if a is Array and (a as Array).size() >= 3:
		var arr: Array = a
		return Color(float(arr[0]), float(arr[1]), float(arr[2]))
	return fallback

static func _feature(n: MeshInstance3D) -> void:
	n.set_meta("no_outline", true)     # the ink line is wider than an eye
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Eyes, lids, brows and a mouth, drawn clean over the sculpt's own, which are slivers that
## break into specks at the size the game shows a head. Placed from the sculpt (tools/fit_faces.py).
static func _face(ctx: Dictionary) -> void:
	var cls: String = ctx["cls"]
	if not has_face(cls):
		return
	var f: Dictionary = (ctx["fit"] as Dictionary)["face"]
	var h := _h(ctx, "head")
	var ipd: float = f["ipd"]
	var skin := _rgb(f.get("skin_color"), Color("c49070"))
	skin = Color(pow(skin.r, HeroMeshes.LIFT), pow(skin.g, HeroMeshes.LIFT), pow(skin.b, HeroMeshes.LIFT))
	var brow_c := _rgb(f.get("brow_color"), Color("2a1a10")).darkened(0.25)
	var iris_c := _rgb(f.get("iris_color"), Color("4a3420"))
	var white := _cloth(Color("f1ece2"), 0.6)
	var iris := _cloth(iris_c.lightened(0.12), 0.4)
	var dark := _cloth(Color("120c0a"), 0.5)
	var glint := HeroModels.glow(Color("ffffff"), 0.9)
	var lid := _cloth(skin.darkened(0.62).lerp(brow_c, 0.5), 0.8)
	var brow := _cloth(brow_c, 0.9)
	var tilt := tan(deg_to_rad(float(BROW_TILT.get(cls, 0.0))))
	var warm := cls in WARM
	var hollow := _cloth(skin.darkened(0.55), 0.9)
	for side: String in ["l", "r"]:
		var e: Array = f["eye_" + side]
		var out := 1.0 if side == "l" else -1.0     # which way is away from the nose
		var c := Vector3(float(e[0]), float(e[1]), float(e[2]))
		# Behind the eye, inside the head: the socket shows this and not daylight round the eye.
		_feature(HeroModels.blob(h, c + Vector3(0, 0, -0.006), Vector3(ipd * 0.34, ipd * 0.24, 0.004), hollow))
		_feature(HeroModels.blob(h, c + Vector3(0, -ipd * 0.01, 0.0004), Vector3(ipd * 0.26, ipd * 0.145, 0.003), white))
		var look := c + Vector3(-out * ipd * 0.02, ipd * 0.0, 0.0022)
		_feature(HeroModels.blob(h, look, Vector3(ipd * 0.12, ipd * 0.13, 0.0024), iris))
		_feature(HeroModels.blob(h, look + Vector3(0, 0, 0.0014), Vector3(ipd * 0.06, ipd * 0.066, 0.0018), dark))
		_feature(HeroModels.blob(h, look + Vector3(out * ipd * 0.045, ipd * 0.05, 0.0028), Vector3.ONE * ipd * 0.028, glint))
		# The upper lid: a dark line over the eye, dipping to the outer corner.
		var la := c + Vector3(-out * ipd * 0.27, ipd * 0.15, 0.003)
		var lb := c + Vector3(out * ipd * 0.3, ipd * 0.118, 0.0018)
		_feature(_leaf(h, la, lb, ipd * 0.028, 0.0018, Vector3(0, 0, 1), lid))
		# The brow, on the ridge over the eye; higher on an open face.
		var by := maxf(float(f.get("brow_y", c.y + ipd * 0.36)), c.y + ipd * 0.34) + (ipd * 0.06 if warm else 0.0)
		var inner := Vector3(c.x - out * ipd * 0.27, by - tilt * ipd * 0.25, c.z + ipd * 0.13)
		var outer := Vector3(c.x + out * ipd * 0.36, by + tilt * ipd * 0.25 - ipd * 0.05, c.z + ipd * 0.03)
		_feature(_leaf(h, inner, outer, ipd * 0.06, 0.003, Vector3(0, 0.3, 1).normalized(), brow))
	if f.has("nostril"):
		# A soft shadow under the nose, over the sculpt's nostrils, which are pinholes.
		var nn: Array = f["nostril"]
		var np := Vector3(float(nn[0]), float(nn[1]), float(nn[2]) + 0.0006)
		_feature(HeroModels.blob(h, np, Vector3(ipd * 0.17, ipd * 0.035, 0.0016), _cloth(skin.darkened(0.3), 0.9)))
	if cls in MOUTHLESS:
		return
	var m: Array = f["mouth"]
	var mc := Vector3(float(m[0]), float(m[1]), float(m[2]) + 0.0015)
	# Inside the head behind the lips, so the sculpt's parted mouth shows dark and not daylight.
	_feature(HeroModels.blob(h, mc + Vector3(0, 0, -0.007), Vector3(ipd * 0.52, ipd * 0.1, 0.004), _cloth(Color("3a1614"), 0.9)))
	# The line of the mouth in two halves, so the corners can turn up or down.
	var turn := ipd * (0.05 if warm else (-0.035 if tilt > 0.16 else 0.0))
	var w := clampf(float(f.get("mouth_w", ipd * 0.36)), ipd * 0.3, ipd * 0.46)
	var line := _cloth(skin.darkened(0.55).lerp(Color("5a1e1c"), 0.5), 0.8)
	for sx: float in [-1.0, 1.0]:
		_feature(_leaf(h, mc + Vector3(0, 0.0, -0.0012), mc + Vector3(sx * w, turn, -0.004), ipd * 0.038, 0.002, Vector3(0, 0, 1), line))
	_feature(HeroModels.blob(h, mc + Vector3(0, -ipd * 0.085, -0.001), Vector3(ipd * 0.2, ipd * 0.05, 0.0024), _cloth(skin.lerp(Color("9a4a40"), 0.4), 0.7)))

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

## Cloth or fur over the shoulders: a yoke from the neck to the shoulder points. It stays
## inside the sculpt's own cape; reaching out past the arms made the chest a lampshade.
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

## What makes a rider's round helm that rider's: on the Pegasus Knight (whose sculpt has its
## own comb) a brow band, a nasal and cheek plates; on the Wyvern Rider a ridge of
## spines, a beaked nasal and jaw plates like a dragon's. Worn at every tier, in that
## tier's metal, gold-edged from Silver.
static func _rider_helm(ctx: Dictionary, ti: int) -> void:
	var cls: String = ctx["cls"]
	var cap: Dictionary = ctx["cap"]
	var h := _h(ctx, "head")
	var steel := _plate(ti)
	var trim := _gold() if ti >= 2 else _plate(maxi(ti - 1, 0))
	var x: float = cap["x"]
	var rx: float = cap["rx"]
	var rz: float = cap["rz"]
	var zc: float = cap["zc"]
	var top: float = cap["top"]
	var brow: float = cap["brow"]
	var front := zc + rz
	# Nasal bar down from the brow, and a plate over each cheek.
	var beak := cls == "wyvern_rider"
	_leaf(h, Vector3(x, brow + 0.012, front + 0.002), Vector3(x, brow - (0.05 if beak else 0.04), front + (0.012 if beak else 0.004)), 0.007 if beak else 0.006, 0.005, Vector3(0, 0, 1), trim)
	for side: float in [-1.0, 1.0]:
		var a := Vector3(x + side * (rx + 0.001), brow + 0.004, zc + rz * 0.35)
		var b := a + Vector3(-side * 0.004, -0.05, rz * (0.5 if beak else 0.3))
		_leaf(h, a, b, 0.017, 0.005, Vector3(side, 0, 0.3), steel)
	_band(h, Vector3(x, brow + 0.004, zc), rx + 0.002, rz + 0.002, 0.005, trim)
	if beak:
		# Spines down the ridge of the skull, tallest at the crown.
		for k in 5:
			var t := k / 4.0
			var ang := deg_to_rad(lerpf(-38.0, 78.0, t))
			var base := Vector3(x, brow + (top - brow - 0.006) * cos(ang), zc - rz * 0.95 * sin(ang))
			var dir := Vector3(0, cos(ang) + 0.25, -sin(ang) - 0.35).normalized()
			_spike(h, base, dir, 0.034 * (0.65 + 0.55 * sin(t * PI)), 0.008, trim)

## The sculpted skullcaps are bare domes. These make them helms at every tier: a riveted brow
## band, hinged cheek plates and a lobster-tail neck guard, in the metal of the tier.
const CAP_HELMS := ["fighter", "brigand"]

static func _helm_fittings(ctx: Dictionary, ti: int) -> void:
	var cap: Dictionary = ctx["cap"]
	var h := _h(ctx, "head")
	var steel := _plate(ti)
	var trim: Material = _gold() if ti >= 2 else steel
	var x: float = cap["x"]
	var y: float = cap["brow"]
	var zc: float = cap["zc"]
	var rx: float = float(cap["rx"]) + 0.003
	var rz: float = float(cap["rz"]) + 0.003
	_band(h, Vector3(x, y, zc), rx, rz, 0.0065, trim)
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		HeroModels.blob(h, Vector3(x + sin(a) * (rx + 0.004), y, zc + cos(a) * (rz + 0.004)), Vector3(0.0045, 0.0045, 0.0045), trim)
	for sx: float in [-1.0, 1.0]:
		# Cheek plates, hung from the band beside the face.
		var top := Vector3(x + sx * rx, y - 0.002, zc + rz * 0.3)
		_leaf(h, top, top + Vector3(sx * -0.004, -0.05, 0.012), 0.021, 0.0035, Vector3(sx, 0, 0), steel)
		HeroModels.blob(h, top + Vector3(sx * 0.003, -0.006, 0), Vector3(0.005, 0.005, 0.005), trim)
	# The neck guard: three lames, each lower and wider than the last.
	for k in 3:
		var back := Vector3(x, y - 0.004 - 0.015 * k, zc - rz - 0.003 * k)
		_leaf(h, back + Vector3(-rx * (0.62 + 0.1 * k), 0, rz * 0.3), back + Vector3(rx * (0.62 + 0.1 * k), 0, rz * 0.3), 0.011, 0.0035, Vector3(0, -0.35, -1), steel)

static func _head(ctx: Dictionary, fam: String, ti: int) -> void:
	if fam == "helm" and String(ctx["cls"]) in ["pegasus_knight", "wyvern_rider"]:
		_rider_helm(ctx, ti)
	if fam == "helm" and String(ctx["cls"]) in CAP_HELMS:
		_helm_fittings(ctx, ti)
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
			if not ctx["promoted"]:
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
			if not ctx["promoted"]:
				_crest(h, cap, 0.05 if hi else 0.03, red)
			if hi:
				_band(h, crown, crx, crz, 0.007, gold)
		"brigand":
			_horns(h, cap, (0.1 if hi else 0.075) * (1.45 if ctx["promoted"] else 1.0), _cloth(IVORY, 0.5), gold if hi else null)
			if hi:
				_band(h, crown, crx, crz, 0.007, gold)
		"myrmidon":
			_band(h, brow, rx, rz, 0.007, gold if hi else red)
			_tails(h, cap, 0.2 if hi else 0.12, red)
			if hi:
				HeroModels.blob(h, Vector3(cap["x"], cap["brow"], float(cap["z1"]) + 0.004), Vector3(0.009, 0.009, 0.006), HeroModels.glow(gem, 1.6))
				_feather(h, cap, -1.0, 0.09, white, 0.8)
		"pirate":
			if hi and not ctx["promoted"]:
				_tricorn(h, cap, gold, red)
			else:
				_tails(h, cap, 0.13, red)
				GothicHeroes._ring(h, Vector3(float(cap["x"]) - rx, float(cap["brow"]) - 0.045, float(cap["zc"])), Vector3(0, 0, 1), 0.012, 0.003, gold)
		"archer":
			if ctx["promoted"]:
				return   # the Sniper's hat carries its own feather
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
			_mantle(ctx, _cloth(Color("ece6da") if hi else Color("7a6248"), 0.95), 0.05 if hi else 0.04, -0.024 if hi else -0.03)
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
			if ctx["promoted"]:
				c = {"mage": Color("1f8a8a"), "cleric": WHITE, "troubadour": WHITE, "monk": Color("e6a030"), "shaman": Color("1c1c22")}[cls]
			if legend:
				c = c.lerp(gem, 0.5)
			_mantle(ctx, _cloth(c, 0.85), 0.045 if hi else 0.035, -0.028 if hi else -0.034, gold if hi else (_cloth(house, 0.7) if cls in ["cleric", "troubadour"] else null))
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
			# The board's facing, from its two ends front to back: the fitted normal averages a
			# curved face and its rim, and points nowhere useful.
			var run := _v(face["front"]) - _v(face["back"])
			var n := Vector3(-run.z, 0.0, run.x).normalized()
			if n.x * c.x < 0.0:
				n = -n   # outward, away from the body
			c += n * 0.014   # onto the swell of the face
			var up := Vector3.UP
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
				# Gold studs at the corners.
				for sx: float in [-0.7, 0.7]:
					for sy: float in [0.72, -0.1]:
						HeroModels.blob(h, c + side * hx * sx + up * hy * sy, Vector3(0.009, 0.009, 0.006), gold)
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
	# Shaped to the skull: broad across the brow, drawn in down the nose, with a boss at each eye.
	var fw: float = float(m["face_w"])
	var mid := a.lerp(b, 0.42)
	_leaf(h, a - along * 0.012, mid, fw * 0.5, 0.007, face, plate)
	_leaf(h, a.lerp(b, 0.25), b, fw * 0.3, 0.006, face, plate)
	var across := along.cross(face).normalized()
	for sx: float in [-1.0, 1.0]:
		HeroModels.blob(h, a + across * sx * fw * 0.46 - face * 0.008, Vector3(0.012, 0.012, 0.009), plate)
	if hi:
		_leaf(h, a + face * 0.004, b + face * 0.004, 0.006, 0.006, face, gold)
		HeroModels.blob(h, a.lerp(b, 0.22) + face * 0.008, Vector3(0.014, 0.014, 0.014), gold)
		_plume(h, poll + Vector3(0, 0.0, -0.01), 0.1, _cloth(house, 0.7), _cloth(WHITE, 0.7))
	# Peytral: a plate wrapped round the front of the chest.
	var chest := _v(m["chest"])
	var cw: float = m["chest_w"]
	var rows: Array = []
	# Rounded like a breastplate: fullest at the middle, tucked in at both edges, and cut
	# higher at the sides than at the point of the chest.
	for step in 5:
		var t := step / 4.0
		var swell := sin(t * PI)
		var row := PackedVector3Array()
		for k in 13:
			var ang := deg_to_rad(-100.0 + 200.0 * k / 12.0)
			var side := absf(sin(ang))
			var y := chest.y + lerpf(-0.07 + 0.035 * side, 0.07, t)
			row.append(Vector3(sin(ang) * (cw + 0.004 + 0.01 * swell), y, chest.z - 0.06 + cos(ang) * (0.064 + 0.014 * swell)))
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
		for step in 5:
			var t := step / 4.0
			var swell := sin(t * PI)
			var z := rump.z + lerpf(-0.07, 0.07, t)
			var row := PackedVector3Array()
			for k in 13:
				var ang := deg_to_rad(-80.0 + 160.0 * k / 12.0)
				row.append(Vector3(sin(ang) * (rw + 0.004 + 0.008 * swell), rump.y - 0.085 + cos(ang) * (0.088 + 0.009 * swell), z))
			crows.append(row)
		GothicForms.shell(h, crows, plate)
		HeroModels.blob(h, rump + Vector3(0, 0.014, 0), Vector3(0.018, 0.012, 0.018), gold)

# ---------------------------------------------------------------- promotion

## A promoted hero looks like the new rank, and no two ranks alike: the livery comes from
## PROMO_DYE, the pieces from here.
static func _promo(ctx: Dictionary) -> void:
	var cls: String = ctx["cls"]
	var j: Dictionary = ctx["j"]
	var cap: Dictionary = ctx["cap"]
	var head := _h(ctx, "head")
	var torso := _h(ctx, "torso")
	var gold := _gold()
	var neck: Vector3 = j["neck"]
	var sl: Vector3 = j["shoulder_l"]
	var sr: Vector3 = j["shoulder_r"]
	var shy := (sl.y + sr.y) * 0.5
	var half := (absf(sl.x) + absf(sr.x)) * 0.5
	var back := _back(ctx)
	var top := Vector3(cap["x"], float(cap["top"]) - 0.008, float(cap["zc"]) - 0.004)
	var crown := Vector3(cap["x"], cap["crown"], cap["czc"])
	var crx: float = float(cap["crx"]) + 0.002
	var crz: float = float(cap["crz"]) + 0.002
	var white := _cloth(WHITE, 0.7)
	match cls:
		"knight":
			# General: a crowned helm, great winged pauldrons and a skirt of plates.
			var dark := HeroModels.metal(Color("3a4258"), 0.55)
			_shoulders(ctx, "lr", dark, 1.5, 4, gold)
			for side: float in [-1.0, 1.0]:
				var sh := (sl if side < 0.0 else sr) + Vector3(side * 0.03, 0.03, 0)
				_leaf(torso, sh, sh + Vector3(side * 0.035, 0.085, -0.01), 0.04, 0.006, Vector3(side, 0.3, 0), dark)
				_leaf(torso, sh + Vector3(side * 0.005, 0, 0), sh + Vector3(side * 0.042, 0.092, -0.01), 0.008, 0.007, Vector3(side, 0.3, 0), gold)
			_spikes(head, crown + Vector3(0, 0.004, 0), crx, crz, 8, 0.05, gold)
			_band(head, crown, crx, crz, 0.008, gold)
			_tassets(ctx, dark, gold)
		"cavalier":
			# Paladin: a sun crest across the helm, gold shoulders, a horned gold chamfron.
			_fan(head, top + Vector3(0, -0.004, 0), 0.085, 9, gold)
			_band(head, crown, crx, crz, 0.007, gold)
			_shoulders(ctx, "lr", gold, 1.15, 3, gold)
			_brow_horn(ctx, 0.07, gold, true)
		"fighter":
			# Warrior: bronze armour, a tall crest, spiked shoulders, and the bow the rank brings on the back.
			_mohawk(head, cap, 0.085, _cloth(Color("c8281e"), 0.7), 0.016)
			var bronze := HeroModels.metal(Color("c08238"), 0.5)
			_shoulders(ctx, "lr", bronze, 1.25, 3, gold)
			for side: float in [-1.0, 1.0]:
				var sh := (sl if side < 0.0 else sr) + Vector3(side * 0.045, 0.03, 0)
				_spike(torso, sh, Vector3(side, 0.55, 0).normalized(), 0.06, 0.012, bronze)
			_back_bow(ctx, back)
		"myrmidon":
			# Swordmaster: a long coat, a high tail of hair, a second blade across the back.
			_coat(ctx, _cloth(Color("ebe5d6"), 0.8), _cloth(Color("8a1a1a"), 0.75), 0.2)
			var knot := Vector3(cap["x"], float(cap["top"]) - 0.01, float(cap["z0"]) + 0.01)
			HeroModels.blob(head, knot, Vector3(0.016, 0.016, 0.016), _cloth(Color("8a1a1a"), 0.7))
			_ribbon(head, _curve(knot, knot + Vector3(0, 0.03, -0.1), knot + Vector3(0, -0.2, -0.13), 7), 0.02, Vector3(0, 0.3, -1), _cloth(Color("1a120c"), 0.6), 0.35)
			_back_blade(ctx, back, 1.0, HeroModels.metal(Color("1c1a22"), 0.4), gold, 0.36)
		"archer":
			# Sniper: a ranger's hat with a long feather and a full war quiver.
			_ranger_hat(head, cap, _cloth(Color("2c3c56"), 0.85), gold, white)
			_war_quiver(ctx, back)
		"mage":
			# Sage: three lights circle the shoulders and a moon rides the hat.
			var cols := [Color("58e0ff"), Color("ffd060"), Color("b080ff")]
			for k in 3:
				var ang := deg_to_rad(40.0 + 120.0 * k)
				var at := Vector3(sin(ang) * 0.2, shy + 0.07 + 0.04 * k, neck.z + cos(ang) * 0.2)
				HeroModels.blob(torso, at, Vector3(0.024, 0.024, 0.024), HeroModels.glow(cols[k], 0.9))
				GothicHeroes._ring(torso, at, Vector3(0.3, 1, 0.2).normalized(), 0.034, 0.003, gold)
			var felt := _part(ctx, "head", "hat-felt")
			var tip := _v(felt["top"]) if not felt.is_empty() else top + Vector3(0, 0.1, 0)
			_moon(head, tip + Vector3(0, 0.035, 0), 0.032, HeroModels.glow(Color("ffe9a0"), 1.2))
			_stole(ctx, _cloth(Color("1f8a8a"), 0.75), gold, 0.03)
		"monk":
			# Lightbringer: a blazing sun behind the head and heavy beads of gold.
			var sun := HeroModels.glow(Color("ffc840"), 1.3)
			var c := Vector3(cap["x"], float(cap["brow"]) + 0.015, float(cap["z0"]) - 0.02)
			_rays(head, c, 0.075, 0.17, 12, sun)
			GothicHeroes._ring(head, c, Vector3(0, 0, 1), 0.085, 0.008, sun)
			_beads(ctx, 12, 0.014, gold)
		"shaman":
			# Druid: a stag's full antlers, a ruff of raven feathers, a green witch-light.
			_antlers(head, cap, 0.15, _cloth(Color("e8e0cc"), 0.55))
			_ruff(ctx, 13, 0.11, _cloth(Color("15151c"), 0.7), _cloth(Color("2a4a3a"), 0.7))
			HeroModels.blob(torso, Vector3(0, neck.y - 0.05, neck.z + 0.085), Vector3(0.02, 0.024, 0.014), HeroModels.glow(Color("6aff8a"), 2.2))
		"cleric":
			# Bishop: a tall mitre with lappets and a long stole of office.
			_mitre(head, cap, 0.145, _cloth(Color("f4efe2"), 0.7), gold, _cloth(Color("6a2a8a"), 0.75))
			_stole(ctx, _cloth(Color("6a2a8a"), 0.75), gold, 0.034)
			HeroModels.blob(torso, Vector3(0, neck.y - 0.075, neck.z + 0.09), Vector3(0.008, 0.03, 0.006), HeroModels.glow(Color("ffd060"), 1.4))
			HeroModels.blob(torso, Vector3(0, neck.y - 0.068, neck.z + 0.09), Vector3(0.02, 0.008, 0.006), HeroModels.glow(Color("ffd060"), 1.4))
		"troubadour":
			# Valkyrie: a swan-winged helm, a gold breast and shoulders, a plumed mount.
			var hx := float(cap["rx"]) + 0.002
			for side: float in [-1.0, 1.0]:
				var at := Vector3(float(cap["x"]) + side * hx, float(cap["brow"]) + 0.01, float(cap["zc"]) - 0.004)
				for k in 4:
					var ang := deg_to_rad(8.0 + 20.0 * k)
					var dir := Vector3(side * 0.45, cos(ang), -sin(ang)).normalized()
					var l := 0.15 * (1.0 - 0.17 * k)
					_leaf(head, at, at + dir * l, l * 0.2, 0.005, Vector3(side, 0, 0), white)
			_band(head, crown, crx, crz, 0.007, gold)
			_shoulders(ctx, "lr", gold, 0.95, 2, gold)
			_gorget(ctx, gold)
			_brow_horn(ctx, 0.0, gold, true)
		"thief":
			# Assassin: a mask, a long red scarf flying behind, twin blades crossed on the back.
			var red := _cloth(Color("b01a1a"), 0.75)
			HeroModels.blob(head, Vector3(cap["x"], float(cap["brow"]) - 0.05, float(cap["z1"]) - 0.02), Vector3(float(cap["rx"]) * 0.82, 0.03, 0.03), _cloth(Color("101014"), 0.8))
			_scarf(ctx, red, 0.016, 0.004)
			for side: float in [-1.0, 1.0]:
				var a := Vector3(side * 0.02, neck.y - 0.005, neck.z - 0.045)
				_ribbon(torso, _curve(a, a + Vector3(side * 0.06, 0.02, -0.16), a + Vector3(side * 0.11, -0.2, -0.3), 7), 0.026, Vector3(0, 1, -0.2), red, 0.5)
			_back_blade(ctx, back, 1.0, HeroModels.metal(Color("2a2a32"), 0.5), gold, 0.3)
			_back_blade(ctx, back, -1.0, HeroModels.metal(Color("2a2a32"), 0.5), gold, 0.3)
		"pegasus_knight":
			# Sky Knight: great gold wings on the helm, a sky plume, a horned chamfron.
			_wings(head, cap, 0.14, gold)
			_plume(head, top, 0.15, _cloth(Color("3a8ad8"), 0.7), white)
			_band(head, crown, crx, crz, 0.007, gold)
			_shoulders(ctx, "lr", gold, 0.95, 2, gold)
			_brow_horn(ctx, 0.13, gold, false)
		"wyvern_rider":
			# Dragoon: a dragon-crested helm and spines; the wyvern grows a crown of horns.
			var black := HeroModels.metal(Color("1c1a20"), 0.5)
			for side: float in [-1.0, 1.0]:
				var b0 := Vector3(float(cap["x"]) + side * float(cap["rx"]) * 0.7, float(cap["top"]) - 0.03, float(cap["zc"]) - 0.01)
				var b1 := b0 + Vector3(side * 0.05, 0.05, -0.07)
				HeroModels.tube(head, b0, b1, 0.016, 0.011, black)
				HeroModels.tube(head, b1, b1 + Vector3(side * 0.015, 0.02, -0.09), 0.011, 0.001, gold)
			_mohawk(head, cap, 0.05, _cloth(Color("c8281e"), 0.7), 0.012)
			for k in 4:
				var p := Vector3(0, lerpf(shy + 0.01, shy - 0.16, k / 3.0), back - 0.004)
				_spike(torso, p, Vector3(0, 0.45, -1).normalized(), 0.06 - k * 0.008, 0.012, gold)
			_shoulders(ctx, "lr", black, 1.25, 3, gold)
			_beast_crown(ctx, gold)
		"pirate":
			# Berserker: a wild red crest, chains crossed over the chest, a spiked shoulder.
			_mohawk(head, cap, 0.1, _cloth(Color("d83018"), 0.7), 0.02)
			_chains(ctx, HeroModels.metal(Color("8a8e98"), 0.5))
			_shoulders(ctx, "l", _plate(1), 1.3, 3, null)
			for k in 3:
				var sh := sl + Vector3(-0.04, 0.03, (k - 1) * 0.03)
				_spike(torso, sh, Vector3(-1, 0.8, (k - 1) * 0.3).normalized(), 0.055, 0.011, _plate(2))
		"brigand":
			# Marauder: a tattered war banner on the back and trophies at the belt.
			_banner(ctx, back)
			_trophies(ctx)

## The z just behind the back: behind the collar, and behind any cape the sculpt wears.
static func _back(ctx: Dictionary) -> float:
	var j: Dictionary = ctx["j"]
	var neck: Vector3 = j["neck"]
	var z := neck.z - 0.075
	var g := _girth(ctx, "collar")
	if g.size() >= 4:
		z = minf(z, float(g[2]) - 0.012)
	var fit: Dictionary = ctx["fit"]
	if fit.has("cape"):
		z = minf(z, _v((fit["cape"] as Array)[0]).z * 0.6 + z * 0.4 - 0.01)
	return z

static func _spike(h: Node3D, base: Vector3, dir: Vector3, length: float, r: float, look: Material) -> void:
	HeroModels.tube(h, base, base + dir * length, r, r * 0.08, look)

## Points standing round a band, like a crown.
static func _spikes(h: Node3D, at: Vector3, rx: float, rz: float, n: int, tall: float, look: Material) -> void:
	for k in n:
		var a := TAU * k / n
		var p := at + Vector3(sin(a) * rx, 0, cos(a) * rz)
		_spike(h, p, Vector3(sin(a) * 0.25, 1, cos(a) * 0.25).normalized(), tall * (1.25 if k % 2 == 0 else 0.85), 0.0085, look)

## A fan of blades standing across the top of a helm, ear to ear.
static func _fan(h: Node3D, at: Vector3, r: float, n: int, look: Material) -> void:
	for k in n:
		var a := deg_to_rad(-78.0 + 156.0 * k / (n - 1))
		var dir := Vector3(sin(a), cos(a), 0)
		_leaf(h, at + dir * 0.012, at + dir * r * (1.0 if k % 2 == 0 else 0.8), r * 0.16, 0.004, Vector3(0, 0, 1), look)
	HeroModels.blob(h, at + Vector3(0, 0.014, 0.004), Vector3(0.02, 0.02, 0.008), look)

## A tall strip of hair or horsehair from the brow over to the nape.
static func _mohawk(h: Node3D, cap: Dictionary, tall: float, look: Material, wide: float) -> void:
	var n := 7
	for k in n:
		var t := float(k) / (n - 1)
		var a := deg_to_rad(-55.0 + 125.0 * t)                   # from over the brow to behind the crown
		var rz: float = cap["rz"]
		var base := Vector3(cap["x"], float(cap["top"]) - 0.02 - (1.0 - cos(a)) * 0.03, float(cap["zc"]) - sin(a) * rz * 0.9)
		var dir := Vector3(0, cos(a * 0.6), -sin(a * 0.6)).normalized()
		_leaf(h, base, base + dir * tall * (0.75 + 0.25 * sin(t * PI)), tall * 0.24, wide * 0.5, Vector3(1, 0, 0), look)

## Rays round a centre, in the plane behind a head.
static func _rays(h: Node3D, c: Vector3, r0: float, r1: float, n: int, look: Material) -> void:
	for k in n:
		var a := TAU * k / n
		var dir := Vector3(sin(a), cos(a), 0)
		var l := r1 if k % 2 == 0 else lerpf(r0, r1, 0.55)
		_leaf(h, c + dir * r0, c + dir * l, 0.011, 0.004, Vector3(0, 0, 1), look)

## A crescent, horns up.
static func _moon(h: Node3D, c: Vector3, r: float, look: Material) -> void:
	var n := 7
	var prev := Vector3.ZERO
	for k in n + 1:
		var a := deg_to_rad(125.0 + 290.0 * k / n)
		var p := c + Vector3(sin(a) * r, cos(a) * r, 0)
		if k > 0:
			HeroModels.limb(h, prev, p, r * lerpf(0.1, 0.3, sin(PI * (k - 0.5) / n)), look)
		prev = p

## Branching antlers.
static func _antlers(h: Node3D, cap: Dictionary, size: float, look: Material) -> void:
	for side: float in [-1.0, 1.0]:
		var b0 := Vector3(float(cap["x"]) + side * float(cap["rx"]) * 0.6, float(cap["top"]) - 0.02, float(cap["zc"]) - 0.005)
		var b1 := b0 + Vector3(side * size * 0.45, size * 0.45, -size * 0.1)
		var b2 := b1 + Vector3(side * size * 0.2, size * 0.5, size * 0.1)
		HeroModels.tube(h, b0, b1, size * 0.085, size * 0.065, look)
		HeroModels.tube(h, b1, b2, size * 0.065, size * 0.02, look)
		_spike(h, b0.lerp(b1, 0.55), Vector3(side * 0.2, 0.7, 0.7).normalized(), size * 0.38, size * 0.05, look)
		_spike(h, b1, Vector3(side * 0.9, 0.45, 0.1).normalized(), size * 0.4, size * 0.05, look)
		_spike(h, b1.lerp(b2, 0.5), Vector3(-side * 0.3, 0.9, -0.3).normalized(), size * 0.34, size * 0.045, look)

## A bishop's mitre: two tall leaves front and back, a band, a cross, lappets down the back.
static func _mitre(h: Node3D, cap: Dictionary, tall: float, look: Material, trim: Material, lining: Material) -> void:
	var rx: float = float(cap["crx"]) * 1.2 + 0.006
	var rz: float = float(cap["crz"]) + 0.006
	var c := Vector3(cap["x"], float(cap["crown"]) + 0.004, cap["czc"])
	for face: float in [-1.0, 1.0]:
		var rows: Array = []
		for i in 4:
			var t := i / 3.0
			var w := rx * (1.0 - t * t)
			var row := PackedVector3Array()
			for k in 5:
				var u := (k - 2) / 2.0
				row.append(c + Vector3(u * w, t * tall, face * (rz * (1.0 - 0.45 * t)) * (1.0 - 0.35 * u * u)))
			rows.append(row)
		GothicForms.shell(h, rows, look)
		HeroModels.limb(h, c + Vector3(0, 0.012, face * rz), c + Vector3(0, tall * 0.95, face * rz * 0.57), 0.006, trim)
	HeroModels.blob(h, c + Vector3(0, tall * 0.45, 0), Vector3(rx * 0.55, tall * 0.42, rz * 0.5), lining)
	_band(h, c + Vector3(0, 0.006, 0), rx, rz, 0.009, trim)
	HeroModels.limb(h, c + Vector3(-0.022, tall * 0.5, rz * 0.8), c + Vector3(0.022, tall * 0.5, rz * 0.8), 0.005, trim)
	for side: float in [-1.0, 1.0]:
		var a := c + Vector3(side * 0.018, 0.0, -rz)
		_ribbon(h, _curve(a, a + Vector3(side * 0.01, -0.06, -0.04), a + Vector3(side * 0.02, -0.17, -0.03)), 0.014, Vector3(0, 0.2, -1), look, 1.0)

## A wide-brimmed hat pinned up on one side, with a long feather.
static func _ranger_hat(h: Node3D, cap: Dictionary, felt: Material, braid: Material, feather: Material) -> void:
	var rx: float = cap["rx"]
	var rz: float = cap["rz"]
	var c := Vector3(cap["x"], float(cap["top"]) - 0.014, cap["zc"])
	HeroModels.blob(h, c + Vector3(0, -0.002, 0.004), Vector3(rx * 2.0, 0.008, rz * 1.9), felt)
	HeroModels.blob(h, c + Vector3(0, 0.016, 0), Vector3(rx * 1.02, 0.04, rz * 1.02), felt)
	_band(h, c + Vector3(0, 0.006, 0), rx * 1.03, rz * 1.03, 0.006, braid)
	_leaf(h, c + Vector3(-rx * 1.1, 0.0, rz * 1.2), c + Vector3(-rx * 1.1, 0.0, -rz * 1.2), 0.034, 0.006, Vector3(-1, 0.25, 0), felt)
	_leaf(h, c + Vector3(-rx * 1.0, 0.02, 0.0), c + Vector3(-rx * 1.5, 0.15, -rz * 2.2), 0.024, 0.005, Vector3(-1, 0.4, 0), feather)

## A skirt of plates hanging from the waist.
static func _tassets(ctx: Dictionary, look: Material, edge: Material) -> void:
	var g := _girth(ctx, "waist")
	if g.size() < 5:
		return
	var h := _h(ctx, "hips")
	var rx := minf((float(g[1]) - float(g[0])) * 0.5, 0.14) + 0.012
	var rz := minf((float(g[3]) - float(g[2])) * 0.5, 0.12) + 0.012
	var zc := (float(g[2]) + float(g[3])) * 0.5
	var y: float = g[4]
	GothicForms.loft(h, Transform3D.IDENTITY, [[y - 0.115, rx * 1.3, rz * 1.3, 0.0, zc], [y - 0.05, rx * 1.16, rz * 1.16, 0.0, zc], [y + 0.01, rx, rz, 0.0, zc]], look, 10, 2.6)
	GothicForms.loft(h, Transform3D.IDENTITY, [[y - 0.125, rx * 1.33, rz * 1.33, 0.0, zc], [y - 0.108, rx * 1.31, rz * 1.31, 0.0, zc]], edge, 10, 2.6)

## A long coat from the waist to the shins, open at the front, with a coloured edge.
static func _coat(ctx: Dictionary, look: Material, edge: Material, hem: float) -> void:
	var g := _girth(ctx, "waist")
	if g.size() < 5:
		return
	var h := _h(ctx, "hips")
	var rx := minf((float(g[1]) - float(g[0])) * 0.5, 0.13) + 0.012
	var rz := minf((float(g[3]) - float(g[2])) * 0.5, 0.11) + 0.012
	var zc := (float(g[2]) + float(g[3])) * 0.5
	var rows: Array = []
	var steps := 5
	var cols := 11
	for i in steps:
		var t := float(i) / (steps - 1)
		var y := lerpf(float(g[4]) + 0.01, hem, t)
		var row := PackedVector3Array()
		for k in cols:
			var a := deg_to_rad(50.0 + 260.0 * k / (cols - 1))    # open across the front
			var fold := 0.012 * t * (1.0 if k % 2 == 0 else -1.0)
			var grow := 1.0 + t * 0.55
			row.append(Vector3(sin(a) * (rx * grow + fold), y, zc + cos(a) * (rz * grow + fold) - t * 0.03))
		rows.append(row)
	GothicForms.shell(h, rows, look)
	var last: PackedVector3Array = rows[steps - 1]
	for k in cols - 1:
		HeroModels.limb(h, last[k], last[k + 1], 0.008, edge)
	for i in steps - 1:
		HeroModels.limb(h, (rows[i] as PackedVector3Array)[0], (rows[i + 1] as PackedVector3Array)[0], 0.007, edge)
		HeroModels.limb(h, (rows[i] as PackedVector3Array)[cols - 1], (rows[i + 1] as PackedVector3Array)[cols - 1], 0.007, edge)

## A stole: two long bands from the shoulders down the front, fringed in gold.
static func _stole(ctx: Dictionary, look: Material, edge: Material, half: float) -> void:
	var j: Dictionary = ctx["j"]
	var neck: Vector3 = j["neck"]
	var h := _h(ctx, "torso")
	var hem := _girth(ctx, "hem")
	var low := neck.y - 0.36
	for side: float in [-1.0, 1.0]:
		var pts: Array = []
		for i in 7:
			var t := i / 6.0
			var y := lerpf(neck.y + 0.01, low, t)
			pts.append(Vector3(side * lerpf(0.05, 0.04, t), y, _front(ctx, y) + 0.01))
		_ribbon(h, pts, half * 0.5, Vector3(0, 0, 1), look, 1.0)
		var end: Vector3 = pts[6]
		HeroModels.limb(h, end + Vector3(-half * 0.5, 0, 0.002), end + Vector3(half * 0.5, 0, 0.002), 0.007, edge)
	if hem.is_empty():
		return

## The z of the front of the trunk at height y, from the measured cross-sections.
static func _front(ctx: Dictionary, y: float) -> float:
	var levels: Array = []
	for name: String in ["hem", "waist", "chest", "collar"]:
		var g := _girth(ctx, name)
		if g.size() >= 5:
			levels.append(Vector2(float(g[4]), float(g[3])))
	if levels.is_empty():
		var j: Dictionary = ctx["j"]
		return (j["neck"] as Vector3).z + 0.08
	if y >= (levels[-1] as Vector2).x:
		return (levels[-1] as Vector2).y
	if y <= (levels[0] as Vector2).x:
		return (levels[0] as Vector2).y
	for i in levels.size() - 1:
		var a: Vector2 = levels[i]
		var b: Vector2 = levels[i + 1]
		if y <= b.x:
			return maxf(a.y, b.y) if absf(b.x - a.x) < 0.001 else maxf(lerpf(a.y, b.y, (y - a.x) / (b.x - a.x)), minf(a.y, b.y))
	return (levels[-1] as Vector2).y

## Heavy beads round the neck.
static func _beads(ctx: Dictionary, n: int, r: float, look: Material) -> void:
	var j: Dictionary = ctx["j"]
	var neck: Vector3 = j["neck"]
	var h := _h(ctx, "torso")
	for k in n:
		var a := TAU * k / n
		var fwd := cos(a)
		var y := neck.y - 0.02 - (fwd + 1.0) * 0.035
		var p := Vector3(sin(a) * 0.075, y, neck.z + fwd * 0.07)
		if fwd > 0.0:
			p.z = maxf(p.z, _front(ctx, y) + r * 0.6)
		HeroModels.blob(h, p, Vector3(r, r, r), look)

## A ruff of feathers standing out round the shoulders.
static func _ruff(ctx: Dictionary, n: int, length: float, look: Material, tip: Material) -> void:
	var j: Dictionary = ctx["j"]
	var neck: Vector3 = j["neck"]
	var sl: Vector3 = j["shoulder_l"]
	var sr: Vector3 = j["shoulder_r"]
	var half := (absf(sl.x) + absf(sr.x)) * 0.5
	var h := _h(ctx, "torso")
	for k in n:
		var a := deg_to_rad(50.0 + 260.0 * k / (n - 1))           # round the back, open at the chest
		var out := Vector3(sin(a), 0, cos(a))
		var base := Vector3(out.x * half * 0.75, sl.y + 0.03, neck.z + out.z * 0.07)
		var end := base + (out + Vector3(0, -0.35, 0)).normalized() * length * (1.0 if k % 2 == 0 else 0.8)
		_leaf(h, base, end, length * 0.2, 0.005, Vector3.UP, look if k % 2 == 0 else tip)

## Chains crossed over the chest and back.
static func _chains(ctx: Dictionary, look: Material) -> void:
	var j: Dictionary = ctx["j"]
	var sl: Vector3 = j["shoulder_l"]
	var sr: Vector3 = j["shoulder_r"]
	var h := _h(ctx, "torso")
	var w := _girth(ctx, "waist")
	if w.size() < 5:
		return
	var back := _back(ctx)
	for side: float in [-1.0, 1.0]:
		var top := (sl if side < 0.0 else sr) * Vector3(0.75, 1, 1) + Vector3(0, 0.025, 0)
		var low_x := -side * minf(absf(float(w[0])), absf(float(w[1]))) * 0.85
		for face: float in [-1.0, 1.0]:
			var prev := top
			for i in range(1, 8):
				var t := i / 7.0
				var y := lerpf(top.y, float(w[4]) + 0.01, t)
				var bow := sin(t * PI) * 0.012
				var z := (_front(ctx, y) + 0.01 + bow) if face > 0.0 else (lerpf(back + 0.012, float(w[2]) - 0.008, t) - bow)
				var p := Vector3(lerpf(top.x, low_x, t), y, z)
				HeroModels.limb(h, prev, p, 0.0085, look)
				HeroModels.blob(h, p, Vector3(0.012, 0.012, 0.012), look)
				prev = p

## A sheathed blade slung across the back, hilt over the given shoulder.
static func _back_blade(ctx: Dictionary, back: float, side: float, sheath: Material, trim: Material, length := 0.5) -> void:
	var j: Dictionary = ctx["j"]
	var sh: Vector3 = j["shoulder_r"] if side > 0.0 else j["shoulder_l"]
	var h := _h(ctx, "torso")
	var hilt := Vector3(sh.x * 0.95, sh.y + 0.1, back - 0.012)
	var dir := Vector3(-side * 0.55, -1, 0).normalized()
	var guard := hilt + dir * 0.09
	HeroModels.limb(h, hilt, guard, 0.0085, _cloth(Color("3a2418"), 0.7))
	HeroModels.blob(h, hilt, Vector3(0.013, 0.013, 0.013), trim)
	HeroModels.limb(h, guard + Vector3(-0.03, 0, 0), guard + Vector3(0.03, 0, 0), 0.007, trim)
	_leaf(h, guard, guard + dir * length, 0.016, 0.007, Vector3(0, 0, -1), sheath)
	HeroModels.blob(h, guard + dir * length, Vector3(0.012, 0.016, 0.009), trim)

## A bow and a quiver of arrows on the back.
static func _back_bow(ctx: Dictionary, back: float) -> void:
	var j: Dictionary = ctx["j"]
	var sl: Vector3 = j["shoulder_l"]
	var sr: Vector3 = j["shoulder_r"]
	var h := _h(ctx, "torso")
	var wood := _cloth(Color("5a3a1e"), 0.6)
	var c := Vector3(0, (sl.y + sr.y) * 0.5 - 0.09, back - 0.02)
	var axis := Vector3(0.5, 1, 0).normalized()
	var across := Vector3(1, -0.5, 0).normalized()
	var prev := Vector3.ZERO
	for i in 9:
		var t := (i - 4) / 4.0
		var p := c + axis * t * 0.3 - across * (1.0 - t * t) * 0.07 + Vector3(0, 0, -0.004)
		if i > 0:
			HeroModels.limb(h, prev, p, 0.009 * (1.0 - 0.45 * absf(t)), wood)
		prev = p
	HeroModels.limb(h, c + axis * 0.3, c - axis * 0.3, 0.002, _cloth(Color("e8e0cc"), 0.6))
	# The quiver crosses the bow, fletchings over the other shoulder.
	var q0 := Vector3(sl.x * 0.9, sl.y + 0.05, back - 0.03)
	var qdir := Vector3(0.5, -1, 0).normalized()
	HeroModels.tube(h, q0, q0 + qdir * 0.26, 0.03, 0.024, _cloth(Color("3a2418"), 0.75))
	for k in 4:
		var a := q0 + Vector3((k - 1.5) * 0.012, 0, (k % 2) * 0.012 - 0.006)
		HeroModels.limb(h, a, a - qdir * 0.07, 0.003, wood)
		_leaf(h, a - qdir * 0.05, a - qdir * 0.1, 0.008, 0.002, Vector3(0, 0, 1), _cloth(Color("c8281e"), 0.6))

## A big quiver across the back, bristling with red-fletched arrows over the shoulder.
static func _war_quiver(ctx: Dictionary, back: float) -> void:
	var j: Dictionary = ctx["j"]
	var sr: Vector3 = j["shoulder_r"]
	var h := _h(ctx, "torso")
	var q0 := Vector3(sr.x * 1.0, sr.y + 0.06, back - 0.035)
	var qdir := Vector3(-0.5, -1, 0).normalized()
	HeroModels.tube(h, q0, q0 + qdir * 0.3, 0.036, 0.028, _cloth(Color("4a2c18"), 0.75))
	GothicHeroes._ring(h, q0 + qdir * 0.01, qdir, 0.037, 0.005, _gold())
	GothicHeroes._ring(h, q0 + qdir * 0.2, qdir, 0.033, 0.005, _gold())
	for k in 7:
		var a := q0 + Vector3(sin(k * 2.4) * 0.018, 0, cos(k * 2.4) * 0.018)
		var tip := a - qdir * (0.09 + 0.012 * (k % 3))
		HeroModels.limb(h, a, tip, 0.003, _cloth(Color("d8ccaa"), 0.6))
		_leaf(h, tip + qdir * 0.045, tip, 0.01, 0.002, Vector3(0, 0, 1) if k % 2 == 0 else Vector3(1, 0, 0), _cloth(Color("c8281e"), 0.6))

## A war banner on a pole strapped to the back: tattered black, with a skull.
static func _banner(ctx: Dictionary, back: float) -> void:
	var j: Dictionary = ctx["j"]
	var neck: Vector3 = j["neck"]
	var h := _h(ctx, "torso")
	var foot := Vector3(0.03, neck.y - 0.28, back - 0.02)
	var tip := Vector3(0.03, neck.y + 0.5, back - 0.06)
	HeroModels.limb(h, foot, tip, 0.01, _cloth(Color("3a2418"), 0.7))
	_spike(h, tip, Vector3.UP, 0.06, 0.014, _plate(1))
	var bar := tip + Vector3(0, -0.02, 0)
	HeroModels.limb(h, bar + Vector3(-0.115, 0, 0), bar + Vector3(0.115, 0, 0), 0.007, _cloth(Color("3a2418"), 0.7))
	var rows: Array = []
	var drops := [0.26, 0.2, 0.28, 0.22, 0.3, 0.21, 0.27]
	for i in 4:
		var t := i / 3.0
		var row := PackedVector3Array()
		for k in 7:
			var x := (k - 3) / 3.0 * 0.11
			row.append(bar + Vector3(x, -0.006 - t * float(drops[k]), -0.004 + sin(k * 1.7 + t * 2.0) * 0.012 * t))
		rows.append(row)
	GothicForms.shell(h, rows, _cloth(Color("17151a"), 0.9))
	for face: float in [-1.0, 1.0]:
		var c := bar + Vector3(0, -0.1, -0.004 + face * 0.012)
		var bone := _cloth(Color("ece6da"), 0.6)
		HeroModels.blob(h, c, Vector3(0.036, 0.034, 0.006), bone)
		HeroModels.blob(h, c + Vector3(0, -0.032, 0), Vector3(0.022, 0.016, 0.006), bone)
		for sx: float in [-1.0, 1.0]:
			HeroModels.blob(h, c + Vector3(sx * 0.014, 0.002, face * 0.004), Vector3(0.009, 0.011, 0.004), _cloth(Color("17151a"), 0.9))

## Skulls hung at the belt.
static func _trophies(ctx: Dictionary) -> void:
	var g := _girth(ctx, "waist")
	if g.size() < 5:
		return
	var h := _h(ctx, "hips")
	var bone := _cloth(Color("e6dfcc"), 0.6)
	var dark := _cloth(Color("17151a"), 0.9)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * (float(g[1]) - float(g[0])) * 0.36, float(g[4]) - 0.05, float(g[3]) + 0.012)
		HeroModels.blob(h, at, Vector3(0.026, 0.026, 0.024), bone)
		HeroModels.blob(h, at + Vector3(0, -0.02, 0.006), Vector3(0.016, 0.012, 0.014), bone)
		for sx: float in [-1.0, 1.0]:
			HeroModels.blob(h, at + Vector3(sx * 0.01, 0.002, 0.02), Vector3(0.007, 0.008, 0.005), dark)

## Gold on the mount's face: a chamfron, with a horn `horn` long (0 for none) and, for a
## charger, a plume at the poll.
static func _brow_horn(ctx: Dictionary, horn: float, look: Material, plume: bool) -> void:
	var m: Dictionary = (ctx["fit"] as Dictionary).get("mount", {})
	if m.is_empty():
		return
	var h := _h(ctx, "mount")
	var eye := _v(m["eye"])
	var nose := _v(m["nose"])
	var along := (nose - eye).normalized()
	var face := Vector3(0, along.z, -along.y).normalized()
	if face.y < 0.0:
		face = -face
	var ridge: float = m["ridge"]
	var a := eye - along * 0.055 + face * (ridge + 0.012)
	var b := nose - along * 0.03 + face * (ridge * 0.55 + 0.012)
	_leaf(h, a, b, float(m["face_w"]) * 0.9, 0.009, face, look)
	if horn > 0.0:
		_spike(h, a.lerp(b, 0.12), (face * 1.0 - along * 0.25).normalized(), horn, 0.014, look)
	if plume:
		_plume(h, _v(m["poll"]) + Vector3(0, 0.0, -0.01), 0.13, _cloth(WHITE, 0.7), _cloth(Color("e0c070"), 0.7))

## A crown of horns on the wyvern's head and spines down its neck.
static func _beast_crown(ctx: Dictionary, look: Material) -> void:
	var m: Dictionary = (ctx["fit"] as Dictionary).get("mount", {})
	if m.is_empty():
		return
	var h := _h(ctx, "mount")
	var eye := _v(m["eye"])
	var nose := _v(m["nose"])
	var poll := _v(m["poll"])
	var along := (nose - eye).normalized()
	var fw: float = m["face_w"]
	for side: float in [-1.0, 1.0]:
		for k in 2:
			var base := eye - along * (0.03 + 0.04 * k) + Vector3(side * fw * (0.9 - 0.2 * k), 0.02, 0)
			_spike(h, base, (Vector3(side * (0.7 - 0.3 * k), 0.75, 0) - along * 0.9).normalized(), 0.13 - 0.03 * k, 0.016, look)
	_spike(h, nose - along * 0.05 + Vector3(0, float(m["ridge"]) * 0.6, 0), (Vector3.UP - along * 0.2).normalized(), 0.05, 0.012, look)
	for k in 3:
		_spike(h, poll.lerp(_v(m["chest"]) + Vector3(0, 0.12, -0.08), 0.2 + 0.25 * k) + Vector3(0, 0.02, -0.02), Vector3(0, 0.8, -0.6).normalized(), 0.06, 0.014, look)
