class_name TownLife
## The town's people and its mood. Townsfolk (Townsman) fill the fort and villages with peasants,
## haulers, guards and children; the town's spirit rises with victories and homecomings and falls
## with losses and monsters at the gate, and the view dresses the town to match (banners, bells,
## boarded windows). None of this changes a rule: no gold, no heroes, no fights, and it uses its own
## random numbers (World.folk_rng), so a campaign plays out the same with or without it.

const MOODS := ["dire", "uneasy", "steady", "thriving"]

## "thriving", "steady", "uneasy" or "dire".
static func mood(w: World) -> String:
	var s := w.town_spirit
	if s >= Defs.TOWN_THRIVING:
		return "thriving"
	if s >= Defs.TOWN_STEADY:
		return "steady"
	if s >= Defs.TOWN_UNEASY:
		return "uneasy"
	return "dire"

static func festive(w: World) -> bool:
	return w.time < w.town_festival_until

static func gloomy(w: World) -> bool:
	return w.time < w.town_gloom_until

static func folk_out(w: World) -> Array:
	return w.folk.filter(func(f: Townsman) -> bool: return not f.inside)

# ---------------------------------------------------------------- news (called by the World)

## Something big was won: bunting goes up and the bells ring.
static func celebrate(w: World, kind: String, what: String) -> void:
	_ensure(w)
	var was := festive(w)
	w.town_festival_until = maxf(w.town_festival_until, w.time + float(Defs.TOWN_FESTIVAL.get(kind, 30.0)))
	w.town_gloom_until = minf(w.town_gloom_until, w.time)
	w.town_spirit = minf(100.0, w.town_spirit + (14.0 if kind == "lair" else 22.0))
	var c := w.castle()
	if c != null:
		w.fx("bells", c, {"big": kind != "lair"})
	if not was and kind != "lair":
		_log(w, "town_festival", {"what": what})
	for f: Townsman in folk_out(w):
		if c != null and f.pos.distance_squared_to(c.pos) < 400.0:
			_cheer(w, f, f.pos, 4.0 + w.folk_rng.randf() * 2.0)

## Something was lost: the town holds its breath.
static func mourn(w: World, kind: String) -> void:
	_ensure(w)
	w.town_gloom_until = maxf(w.town_gloom_until, w.time + float(Defs.TOWN_GLOOM.get(kind, 30.0)))
	w.town_spirit = maxf(0.0, w.town_spirit - (10.0 if kind == "hero" else 6.0))

# ---------------------------------------------------------------- the clock

static func update(w: World, dt: float) -> void:
	if not w.town_life_on or w.castle() == null:
		return
	_ensure(w)
	w.folk_clock -= dt
	if w.folk_clock <= 0.0:
		w.folk_clock = 0.5
		_think(w)
	# The spirit drifts toward what the news says it should be.
	var target := _target_spirit(w)
	w.town_spirit = move_toward(w.town_spirit, target, Defs.TOWN_SPIRIT_DRIFT * dt)
	for f: Townsman in w.folk:
		if not f.inside:
			_move(w, f, dt)

static func _ensure(w: World) -> void:
	if w.folk_ready:
		return
	w.folk_ready = true
	w.folk_rng.seed = w.seed_value * 31 + 17
	w.folk.clear()

## What the spirit is settling toward: calm, plus good news, minus bad news and monsters at the gates.
static func _target_spirit(w: World) -> float:
	var t := 58.0
	if festive(w):
		t += 32.0
	if gloomy(w):
		t -= 26.0
	t -= minf(2.0, float(w.folk_frightened)) * Defs.TOWN_FEAR_EACH
	var hs := w.heroes()
	if hs.is_empty():
		t -= 12.0
	else:
		var morale := 0.0
		for h: Hero in hs:
			morale += h.morale
		morale /= hs.size()
		t += clampf((morale - 55.0) * 0.25, -6.0, 8.0)
	return clampf(t, 0.0, 100.0)

# ---------------------------------------------------------------- thinking every half second

static func _think(w: World) -> void:
	var before := mood(w)
	_count_fear(w)
	_homecomings(w)
	_staff(w)
	var after := mood(w)
	if before != after:
		_mood_changed(w, before, after)
	var frac := _out_share(w)
	var monsters := w.monsters()
	var heroes := w.heroes().filter(func(h: Hero) -> bool: return h.inside_id == 0)
	var night := w.is_night()
	for f: Townsman in w.folk:
		var want_out := _wants_out(w, f, frac)
		if f.inside:
			# They come out one and two at a time, not all at the stroke of dawn.
			if want_out and w.time >= f.hide_until and w.folk_rng.randf() < 0.3:
				_emerge(w, f)
			continue
		f.lantern = night
		if not want_out and f.state not in ["going_in", "flee"]:
			if w.folk_rng.randf() < 0.35:
				_go_in(w, f)
		elif f.state != "going_in":
			_scare(w, f, monsters)
			if f.state == "idle" and f.wait <= 0.0:
				_pick_errand(w, f, heroes)
			elif f.role == "child" and f.state in ["walk", "idle"] and f.errand != -1:
				_child_follow(w, f, heroes)

static func _mood_changed(w: World, before: String, after: String) -> void:
	if w.time < Defs.DAY_LENGTH:
		return
	if after == "dire":
		_log(w, "town_shutters", {})
	elif before == "dire" and after in ["steady", "thriving", "uneasy"]:
		_log(w, "town_reopens", {})

## Monsters near the fort or a village frighten the town (counted for the spirit).
static func _count_fear(w: World) -> void:
	var places: Array = [w.castle()] + w.buildings_of("village")
	var n := 0
	for m: Monster in w.monsters():
		for p: Unit in places:
			if p.pos.distance_squared_to(m.pos) < Defs.TOWN_MONSTER_RADIUS * Defs.TOWN_MONSTER_RADIUS:
				n += 1
				break
	w.folk_frightened = n

## Heroes who have been away and come back together bring the crowd out to cheer.
static func _homecomings(w: World) -> void:
	var c := w.castle()
	var back: Array[Hero] = []
	for h: Hero in w.heroes():
		var d := h.pos.distance_to(c.pos)
		if d > Defs.TOWN_AWAY_RADIUS:
			w.folk_away[h.id] = true
		elif d < Defs.TOWN_HOME_RADIUS and w.folk_away.has(h.id):
			w.folk_away.erase(h.id)
			back.append(h)
	if back.is_empty():
		return
	var party := false
	var centre := Vector2.ZERO
	for h: Hero in back:
		centre += h.pos
		party = party or h.party_id != 0
	centre /= back.size()
	if (back.size() < 2 and not party) or w.time < w.folk_cheer_ready or w.is_night():
		return
	w.folk_cheer_ready = w.time + Defs.TOWN_HOMECOMING_COOLDOWN
	w.fx("homecoming", c, {"pos": centre, "count": back.size()})
	var names: Array[String] = []
	for h: Hero in back:
		names.append(h.display_name)
	if w.time >= w.folk_chronicle_ready and mood(w) != "dire":
		w.folk_chronicle_ready = w.time + Defs.DAY_LENGTH * 2.0
		_log(w, "town_homecoming", {"heroes": w._join(names)})
	# Anyone who can come out does, and gathers round them.
	for f: Townsman in w.folk:
		if f.inside and f.role != "guard" and mood(w) != "dire" and w.folk_rng.randf() < 0.7 and f.pos.distance_to(centre) < 22.0:
			_emerge(w, f)
		if not f.inside and f.pos.distance_to(centre) < 22.0 and f.state != "flee":
			var spot := centre + Vector2.from_angle(w.folk_rng.randf() * TAU) * w.folk_rng.randf_range(1.6, 3.4)
			_cheer(w, f, spot, 7.0 + w.folk_rng.randf() * 3.0)

# ---------------------------------------------------------------- who is in the town

## The places in the roster: [{slot, role, post, pri, alarm}]. A person with priority `pri` is out
## of doors when `pri` is below the share the mood allows; alarm guards come out only in bad times.
static func roster(w: World) -> Array:
	var out: Array = []
	var c := w.castle()
	for i in 3:
		out.append({"slot": "peasant:%d:%d" % [c.id, i], "role": "peasant", "post": c.id, "pri": 0.1 + 0.2 * i})
	for i in 2:
		out.append({"slot": "hauler:%d:%d" % [c.id, i], "role": "hauler", "post": c.id, "pri": 0.15 + 0.3 * i})
	for i in 2:
		out.append({"slot": "guard:%d:%d" % [c.id, i], "role": "guard", "post": c.id, "pri": -1.0})
	for i in 2:
		out.append({"slot": "alarm:%d:%d" % [c.id, i], "role": "guard", "post": c.id, "pri": -1.0, "alarm": true})
	for i in 2:
		out.append({"slot": "child:%d:%d" % [c.id, i], "role": "child", "post": c.id, "pri": 0.3 + 0.35 * i})
	for t: String in ["market", "tavern", "temple", "blacksmith", "trading_post"]:
		for b: Building in w.buildings_of(t):
			out.append({"slot": "peasant:%d:0" % b.id, "role": "peasant", "post": b.id, "pri": 0.25})
	for v: Building in w.buildings_of("village"):
		var tier := World.settlement_tier(v)
		var n := 1 if tier == "hamlet" else (2 if tier == "village" else 3)
		for i in n:
			out.append({"slot": "peasant:%d:%d" % [v.id, i], "role": "peasant", "post": v.id, "pri": 0.2 + 0.25 * i})
		if tier != "hamlet":
			out.append({"slot": "child:%d:0" % v.id, "role": "child", "post": v.id, "pri": 0.5})
		if tier == "town":
			out.append({"slot": "hauler:%d:0" % v.id, "role": "hauler", "post": v.id, "pri": 0.35})
			out.append({"slot": "guard:%d:0" % v.id, "role": "guard", "post": v.id, "pri": -1.0})
	return out.slice(0, Defs.TOWN_MAX_FOLK)

static func _staff(w: World) -> void:
	var want := roster(w)
	var keep := {}
	for r: Dictionary in want:
		keep[r["slot"]] = r
	# Whoever's place has gone (a village burned) leaves with the rest of the town's belongings.
	w.folk = w.folk.filter(func(f: Townsman) -> bool: return keep.has(f.slot))
	var have := {}
	for f: Townsman in w.folk:
		have[f.slot] = f
		var r: Dictionary = keep[f.slot]
		f.role = String(r["role"])
		f.post = int(r["post"])
		f.pri = float(r["pri"]) + float(f.look % 100) / 2000.0
		f.alarm = bool(r.get("alarm", false))
	for r: Dictionary in want:
		if have.has(r["slot"]):
			continue
		var home := w.get_unit(int(r["post"]))
		var f := Townsman.new()
		w.folk_next_id += 1
		f.id = w.folk_next_id
		f.slot = r["slot"]
		f.role = r["role"]
		f.post = int(r["post"])
		f.pri = float(r["pri"])
		f.alarm = bool(r.get("alarm", false))
		f.look = w.folk_rng.randi()
		f.pos = _door(w, home, f)
		f.speed = 1.5 if f.role == "child" else (1.0 if f.role == "hauler" else 1.2) * (0.9 + 0.2 * w.folk_rng.randf())
		f.inside = true
		w.folk.append(f)

## The share of the town out of doors: the mood sets it, a festival or a homecoming opens the doors wider,
## and the night shuts them (guards still walk).
static func _out_share(w: World) -> float:
	var s: float = Defs.TOWN_FOLK_OUT[mood(w)]
	if festive(w):
		s += 0.3
	if w.time < w.folk_cheer_ready - Defs.TOWN_HOMECOMING_COOLDOWN + 12.0:
		s += 0.3
	if w.is_night():
		s = 0.0
	return s

static func _wants_out(w: World, f: Townsman, share: float) -> bool:
	if f.role == "guard":
		if f.alarm:
			return mood(w) in ["uneasy", "dire"] or w.folk_frightened > 0
		return true
	return f.pri < share

# ---------------------------------------------------------------- what folk do

static func _door(w: World, home: Unit, f: Townsman) -> Vector2:
	if home == null:
		return w.castle().pos + Vector2(0, 2.4)
	var r := home.radius + 0.8
	for k in 14:
		var p: Vector2 = home.pos + Vector2.from_angle(w.folk_rng.randf() * TAU) * (r + 0.3 * (k / 5))
		if _walkable(w, p):
			return p
	return home.pos + Vector2(0, r + 1.0)

static func _walkable(w: World, p: Vector2) -> bool:
	var t := Vector2i(p)
	return w.passable(t) and not w.building_tiles.has(t) and t.x >= 0 and t.y >= 0 and t.x < World.W and t.y < World.H

static func _emerge(w: World, f: Townsman) -> void:
	var home := w.get_unit(f.post)
	f.inside = false
	f.state = "idle"
	f.pos = _door(w, home, f)
	f.path.clear()
	f.wait = w.folk_rng.randf() * 2.0
	f.carrying = false
	f.lantern = w.is_night()

static func _go_in(w: World, f: Townsman) -> void:
	var home := w.get_unit(f.post)
	if home == null:
		f.inside = true
		return
	f.state = "going_in"
	_set_goal(w, f, _door(w, home, f))

static func _set_goal(w: World, f: Townsman, p: Vector2) -> void:
	f.goal = p
	f.path.clear()
	if f.pos.distance_to(p) > 2.5:
		var from := w.nearest_passable(Vector2i(f.pos))
		var to := w.nearest_passable(Vector2i(p))
		var ids := w.astar.get_id_path(from, to)
		for c: Vector2i in ids:
			f.path.append(c)
		if not f.path.is_empty():
			f.path.remove_at(0)
	if f.state not in ["going_in", "flee", "cheer"]:
		f.state = "walk"

static func _cheer(w: World, f: Townsman, spot: Vector2, secs: float) -> void:
	if f.inside or f.state == "flee":
		return
	f.cheer_until = w.time + secs
	f.state = "walk"
	f.wait = 0.0
	f.errand = -1   # -1: heading for a cheering spot
	_set_goal(w, f, spot if _walkable(w, spot) else f.pos)

## Frightened folk run for their door; they come back out a few seconds after the monster has gone.
static func _scare(w: World, f: Townsman, monsters: Array) -> void:
	if f.role == "guard" or f.state == "flee":
		return
	for m: Monster in monsters:
		if m.pos.distance_squared_to(f.pos) < Defs.TOWN_FEAR_FLEE * Defs.TOWN_FEAR_FLEE:
			f.state = "flee"
			f.speed = 2.2
			f.hide_until = w.time + 6.0
			f.carrying = false
			_set_goal(w, f, _door(w, w.get_unit(f.post), f))
			return

static func _pick_errand(w: World, f: Townsman, heroes: Array) -> void:
	var home := w.get_unit(f.post)
	if home == null:
		return
	f.errand = 0
	match f.role:
		"guard":
			var ring := home.radius + 2.6
			f.patrol_i = (f.patrol_i + 1) % 4
			var a := TAU * (float(f.patrol_i) / 4.0) + float(f.look % 7) * 0.2
			var p: Vector2 = home.pos + Vector2.from_angle(a) * ring
			if _walkable(w, p):
				_set_goal(w, f, p)
			f.wait = 2.0 + w.folk_rng.randf() * 2.0
		"hauler":
			if f.carrying:
				f.carrying = false
				f.wait = 1.5
				_set_goal(w, f, _door(w, home, f))
			else:
				var other := _other_place(w, f, home)
				f.carrying = true
				f.errand = other.id
				_set_goal(w, f, _door(w, other, f))
			f.wait = 1.0 + w.folk_rng.randf()
		"child":
			if not _child_follow(w, f, heroes):
				var p: Vector2 = home.pos + Vector2.from_angle(w.folk_rng.randf() * TAU) * w.folk_rng.randf_range(2.0, 5.0)
				if _walkable(w, p):
					_set_goal(w, f, p)
				f.wait = 0.5 + w.folk_rng.randf() * 1.5
		_:
			var p: Vector2 = home.pos + Vector2.from_angle(w.folk_rng.randf() * TAU) * w.folk_rng.randf_range(2.0, 6.0)
			if w.folk_rng.randf() < 0.3:
				var mates := w.buildings().filter(func(b: Building) -> bool: return b.type_id in ["market", "tavern", "temple", "blacksmith", "castle"] and b.pos.distance_to(home.pos) < 14.0)
				if not mates.is_empty():
					var b: Building = mates[w.folk_rng.randi() % mates.size()]
					p = _door(w, b, f)
			if _walkable(w, p):
				_set_goal(w, f, p)
			f.wait = 2.0 + w.folk_rng.randf() * 4.0

## A hauler's other end: the nearest other place of the town, or the fort for a village.
static func _other_place(w: World, f: Townsman, home: Unit) -> Unit:
	var best: Unit = null
	var best_d := INF
	for b: Building in w.buildings():
		if b.id == home.id or not b.type_id in ["castle", "village", "market", "blacksmith", "tavern", "trading_post"]:
			continue
		var d := b.pos.distance_to(home.pos)
		if d < best_d and d < 40.0 and (b.id != f.errand or w.folk_rng.randf() < 0.3):
			best = b
			best_d = d
	return best if best != null else home

## Children run after the nearest hero out in the town, a few steps behind.
static func _child_follow(w: World, f: Townsman, heroes: Array) -> bool:
	var best: Hero = null
	var best_d := 9.0
	for h: Hero in heroes:
		var d := h.pos.distance_to(f.pos)
		if d < best_d:
			best = h
			best_d = d
	if best == null or best.pos.distance_to(w.castle().pos) > 30.0:
		f.follow_id = 0
		return false
	f.follow_id = best.id
	if best_d > 2.0:
		var behind := best.pos - (best.pos - f.pos).normalized() * 1.6
		if _walkable(w, behind):
			_set_goal(w, f, behind)
	f.wait = 0.5
	return true

static func _move(w: World, f: Townsman, dt: float) -> void:
	f.wait -= dt
	if f.state == "cheer":
		if w.time >= f.cheer_until:
			f.state = "idle"
		return
	if f.state == "idle" or f.state == "work":
		return
	var next := f.goal
	if not f.path.is_empty():
		next = Vector2(f.path[0]) + Vector2(0.5, 0.5)
		if f.pos.distance_to(next) < 0.25:
			f.path.remove_at(0)
			next = Vector2(f.path[0]) + Vector2(0.5, 0.5) if not f.path.is_empty() else f.goal
	if f.pos.distance_to(f.goal) < 0.3 and f.path.is_empty():
		_arrive(w, f)
		return
	var step := f.speed * dt
	var heading := next - f.pos
	if heading.length() > 0.01:
		f.facing = f.facing.lerp(heading.normalized(), minf(1.0, dt * 8.0))
	var np := f.pos.move_toward(next, step)
	if _walkable(w, np):
		f.pos = np
		f.stuck = 0
	else:
		f.stuck += 1
		if f.stuck > 8:
			f.pos = _door(w, w.get_unit(f.post), f)
			f.state = "idle"
			f.path.clear()
			f.stuck = 0

static func _arrive(w: World, f: Townsman) -> void:
	f.path.clear()
	match f.state:
		"going_in":
			f.inside = true
			f.state = "idle"
		"flee":
			f.inside = true
			f.state = "idle"
			f.speed = 1.2
		_:
			f.wait = maxf(f.wait, 1.0 + w.folk_rng.randf() * 2.5)
			if f.errand == -1 and w.time < f.cheer_until:
				f.state = "cheer"
			else:
				f.state = "idle"
				f.errand = 0 if f.errand == -1 else f.errand

static func _log(w: World, key: String, data: Dictionary) -> void:
	var text := Chronicle.entry(key, data, w.folk_rng)
	w.log_entries.append({"day": w.day_number(), "text": text})
	w.logged.emit(text)
