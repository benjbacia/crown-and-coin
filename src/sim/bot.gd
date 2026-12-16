class_name Bot
## A simple scripted "monarch" used by tests and soak runs. It plays the game through the
## same public API the UI uses: build, recruit, post bounties.

var w: World
var think_timer := 0.0
var settle_debts := true   # pay or hire the dragon when the war chest allows, instead of fighting her

func _init(world: World) -> void:
	w = world

func tick(dt: float) -> void:
	think_timer -= dt
	if think_timer > 0.0:
		return
	think_timer = 3.0
	_recruit()
	_build()
	_warbands()
	_boss()
	_vaults()
	if settle_debts:
		_settle()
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
	if w.active_flags().filter(func(f): return f.target_id != w.boss_id).size() >= 3 or w.gold < 300:
		return
	var heroes := w.heroes()
	if heroes.is_empty():
		return
	# An Undercroft in town gets a small bounty of its own: the wardens are close by anyway.
	for u in w.undercrofts():
		if not _flagged(u.id) and w.gold >= 400:
			w.place_flag("attack", u, Vector2.ZERO, 100 + 40 * u.level)
			return
	var lair = w.nearest(w.castle().pos, w.lairs().filter(func(l): return w.is_explored(Vector2i(l.pos)) and l.id != w.hold_id and not w.vault_ids.has(l.id) and not l.is_town()))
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

## Meet a warband on the road: an Attack bounty on any raider that gets close to town.
func _warbands() -> void:
	var c := w.castle().pos
	for m in w.monsters():
		if m.warband and m.pos.distance_to(c) < 26.0 and not _flagged(m.id) and w.gold >= 150 \
				and w.can_place_flag("attack", m, m.pos, 120) == "":
			w.place_flag("attack", m, Vector2.ZERO, 120)
			return

## Once the heroes have some levels on them, put a big price on the warlord's head and keep raising it.
func _boss() -> void:
	var lord := w.boss()
	if lord == null:
		return
	var fighters := w.heroes().filter(func(h): return h.can_fight())
	var seasoned := fighters.filter(func(h): return h.level >= Defs.BOSS_MIN_LEVEL)
	var f := _flag_on(lord.id)
	if f == null:
		if seasoned.size() >= 4 and w.gold >= 1500 and w.can_place_flag("attack", lord, lord.pos, 1200) == "":
			w.place_flag("attack", lord, Vector2.ZERO, 1200)
	elif seasoned.size() < 3 and f.assigned.is_empty() and w.day_number() - f.created_day > 4.0:
		w.cancel_flag(f)   # the first push failed; train up a new band and try again later
	elif w.gold >= 900 and f.reward < 3000 and f.assigned.size() < Defs.BOSS_MUSTER + 1:
		w.raise_flag(f, 200)

## A "marks" act: once the heroes are seasoned, a big bounty on the nearest Cinder Vault, one at a time.
func _vaults() -> void:
	if w.vault_ids.is_empty():
		return
	var seasoned := w.heroes().filter(func(h): return h.can_fight() and h.level >= Defs.BOSS_MIN_LEVEL)
	var flagged: Array = w.vault_ids.filter(func(id): return _flagged(id))
	if flagged.is_empty():
		if seasoned.size() >= 3 and w.gold >= 1000:
			var vaults: Array = w.vault_ids.map(func(id): return w.get_unit(id)).filter(func(u): return u != null)
			var v = w.nearest(w.castle().pos, vaults)
			if v != null and w.can_place_flag("attack", v, v.pos, 800) == "":
				w.place_flag("attack", v, Vector2.ZERO, 800)
		return
	var f := _flag_on(flagged[0])
	if f != null and w.gold >= 700 and f.reward < 2000 and f.assigned.size() < 4:
		w.raise_flag(f, 150)

## When the dragon wakes, settle her account if the war chest allows; otherwise keep fighting.
func _settle() -> void:
	if not w.dragon_awake or w.game_over:
		return
	for kind in ["hire", "pay"]:
		if w.can_settle(kind) == "":
			w.settle(kind)
			return

func _flag_on(id: int) -> RewardFlag:
	for f in w.active_flags():
		if f.target_id == id:
			return f
	return null

func _flagged(id: int) -> bool:
	for f in w.active_flags():
		if f.target_id == id:
			return true
	return false
