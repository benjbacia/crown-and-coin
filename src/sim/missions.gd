class_name Missions
## Side missions (Defs.SIDE_MISSIONS): optional, scripted jobs that come up during an act.
## Each one puts something on the map (a named monster, a lair, a raid, a spot in the fog) or
## sets the company a target, and the Captain answers it the usual way, with bounties.
## World.missions holds one dictionary per mission offered this act:
##   key, state ("active", "done" or "failed"), day (offered), deadline (day number, 0 for none),
##   pos, target_id, village_id, ids (guards or raiders), have, need, raid_time, raided,
##   village and target (names, kept for the story text once the units are gone).
## Missions place things with their own random numbers, so the act's map is the same with or without them.

# ---------------------------------------------------------------- queries

static func active(w: World) -> Array:
	return w.missions.filter(func(m: Dictionary) -> bool: return m["state"] == "active")

static func find(w: World, key: String) -> Dictionary:
	for m: Dictionary in w.missions:
		if m["key"] == key:
			return m
	return {}

## Whether a unit is what an open side mission is about: never poached, and marked on the map.
static func is_target(w: World, id: int) -> bool:
	for m: Dictionary in active(w):
		if int(m["target_id"]) == id:
			return true
	return false

## The open side mission a unit belongs to (its target, a guard or a raider), or {}.
static func mission_of(w: World, u: Unit) -> Dictionary:
	if u == null or not u.has_meta("mission"):
		return {}
	var m := find(w, String(u.get_meta("mission")))
	return m if not m.is_empty() and m["state"] == "active" else {}

static func days_left(w: World, m: Dictionary) -> int:
	return maxi(0, int(m["deadline"]) - w.day_number()) if int(m["deadline"]) > 0 else -1

## A mission's text with its names and numbers filled in. `field` is a key of its definition.
static func text(w: World, m: Dictionary, field: String) -> String:
	var d := Defs.side_mission(String(m["key"]))
	var reward: Dictionary = d.get("reward", {})
	var days: int = days_left(w, m) if m["state"] == "active" else int(d.get("days", 0))
	var days_text := "%d days" % days if days != 1 else "1 day"
	return String(d.get(field, "")).format({
		"village": m.get("village", "the village"), "target": m.get("target", "the target"),
		"days": days_text, "need": int(m.get("need", 0)), "have": int(m.get("have", 0)),
		"delay": int(reward.get("delay_warband", reward.get("delay_interest", 0))),
		"discount": Defs.CHARTER_DISCOUNT,
	})

## Who is asking, worded for the middle of a sentence: "the elders of Fernhollow", "Old Hask Tinwright".
static func giver(w: World, m: Dictionary) -> String:
	var g := text(w, m, "giver")
	if g.begins_with("The ") or g.begins_with("A "):
		g = g.substr(0, 1).to_lower() + g.substr(1)
	return g

## "2 of 4" for missions that count, "" for the rest.
static func progress(m: Dictionary) -> String:
	return "%d of %d" % [mini(int(m["have"]), int(m["need"])), int(m["need"])] if int(m["need"]) > 0 else ""

## What a mission pays, in words.
static func reward_text(d: Dictionary) -> String:
	var r: Dictionary = d.get("reward", {})
	var parts: Array[String] = []
	if r.has("gold"):
		parts.append("%d gold" % int(r["gold"]))
	if r.has("potions"):
		parts.append("a potion for every hero")
	if r.has("prosperity"):
		parts.append("a more prosperous village")
	if r.has("delay_warband"):
		parts.append("the next warband %d days late" % int(r["delay_warband"]))
	if r.has("delay_interest"):
		parts.append("the next interest payment %d days late" % int(r["delay_interest"]))
	if r.has("loyalty"):
		parts.append("more loyal heroes")
	if r.has("morale"):
		parts.append("better morale")
	match String(r.get("story", "")):
		"ysolde_letter":
			parts.append("Ysolde Marr will forgive the company one lost village")
		"charter":
			parts.append("hiring Morvaunt costs %d gold less" % Defs.CHARTER_DISCOUNT)
	return ", ".join(parts)

## Everything a mission's letter says: the story, how to go about it, and what it pays.
static func letter(w: World, m: Dictionary) -> String:
	var d := Defs.side_mission(String(m["key"]))
	var out := text(w, m, "offer")
	if m["state"] == "done":
		return out + "\n\n" + text(w, m, "win")
	if m["state"] == "failed":
		return out + "\n\n" + text(w, m, "lose")
	out += "\n\n%s%s. %s" % [text(w, m, "goal"), (" (%s)" % progress(m)) if progress(m) != "" else "", text(w, m, "how")]
	out += "\n\nReward: %s." % reward_text(d)
	return out

# ---------------------------------------------------------------- offering

## Each morning: offer the next side mission that is due, one a day, while there is room.
static func daily(w: World) -> void:
	if w.game_over or active(w).size() >= Defs.MISSION_MAX_ACTIVE:
		return
	for d: Dictionary in Defs.side_missions(w.act):
		if not find(w, String(d["key"])).is_empty() or w.day_number() < int(d["from_day"]):
			continue
		if _ready(w, d) and offer(w, d) != {}:
			return

static func _ready(w: World, d: Dictionary) -> bool:
	var needs: Dictionary = d.get("needs", {})
	if _villages(w).size() < int(needs.get("visited", 0)):
		return false
	if needs.has("hero") and w.story_hero(String(needs["hero"])) == null:
		return false
	return true

static func _villages(w: World) -> Array:
	return w.buildings_of("village").filter(func(b: Building) -> bool: return b.visited)

## Sets a side mission going. Returns its record, or {} if the map has no room for it today.
static func offer(w: World, d: Dictionary) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash([w.seed_value, w.act, String(d["key"]), w.day_number()])
	var m := {"key": d["key"], "state": "active", "day": w.day_number(), "deadline": 0, "pos": Vector2(-1, -1), "target_id": 0,
		"village_id": 0, "ids": [], "have": 0, "need": int(d.get("need", 0)), "raid_time": -1.0, "raided": false, "village": "", "target": ""}
	if int(d.get("days", 0)) > 0:
		m["deadline"] = w.day_number() + int(d["days"])
	var ok := false
	match String(d["kind"]):
		"find": ok = _setup_find(w, d, m, r)
		"slay": ok = _setup_slay(w, d, m, r)
		"raze": ok = _setup_raze(w, d, m, r)
		"defend", "escort": ok = _setup_village(w, d, m, r)
		"kills", "villages", "town": ok = true
	if not ok:
		return {}
	if d["kind"] == "defend":
		m["raid_time"] = w.day() + float((d["raid"] as Dictionary)["after"])
	w.missions.append(m)
	_count(w, m)
	w.stats["missions_offered"] = int(w.stats.get("missions_offered", 0)) + 1
	w.chronicle("mission_offered", {"from": giver(w, m), "title": d["title"]})
	w.fx("alert", w.castle(), {"text": "A side mission: %s. %s." % [d["title"], text(w, m, "goal")], "mission": d["key"]})
	return m

static func _pick_village(w: World, d: Dictionary, r: RandomNumberGenerator) -> Building:
	var vs := _villages(w)
	if vs.is_empty():
		return null
	var c := w.castle().pos
	vs.sort_custom(func(a: Building, b: Building) -> bool: return a.pos.distance_to(c) < b.pos.distance_to(c))
	match String(d.get("village", "")):
		"far": return vs[-1]
		"near": return vs[0]
	return vs[r.randi() % vs.size()]

## A passable tile reachable from the fort, between min_d and max_d of `near`, away from the fort's
## bolts and clear of buildings and lairs. size 2 leaves room for a lair. (-1, -1) if nowhere fits.
static func _spot(w: World, r: RandomNumberGenerator, near: Vector2, min_d: float, max_d: float, size := 1, fogged := false) -> Vector2i:
	var c := w.castle().pos
	for attempt in 300:
		var p := near + Vector2.from_angle(r.randf() * TAU) * r.randf_range(min_d, max_d + attempt * 0.02)
		var t := Vector2i(p)
		if t.x < 4 or t.y < 4 or t.x > World.W - 6 or t.y > World.H - 6 or Vector2(t).distance_to(c) < 10.0:
			continue
		if fogged and attempt < 200 and w.is_explored(t):
			continue
		if not w._footprint_free(t, size, size) or not w._reachable(Vector2i(c), t):
			continue
		var at := Vector2(t) + Vector2(0.5, 0.5)
		if w.lairs().any(func(l: Lair) -> bool: return l.pos.distance_to(at) < 5.0):
			continue
		return t
	return Vector2i(-1, -1)

static func _setup_find(w: World, d: Dictionary, m: Dictionary, r: RandomNumberGenerator) -> bool:
	var dist: Array = d["dist"]
	var t := _spot(w, r, w.castle().pos, float(dist[0]), float(dist[1]), 1, true)
	if t.x < 0 or w.is_explored(t):
		return false
	m["pos"] = Vector2(t) + Vector2(0.5, 0.5)
	return true

static func _setup_village(w: World, d: Dictionary, m: Dictionary, r: RandomNumberGenerator) -> bool:
	var v := _pick_village(w, d, r)
	if v == null:
		return false
	m["village_id"] = v.id
	m["village"] = v.display_name
	m["pos"] = v.pos
	return true

static func _setup_slay(w: World, d: Dictionary, m: Dictionary, r: RandomNumberGenerator) -> bool:
	var near := w.castle().pos
	if int((d.get("needs", {}) as Dictionary).get("visited", 0)) > 0:
		if not _setup_village(w, d, m, r):
			return false
		near = (w.get_unit(int(m["village_id"])) as Building).pos
	var dist: Array = d["dist"]
	var t := _spot(w, r, near, float(dist[0]), float(dist[1]))
	if t.x < 0:
		return false
	var at := Vector2(t) + Vector2(0.5, 0.5)
	var lead := w.make_monster(String(d["monster"]), int(d.get("level", 1)), at)
	lead.display_name = String(d["name"])
	lead.max_hp *= float(d.get("hp", 1.0))
	lead.hp = lead.max_hp
	lead.atk *= float(d.get("atk", 1.0))
	lead.xp_value = int(lead.xp_value * Defs.MISSION_LEAD_SPOILS)
	lead.gold_value = int(lead.gold_value * Defs.MISSION_LEAD_SPOILS)
	lead.radius = 0.45
	lead.home = at
	lead.set_meta("mission", d["key"])
	lead.set_meta("mission_lead", true)
	for i in int(d.get("guards", 0)):
		var gp := Vector2(w.nearest_passable(Vector2i(at + Vector2.from_angle(r.randf() * TAU) * 1.5))) + Vector2(0.5, 0.5)
		var g := w.make_monster(String(d["monster"]), int(d.get("level", 1)), gp)
		g.home = at
		g.set_meta("mission", d["key"])
		(m["ids"] as Array).append(g.id)
	m["target_id"] = lead.id
	m["target"] = lead.display_name
	m["pos"] = at
	w.reveal(at, 4.0)
	return true

static func _setup_raze(w: World, d: Dictionary, m: Dictionary, r: RandomNumberGenerator) -> bool:
	var c := w.castle().pos
	var l: Lair = null
	if d.get("existing", false):
		# A lair the company already knows about, the nearest that isn't on the doorstep.
		var known := w.lairs().filter(func(x: Lair) -> bool:
			return w.is_explored(Vector2i(x.pos)) and x.id != w.hold_id and not w.vault_ids.has(x.id) and not x.is_town() \
				and not x.has_meta("mission") and x.pos.distance_to(c) >= 10.0)
		l = w.nearest(c, known)
		if l == null:
			return false
	else:
		var t := Vector2i(-1, -1)
		var hold := w.hold()
		if d.get("where", "") == "road" and hold != null:
			t = _spot(w, r, c.lerp(hold.pos, 0.5), 0.0, 8.0, 2)
		if t.x < 0:
			var dist: Array = d.get("dist", [22.0, 32.0])
			t = _spot(w, r, c, float(dist[0]), float(dist[1]), 2)
		if t.x < 0:
			return false
		l = w.add_lair(String(d["lair"]), t)
		for i in 2:
			var g := w.spawn_monster(l)
			g.set_meta("mission", d["key"])
		w.reveal(l.pos, 4.0)
	l.set_meta("mission", d["key"])
	m["target_id"] = l.id
	m["target"] = l.display_name
	m["pos"] = l.pos
	return true

# ---------------------------------------------------------------- progress

## Called twice a second: checks every open mission against the world.
static func update(w: World) -> void:
	for m: Dictionary in active(w):
		var d := Defs.side_mission(String(m["key"]))
		_count(w, m)
		var t := w.get_unit(int(m["target_id"]))
		var v := w.get_unit(int(m["village_id"]))
		match String(d["kind"]):
			"find":
				if w.is_explored(Vector2i(m["pos"])):
					_finish(w, m, true)
			"slay", "raze":
				if t == null or not t.alive:
					_finish(w, m, true)
				else:
					m["pos"] = t.pos
			"defend":
				if v == null or not v.alive:
					_finish(w, m, false)
				elif not m["raided"]:
					if w.day() >= float(m["raid_time"]):
						_send_raid(w, d, m, v as Building)
				elif not (m["ids"] as Array).any(func(id: int) -> bool: return w.units.has(id) and w.units[id].alive):
					_finish(w, m, true)
			"escort":
				if v == null or not v.alive:
					_finish(w, m, false)
			"kills", "villages", "town":
				if int(m["have"]) >= int(m["need"]):
					_finish(w, m, true)
		if m["state"] == "active" and int(m["deadline"]) > 0 and w.day_number() >= int(m["deadline"]):
			# Time is up. A village still standing has been defended; anything else has got away.
			_finish(w, m, d["kind"] == "defend" and m["raided"])

static func _count(w: World, m: Dictionary) -> void:
	match String(Defs.side_mission(String(m["key"]))["kind"]):
		"villages": m["have"] = _villages(w).size()
		"town": m["have"] = w.town_size()

static func on_monster_killed(w: World, _mon: Monster) -> void:
	for m: Dictionary in active(w):
		if Defs.side_mission(String(m["key"]))["kind"] == "kills":
			m["have"] = int(m["have"]) + 1

## An Escort caravan has reached a village.
static func on_escort(w: World, village: Unit) -> void:
	for m: Dictionary in active(w):
		if Defs.side_mission(String(m["key"]))["kind"] == "escort" and int(m["village_id"]) == village.id:
			_finish(w, m, true)

static func _send_raid(w: World, d: Dictionary, m: Dictionary, v: Building) -> void:
	var raid: Dictionary = d["raid"]
	var r := RandomNumberGenerator.new()
	r.seed = hash([w.seed_value, w.act, String(d["key"]), "raid"])
	var t := _spot(w, r, v.pos, 12.0, 16.0)
	if t.x < 0:
		t = w.nearest_passable(Vector2i(v.pos + Vector2(12, 0)))
	for i in int(raid["count"]):
		var at := Vector2(w.nearest_passable(t + Vector2i(i % 2, i / 2))) + Vector2(0.5, 0.5)
		var mon := w.make_monster(String(raid["monster"]), int(raid.get("level", 1)), at)
		mon.warband = true
		mon.raiding = true
		mon.march_id = v.id
		mon.set_meta("mission", d["key"])
		(m["ids"] as Array).append(mon.id)
	m["raided"] = true
	w.chronicle("mission_raid", {"village": v.display_name, "count": int(raid["count"])})
	w.fx("alert", v, {"text": "Raiders are marching on %s!" % v.display_name})

# ---------------------------------------------------------------- endings

static func _finish(w: World, m: Dictionary, won: bool) -> void:
	var d := Defs.side_mission(String(m["key"]))
	m["state"] = "done" if won else "failed"
	m["ended"] = w.day_number()
	var key := "missions_done" if won else "missions_failed"
	w.stats[key] = int(w.stats.get(key, 0)) + 1
	if not won:
		_on_fail(w, d, m)
	_apply(w, m, d.get("reward" if won else "penalty", {}))
	var line := text(w, m, "win" if won else "lose")
	if line != "":
		w.chronicle_text(line)
	var t := w.get_unit(int(m["target_id"]))
	if t != null:
		t.remove_meta("mission_lead")
	var paid := reward_text(d)
	if won:
		w.fx("alert", w.castle(), {"text": "Side mission done: %s. %s." % [d["title"], paid.substr(0, 1).to_upper() + paid.substr(1)]})
	else:
		w.fx("alert", w.castle(), {"text": "Side mission failed: %s." % d["title"]})

## What happens to a mission's target when the company runs out of time.
static func _on_fail(w: World, d: Dictionary, m: Dictionary) -> void:
	var t := w.get_unit(int(m["target_id"]))
	match String(d.get("on_fail", "")):
		"leaves":
			for id: int in [int(m["target_id"])] + (m["ids"] as Array):
				var u: Unit = w.units.get(id)
				if u != null:
					u.alive = false
		"lances":
			if t is Lair and t.alive:
				for mid in (t as Lair).spawned:
					var mon: Monster = w.units.get(mid)
					if mon != null and mon.alive:
						mon.alive = false
				t.damage_by.clear()
				t.set_meta("poached", true)
				w._kill(t, null)

static func _apply(w: World, m: Dictionary, r: Dictionary) -> void:
	var g := int(r.get("gold", 0))
	if g != 0:
		g = maxi(g, -w.gold)
		if g > 0:
			w.earn("missions", g)
		else:
			w.spend("missions", -g)
		w.stats["mission_gold"] = int(w.stats.get("mission_gold", 0)) + g
	for h: Hero in w.heroes():
		h.loyalty = clampf(h.loyalty + float(r.get("loyalty", 0.0)), 0.0, 100.0)
		h.morale = clampf(h.morale + float(r.get("morale", 0.0)), 0.0, 100.0)
		h.potions = mini(maxi(h.potions, Defs.MAX_POTIONS), h.potions + int(r.get("potions", 0)))
	var v := w.get_unit(int(m["village_id"]))
	if v is Building and v.alive and r.has("prosperity"):
		v.prosperity = clampf(v.prosperity + float(r["prosperity"]), 0.3, Defs.PROSPERITY_MAX)
	if r.has("delay_warband") and w.hold() != null:
		w.next_warband_day = maxi(w.next_warband_day, w.day_number()) + int(r["delay_warband"])
	if r.has("delay_interest"):
		w.last_interest_day += int(r["delay_interest"])
	if r.has("story"):
		w.story[String(r["story"])] = true
