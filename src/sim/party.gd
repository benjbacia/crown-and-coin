class_name Party
## Adventuring parties: a handful of heroes who travel together under a leader.
##
## Friends who share a drink at the tavern (or loiter in town together at dawn) may band
## together; the crown can also pay the tavern to charter one. The leader chooses where the
## party goes, the others follow when they're fit to, and the party splits its loot and
## bounties evenly between the members who were there. A falling-out, or losing too many
## members, breaks it up.
##
## Parties live in World.parties: id -> {"id", "name", "leader", "members": Array[int], "formed_day"}.
## Each member's Hero.party_id points back at it.

const ADVENTURES := ["flag", "hunt", "wander", "prowl", "visit", "open", "call"]

const NAME_ADJ := [
	"Muddy", "Lucky", "Unpaid", "Rusty", "Gallant", "Lantern", "Third", "Patient", "Borrowed",
	"Stubborn", "Merry", "Mostly Sober", "Last", "Thrifty", "Wandering", "Kettle",
]
const NAME_NOUN := [
	"Boots", "Badgers", "Spoons", "Oath", "Hounds", "Company", "Lanterns", "Stragglers", "Crows",
	"Cousins", "Shields", "Supper Club", "Pilgrims", "Fellowship", "Brambles", "Owls",
]

# ---------------------------------------------------------------- queries

static func of(w: World, h: Hero) -> Dictionary:
	if h == null or h.party_id == 0:
		return {}
	return w.parties.get(h.party_id, {})

static func name_of(w: World, h: Hero) -> String:
	var p := of(w, h)
	return String(p.get("name", ""))

static func leader_of(w: World, h: Hero) -> Hero:
	var p := of(w, h)
	if p.is_empty():
		return null
	return w.get_unit(int(p["leader"])) as Hero

static func is_leader(w: World, h: Hero) -> bool:
	var p := of(w, h)
	return not p.is_empty() and int(p["leader"]) == h.id

static func members(w: World, p: Dictionary) -> Array[Hero]:
	var out: Array[Hero] = []
	for mid: int in p.get("members", []):
		var m := w.get_unit(mid) as Hero
		if m != null and m.alive:
			out.append(m)
	return out

## Other members of h's party, alive.
static func mates(w: World, h: Hero) -> Array[Hero]:
	var out: Array[Hero] = []
	for m in members(w, of(w, h)):
		if m != h:
			out.append(m)
	return out

static func same_party(a: Hero, b: Hero) -> bool:
	return a != null and b != null and a.party_id != 0 and a.party_id == b.party_id

## Courage from friends at hand: a share of the power of party mates nearby and out of doors.
static func nerve(w: World, h: Hero) -> float:
	if h.party_id == 0:
		return 0.0
	var total := 0.0
	for m in mates(w, h):
		if m.inside_id == 0 and m.pos.distance_to(h.pos) < Defs.PARTY_RANGE * 2.0:
			total += m.power()
	return total * Defs.PARTY_NERVE

# ---------------------------------------------------------------- forming

## Can `h` join party `p`? No rivals in it, on good terms with the leader, and room left.
static func welcomes(w: World, p: Dictionary, h: Hero) -> bool:
	if h.party_id != 0 or not h.alive:
		return false
	var ms := members(w, p)
	if ms.size() >= Defs.PARTY_MAX:
		return false
	for m in ms:
		if h.relation(m.id) <= Defs.PARTY_LEAVE:
			return false
	return h.relation(int(p["leader"])) >= Defs.PARTY_BOND

## Friends who just shared a drink (or a dull morning in town) decide to team up.
## Returns true if anything changed.
static func try_team_up(w: World, a: Hero, b: Hero, chance: float, where := "tavern") -> bool:
	if a == b or not a.alive or not b.alive or a.relation(b.id) < Defs.PARTY_BOND:
		return false
	if a.party_id != 0 and a.party_id == b.party_id:
		return false
	if w.rng.randf() >= chance:
		return false
	if a.party_id == 0 and b.party_id == 0:
		if not (a.can_fight() or b.can_fight()):
			return false   # two healers do not an expedition make
		form(w, [a, b], where)
		return true
	var joiner := a if a.party_id == 0 else (b if b.party_id == 0 else null)
	var host := b if joiner == a else a
	if joiner == null:
		return false
	var p := of(w, host)
	if not welcomes(w, p, joiner):
		return false
	join(w, p, joiner, "")
	return true

## Starts a party. The best fighter leads. `how`: "tavern" (friends over a drink), "town"
## (friends idling in town) or "charter" (the crown's).
static func form(w: World, heroes: Array, how: String) -> Dictionary:
	var used := {}
	for pid in w.parties:
		used[String(w.parties[pid]["name"])] = true
	var pname := ""
	for i in 30:
		pname = "The %s %s" % [NAME_ADJ[w.rng.randi() % NAME_ADJ.size()], NAME_NOUN[w.rng.randi() % NAME_NOUN.size()]]
		if not used.has(pname):
			break
	var pid := w.next_party_id
	w.next_party_id += 1
	var ids: Array[int] = []
	for h: Hero in heroes:
		ids.append(h.id)
		h.party_id = pid
	var p := {"id": pid, "name": pname, "leader": 0, "members": ids, "formed_day": w.day_number()}
	w.parties[pid] = p
	p["leader"] = _best_leader(w, p).id
	var lead := w.get_unit(int(p["leader"])) as Hero
	var others: Array[String] = []
	for h: Hero in heroes:
		if h != lead:
			others.append(h.display_name)
		w.note(h, "Founded %s with %s." % [pname, w._join(heroes.filter(func(o): return o != h).map(func(o): return o.display_name))])
		h.morale = minf(100.0, h.morale + 10.0)
	w.stats["parties_formed"] = int(w.stats.get("parties_formed", 0)) + 1
	w.chronicle({"charter": "party_charter", "town": "party_formed_town"}.get(how, "party_formed"),
		{"party": pname, "leader": lead.display_name, "heroes": w._join(others)})
	lead.say(Chronicle.bark("party_formed", {}, w.rng), 3.0)
	return p

static func join(w: World, p: Dictionary, h: Hero, _how: String) -> void:
	(p["members"] as Array).append(h.id)
	h.party_id = int(p["id"])
	h.morale = minf(100.0, h.morale + 6.0)
	w.note(h, "Joined %s." % p["name"])
	w.chronicle("party_joined", {"hero": h.display_name, "party": p["name"]})
	h.say(Chronicle.bark("party_joined", {}, w.rng), 2.5)

## Takes h out of their party (death, desertion, a quarrel). Picks a new leader or disbands.
static func leave(w: World, h: Hero, why: String, rival: Hero = null) -> void:
	var p := of(w, h)
	h.party_id = 0
	if p.is_empty():
		return
	(p["members"] as Array).erase(h.id)
	if why == "quarrel":
		w.note(h, "Left %s after falling out with %s." % [p["name"], rival.display_name if rival else "the others"])
		w.chronicle("party_quarrel", {"hero": h.display_name, "other": rival.display_name if rival else "the others", "party": p["name"]})
	_settle(w, p)

## Drops the missing, then disbands a party of one or crowns a new leader.
static func _settle(w: World, p: Dictionary) -> void:
	var alive := members(w, p)
	var ids: Array[int] = []
	for m in alive:
		ids.append(m.id)
	p["members"] = ids
	if alive.size() < 2 or not alive.any(func(m): return m.can_fight()):
		for m in alive:
			m.party_id = 0
			w.note(m, "%s broke up." % p["name"])
		w.parties.erase(int(p["id"]))
		w.chronicle("party_disbanded", {"party": p["name"]})
		return
	if not ids.has(int(p["leader"])):
		var lead := _best_leader(w, p)
		p["leader"] = lead.id
		w.note(lead, "Took the lead of %s." % p["name"])
		w.chronicle("party_new_leader", {"hero": lead.display_name, "party": p["name"]})

static func _best_leader(w: World, p: Dictionary) -> Hero:
	var best: Hero = null
	var best_v := -INF
	for m in members(w, p):
		var v := m.level * 10.0 + m.kills * 0.1 + (1000.0 if m.can_fight() else 0.0) + (5.0 if m.has_trait("brave") or m.has_trait("glory_hound") else 0.0)
		if v > best_v:
			best_v = v
			best = m
	return best

## Dawn: parties that travelled together grow closer; rivals walk out; friends in town team up.
static func daily(w: World) -> void:
	for pid in w.parties.keys():
		var p: Dictionary = w.parties[pid]
		_settle(w, p)
		if not w.parties.has(pid):
			continue
		var ms := members(w, p)
		var quit: Hero = null
		var other: Hero = null
		for i in ms.size():
			for j in range(i + 1, ms.size()):
				if ms[i].relation(ms[j].id) <= Defs.PARTY_LEAVE:
					# Whoever isn't leading walks out; between two followers, the newer one.
					quit = ms[j] if int(p["leader"]) != ms[j].id else ms[i]
					other = ms[i] if quit == ms[j] else ms[j]
		if quit != null:
			leave(w, quit, "quarrel", other)
			continue
		for i in ms.size():
			for j in range(i + 1, ms.size()):
				w._change_relation(ms[i].id, ms[j].id, Defs.PARTY_DAILY_BOND)
	# Friends loitering in town at dawn may decide to make it official.
	var c := w.castle()
	if c == null:
		return
	var idle: Array = w.heroes().filter(func(h): return h.pos.distance_to(c.pos) < Defs.HOME_RANGE and not (h.goal in ADVENTURES))
	for a: Hero in idle:
		for b: Hero in idle:
			if a.id < b.id:
				try_team_up(w, a, b, Defs.PARTY_DAWN_CHANCE, "town")

# ---------------------------------------------------------------- the crown's charter

## Heroes who could be chartered into a party right now: in town and not in one already.
static func charter_pool(w: World, tavern: Building) -> Array[Hero]:
	var out: Array[Hero] = []
	if tavern == null:
		return out
	for u in w.heroes():
		var h: Hero = u
		if h.party_id == 0 and (h.inside_id == tavern.id or h.pos.distance_to(tavern.pos) < Defs.HOME_RANGE):
			out.append(h)
	return out

## The party the crown would charter: the best fighter in town leads, then up to PARTY_MAX-1
## companions they get on with, a healer or dancer first if there is one. No rivals.
static func charter_pick(w: World, tavern: Building) -> Array[Hero]:
	var pool := charter_pool(w, tavern)
	var lead: Hero = null
	for h in pool:
		if h.can_fight() and (lead == null or h.level > lead.level or h.level == lead.level and h.kills > lead.kills):
			lead = h
	var out: Array[Hero] = []
	if lead == null:
		return out
	out.append(lead)
	var rest := pool.filter(func(h): return h != lead)
	rest.sort_custom(func(a: Hero, b: Hero) -> bool:
		var va := a.relation(lead.id) + (30.0 if a.role() != "fighter" else 0.0) + a.level * 2.0
		var vb := b.relation(lead.id) + (30.0 if b.role() != "fighter" else 0.0) + b.level * 2.0
		return va > vb)
	var has_support := false
	for h: Hero in rest:
		if out.size() >= Defs.PARTY_MAX:
			break
		if h.role() != "fighter" and has_support:
			continue   # one healer or dancer is plenty
		if out.any(func(m): return h.relation(m.id) <= Defs.PARTY_LEAVE):
			continue
		out.append(h)
		has_support = has_support or h.role() != "fighter"
	return out

static func can_charter(w: World, tavern: Building) -> String:
	if tavern == null or tavern.type_id != "tavern" or not tavern.built:
		return "Only a finished Tavern can charter a party."
	if w.gold < Defs.PARTY_CHARTER_COST:
		return "Not enough gold (%d needed)." % Defs.PARTY_CHARTER_COST
	if charter_pick(w, tavern).size() < 2:
		return "Needs a fighter and at least one more hero in town who isn't in a party yet."
	return ""

## The crown pays for a round and a banner; the heroes in town who get on best band together.
static func charter(w: World, tavern: Building) -> Dictionary:
	if can_charter(w, tavern) != "":
		return {}
	var pick := charter_pick(w, tavern)
	w.spend("charters", Defs.PARTY_CHARTER_COST)
	for i in pick.size():
		for j in range(i + 1, pick.size()):
			w._change_relation(pick[i].id, pick[j].id, Defs.PARTY_CHARTER_BOND)
	for h in pick:
		h.loyalty = minf(100.0, h.loyalty + Defs.PARTY_CHARTER_LOYALTY)
	return form(w, pick, "charter")

# ---------------------------------------------------------------- following

## What a follower would do to stay with their leader, as a think() option, or {}.
## For a bounty or a hunt it's the leader's own goal; otherwise "follow" the leader about.
static func follow_option(w: World, h: Hero) -> Dictionary:
	if h.party_id == 0 or is_leader(w, h):
		return {}
	var lead := leader_of(w, h)
	if lead == null or not lead.alive or lead.inside_id != 0 or not (lead.goal in ADVENTURES):
		return {}
	var s := Defs.PARTY_FOLLOW * maxf(h.hp_ratio(), 0.3)
	var why := "Sticking with %s. %s goes where %s goes." % [lead.display_name, String(of(w, h)["name"]), lead.display_name]
	match lead.goal:
		"flag":
			var f: RewardFlag = w.flags.get(lead.flag_id)
			if f == null or not f.active:
				return {}
			return {"goal": "flag", "flag": f.id, "target": f.target_id, "score": s, "party": true,
				"why": "Following %s after '%s'." % [lead.display_name, f.label(w)]}
		"hunt":
			if h.can_fight():
				return {"goal": "hunt", "target": lead.goal_target, "score": s, "party": true,
					"why": "Backing up %s against the %s." % [lead.display_name, w.get_unit(lead.goal_target).display_name if w.get_unit(lead.goal_target) else "monster"]}
	return {"goal": "follow", "target": lead.id, "score": s, "party": true, "why": why}

## Walks with the leader: fights what they fight, patches them up, keeps a step or two behind.
static func do_follow(w: World, h: Hero, dt: float) -> bool:
	var lead := w.get_unit(h.goal_target) as Hero
	if lead == null or not lead.alive or lead.inside_id != 0 or lead.party_id != h.party_id or not (lead.goal in ADVENTURES):
		return false
	if h.can_fight():
		var foe := w.nearest(lead.pos, w.monsters(), 6.0)
		if foe != null:
			w.engage(h, foe, dt)
			return true
	elif h.role() == "healer":
		var hurt: Hero = null
		for m in members(w, of(w, h)):
			if m != h and m.inside_id == 0 and m.hp_ratio() < 0.7 and m.pos.distance_to(h.pos) < 10.0 and (hurt == null or m.hp_ratio() < hurt.hp_ratio()):
				hurt = m
		if hurt != null:
			HeroAI._support(w, h, hurt, dt)
			return true
	if h.goal_pos.distance_to(lead.pos) > 3.0 or h.goal_pos.distance_to(lead.pos) < 1.0:
		h.goal_pos = lead.pos + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(1.5, 2.5)
	if w.move_unit(h, h.goal_pos, dt, 0.5):
		h.goal_pos = lead.pos + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(1.5, 2.5)
	return true

# ---------------------------------------------------------------- sharing

## Party members split their winnings evenly: the members' weights are pooled, and every member
## who was there (on the payroll, or out of doors within PARTY_RANGE of `at`) gets an equal cut.
static func pool_weights(w: World, weights: Dictionary, at: Vector2) -> Dictionary:
	if w.parties.is_empty():
		return weights
	var out := weights.duplicate()
	for pid in w.parties:
		var p: Dictionary = w.parties[pid]
		var pool := 0.0
		var there: Array[int] = []
		for m in members(w, p):
			var wt: float = out.get(m.id, 0.0)
			if wt > 0.0 or m.inside_id == 0 and m.pos.distance_to(at) < Defs.PARTY_RANGE:
				there.append(m.id)
				pool += wt
		if pool <= 0.0 or there.size() < 2:
			continue
		for mid in there:
			out[mid] = pool / there.size()
	return out

# ---------------------------------------------------------------- next act

## Parties whose members march on together stay together.
static func carry(prev: World, w: World, new_ids: Dictionary) -> void:
	for pid in prev.parties:
		var p: Dictionary = prev.parties[pid]
		var ids: Array[int] = []
		for mid: int in p["members"]:
			if new_ids.has(mid):
				ids.append(int(new_ids[mid]))
		if ids.size() < 2:
			continue
		var np := {"id": w.next_party_id, "name": p["name"], "leader": int(new_ids.get(int(p["leader"]), 0)), "members": ids, "formed_day": 1}
		w.next_party_id += 1
		w.parties[np["id"]] = np
		for mid in ids:
			(w.get_unit(mid) as Hero).party_id = int(np["id"])
		_settle(w, np)
