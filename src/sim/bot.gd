class_name Bot
## A simple scripted "monarch" used by tests and soak runs. It plays the game through the
## same public API the UI uses: build, recruit, post bounties.

var w: World
var think_timer := 0.0
var settle_debts := true   # pay or hire the dragon when the war chest allows, instead of fighting her
var boss_from_day := 0     # a cautious Captain: no price on the act's boss before this day
var bounty_rate := 1.0     # a thrifty Captain posts everyday bounties only this share of the time
var caravans_lost := 0     # as of the last look, to notice a new loss
var escort_until := 0      # the standing escort rides until this day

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
	_missions()
	_fort()
	_trade()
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
	# A chartered party or two, once there's gold to spare.
	for t in w.buildings_of("tavern"):
		if w.day_number() >= 6 and w.parties.size() < 2 and w.gold >= Defs.PARTY_CHARTER_COST + 900 and Party.can_charter(w, t) == "":
			Party.charter(w, t)
	var have := {}
	for b in w.buildings(false):
		have[b.type_id] = true
	# A smith once there are good weapons about to wear out and gold to spare.
	if not have.has("blacksmith") and w.day_number() >= 10 and w.gold >= Defs.BUILDINGS["blacksmith"]["cost"] + 1200:
		var c0 := w.castle().pos
		for i in 200:
			var tile0 := Vector2i(c0 + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(3.5, 9.0))
			if w.can_place_building("blacksmith", tile0) == "":
				w.place_building("blacksmith", tile0)
				break
	for t in ["fighters_guild", "market", "cavalry_stable", "fencing_hall", "temple", "archery_range", "trading_wagon", "guard_tower", "tavern", "kindlers_hearth", "lamp_chapel", "training_yard"]:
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
	if w.bounty_flags().filter(func(f): return f.target_id != w.boss_id).size() >= 3 or w.gold < 300:
		return
	var heroes := w.heroes()
	if heroes.is_empty():
		return
	if bounty_rate < 1.0 and w.rng.randf() > bounty_rate:
		return
	# An Undercroft in town gets a small bounty of its own: the wardens are close by anyway.
	for u in w.undercrofts():
		if not _flagged(u.id) and w.gold >= 400:
			w.place_flag("attack", u, Vector2.ZERO, 100 + 40 * u.level)
			return
	var lair = w.nearest(w.castle().pos, w.lairs().filter(func(l): return w.is_explored(Vector2i(l.pos)) and l.id != w.hold_id and not w.vault_ids.has(l.id) and not l.is_town()))
	var r := w.rng.randf()
	# A lair on the doorstep comes before most things, and the price is what the chest can bear:
	# a grown lair nobody can afford to post is how a quiet march turns into a siege.
	var close: bool = lair != null and lair.pos.distance_to(w.castle().pos) < Defs.HOME_RADIUS + 12.0
	if lair != null and r < (0.7 if close else 0.4) and not _flagged(lair.id):
		w.place_flag("attack", lair, Vector2.ZERO, mini(200 + 100 * lair.level, maxi(300, w.gold - 50)))
	elif r < 0.65:
		# Close to home first, then further out as the fog rolls back.
		var p := w.random_frontier(w.castle().pos, 30.0)
		for reach: float in [55.0, 90.0]:
			if p.x < 0:
				p = w.random_frontier(w.castle().pos, reach)
		if p.x >= 0:
			w.place_flag("explore", null, p, 100)
	elif r < 0.8:
		# Caravans for the villages the company has found: nobody signs on to guard a road to nowhere.
		var villages := w.buildings_of("village").filter(func(v: Building) -> bool: return v.visited or w.is_explored(Vector2i(v.pos)))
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
	if lord == null or w.day_number() < boss_from_day:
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

## Side missions: one bounty at a time on whatever the open missions ask for, when there's gold to spare.
func _missions() -> void:
	if w.gold < 450:
		return
	for m: Dictionary in Missions.active(w):
		var kind: String = Defs.side_mission(String(m["key"]))["kind"]
		var pos: Vector2 = m["pos"]
		var t := w.get_unit(int(m["target_id"]))
		var v := w.get_unit(int(m["village_id"]))
		match kind:
			"slay", "raze":
				if t != null and w.is_explored(Vector2i(t.pos)) and not _flagged(t.id) and w.can_place_flag("attack", t, t.pos, 220) == "":
					w.place_flag("attack", t, Vector2.ZERO, 220)
					return
			"find":
				var looking := w.bounty_flags().any(func(f): return f.type == "explore" and f.tile.distance_to(pos) < 4.0)
				if not looking and w.can_place_flag("explore", null, pos, 120) == "":
					w.place_flag("explore", null, pos, 120)
					return
			"defend":
				if v != null and not _has_flag("defend", v.id) and w.can_place_flag("defend", v, v.pos, 200) == "":
					w.place_flag("defend", v, Vector2.ZERO, 200)
					return
			"escort":
				if v != null and not _has_flag("escort", v.id) and w.can_place_flag("escort", v, v.pos, 150) == "":
					w.place_flag("escort", v, Vector2.ZERO, 150)
					return

func _has_flag(type: String, id: int) -> bool:
	return w.bounty_flags().any(func(f): return f.type == type and f.target_id == id)

## When the dragon wakes, settle her account if the war chest allows; otherwise keep fighting.
func _settle() -> void:
	if not w.dragon_awake or w.game_over:
		return
	for kind in ["hire", "pay"]:
		if w.can_settle(kind) == "":
			w.settle(kind)
			return

func _flag_on(id: int) -> RewardFlag:
	for f in w.bounty_flags():
		if f.target_id == id:
			return f
	return null

func _flagged(id: int) -> bool:
	for f in w.bounty_flags():
		if f.target_id == id:
			return true
	return false

## The Fort: raise its rank and upgrade the busiest guild once the war chest is comfortable, give
## the Captain's orders when they'd clearly help, and keep the green recruits away from the act's
## stronghold with a Keep Out sign until the company is ready to storm it.
func _fort() -> void:
	_keep_out()
	if w.dragon_awake and settle_debts:
		return   # every coin goes to Morvaunt's debt now
	_orders()
	_powers()
	if w.fort_rank < Fort.max_rank() and w.day_number() >= 7 and Fort.can_rank_up(w) == "" \
			and w.gold >= int(Defs.FORT_RANKS[w.fort_rank]["cost"]) + 600:
		Fort.rank_up(w)
		return
	var best: Building = null
	var best_n := -1
	for b in w.buildings():
		if not b.can_upgrade_kind() or Fort.can_upgrade(w, b) != "" or w.gold < Fort.upgrade_cost(b) + 800:
			continue
		var n: int = b.recruits.filter(func(id): return w.units.has(id) and w.units[id].alive).size() if b.is_guild() else 1
		if n < 2:
			continue   # only guilds with heroes to teach, and towers once the guilds are done
		if n > best_n:
			best_n = n
			best = b
	if best != null:
		Fort.upgrade(w, best)

## Guild powers, one at a time and only with gold to spare: the ones that need no aim when they'd
## reach someone, fire and curses on a lair with a price on it, a vigil for a hero in a bad way,
## and a muster for a building under attack.
func _powers() -> void:
	if w.gold < 1500:
		return
	for b: Building in w.buildings():
		var d := Powers.power_of(b)
		if d.is_empty() or Powers.can_use(w, b, Vector2(-1, -1), null, false) != "":
			continue
		var at := Vector2(-1, -1)
		var target: Unit = null
		match String(d["key"]):
			"free_round":
				if Powers.round_heroes(w, b).size() < 3:
					continue
			"open_drill":
				if Powers.drill_heroes(w).size() < 3:
					continue
			"word", "press_gang":
				pass
			"wildfire", "wither":
				for f in w.bounty_flags():
					var l := w.get_unit(f.target_id)
					if f.type == "attack" and l is Lair and l.id != w.hold_id:
						target = l
				if target == null:
					continue
			"vigil":
				for h in w.heroes():
					if h.inside_id == 0 and h.hp_ratio() < 0.4 and h.pos.distance_to(w.castle().pos) < 20.0:
						target = h
				if target == null:
					continue
			"muster":
				for o in w.buildings():
					if o.hp < o.max_hp * 0.8 and w.time - o.last_hit_time < 3.0:
						target = o
				if target == null:
					continue
			"hold_line", "volley":
				for h in w.heroes():
					if h.inside_id == 0 and w.time - h.last_hit_time < 2.0 and Powers.answerers(w, b, h.pos).size() >= 2:
						at = h.pos
				if at.x < 0.0:
					continue
			_:
				continue
		if Powers.use(w, b, at, target):
			return

func _keep_out() -> void:
	var hold := w.hold()
	var sign: RewardFlag = null
	for f in Fort.keep_out_flags(w):
		sign = f
	var storming := hold != null and (_flagged(w.boss_id) or _flagged(hold.id))
	if hold == null or storming:
		if sign != null:
			w.cancel_flag(sign)
		return
	if sign == null and w.is_explored(Vector2i(hold.pos)) and w.gold >= 400:
		w.place_flag("keepout", null, hold.pos)

func _orders() -> void:
	var c := w.castle().pos
	for h in w.heroes():
		if h.inside_id != 0:
			continue
		# A hero about to die far from home: sound the recall.
		if h.hp_ratio() < 0.25 and w.time - h.last_hit_time < 2.0 and h.pos.distance_to(c) > Defs.TROUBLE_DIST \
				and w.gold >= 600 and Fort.can_order(w, "recall", h.pos, h) == "":
			Fort.give_order(w, "recall", h.pos, h)
			return
		# Several hurt heroes in one fight: patch them all up.
		if h.hp_ratio() < 0.5 and w.time - h.last_hit_time < 3.0 and w.gold >= 350:
			var hurt := w.heroes().filter(func(o): return o.inside_id == 0 and o.hp_ratio() < 0.6 and o.pos.distance_to(h.pos) <= 4.0)
			if hurt.size() >= 2 and Fort.can_order(w, "field_mend", h.pos, null) == "":
				Fort.give_order(w, "field_mend", h.pos, null)
				return
	# Storming the stronghold: horn and drums for the charge.
	var lord := w.boss()
	var f: RewardFlag = _flag_on(lord.id) if lord != null else null
	if f != null and f.charging and not f.assigned.is_empty():
		var first := w.get_unit(f.assigned[0])
		if first != null:
			for k in ["rallying_horn", "forced_march"]:
				if w.gold >= 400 and Fort.can_order(w, k, first.pos, null) == "":
					Fort.give_order(w, k, first.pos, null)
					return
	# A knot of monsters near the company: a volley from the Citadel.
	if w.gold >= 600 and Fort.can_order(w, "bolt_volley", Vector2.ZERO, null, false) == "":
		for m in w.monsters():
			if not w.is_explored(Vector2i(m.pos)) or m.pos.distance_to(c) > 20.0:
				continue
			var pack := w.monsters().filter(func(o): return o.pos.distance_to(m.pos) <= 3.0)
			if pack.size() >= 3:
				Fort.give_order(w, "bolt_volley", m.pos, null)
				return

## Trade: a Trading Post once the Fort is a Stone Keep, on the second-nearest village, and a
## Waystation out by a far village once there is gold to spare. The standing escort stays off
## until a caravan is lost, and then rides for three days: the heroes have better things to do
## than walk beside a wagon that was going to arrive anyway.
func _trade() -> void:
	if w.dragon_awake and settle_debts:
		return
	var c := w.castle().pos
	var lost := int(w.stats.get("caravans_lost", 0))
	if lost > caravans_lost:
		caravans_lost = lost
		escort_until = w.day_number() + 3
	for p in Trade.posts(w):
		var post: Building = p
		var all := Trade.routes(w, post)
		if post.route_id == 0 and all.size() >= 2:
			Trade.set_route(w, post, all[1])
		Trade.set_standing(post, w.day_number() < escort_until and w.gold >= 500)
	var post_cost := int(Defs.BUILDINGS["trading_post"]["cost"])
	if w.fort_rank >= Fort.building_rank("trading_post") and w.gold >= post_cost + 600 \
			and w.buildings(false).filter(func(b): return b.type_id == "trading_post").size() < Defs.POST_MAX:
		for i in 60:
			var tile := Vector2i(c + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(3.5, 9.0))
			if w.can_place_building("trading_post", tile) == "":
				w.place_building("trading_post", tile)
				return
	if w.day_number() < 8 or w.gold < int(Defs.BUILDINGS["waystation"]["cost"]) + 1000 \
			or w.buildings(false).filter(func(b): return b.type_id == "waystation").size() >= Defs.WAYSTATION_MAX:
		return
	var far := w.buildings_of("village").filter(func(v): return v.visited and v.pos.distance_to(c) > 15.0)
	for v in far:
		if w.nearest(v.pos, w.buildings(false).filter(func(b): return b.type_id == "waystation"), Defs.WAYSTATION_VILLAGE) != null:
			continue   # this village has its waystation
		for i in 40:
			# On the Fort's side of the village, where the road runs.
			var at: Vector2 = v.pos + (c - v.pos).normalized().rotated(w.rng.randf_range(-0.6, 0.6)) * w.rng.randf_range(2.5, 4.0)
			if w.can_place_building("waystation", Vector2i(at)) == "":
				w.place_building("waystation", Vector2i(at))
				return
