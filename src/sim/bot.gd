class_name Bot
## A simple scripted "monarch" used by tests and soak runs. It plays the game through the
## same public API the UI uses: build, recruit, post bounties.

var w: World
var think_timer := 0.0

func _init(world: World) -> void:
	w = world

func tick(dt: float) -> void:
	think_timer -= dt
	if think_timer > 0.0:
		return
	think_timer = 3.0
	_recruit()
	_build()
	_bounties()

func _build() -> void:
	# Once the town is established and the treasury is healthy, open an Armoury.
	for m in w.buildings_of("market"):
		if w.day_number() >= 8 and w.gold >= Defs.ARMOURY_COST + 1500 and w.can_buy_armoury(m) == "":
			w.buy_armoury(m)
	# Then the hero records, so the crown can see who is worth investing in.
	for rk: String in ["muster_rolls", "royal_ledger"]:
		if w.day_number() >= 5 and w.gold >= int(Defs.RESEARCH[rk]["cost"]) + 1200 and w.can_research(rk) == "":
			w.start_research(rk)
	var have := {}
	for b in w.buildings(false):
		have[b.type_id] = true
	for t in ["fighters_guild", "market", "cavalry_stable", "fencing_hall", "temple", "archery_range", "trading_wagon", "guard_tower", "tavern", "mage_tower", "training_yard"]:
		if have.has(t):
			continue
		if w.gold < Defs.BUILDINGS[t]["cost"] + 250 or (have.size() > 2 and w.heroes().size() < 2):
			return
		var c := w.castle().pos
		for i in 200:
			var tile := Vector2i(c + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(3.5, 9.0))
			if w.can_place_building(t, tile) == "":
				w.place_building(t, tile)
				return
		return

func _recruit() -> void:
	for b in w.buildings():
		if not b.is_guild() or w.gold <= 350:
			continue
		var living: Array = b.recruits.filter(func(id): return w.units.has(id) and w.units[id].alive)
		if living.size() >= 3:
			continue
		# Rotate through the classes a guild trains, but keep support heroes to one per guild.
		var classes: Array = b.recruit_classes()
		var cls: String = classes[living.size() % classes.size()]
		if Defs.HERO_CLASSES[cls].get("role", "fighter") != "fighter":
			var supports := living.filter(func(id): return w.units[id].role() != "fighter")
			if not supports.is_empty():
				continue
		if w.can_recruit(b, cls) == "":
			w.recruit(b, cls)

func _bounties() -> void:
	# A hero in trouble far from home comes first.
	for h in w.heroes():
		if h.hp_ratio() < Defs.TROUBLE_HP and h.pos.distance_to(w.castle().pos) > Defs.TROUBLE_DIST \
				and h.inside_id == 0 and w.gold >= 150 and w.can_place_flag("rescue", h, h.pos, 150) == "":
			w.place_flag("rescue", h, Vector2.ZERO, 150)
			return
	if w.active_flags().size() >= 3 or w.gold < 300:
		return
	var heroes := w.heroes()
	if heroes.is_empty():
		return
	var lair = w.nearest(w.castle().pos, w.lairs().filter(func(l): return w.is_explored(Vector2i(l.pos))))
	var r := w.rng.randf()
	if lair != null and r < 0.4 and not _flagged(lair.id):
		w.place_flag("attack", lair, Vector2.ZERO, 200 + 100 * lair.level)
	elif r < 0.65:
		var p := w.random_frontier(w.castle().pos, 30.0)
		if p.x >= 0:
			w.place_flag("explore", null, p, 100)
	elif r < 0.8:
		var villages := w.buildings_of("village")
		if not villages.is_empty():
			w.place_flag("escort", villages[w.rng.randi() % villages.size()], Vector2.ZERO, 120)
	elif r < 0.9:
		var vs := w.buildings_of("village")
		if not vs.is_empty() and not _flagged(vs[0].id):
			w.place_flag("defend", vs[0], Vector2.ZERO, 150)
	else:
		var m = w.nearest(w.castle().pos, w.monsters().filter(func(m): return w.is_explored(Vector2i(m.pos))), 20.0)
		if m != null and not _flagged(m.id):
			w.place_flag("attack", m, Vector2.ZERO, 60)

func _flagged(id: int) -> bool:
	for f in w.active_flags():
		if f.target_id == id:
			return true
	return false
