class_name MapGen
## Lays out an act's map so that it reads like a place rather than a scatter.
##
## The Fort Commons sit in the middle. Around them a near ring of four regions and a far ring of
## five, each one kind of country (Defs.BIOMES) with a name of its own. A river may cross the
## map. The Tithe Road runs from the kingdom's edge through the fort to the act's stronghold,
## cart tracks tie in every village and every region's landmark, and where a road meets water
## or rock it becomes a ford or a pass, so every region can be reached on foot.
##
## Lairs then go where their tenants would live (see habitat): wolves in deep forest away from
## the roads, poachers at the forest's edge near a village, the Order's dead beside graveyards
## and ruins on the Tithe Road, goblins by old mines and in the foothills, outlaws in cover
## beside a road. The further from the fort, the higher a lair's level.

const INNER := 4      # regions in the near ring; the rest of an act's list form the far ring

## Ground and regions for (seed, act), kept so that tests and reloads don't lay the same map twice.
static var _cache: Dictionary = {}

# ---------------------------------------------------------------- ground and regions

## Fills in the world's terrain, its region map and its list of regions. No roads yet: those
## need the villages and the stronghold placed first (see carve_roads).
static func build(w: World) -> void:
	var key := [w.seed_value, w.act, World.W, World.H]
	if not _cache.has(key):
		if _cache.size() >= 8:
			_cache.erase(_cache.keys()[0])
		_cache[key] = _layout(w.seed_value, w.act)
	var c: Dictionary = _cache[key]
	var ground: PackedByteArray = c["terrain"]
	var reg: PackedByteArray = c["region"]
	var list: Array = c["regions"]
	w.terrain = ground.duplicate()
	w.region = reg.duplicate()
	w.regions = list.duplicate(true)

static func _layout(seed_v: int, act: int) -> Dictionary:
	var mw := World.W
	var mh := World.H
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed_v, act, "layout"])
	var plan: Dictionary = Defs.ACT_MAPS[clampi(act, 1, Defs.ACT_MAPS.size()) - 1]
	var fort := Vector2(mw / 2.0, mh / 2.0)
	var biomes: Array = (plan["biomes"] as Array).duplicate()
	for i in range(biomes.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp: String = biomes[i]
		biomes[i] = biomes[j]
		biomes[j] = tmp
	# The stronghold's own sort of country has to lie in the far ring, where the stronghold goes.
	var want: String = plan.get("hold", "")
	if not biomes.slice(INNER).has(want) and biomes.has(want):
		var from := biomes.find(want)
		var to := r.randi_range(INNER, biomes.size() - 1)
		biomes[from] = biomes[to]
		biomes[to] = want
	var regions: Array = [{"id": 0, "biome": "commons", "name": "the Fort Commons", "centre": fort,
		"found": true, "quiet_days": 0, "quiet": false}]
	var used := {}
	var base := r.randf() * TAU
	var outer := biomes.size() - INNER
	for i in biomes.size():
		var near := i < INNER
		var ang := base + (i * TAU / INNER if near else TAU / (outer * 2.0) + (i - INNER) * TAU / outer) + r.randf_range(-0.28, 0.28)
		var reach := Vector2(mw * (0.2 if near else 0.385), mh * (0.235 if near else 0.375)) * r.randf_range(0.92, 1.06)
		var centre := fort + Vector2(cos(ang) * reach.x, sin(ang) * reach.y)
		var biome: String = biomes[i]
		var pool: Array = (Defs.BIOMES[biome]["names"] as Array).filter(func(n): return not used.has(n))
		var rname: String = pool[r.randi() % pool.size()] if not pool.is_empty() else "the Far " + biome.capitalize()
		used[rname] = true
		regions.append({"id": i + 1, "biome": biome, "name": rname, "centre": centre,
			"found": false, "quiet_days": 0, "quiet": false})

	# Per-region numbers in flat arrays: the tile loop below runs sixty thousand times.
	var n := regions.size()
	var cx := PackedFloat32Array()
	var cy := PackedFloat32Array()
	var wat := PackedFloat32Array()
	var mnt := PackedFloat32Array()
	var fst := PackedFloat32Array()
	var gnd := PackedByteArray()
	for reg: Dictionary in regions:
		var b: Dictionary = Defs.BIOMES[reg["biome"]]
		var c: Vector2 = reg["centre"]
		cx.append(c.x)
		cy.append(c.y)
		wat.append(b["water"])
		mnt.append(b["mountain"])
		fst.append(b["forest"])
		gnd.append(b["ground"])
	var height := FastNoiseLite.new()
	height.seed = seed_v
	height.frequency = 0.05
	var woods := FastNoiseLite.new()
	woods.seed = seed_v + 7
	woods.frequency = 0.085
	var warp := FastNoiseLite.new()
	warp.seed = seed_v + 19
	warp.frequency = 0.02
	warp.fractal_octaves = 2
	var patch := FastNoiseLite.new()
	patch.seed = seed_v + 31
	patch.frequency = 0.11
	# The fort's own cell is smaller than its neighbours': distances to it count for more.
	var home_k := pow((mw * 0.2) / Defs.HOME_RADIUS - 1.0, 2.0)
	var terrain := PackedByteArray()
	terrain.resize(mw * mh)
	var region := PackedByteArray()
	region.resize(mw * mh)
	for y in mh:
		for x in mw:
			var px := x + warp.get_noise_2d(x, y) * 16.0
			var py := y + warp.get_noise_2d(x + 517.0, y - 313.0) * 16.0
			var best := 0
			var bd := ((px - cx[0]) * (px - cx[0]) + (py - cy[0]) * (py - cy[0])) * home_k
			for i in range(1, n):
				var d := (px - cx[i]) * (px - cx[i]) + (py - cy[i]) * (py - cy[i])
				if d < bd:
					bd = d
					best = i
			region[y * mw + x] = best
			var h := height.get_noise_2d(x, y)
			var edge := mini(mini(x, mw - 1 - x), mini(y, mh - 1 - y))
			if edge < 4:
				h += (4 - edge) * 0.25
			var t := Defs.TERRAIN_GRASS
			var fd := (x - fort.x) * (x - fort.x) + (y - fort.y) * (y - fort.y)
			if fd < 64.0:
				t = Defs.TERRAIN_GRASS
			elif h < wat[best]:
				t = Defs.TERRAIN_WATER
			elif h > mnt[best]:
				t = Defs.TERRAIN_MOUNTAIN
			elif gnd[best] == Defs.TERRAIN_MARSH and h < wat[best] + 0.24:
				t = Defs.TERRAIN_MARSH
			elif woods.get_noise_2d(x, y) > fst[best]:
				t = Defs.TERRAIN_FOREST
			elif gnd[best] == Defs.TERRAIN_SCORCH and patch.get_noise_2d(x, y) > -0.2:
				t = Defs.TERRAIN_SCORCH
			terrain[y * mw + x] = t
	var width: float = plan.get("river", 0.0)
	if width > 0.0:
		_river(terrain, fort, width, r, seed_v)
	return {"terrain": terrain, "region": region, "regions": regions}

## A river from one side of the map to the other, wandering as it goes and never close to the
## fort. Two stretches of shallows let walkers across even before any road reaches it.
static func _river(terrain: PackedByteArray, fort: Vector2, width: float, r: RandomNumberGenerator, seed_v: int) -> void:
	var mw := World.W
	var mh := World.H
	var ang := r.randf() * TAU
	var along := Vector2.from_angle(ang)
	var side := along.orthogonal()
	var off := r.randf_range(46.0, 70.0) * (1.0 if r.randf() < 0.5 else -1.0)
	var wander := FastNoiseLite.new()
	wander.seed = seed_v + 53
	wander.frequency = 0.012
	var shallows := [r.randf_range(-70.0, -20.0), r.randf_range(20.0, 70.0)]
	var span := float(mw + mh)
	var s := -span
	while s <= span:
		var p := fort + side * (off + wander.get_noise_1d(s) * 22.0) + along * s
		var kind := Defs.TERRAIN_WATER
		for at: float in shallows:
			if absf(s - at) < 2.5:
				kind = Defs.TERRAIN_MARSH
		var rad := width + wander.get_noise_1d(s + 900.0) * 0.8
		var ri := int(ceil(rad))
		for dy in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var x := int(p.x) + dx
				var y := int(p.y) + dy
				if x < 2 or y < 2 or x >= mw - 2 or y >= mh - 2 or dx * dx + dy * dy > rad * rad:
					continue
				if kind == Defs.TERRAIN_WATER or terrain[y * mw + x] == Defs.TERRAIN_WATER:
					terrain[y * mw + x] = kind
		s += 0.5

# ---------------------------------------------------------------- roads

## The Tithe Road and the cart tracks. Call once the fort, the villages and the act's stronghold
## (or vaults) stand. Roads take the easy way where there is one and go through water and rock
## where there isn't, so afterwards everything they touch can be reached on foot.
## Also puts each region's landmark where its track ends, ruins beside the Tithe Road and a
## ford where a road first wades the river.
static func carve_roads(w: World) -> void:
	var mw := World.W
	var mh := World.H
	var g := AStarGrid2D.new()
	g.region = Rect2i(0, 0, mw, mh)
	g.cell_size = Vector2(1, 1)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	g.update()
	var wob := FastNoiseLite.new()
	wob.seed = w.seed_value + 71
	wob.frequency = 0.06
	for y in mh:
		for x in mw:
			var cost := 1.0
			match w.terrain[y * mw + x]:
				Defs.TERRAIN_FOREST: cost = 1.8
				Defs.TERRAIN_MARSH: cost = 2.2
				Defs.TERRAIN_WATER: cost = 9.0
				Defs.TERRAIN_MOUNTAIN: cost = 7.0
			if x < 3 or y < 3 or x >= mw - 3 or y >= mh - 3:
				cost = 40.0
			g.set_point_weight_scale(Vector2i(x, y), cost * (1.0 + absf(wob.get_noise_2d(x, y)) * 1.6))
	var r := RandomNumberGenerator.new()
	r.seed = hash([w.seed_value, w.act, "roads"])
	var fort := Vector2i(w.castle().pos)
	var far := fort + Vector2i(0, 60)
	var goals: Array = [w.get_unit(w.hold_id)] + w.vault_ids.map(func(id): return w.get_unit(id))
	goals = goals.filter(func(u): return u != null)
	goals.sort_custom(func(a, b): return a.pos.distance_to(Vector2(fort)) > b.pos.distance_to(Vector2(fort)))
	if not goals.is_empty():
		far = Vector2i(goals[0].pos)
	# The Tithe Road: in from the kingdom's side of the map, through the fort, out to the stronghold.
	var dir := (Vector2(far) - Vector2(fort)).normalized()
	var gate := Vector2(fort)
	while gate.x > 5.0 and gate.y > 5.0 and gate.x < mw - 6.0 and gate.y < mh - 6.0:
		gate -= dir
	var fords: Array = []
	var north := _carve(w, g, Vector2i(gate), fort, fords)
	var trunk := _carve(w, g, fort, far, fords)
	var joined: Array = [fort, far]
	var sites: Array = w.buildings_of("village").map(func(v): return Vector2i(v.pos))
	sites.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(fort)) < Vector2(b).distance_to(Vector2(fort)))
	for i in range(1, goals.size()):
		sites.append(Vector2i(goals[i].pos))
	var hubs: Array = []
	for reg: Dictionary in w.regions:
		if int(reg["id"]) == 0:
			continue
		var hub := _hub(w, reg)
		hubs.append(hub)
		sites.append(hub)
	for s: Vector2i in sites:
		var best: Vector2i = joined[0]
		for j: Vector2i in joined:
			if Vector2(j).distance_to(Vector2(s)) < Vector2(best).distance_to(Vector2(s)):
				best = j
		_carve(w, g, s, best, fords)
		joined.append(s)

	# Landmarks: one where each region's track ends, ruins of the Order along the Tithe Road,
	# and a ford where a road first wades the river.
	var used := {}
	var downs := 0
	for i in hubs.size():
		var reg: Dictionary = w.regions[i + 1]
		var kind: String = Defs.BIOMES[reg["biome"]]["landmark"]
		# The downs keep both the Order's graveyards and the barrow-folk's stones.
		if kind == "graveyard":
			downs += 1
			if downs % 2 == 0:
				kind = "stones"
		_add_landmark(w, kind, _beside(w, hubs[i]), used, r)
	for f: float in [0.36, 0.7]:
		if trunk.size() > 30:
			_add_landmark(w, "ruin", _beside(w, trunk[int(trunk.size() * f)]), used, r)
	if north.size() > 30:
		_add_landmark(w, "ruin", _beside(w, north[north.size() / 2]), used, r)
	for i in mini(fords.size(), 3):
		var ford: Vector2i = fords[i]
		if not w.landmarks.any(func(l): return l["kind"] == "ford" and (l["pos"] as Vector2).distance_to(Vector2(ford)) < 20.0):
			_add_landmark(w, "ford", Vector2(ford) + Vector2(0.5, 0.5), used, r)

## Lays a road along the cheapest way from a to b and returns the tiles it runs over. Roads
## already laid are cheap to follow, so tracks join up instead of running side by side.
static func _carve(w: World, g: AStarGrid2D, a: Vector2i, b: Vector2i, fords: Array) -> Array:
	var mw := World.W
	a = Vector2i(clampi(a.x, 3, mw - 4), clampi(a.y, 3, World.H - 4))
	b = Vector2i(clampi(b.x, 3, mw - 4), clampi(b.y, 3, World.H - 4))
	var path := g.get_id_path(a, b)
	var wet := false
	for p: Vector2i in path:
		g.set_point_weight_scale(p, 0.3)
		if w.building_tiles.has(p):
			continue
		var was := w.terrain[p.y * mw + p.x]
		if was == Defs.TERRAIN_WATER and not wet:
			fords.append(p)
		wet = was == Defs.TERRAIN_WATER
		w.terrain[p.y * mw + p.x] = Defs.TERRAIN_ROAD
	return path

## Where a region's cart track ends: dry open ground near its middle.
static func _hub(w: World, reg: Dictionary) -> Vector2i:
	var c := Vector2i(reg["centre"])
	c = Vector2i(clampi(c.x, 8, World.W - 9), clampi(c.y, 8, World.H - 9))
	for rad in range(0, 14):
		for dy in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if maxi(absi(dx), absi(dy)) != rad:
					continue
				var t := c + Vector2i(dx, dy)
				if w.passable(t) and not w.building_tiles.has(t) and w.terrain_at(t) != Defs.TERRAIN_MARSH and w.region_at(Vector2(t)) == int(reg["id"]):
					return t
	return c

## A spot just off the road at t, for a landmark to stand on.
static func _beside(w: World, t: Vector2i) -> Vector2:
	for rad in range(1, 5):
		for d: Vector2i in [Vector2i(rad, 0), Vector2i(-rad, 0), Vector2i(0, rad), Vector2i(0, -rad), Vector2i(rad, rad), Vector2i(-rad, -rad), Vector2i(rad, -rad), Vector2i(-rad, rad)]:
			var c := t + d
			if w.passable(c) and w.terrain_at(c) != Defs.TERRAIN_ROAD and not w.building_tiles.has(c):
				return Vector2(c) + Vector2(0.5, 0.5)
	return Vector2(t) + Vector2(0.5, 0.5)

static func _add_landmark(w: World, kind: String, at: Vector2, used: Dictionary, r: RandomNumberGenerator) -> void:
	if w.landmarks.any(func(l): return (l["pos"] as Vector2).distance_to(at) < 6.0) or at.distance_to(w.castle().pos) < 16.0:
		return
	var pool: Array = (Defs.LANDMARKS[kind]["names"] as Array).filter(func(n): return not used.has(n))
	var lname: String = pool[r.randi() % pool.size()] if not pool.is_empty() else "an old " + String(Defs.LANDMARKS[kind]["name"]).to_lower()
	used[lname] = true
	w.landmarks.append({"kind": kind, "name": lname, "pos": at, "region": w.region_at(at), "found": false})

# ---------------------------------------------------------------- where lairs go

## How well a kind of lair suits a spot: around 0 is "it could live here", 3 and up is "of course
## it lives here". A fitting landmark close by counts for a great deal, unless it's taken.
static func habitat(w: World, type_id: String, t: Vector2i) -> float:
	var at := Vector2(t) + Vector2(1, 1)
	var forest := _share(w, t, Defs.TERRAIN_FOREST, 4)
	var road := w.road_distance(at)
	var vill := INF
	for v in w.buildings_of("village"):
		vill = minf(vill, v.pos.distance_to(at))
	var s := 0.0
	match type_id:
		"wolf_den":       # deep forest, away from roads and people
			s = forest * 4.0 + (0.8 if road > 9.0 else -0.8) - (2.0 if vill < 14.0 else 0.0)
		"poachers_lodge": # the forest's edge, within a walk of a village's game
			s = 2.5 - absf(forest - 0.5) * 4.0 + (1.5 if vill > 10.0 and vill < 34.0 else 0.0)
		"old_crypt":      # the Order buried its dead along the road, in open country
			s = (1.6 if road > 2.0 and road < 10.0 else 0.0) + (1.0 - forest) + (1.2 if _biome_at(w, at) == "downs" else 0.0)
		"goblin_camp":    # foothills and old workings, or anywhere within reach of a village's coin
			s = minf(_share(w, t, Defs.TERRAIN_MOUNTAIN, 6) * 6.0, 2.4) + (1.2 if vill > 12.0 and vill < 30.0 else 0.0)
		"outlaw_hideout": # cover beside a road, not on it
			s = (2.6 if road > 2.5 and road < 9.0 else -1.0) + minf(forest * 2.0, 1.2)
	for l: Dictionary in w.landmarks:
		var d: float = (l["pos"] as Vector2).distance_to(at)
		if d < 9.0 and d > 2.0 and (Defs.LANDMARKS[l["kind"]]["lairs"] as Array).has(type_id) and landmark_tenant(w, l) == null:
			s += 3.5
	return s

## The lair that has settled beside a landmark, or null if it stands empty.
static func landmark_tenant(w: World, l: Dictionary) -> Lair:
	for u in w.lairs():
		if u.pos.distance_to(l["pos"]) < 9.5:
			return u
	return null

static func _biome_at(w: World, p: Vector2) -> String:
	return String(w.region_data(w.region_at(p))["biome"])

## Share of the ground around a 2x2 footprint at t that is of one kind, sampled on two rings.
static func _share(w: World, t: Vector2i, kind: int, rad: int) -> float:
	var hits := 0
	var n := 0
	for ring in [rad, rad / 2]:
		for i in 8:
			var d := Vector2.from_angle(i * TAU / 8.0 + ring) * float(ring)
			n += 1
			if w.terrain_at(t + Vector2i(1, 1) + Vector2i(d)) == kind:
				hits += 1
	return float(hits) / float(n)

## What settles in a region, drawn by the weights of its biome.
static func lair_type_for(w: World, reg: int) -> String:
	var table: Array = Defs.BIOMES[w.region_data(reg)["biome"]]["lairs"]
	if table.is_empty():
		return ""
	var total := 0.0
	for e: Array in table:
		total += float(e[1])
	var roll := w.rng.randf() * total
	for e: Array in table:
		roll -= float(e[1])
		if roll <= 0.0:
			return e[0]
	return table[0][0]

## The best-suited free spot for a lair of this type: in region reg (or anywhere near `around`
## when reg is -1), at least min_fort tiles from the fort. (-1, -1) if nothing fits.
static func lair_spot(w: World, type_id: String, reg: int, min_fort: float, around := Vector2(-1, -1), spread := 44.0, min_around := 0.0) -> Vector2i:
	var fort := w.castle().pos
	var centre: Vector2 = around if around.x >= 0.0 else w.region_data(reg)["centre"]
	var found: Array = []   # [score, tile]
	for attempt in 260:
		var p := centre + Vector2.from_angle(w.rng.randf() * TAU) * (min_around + sqrt(w.rng.randf()) * (spread - min_around))
		var t := Vector2i(p) - Vector2i(1, 1)
		if reg >= 0 and w.region_at(p) != reg:
			continue
		if p.distance_to(fort) < min_fort or not w._footprint_free(t, 2, 1):
			continue
		var at := Vector2(t) + Vector2(1, 1)
		if w.lairs().any(func(l): return l.pos.distance_to(at) < Defs.LAIR_SPACING):
			continue
		if w.buildings(false).any(func(b): return b.pos.distance_to(at) < (14.0 if b.type_id == "village" else 9.0)):
			continue
		found.append([habitat(w, type_id, t) + w.rng.randf() * 0.4, t])
		if found.size() >= 40:
			break
	found.sort_custom(func(a, b): return a[0] > b[0])
	for i in mini(found.size(), 6):
		var t: Vector2i = found[i][1]
		if w._reachable(Vector2i(fort), t):
			return t
	return Vector2i(-1, -1)

## The level a lair starts at this far from the fort, bolder as the act wears on.
## How far out lairs start at level 2, then 3. The first act keeps its tougher lairs further off.
static func level_steps(w: World) -> Array:
	var ease: float = Defs.LAIR_LEVEL_ACT1 if w.act == 1 else 0.0
	return [float(Defs.LAIR_LEVEL_DIST[0]) + ease, float(Defs.LAIR_LEVEL_DIST[1]) + ease]

static func lair_level(w: World, at: Vector2) -> int:
	var d := at.distance_to(w.castle().pos)
	var lvl := 1
	var steps := level_steps(w)
	for step: float in steps:
		if d >= step:
			lvl += 1
	if d >= float(steps[0]):
		lvl += w.day_number() / Defs.WILDS_BOLDER_DAYS
	return clampi(lvl, 1, 3)
