class_name GothicGarb
## PROTOTYPE, part of the gothic look (see GothicHeroes): detail for the lightly armoured
## classes (Fighter, Brigand, Pirate, Archer, Thief, Dancer, Myrmidon) and for hoods,
## helms and extra pieces. Each class keeps its classic silhouette and tier reads; this
## adds the straps, studs, bracers, buckles, lacing, trinkets and wear on top.

const BRONZE := Color("c8822e")

static func _ctx(item: String) -> Dictionary:
	return GothicHeroes._ctx(item)

static func _leather() -> StandardMaterial3D:
	return HeroModels.cloth(HeroModels.LEATHER, 0.65)

static func _leather_dk() -> StandardMaterial3D:
	return HeroModels.cloth(HeroModels.LEATHER_DARK, 0.65)

static func _stud(ti: int) -> StandardMaterial3D:
	return HeroModels.metal(Color("8a8890"), 0.45) if ti == 0 else (HeroModels.metal(Color("c8d0dc"), 0.7) if ti == 1 else HeroModels.metal(HeroModels.GOLD, 0.8))

# ---------------------------------------------------------------- body

## Draws the classic garb, then the gothic detail over it. Returns true (drawn).
static func garb(r: Node3D, j: Dictionary, item: String, cls: String) -> bool:
	var c := _ctx(item)
	var ti: int = c["ti"]
	var legend: bool = c["legend"]
	var house: Color = c["house"]
	HeroModels._garb(r, j, item, c["t"], cls, legend, house)
	var s: float = j["s"]
	var w: float = j["w"]
	var sw := sqrt(w)
	var chest: Vector3 = j["chest"]
	var waist: Vector3 = j["waist"]
	var pelvis: Vector3 = j["pelvis"]
	var neck: Vector3 = j["neck"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var stud := _stud(ti)
	var lth := _leather()
	var lth_dk := _leather_dk()
	var front := chest + fwd * 0.058 * s * sw
	# Bracers on both forearms, laced, studded from Steel up.
	for side: float in [-1.0, 1.0]:
		var el: Vector3 = j["elbow_l" if side < 0 else "elbow_r"]
		var hd: Vector3 = j["hand_l" if side < 0 else "hand_r"]
		if cls == "dancer":
			for k in 1 + ti:   # bangles
				HeroModels.tube(r, el.lerp(hd, 0.72 + 0.06 * k), el.lerp(hd, 0.75 + 0.06 * k), 0.026 * s * sw, 0.026 * s * sw, HeroModels.metal(HeroModels.GOLD, 0.85))
			continue
		HeroModels.tube(r, el.lerp(hd, 0.35), el.lerp(hd, 0.85), 0.026 * s * sw, 0.03 * s * sw, lth if cls != "thief" else lth_dk)
		for k in 2:
			HeroModels.tube(r, el.lerp(hd, 0.45 + 0.3 * k), el.lerp(hd, 0.48 + 0.3 * k), 0.031 * s * sw, 0.031 * s * sw, lth_dk)
		if ti >= 1:
			for k in 3:
				var p := el.lerp(hd, 0.5 + 0.13 * k)
				HeroModels.blob(r, p + Vector3(side * 0.024 * s * sw, 0.008 * s, 0), Vector3(0.0045, 0.0045, 0.0045) * s, stud)
	# Boots: a folded cuff below the knee and a buckled strap at the ankle.
	if j.has("knee_l"):
		for side: float in [-1.0, 1.0]:
			var kn: Vector3 = j["knee_l" if side < 0 else "knee_r"]
			var ft: Vector3 = j["foot_l" if side < 0 else "foot_r"]
			if cls == "dancer":
				HeroModels.tube(r, ft + Vector3(0, 0.035 * s, 0), ft + Vector3(0, 0.042 * s, 0), 0.03 * s, 0.03 * s, HeroModels.metal(HeroModels.GOLD, 0.85))   # anklet
				continue
			var cuff := kn.lerp(ft, 0.32)
			HeroModels.tube(r, cuff, cuff + Vector3(0, 0.03 * s, 0.004 * s), 0.036 * s * sw, 0.04 * s * sw, lth_dk)
			var ank := ft + Vector3(0, 0.04 * s, 0)
			HeroModels.tube(r, ank, ank + Vector3(0, 0.008 * s, 0), 0.033 * s * sw, 0.033 * s * sw, lth)
			HeroModels.blob(r, ank + Vector3(side * 0.03 * s * sw, 0.004 * s, 0.01 * s), Vector3(0.006, 0.006, 0.004) * s, stud)
	# A broad belt with a buckle and a pouch (the Dancer gets a coin girdle instead).
	var belt := waist - up * 0.03 * s
	if cls == "dancer":
		var coin := HeroModels.metal(HeroModels.GOLD, 0.85)
		for i in 13:
			var a := deg_to_rad(-110 + i * 18.0)
			var p := pelvis + up * 0.01 * s + Vector3(sin(a) * 0.075 * s, 0, cos(a) * 0.07 * s)
			HeroModels.limb(r, p, p - up * 0.018 * s, 0.0015 * s, coin)
			HeroModels.blob(r, p - up * 0.024 * s, Vector3(0.007, 0.007, 0.002) * s, coin, Vector3(0, rad_to_deg(a), 0))
		HeroModels.blob(r, waist + fwd * 0.06 * s + up * 0.01 * s, Vector3(0.007, 0.007, 0.004) * s, HeroModels.glow(Color("7fe0ff"), 1.2))
	else:
		HeroModels.tube(r, belt - up * 0.012 * s, belt + up * 0.008 * s, 0.07 * s * w, 0.069 * s * w, lth_dk)
		GothicHeroes.slab(r, belt + fwd * 0.07 * s * w, Vector3(0.022, 0.022, 0.005) * s, stud)
		var pouch := belt + Vector3(0.06 * s * w, -0.03 * s, 0.04 * s)
		HeroModels.blob(r, pouch, Vector3(0.017, 0.022, 0.013) * s, lth)
		HeroModels.blob(r, pouch + up * 0.015 * s, Vector3(0.018, 0.008, 0.014) * s, lth_dk)
	match cls:
		"fighter":
			# Studded vest: rows of studs; a mail skirt from Steel up; a skull-less wolf-tooth
			# necklace for the old hands.
			for row in 3:
				GothicHeroes.rivets(r, GothicHeroes.arc(chest + up * (0.03 - 0.03 * row) * s, 0.082 * s * w, 0.058 * s * sw, -60, 60, 6), 0.005 * s, stud)
			if ti >= 1:
				HeroModels.tube(r, pelvis - up * 0.02 * s, pelvis - up * (0.1 + 0.02 * ti) * s, 0.066 * s * w, 0.074 * s * w, GothicHeroes.mail(Color("6e6e78")))
		"brigand":
			# Teeth on a cord, rough-wrapped forearms, and a tattered loincloth.
			for i in 7:
				var a := deg_to_rad(-60 + i * 20.0)
				var p := neck - up * 0.035 * s + Vector3(sin(a) * 0.05 * s, -absf(sin(a)) * 0.01 * s, cos(a) * 0.05 * s)
				HeroModels.tube(r, p, p - up * 0.018 * s, 0.004 * s, 0.0, HeroModels.cloth(Color("efe4c8"), 0.5), 6)
			for k in 3:
				GothicHeroes.slab(r, pelvis + fwd * 0.07 * s * w - up * (0.1 + 0.015 * (k % 2)) * s + Vector3((k - 1) * 0.02 * s, 0, 0), Vector3(0.018, 0.06 + 0.02 * (k % 2), 0.004) * s, HeroModels.cloth(house if ti >= 1 else Color("7a5a3a"), 0.9), Vector3(0, 0, (k - 1) * 6.0))
		"pirate":
			# A bandolier across the chest with buckles, a gold hoop and a row of buttons.
			var bstart: Vector3 = j["shoulder_r"] + fwd * 0.04 * s
			var bend := waist + Vector3(-0.07 * s * w, -0.04 * s, 0.05 * s)
			HeroModels.limb(r, bstart, bend, 0.011 * s, lth_dk)
			for k in 3:
				HeroModels.blob(r, bstart.lerp(bend, 0.25 + 0.25 * k) + fwd * 0.008 * s, Vector3(0.008, 0.006, 0.004) * s, HeroModels.metal(HeroModels.GOLD, 0.8))
			GothicHeroes._ring(r, j["head"] + Vector3(0.048 * s, -0.025 * s, 0), Vector3(1, 0, 0), 0.008 * s, 0.0015 * s, HeroModels.metal(HeroModels.GOLD, 0.85))
		"archer":
			# Laced front, a strap for the quiver, a leaf brooch.
			for k in 4:
				var y := (0.04 - 0.025 * k) * s
				for side: float in [-1.0, 1.0]:
					HeroModels.limb(r, front + up * y + Vector3(side * 0.012 * s, 0, 0), front + up * (y - 0.02 * s) + Vector3(-side * 0.012 * s, 0, 0), 0.0018 * s, lth_dk)
			HeroModels.limb(r, j["shoulder_r"] + fwd * 0.03 * s + up * 0.01 * s, waist + Vector3(-0.07 * s * w, -0.02 * s, 0.04 * s), 0.008 * s, lth)
			HeroModels.blob(r, j["shoulder_r"] + fwd * 0.045 * s, Vector3(0.012, 0.008, 0.004) * s, HeroModels.metal(BRONZE, 0.7) if ti < 2 else HeroModels.metal(HeroModels.GOLD, 0.8), Vector3(0, 0, 40))
		"thief":
			# Crossed straps with sheathed knives, more pouches, a tattered hem.
			for side: float in [-1.0, 1.0]:
				var a0: Vector3 = j["shoulder_l" if side < 0 else "shoulder_r"] + fwd * 0.04 * s
				var a1 := waist + Vector3(-side * 0.06 * s * w, -0.03 * s, 0.05 * s)
				HeroModels.limb(r, a0, a1, 0.008 * s, lth_dk)
				var kn := a0.lerp(a1, 0.35) + fwd * 0.01 * s
				HeroModels.tube(r, kn, kn + (a1 - a0).normalized() * 0.06 * s, 0.007 * s, 0.005 * s, lth)
				HeroModels.limb(r, kn, kn - (a1 - a0).normalized() * 0.025 * s, 0.004 * s, stud)
			for k in 2:
				HeroModels.blob(r, belt + Vector3((-0.06 + 0.03 * k) * s, -0.03 * s, 0.05 * s), Vector3(0.014, 0.018, 0.011) * s, lth_dk)
			for k in 5:
				var a := deg_to_rad(120 + k * 30.0)
				var p := pelvis - up * (0.12 + 0.02 * ti) * s + Vector3(sin(a) * 0.08 * s * w, 0, cos(a) * 0.08 * s)
				HeroModels.tube(r, p, p - up * (0.03 + 0.015 * (k % 2)) * s, 0.012 * s, 0.002 * s, HeroModels.cloth(Color("2a2838"), 0.9), 6)
		"myrmidon":
			# Lacquered bands across the chest, and the sash knotted with long tails.
			for k in 3:
				var y := chest - up * (0.01 + 0.025 * k) * s
				HeroModels.tube(r, y, y - up * 0.012 * s, 0.081 * s * w, 0.08 * s * w, HeroModels.cloth(house if ti >= 1 else Color("8a6a4a"), 0.35))
				GothicHeroes.rivets(r, GothicHeroes.arc(y - up * 0.006 * s, 0.081 * s * w, 0.081 * s * w, -50, 50, 4), 0.004 * s, stud)
			var knot := waist + Vector3(-0.05 * s * w, -0.035 * s, 0.05 * s)
			HeroModels.blob(r, knot, Vector3(0.016, 0.014, 0.01) * s, HeroModels.cloth(house, 0.8))
			for k in 2:
				HeroModels.limb(r, knot, knot + Vector3((-0.02 + 0.015 * k) * s, -0.1 * s, 0.01 * s), 0.008 * s, HeroModels.cloth(house, 0.8))
	return true

# ---------------------------------------------------------------- hoods and helms

## A gothic hood: a deep cowl with a brim over the brow, the face in shadow, and a point
## trailing behind (stretched tall for Shamans).
static func hood(r: Node3D, j: Dictionary, m: Material, height := 1.0) -> void:
	var s: float = j["s"]
	var head: Vector3 = j["head"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	HeroModels.blob(r, head + up * 0.008 * s - fwd * 0.016 * s, Vector3(0.06, 0.066, 0.062) * s, m)
	HeroModels.blob(r, head + up * 0.04 * s + fwd * 0.02 * s, Vector3(0.05, 0.024, 0.04) * s, m, Vector3(-20, 0, 0))
	for side: float in [-1.0, 1.0]:
		HeroModels.blob(r, head + fwd * 0.018 * s - up * 0.008 * s + Vector3(side * 0.046 * s, 0, 0), Vector3(0.015, 0.05, 0.033) * s, m)
	var shade := HeroModels.cloth(Color("120e14"), 0.9)
	HeroModels.blob(r, head - fwd * 0.004 * s + up * 0.008 * s, Vector3(0.056, 0.064, 0.05) * s, shade)
	var tail_a := head - fwd * 0.068 * s + up * 0.012 * s
	HeroModels.tube(r, tail_a, tail_a - fwd * (0.035 + 0.02 * height) * s - up * (0.06 + 0.04 * height) * s, 0.03 * s, 0.003 * s, m, 12)
	HeroModels.blob(r, j["neck"] - up * 0.015 * s, Vector3(0.078, 0.034, 0.064) * s, m)
	# Stitched seam over the crown.
	HeroModels.limb(r, head + up * 0.06 * s + fwd * 0.03 * s, head + up * 0.05 * s - fwd * 0.06 * s, 0.002 * s, shade)

## Detail added after the classic head piece for the classes it draws itself.
static func head_after(r: Node3D, j: Dictionary, item: String, cls: String) -> void:
	if GothicHeroes.PLATE_STYLE.has(cls) or cls in ["mage", "shaman", "monk", "cleric"]:
		return
	var c := _ctx(item)
	var ti: int = c["ti"]
	var s: float = j["s"]
	var head: Vector3 = j["head"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	var stud := _stud(ti)
	match cls:
		"fighter":
			if ti >= 1:
				# A riveted brow band and a nasal bar.
				HeroModels.tube(r, head + up * 0.012 * s, head + up * 0.02 * s, 0.056 * s, 0.056 * s, HeroModels.metal(Color("8a8890"), 0.5))
				GothicHeroes.rivets(r, GothicHeroes.arc(head + up * 0.016 * s, 0.057 * s, 0.057 * s, -150, 150, 10), 0.0035 * s, stud)
				HeroModels.limb(r, head + fwd * 0.056 * s + up * 0.015 * s, head + fwd * 0.058 * s - up * 0.02 * s, 0.005 * s, HeroModels.metal(Color("8a8890"), 0.5))
		"brigand":
			# Rivets round the helm and a fur trim at the brow.
			GothicHeroes.rivets(r, GothicHeroes.arc(head + up * 0.012 * s, 0.056 * s, 0.056 * s, -150, 150, 10), 0.0038 * s, stud)
			HeroModels.tube(r, head + up * 0.0 * s, head + up * 0.012 * s, 0.06 * s, 0.058 * s, HeroModels.cloth(Color("6a5038") if ti < 2 else Color("c8c0b0"), 0.95))
		"pirate":
			if ti >= 2:
				# A curled plume on the tricorn.
				var p0 := head + up * 0.07 * s + Vector3(0.04 * s, 0, -0.01 * s)
				HeroModels.tube(r, p0, p0 + Vector3(0.04 * s, 0.05 * s, -0.06 * s), 0.012 * s, 0.003 * s, HeroModels.cloth(Color("f2ead8"), 0.8), 10)
				HeroModels.tube(r, p0, p0 + Vector3(0.05 * s, 0.035 * s, -0.07 * s), 0.009 * s, 0.002 * s, HeroModels.cloth(c["house"], 0.8), 10)
		"dancer", "troubadour":
			if ti >= 1:
				# Little chains of beads hanging from the circlet.
				for i in 5:
					var a := deg_to_rad(-60 + i * 30.0)
					var p := head + up * 0.03 * s + Vector3(sin(a) * 0.052 * s, 0, cos(a) * 0.052 * s)
					HeroModels.limb(r, p, p - up * 0.02 * s, 0.0012 * s, HeroModels.metal(HeroModels.GOLD, 0.85))
					HeroModels.blob(r, p - up * 0.022 * s, Vector3(0.004, 0.005, 0.003) * s, HeroModels.glow(Color("ff7aa8") if ti == 1 else Color("7fe0ff"), 0.9))
		"archer", "thief":
			if ti >= 1:
				# A clasp at the throat.
				HeroModels.blob(r, j["neck"] + fwd * 0.05 * s - up * 0.01 * s, Vector3(0.01, 0.01, 0.006) * s, HeroModels.metal(BRONZE, 0.7) if ti == 1 else HeroModels.metal(HeroModels.GOLD, 0.8))
		"myrmidon":
			GothicHeroes.rivets(r, GothicHeroes.arc(head + up * 0.024 * s, 0.052 * s, 0.052 * s, -40, 40, 3), 0.004 * s, stud)

## Detail added after the classic extra pieces (quivers, scarves).
static func extra_after(r: Node3D, j: Dictionary, item: String, cls: String) -> void:
	var fam: String = Defs.GEAR.get(item, {}).get("family", "")
	var c := _ctx(item)
	var ti: int = c["ti"]
	var s: float = j["s"]
	var fwd: Vector3 = j["fwd"]
	var up: Vector3 = j["up"]
	match fam:
		"quiver":
			# Bands, a stitched seam and a strap buckle on the quiver.
			var back: Vector3 = j["chest"] - fwd * 0.07 * s + Vector3(-0.03 * s, 0.01 * s, 0)
			var tip := back + up * 0.16 * s + Vector3(0.04 * s, 0, -0.02 * s)
			var b0 := back - up * 0.06 * s
			for k in 3:
				var p := b0.lerp(tip, 0.1 + 0.35 * k)
				HeroModels.tube(r, p, p + (tip - b0).normalized() * 0.008 * s, 0.031 * s, 0.031 * s, _leather_dk())
			HeroModels.limb(r, b0 + fwd * 0.03 * s, tip + fwd * 0.03 * s, 0.002 * s, _stud(ti))
		"scarves":
			# Coins sewn on the scarf ends.
			for side: float in [-1.0, 1.0]:
				var hd: Vector3 = j["hand_l" if side < 0 else "hand_r"]
				var length := (0.12 + 0.1 * ti) * s
				var b := hd + Vector3(side * 0.06 * s, -length, -0.04 * s)
				for k in 2 + ti:
					HeroModels.blob(r, hd.lerp(b, 0.3 + 0.2 * k) + Vector3(side * 0.012 * s, 0, 0.006 * s), Vector3(0.005, 0.005, 0.002) * s, HeroModels.metal(HeroModels.GOLD, 0.85))

# ---------------------------------------------------------------- weapons

## A wrapped grip and a pommel behind the hand, and a dark fuller down the blade.
static func sword_detail(r: Node3D, hand: Vector3, dir: Vector3, p0: Vector3, p2: Vector3, s: float, t: String, guard: Material) -> void:
	var wrap := _leather_dk()
	for k in 3:
		HeroModels.tube(r, hand - dir * (0.006 + 0.012 * k) * s, hand - dir * (0.012 + 0.012 * k) * s, 0.008 * s, 0.008 * s, wrap, 8)
	HeroModels.blob(r, hand - dir * 0.045 * s, Vector3(0.011, 0.011, 0.011) * s, guard)
	HeroModels.limb(r, p0.lerp(p2, 0.08), p0.lerp(p2, 0.75), 0.0025 * s, HeroModels.metal(Color("3a3c44"), 0.4))
	if t == "silver":
		HeroModels.blob(r, hand - dir * 0.045 * s, Vector3(0.006, 0.006, 0.006) * s, HeroModels.glow(Color("ff4a5a"), 1.4))

## Leather wraps on the haft, rivets on the head and a top spike.
static func axe_detail(r: Node3D, hand: Vector3, dir: Vector3, butt: Vector3, top: Vector3, side: Vector3, bw: float, s: float, t: String, head_m: Material) -> void:
	for k in 4:
		var p := butt.lerp(top, 0.1 + 0.06 * k)
		HeroModels.tube(r, p, p + dir * 0.012 * s, 0.013 * s, 0.013 * s, _leather_dk(), 8)
	HeroModels.tube(r, top, top + dir * 0.05 * s, 0.01 * s, 0.0, head_m, 8)
	HeroModels.tube(r, top - dir * 0.07 * s, top - dir * 0.03 * s, 0.015 * s, 0.015 * s, head_m, 8)   # socket
	var stud := _stud(0 if t == "iron" else (1 if t == "steel" else 2))
	for k in 2:
		HeroModels.blob(r, top - dir * (0.04 + 0.02 * k) * s + side * bw * 0.5 + side.cross(dir).normalized() * 0.01 * s, Vector3(0.004, 0.004, 0.004) * s, stud)
	HeroModels.limb(r, butt, butt - dir * 0.04 * s, 0.003 * s, _leather())   # wrist thong

## A wrapped grip and horn nocks.
static func bow_detail(r: Node3D, hl: Vector3, top: Vector3, bot: Vector3, s: float, t: String) -> void:
	for k in 3:
		HeroModels.tube(r, hl + Vector3(0, (-0.03 + 0.02 * k) * s, -0.02), hl + Vector3(0, (-0.022 + 0.02 * k) * s, -0.02), 0.012 * s, 0.012 * s, _leather_dk(), 8)
	for p: Vector3 in [top, bot]:
		HeroModels.blob(r, p, Vector3(0.008, 0.012, 0.008) * s, HeroModels.cloth(Color("efe4c8"), 0.45))
