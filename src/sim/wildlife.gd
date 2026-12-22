class_name Wildlife
## The living wilds: deer, hares and crows that graze, scatter from anyone who comes close and settle
## again. Cosmetic by design: they draw on World.wild_rng, never the main random numbers, so a map
## plays out the same with or without them. Crows like a fresh grave.

static func target_count(w: World) -> int:
	return int(float(World.W * World.H) / Defs.WILD_PER_TILES)

## The creatures a new map starts with (or an old save that never had any).
static func populate(w: World) -> void:
	w.wildlife_seeded = true
	w.critters.clear()
	for i in target_count(w):
		_spawn(w, w.critter_rng, false)

## One new creature somewhere quiet. Returns false when it couldn't find a spot.
static func _spawn(w: World, r: RandomNumberGenerator, away_from_heroes: bool) -> bool:
	var kind := _pick_kind(r)
	for attempt in 40:
		var t := Vector2i(r.randi_range(2, World.W - 3), r.randi_range(2, World.H - 3))
		var ground := w.terrain_at(t)
		if ground != Defs.TERRAIN_GRASS and ground != Defs.TERRAIN_FOREST and not (kind == "crow" and ground == Defs.TERRAIN_MARSH):
			continue
		if not w.passable(t) or _near_settled(w, Vector2(t), Defs.WILD_KEEP_OUT):
			continue
		if away_from_heroes and _near_any(w.heroes(), Vector2(t), 18.0):
			continue
		var c := Critter.new()
		w.critter_seq += 1
		c.id = w.critter_seq
		c.kind = kind
		c.pos = Vector2(t) + Vector2(r.randf(), r.randf())
		c.goal = c.pos
		c.rest_until = w.time + r.randf_range(0.0, 8.0)
		w.critters.append(c)
		return true
	return false

static func _pick_kind(r: RandomNumberGenerator) -> String:
	var roll := r.randf()
	for k: String in Defs.WILD:
		roll -= float(Defs.WILD[k]["mix"])
		if roll <= 0.0:
			return k
	return "deer"

static func _near_settled(w: World, p: Vector2, d: float) -> bool:
	for u in w.units.values():
		if (u is Building or u is Lair) and u.alive and u.pos.distance_to(p) < d:
			return true
	return false

static func _near_any(list: Array, p: Vector2, d: float) -> bool:
	for u in list:
		if u.pos.distance_to(p) < d:
			return true
	return false

## Once a day the wilds fill back up towards their usual numbers.
static func new_day(w: World) -> void:
	if not w.wildlife_seeded:
		return
	var short := target_count(w) - w.critters.size()
	for i in mini(short, 2):
		_spawn(w, w.critter_rng, true)

## Called every tick; looks round every WILD_THINK seconds.
static func update(w: World, dt: float) -> void:
	if not w.wildlife_seeded:
		populate(w)
	w._wild_acc += dt
	if w._wild_acc < Defs.WILD_THINK:
		return
	var step := w._wild_acc
	w._wild_acc = 0.0
	var scarers: Array = []
	var graves: Array = []
	for u in w.units.values():
		if not u.alive:
			continue
		if u is Hero and u.inside_id != 0:
			continue
		if u is Hero or u is Monster or u is Monarch or u is Caravan or u is TaxCollector:
			scarers.append(u)
		elif u is Treasure and (u as Treasure).fades():
			graves.append(u)
	for c: Critter in w.critters:
		_think(w, c, step, scarers, graves)

static func _think(w: World, c: Critter, step: float, scarers: Array, graves: Array) -> void:
	var spec: Dictionary = Defs.WILD[c.kind]
	var r := w.critter_rng
	var scare := float(spec["scare"])
	var worst: Unit = null
	var best := scare
	for u: Unit in scarers:
		var d: float = u.pos.distance_to(c.pos)
		if d < best:
			best = d
			worst = u
	if worst != null:
		var away := c.pos - worst.pos
		away = away.normalized() if away.length() > 0.01 else Vector2.from_angle(r.randf() * TAU)
		c.mode = "flee"
		c.airborne = c.kind == "crow"
		c.flee_until = w.time + 2.5
		c.goal = _clamp(c.pos + away.rotated(r.randf_range(-0.5, 0.5)) * r.randf_range(6.0, 10.0))
	elif c.mode == "flee" and w.time >= c.flee_until:
		c.mode = "graze"
		c.airborne = false
		c.rest_until = w.time + r.randf_range(3.0, 8.0)
		c.goal = c.pos
	if c.mode == "graze" and w.time >= c.rest_until and c.pos.distance_to(c.goal) < 0.4:
		c.rest_until = w.time + r.randf_range(3.0, 10.0)
		var hop := float(spec["hop"])
		var to := c.pos + Vector2.from_angle(r.randf() * TAU) * r.randf_range(1.0, hop)
		if c.kind == "crow" and not graves.is_empty() and r.randf() < Defs.CROW_GRAVE_PULL:
			var g: Unit = graves[r.randi() % graves.size()]
			if g.pos.distance_to(c.pos) < Defs.CROW_GRAVE_RANGE:
				to = g.pos + Vector2.from_angle(r.randf() * TAU) * r.randf_range(0.5, 1.8)
		c.goal = _clamp(to)
	# Move.
	var to_goal := c.goal - c.pos
	var dist := to_goal.length()
	if dist < 0.05:
		return
	var speed := float(spec["run"]) if c.mode == "flee" else float(spec["walk"])
	var next := c.pos + to_goal / dist * minf(dist, speed * step)
	if c.is_flying() or w.passable(Vector2i(next)):
		c.pos = next
	else:
		c.goal = c.pos   # the water or the rocks: stop here
		if c.mode == "flee":
			c.flee_until = w.time

static func _clamp(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, 1.5, World.W - 2.5), clampf(p.y, 1.5, World.H - 2.5))
