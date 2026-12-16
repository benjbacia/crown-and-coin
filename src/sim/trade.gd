class_name Trade
## Trading Posts, Waystations and the caravans that run between them and the villages.
## A caravan carries its trade as cargo from the moment it sets out: it pays the war chest on
## arrival, and if it dies on the road the cargo is left in a wreck for whichever hero gets there
## first. State lives on Caravan (carrying, from, post_id, stops) and Building (route_id, standing).

## What a caravan from `from` to this village is worth, before any waystation on the way.
static func pay(from: Vector2, village: Building) -> int:
	var tiles := int(round(from.distance_to(village.pos)))
	var g := float(Defs.CARAVAN_BASE + Defs.CARAVAN_PER_TILE * tiles)
	match World.settlement_tier(village):
		"town": g *= Defs.CARAVAN_TOWN
		"hamlet": g *= Defs.CARAVAN_HAMLET
	return int(round(g))

static func posts(w: World) -> Array:
	return w.buildings_of("trading_post")

static func waystations(w: World) -> Array:
	return w.buildings_of("waystation")

## Villages a post can trade with: standing, and found by a hero. Nearest first.
static func routes(w: World, post: Building) -> Array:
	var vs := w.buildings_of("village").filter(func(v): return v.visited)
	vs.sort_custom(func(a, b): return post.pos.distance_to(a.pos) < post.pos.distance_to(b.pos))
	return vs

## The village this post trades with: the Captain's choice, or the nearest if that one is gone.
static func route(w: World, post: Building) -> Building:
	var v := w.get_unit(post.route_id) as Building
	if v != null and v.alive and v.type_id == "village":
		return v
	var all := routes(w, post)
	return all[0] if not all.is_empty() else null

static func set_route(w: World, post: Building, village: Building) -> bool:
	if post.type_id != "trading_post" or village == null or not routes(w, post).has(village):
		return false
	post.route_id = village.id
	return true

## Steps a post to the next village out (and back round to the nearest). Free, any time.
static func next_route(w: World, post: Building) -> Building:
	var all := routes(w, post)
	if all.is_empty():
		return null
	var at := all.find(route(w, post))
	var v: Building = all[(at + 1) % all.size()]
	post.route_id = v.id
	return v

static func set_standing(post: Building, on: bool) -> void:
	if post.type_id == "trading_post":
		post.standing = on

## Extra rules for placing the two trade buildings ("" if fine). World.can_place_building asks.
static func can_place(w: World, type_id: String, centre: Vector2) -> String:
	match type_id:
		"trading_post":
			if w.buildings(false).filter(func(b): return b.type_id == "trading_post").size() >= Defs.POST_MAX:
				return "The company's charter allows %d Trading Posts." % Defs.POST_MAX
		"waystation":
			if w.buildings(false).filter(func(b): return b.type_id == "waystation").size() >= Defs.WAYSTATION_MAX:
				return "The company can keep %d Waystations staffed." % Defs.WAYSTATION_MAX
			var known := w.buildings_of("village").filter(func(v): return v.visited or w.is_explored(Vector2i(v.pos)))
			if w.nearest(centre, known, Defs.WAYSTATION_VILLAGE) == null:
				return "A Waystation goes out by a village, within %d tiles of one." % int(Defs.WAYSTATION_VILLAGE)
	return ""

## A waystation stands far from the Fort, so the usual "too far" rule doesn't bind it.
static func far_from_fort_ok(type_id: String) -> bool:
	return type_id == "waystation"

## Puts a caravan on the road. `flag` is its Escort bounty, or null if it travels unpaid.
static func send(w: World, from: Vector2, dest: Building, flag: RewardFlag, post: Building = null) -> Caravan:
	var c := Caravan.new()
	c.id = w._new_id()
	c.kind = "caravan"
	c.display_name = "Caravan"
	c.max_hp = Defs.CARAVAN_HP
	c.hp = c.max_hp
	c.def = 2
	c.speed = 1.6
	c.radius = 0.45
	c.pos = from
	c.from = from
	c.dest_id = dest.id
	c.carrying = pay(from, dest)
	if post != null:
		c.post_id = post.id
		c.display_name = "Caravan for %s" % dest.display_name
	if flag != null:
		c.flag_id = flag.id
		flag.caravan_id = c.id
	w.units[c.id] = c
	w.stats["caravans_sent"] = int(w.stats.get("caravans_sent", 0)) + 1
	return c

## Dawn: every Trading Post sends the day's caravan, with its standing bounty if that is switched
## on and the war chest can cover it.
static func dawn(w: World) -> void:
	for p in posts(w):
		var post: Building = p
		var dest := route(w, post)
		if dest == null:
			continue
		post.route_id = dest.id
		var f: RewardFlag = null
		if post.standing and w.can_place_flag("escort", dest, dest.pos, Defs.POST_ESCORT_REWARD) == "":
			f = w.place_flag("escort", dest, Vector2.ZERO, Defs.POST_ESCORT_REWARD, post)
			if f != null:
				continue   # place_flag sent the caravan
		send(w, post.pos + Vector2(0, post.radius + 0.6), dest, null, post)

## What the caravan will pay if it arrives now.
static func worth(c: Caravan) -> int:
	return int(round(c.carrying * (1.0 + (Defs.WAYSTATION_BONUS if not c.stops.is_empty() else 0.0))))

static func update_caravan(w: World, c: Caravan, dt: float) -> void:
	var f: RewardFlag = w.flags.get(c.flag_id)
	var dest := w.get_unit(c.dest_id)
	var orphaned := c.flag_id != 0 and (f == null or not f.active) and c.post_id == 0
	if orphaned or dest == null or not dest.alive:
		c.alive = false
		if f != null and f.active:
			w.refund("bounties", f.reward)
			w._close_flag(f)
		return
	if f != null and not f.active:
		f = null   # a post's caravan carries on when its bounty is withdrawn
	var escorts: Array = [] if f == null else f.assigned.filter(func(id): return w.units.has(id) and w.units[id].alive and w.units[id].pos.distance_to(c.pos) < 4.0)
	c.waiting += dt
	if escorts.is_empty() and c.waiting < Defs.CARAVAN_WAIT:
		return  # wait for an escort, but not forever
	if not escorts.is_empty():
		c.waiting = 0.0
	_stop_in(w, c)
	if w.move_unit(c, dest.pos, dt, dest.radius + 0.6):
		_arrive(w, c, f, dest as Building)

## A waystation close to the road: the wheelwright sees to the wagon, once per waystation.
static func _stop_in(w: World, c: Caravan) -> void:
	for s in waystations(w):
		var ws: Building = s
		if c.stops.has(ws.id) or ws.pos.distance_to(c.pos) > Defs.WAYSTATION_RANGE:
			continue
		c.stops.append(ws.id)
		c.hp = minf(c.max_hp, c.hp + c.max_hp * Defs.WAYSTATION_MEND)
		w.stats["waystation_stops"] = int(w.stats.get("waystation_stops", 0)) + 1
		w.fx("heal", c, {"amount": int(c.max_hp * Defs.WAYSTATION_MEND)})

static func _arrive(w: World, c: Caravan, f: RewardFlag, dest: Building) -> void:
	var weights := {}
	var names: Array[String] = []
	if f != null:
		for id: int in f.assigned:
			if w.units.has(id) and w.units[id].alive and w.units[id].pos.distance_to(c.pos) < 7.0:
				weights[id] = 1.0
				names.append(w.units[id].display_name)
	var trade := worth(c)
	w.earn("caravans", trade)
	w.stats["caravans_arrived"] = int(w.stats.get("caravans_arrived", 0)) + 1
	w.fx("coins", dest, {"amount": trade})
	var who := w._join(names) if names.size() > 0 else "nobody in particular"
	var key := "escort_done"
	if c.post_id != 0:
		key = "trade_done" if names.is_empty() else "trade_escorted"
	w.chronicle(key, {"village": dest.display_name, "heroes": who, "trade": trade})
	c.alive = false
	if f != null:
		w._pay_flag(f, weights)
	Missions.on_escort(w, dest)

## A caravan killed on the road. Its bounty goes back to the war chest and the cargo stays where
## it fell: a wreck holding WRECK_SHARE of the trade, for the first hero to reach it.
static func on_lost(w: World, c: Caravan, _killer: Unit) -> void:
	var f: RewardFlag = w.flags.get(c.flag_id)
	var v := w.get_unit(c.dest_id)
	if f != null and f.active:
		w.refund("bounties", f.reward)
		w._close_flag(f)
	w.stats["caravans_lost"] = int(w.stats.get("caravans_lost", 0)) + 1
	var left := int(worth(c) * Defs.WRECK_SHARE)
	w.chronicle("escort_failed", {"village": v.display_name if v != null else "the village", "gold": left})
	if left <= 0:
		return
	var t := w._add_treasure("wreck", c.pos)
	t.gold = left
	t.until = w.day() + Defs.WRECK_DAYS
	w.reveal(c.pos, 2.0)
	w.fx("alert", t, {"text": "A caravan is lost on the road. %d gold of goods lie in the wreck for whoever reaches it first." % left})

## A hero helps themselves to what is left in the wreck.
static func salvage(w: World, h: Hero, t: Treasure) -> void:
	t.alive = false
	h.gold += t.gold
	h.gold_earned += t.gold
	w.stats["wrecks_salvaged"] = int(w.stats.get("wrecks_salvaged", 0)) + 1
	w.stats["wreck_gold"] = int(w.stats.get("wreck_gold", 0)) + t.gold
	w.fx("loot", h, {"text": "%d gold" % t.gold, "rarity": "common"})
	HeroAI.feel(w, h, "loot")
	w.chronicle("wreck_salvaged", {"hero": h.display_name, "gold": t.gold})

## Wrecks nobody reached in time are picked clean.
static func update(w: World) -> void:
	for u in w.treasures():
		var t: Treasure = u
		if t.type_id == "wreck" and w.day() >= t.until:
			t.alive = false

## True for buildings where a hero rests at the Tavern's rate and price.
static func is_inn(b: Unit) -> bool:
	return b is Building and (b.type_id == "tavern" or b.type_id == "waystation")

## A one-line account of the post for its card.
static func post_line(w: World, post: Building) -> String:
	var v := route(w, post)
	if v == null:
		return "No village to trade with yet. A hero must find one first."
	return "Trades with %s: %d tiles, %d gold a caravan. Standing escort %s." % [v.display_name,
		int(round(post.pos.distance_to(v.pos))), pay(post.pos + Vector2(0, post.radius + 0.6), v),
		("on, %d gold" % Defs.POST_ESCORT_REWARD) if post.standing else "off"]
