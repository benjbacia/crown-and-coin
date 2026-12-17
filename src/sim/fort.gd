class_name Fort
## The Fort grows, and the Captain gets a few direct powers. Rules only; the state lives on World
## (fort_rank, rank_left, order_ready) and Building (level, upgrade_left).
##   Fort ranks: paid up front, built over a few days. Each toughens the Fort, opens new buildings,
##     lets guilds and Guard Towers upgrade one level further and teaches the Captain new orders.
##   Upgrades: a guild's level 2 and level 3 each teach its heroes a skill (Defs.GUILD_SKILLS);
##     a Guard Tower hits harder, then shoots two monsters at once.
##   Captain's orders: cast from the Fort for gold, anywhere explored (Defs.ORDERS).
##   Keep Out flags: ground heroes stay away from (see World.estimate_danger and World.hero_grid).
##   Likely takers: how many heroes a bounty interests, refreshed every couple of seconds.

# ---------------------------------------------------------------- ranks

static func rank_name(w: World, rank := 0) -> String:
	var r := rank if rank > 0 else w.fort_rank
	return String(Defs.FORT_RANKS[clampi(r, 1, Defs.FORT_RANKS.size()) - 1]["name"])

static func max_rank() -> int:
	return Defs.FORT_RANKS.size()

static func finished_guilds(w: World) -> int:
	return w.buildings().filter(func(b): return b.built and b.is_guild()).size()

## "" if the Fort can start its next rank now, otherwise why not.
static func can_rank_up(w: World) -> String:
	if w.fort_rank >= max_rank():
		return "The Fort is already a %s." % rank_name(w)
	if w.rank_left > 0.0:
		return "The masons are still at work."
	var c := w.castle()
	if c == null or not c.alive:
		return "Needs the fort."
	var d: Dictionary = Defs.FORT_RANKS[w.fort_rank]
	var need := int(d["guilds"])
	if finished_guilds(w) < need:
		return "Needs %d finished guilds first (%d so far)." % [need, finished_guilds(w)]
	if w.gold < int(d["cost"]):
		return "Not enough gold (%d needed)." % int(d["cost"])
	return ""

static func rank_up(w: World) -> bool:
	if can_rank_up(w) != "":
		return false
	var d: Dictionary = Defs.FORT_RANKS[w.fort_rank]
	w.spend("fort", int(d["cost"]))
	w.rank_left = float(d["days"])
	return true

static func _finish_rank(w: World) -> void:
	w.rank_left = 0.0
	w.fort_rank += 1
	var d: Dictionary = Defs.FORT_RANKS[w.fort_rank - 1]
	var c := w.castle()
	if c != null:
		c.max_hp += float(d.get("hp", 0))
		c.hp += float(d.get("hp", 0))
		c.atk += float(d.get("atk", 0))
		c.attack_range += float(d.get("range", 0.0))
	w.stats["rank%d_day" % w.fort_rank] = w.day_number()
	w.chronicle("fort_rank", {"rank": rank_name(w)})

## The Fort rank a building needs before it can be placed (1 for most).
static func building_rank(type_id: String) -> int:
	return int(Defs.BUILDING_RANK.get(type_id, 1))

## Buildings and orders a rank opens, for tooltips.
static func rank_unlocks(rank: int) -> Array[String]:
	var out: Array[String] = []
	for t: String in Defs.BUILDING_RANK:
		if int(Defs.BUILDING_RANK[t]) == rank:
			out.append(String(Defs.BUILDINGS[t]["name"]))
	for k: String in Defs.ORDERS:
		if int(Defs.ORDERS[k]["rank"]) == rank:
			out.append("the %s order" % Defs.ORDERS[k]["name"])
	return out

# ---------------------------------------------------------------- guild and tower upgrades

static func upgrade_cost(b: Building) -> int:
	var next := b.level + 1
	if not Defs.UPGRADE_LEVELS.has(next):
		return 0
	return int(round(float(Defs.BUILDINGS[b.type_id]["cost"]) * float(Defs.UPGRADE_LEVELS[next]["cost_mult"])))

## The skill a guild type teaches at a level ("" for none).
static func skill_for(type_id: String, level: int) -> String:
	var list: Array = Defs.GUILD_SKILLS.get(type_id, [])
	var i := level - 2
	return String(list[i]) if i >= 0 and i < list.size() else ""

## What the next level of this building brings, in a line, for tooltips.
static func upgrade_blurb(b: Building) -> String:
	var next := b.level + 1
	if b.type_id == "guard_tower":
		var td: Dictionary = Defs.TOWER_LEVELS.get(next, {})
		return "%s: %s" % [td.get("name", ""), td.get("desc", "")]
	var sk := skill_for(b.type_id, next)
	if sk == "":
		return ""
	var sd: Dictionary = Defs.SKILLS[sk]
	return "Teaches %s (%s): %s" % [sd["name"], "active" if sd.get("active", false) else "passive", sd["desc"]]

static func can_upgrade(w: World, b: Building) -> String:
	if b == null or not b.alive or not b.built or not b.can_upgrade_kind():
		return "Only a finished guild or Guard Tower can be upgraded."
	if b.level >= Defs.MAX_BUILDING_LEVEL:
		return "Already at the highest level."
	if b.upgrade_left > 0.0:
		return "The upgrade is already under way."
	var next := b.level + 1
	if w.fort_rank < next:
		return "Needs the Fort to be a %s first." % rank_name(w, next)
	if w.gold < upgrade_cost(b):
		return "Not enough gold (%d needed)." % upgrade_cost(b)
	return ""

static func upgrade(w: World, b: Building) -> bool:
	if can_upgrade(w, b) != "":
		return false
	w.spend("upgrades", upgrade_cost(b))
	b.upgrade_left = float(Defs.UPGRADE_LEVELS[b.level + 1]["days"])
	return true

static func _finish_upgrade(w: World, b: Building) -> void:
	b.upgrade_left = 0.0
	b.level += 1
	w.stats["upgrades"] = int(w.stats.get("upgrades", 0)) + 1
	var ud: Dictionary = Defs.UPGRADE_LEVELS[b.level]
	var bonus := b.max_hp * float(ud["hp_pct"])
	b.max_hp += bonus
	b.hp += bonus
	if b.type_id == "guard_tower":
		var td: Dictionary = Defs.TOWER_LEVELS[b.level]
		b.atk += float(td.get("atk", 0))
		b.attack_range += float(td.get("range", 0.0))
		w.chronicle("tower_upgraded", {"building": b.display_name, "upgrade": td["name"]})
		return
	var sk := skill_for(b.type_id, b.level)
	var taught := teach_all(w)
	if sk != "":
		w.chronicle("guild_upgraded", {"building": b.display_name, "level": b.level, "skill": Defs.SKILLS[sk]["name"],
			"heroes": ("%d hero%s" % [taught, "" if taught == 1 else "es"]) if taught > 0 else "The next recruits"})

## Shots a Guard Tower fires at once.
static func tower_shots(b: Building) -> int:
	return int(Defs.TOWER_LEVELS.get(b.level, {}).get("shots", 1)) if b.type_id == "guard_tower" else 1

## Highest finished level of each guild type still standing: type_id -> level.
static func guild_levels(w: World) -> Dictionary:
	var out := {}
	for b in w.buildings():
		if b.alive and b.built and b.is_guild() and b.level > int(out.get(b.type_id, 1)):
			out[b.type_id] = b.level
	return out

## Teaches every hero what their class's guilds can teach now. Returns how many learned something.
static func teach_all(w: World) -> int:
	var levels := guild_levels(w)
	var n := 0
	if levels.is_empty():
		return 0
	for h in w.heroes():
		if teach(w, h, levels):
			n += 1
	return n

static func teach(w: World, h: Hero, levels: Dictionary) -> bool:
	var g: String = h.class_data().get("guild", "")
	var lv := int(levels.get(g, 1))
	var learned := false
	for l in range(2, lv + 1):
		var sk := skill_for(g, l)
		if sk != "" and h.learn_skill(sk):
			learned = true
			w.note(h, "Learned %s at the %s." % [Defs.SKILLS[sk]["name"], Defs.BUILDINGS[g]["name"]])
			w.stats["skills_learned"] = int(w.stats.get("skills_learned", 0)) + 1
	return learned

# ---------------------------------------------------------------- Captain's orders

static func known_orders(w: World) -> Array[String]:
	var out: Array[String] = []
	for k: String in Defs.ORDERS:
		if int(Defs.ORDERS[k]["rank"]) <= w.fort_rank:
			out.append(k)
	return out

## Seconds until an order can be given again (0 when ready).
static func order_wait(w: World, key: String) -> float:
	return maxf(0.0, float(w.order_ready.get(key, 0.0)) - w.time)

## "" if the order can be given at this point or on this hero, otherwise why not.
## With check_target false, only checks what doesn't depend on where it's aimed.
static func can_order(w: World, key: String, at: Vector2, target: Unit, check_target := true) -> String:
	var d: Dictionary = Defs.ORDERS.get(key, {})
	if d.is_empty():
		return "No such order."
	if w.game_over:
		return "The campaign is over."
	var c := w.castle()
	if c == null or not c.alive:
		return "Needs the fort."
	if w.fort_rank < int(d["rank"]):
		return "Needs the Fort to be a %s." % rank_name(w, int(d["rank"]))
	if order_wait(w, key) > 0.0:
		return "Ready again in %d seconds." % ceili(order_wait(w, key))
	if w.gold < int(d["cost"]):
		return "Not enough gold (%d needed)." % int(d["cost"])
	if not check_target:
		return ""
	if d["target"] == "hero":
		if not (target is Hero) or not target.alive:
			return "Choose one of your heroes."
		if (target as Hero).inside_id != 0:
			return "%s is already safe indoors." % target.display_name
		if target.pos.distance_to(c.pos) < Defs.RESCUE_HOME:
			return "%s is already at the Fort." % target.display_name
	elif not w.is_explored(Vector2i(at)):
		return "The Fort can't reach land the company hasn't explored."
	return ""

static func give_order(w: World, key: String, at: Vector2, target: Unit) -> bool:
	if can_order(w, key, at, target) != "":
		return false
	var d: Dictionary = Defs.ORDERS[key]
	w.spend("orders", int(d["cost"]))
	w.order_ready[key] = w.time + float(d["cd"])
	w.stats["orders"] = int(w.stats.get("orders", 0)) + 1
	var r: float = d.get("radius", 0.0)
	match key:
		"field_mend":
			for u in _kingdom_in(w, at, r):
				var amount := minf(u.max_hp - u.hp, u.max_hp * float(d["amount"]))
				if amount > 0.0:
					u.hp += amount
					w.fx("heal", u, {"amount": int(round(amount))})
		"rallying_horn":
			for u in _kingdom_in(w, at, r):
				u.add_buff("rally", w.time + float(d["seconds"]))
				if u is Hero:
					u.morale = minf(100.0, u.morale + Defs.RALLY_MORALE)
				w.fx("dance", u, {})
		"forced_march":
			for u in _kingdom_in(w, at, r):
				u.add_buff("march", w.time + float(d["seconds"]))
				w.fx("dance", u, {})
		"recall":
			_recall(w, target as Hero)
		"bolt_volley":
			var c := w.castle()
			for m in w.monsters():
				if not m.alive or m.pos.distance_to(at) > r:
					continue
				var dmg := maxf(1.0, float(d["damage"]) - m.def * 0.5)
				m.hp -= dmg
				m.last_hit_time = w.time
				w.fx("hit", m, {"amount": int(round(dmg)), "ally": false, "weapon": "bolt"})
				if m.hp <= 0.0:
					w._kill(m, c)
	w.fx("order", w.castle(), {"order": key, "at": at if target == null else target.pos})
	return true

## Heroes (out of doors) and the Captain (in the field) within r of a point.
static func _kingdom_in(w: World, at: Vector2, r: float) -> Array:
	var out: Array = []
	for h in w.heroes():
		if h.alive and h.inside_id == 0 and h.pos.distance_to(at) <= r:
			out.append(h)
	var mon := w.monarch()
	if mon != null and mon.alive and not mon.inside and mon.pos.distance_to(at) <= r:
		out.append(mon)
	return out

static func _recall(w: World, h: Hero) -> void:
	var c := w.castle()
	for m in w.monsters():
		if m.target_id == h.id:
			m.target_id = 0
		if m.last_attacker_id == h.id:
			m.last_attacker_id = 0
	h.last_attacker_id = 0
	h.pos = c.pos + Vector2.from_angle(w.rng.randf() * TAU) * (c.radius + 1.0)
	h.last_pos = h.pos
	h.path.clear()
	h.path_goal = Vector2i(-999, -999)
	HeroAI.go_home(w, h, "Pulled back to the Fort by the Captain's recall. Not a moment too soon.")
	h.say(Chronicle.bark("recalled", {}, w.rng), 2.5)
	w.note(h, "Recalled to the Fort by the Captain.")
	w.chronicle("recalled", {"hero": h.display_name})

# ---------------------------------------------------------------- Keep Out flags

static func keep_out_flags(w: World) -> Array:
	return w.active_flags().filter(func(f): return f.type == "keepout")

static func in_keep_out(w: World, p: Vector2) -> bool:
	for f in w.active_flags():
		if f.type == "keepout" and f.tile.distance_to(p) <= Defs.KEEP_OUT_RADIUS:
			return true
	return false

## Heroes standing inside a Keep Out flag's ground right now.
static func heroes_inside(w: World, f: RewardFlag) -> int:
	return w.heroes().filter(func(h): return h.inside_id == 0 and h.pos.distance_to(f.tile) <= Defs.KEEP_OUT_RADIUS).size()

## A Keep Out flag went up or came down: hero paths are worked out again.
static func keep_out_changed(w: World) -> void:
	for k in w.move_grids.keys():
		if String(k).begins_with("keep:"):
			w.move_grids.erase(k)
	for h in w.heroes():
		h.path_goal = Vector2i(-999, -999)
		h.repath_timer = 0.0
		h.think_timer = minf(h.think_timer, 0.2)

# ---------------------------------------------------------------- likely takers

## How many heroes a bounty interests: those already on it, plus those who score it well enough
## that they'd take it if nothing better were on offer.
static func estimate_takers(w: World, f: RewardFlag) -> int:
	if f.type == "keepout":
		return 0
	var n := 0
	for h in w.heroes():
		if f.assigned.has(h.id):
			n += 1
			continue
		var o := HeroAI._score_flag(w, h, f)
		if not o.is_empty() and float(o["score"]) >= Defs.FLAG_INTEREST:
			n += 1
	return n

## The same estimate for a bounty that hasn't been posted yet (attack, defend or rescue on a target).
static func takers_if_posted(w: World, type: String, target: Unit, reward: int) -> int:
	if target == null or type in ["escort", "keepout"]:
		return -1
	var f := RewardFlag.new()
	f.id = -1
	f.type = type
	f.reward = reward
	f.target_id = target.id
	f.tile = target.pos
	return estimate_takers(w, f)

# ---------------------------------------------------------------- per tick

static func update(w: World, dt: float) -> void:
	if w.rank_left > 0.0:
		w.rank_left -= dt / Defs.DAY_LENGTH * Shrines.work_speed(w)
		if w.rank_left <= 0.0:
			_finish_rank(w)
	for b in w.buildings():
		if b.upgrade_left > 0.0:
			b.upgrade_left -= dt / Defs.DAY_LENGTH * Shrines.work_speed(w)
			if b.upgrade_left <= 0.0:
				_finish_upgrade(w, b)
	w.takers_timer -= dt
	if w.takers_timer <= 0.0:
		w.takers_timer = Defs.TAKERS_EVERY
		teach_all(w)
		for f in w.active_flags():
			f.takers = estimate_takers(w, f)
