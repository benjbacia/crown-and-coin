class_name HeroAI
## Utility AI for heroes. Each hero scores what it could do right now (bounties, hunting,
## resting, shopping, drinking, wandering) through the lens of its class, traits, needs,
## memories and friendships, then commits to the best option for a while.

const SWITCH_MARGIN := 1.25

static func update(w: World, h: Hero, dt: float) -> void:
	h.bark_timer -= dt
	h.goal_time += dt
	_update_needs(w, h, dt)

	# Indoors: rest, shop or drink, then come out.
	if h.inside_id != 0:
		_update_inside(w, h, dt)
		return

	# Panic check: drink a potion or run.
	if h.goal != "flee" and h.hp_ratio() < h.flee_threshold() and w.time - h.last_hit_time < 3.0:
		if h.potions > 0:
			h.potions -= 1
			h.hp = minf(h.max_hp, h.hp + h.max_hp * 0.4)
			h.say("*glug*", 1.5)
		else:
			_start_flee(w, h)

	h.think_timer -= dt
	if h.think_timer <= 0.0 and h.goal != "flee":
		h.think_timer = 1.0 + w.rng.randf() * 0.6
		think(w, h)

	# Self-defence: anything hitting us or right next to us gets dealt with first.
	if h.goal != "flee":
		var threat := _immediate_threat(w, h)
		if threat != null:
			w.engage(h, threat, dt)
			return

	_execute_goal(w, h, dt)

	# Stuck detection: if we're supposed to be moving but haven't, drop the goal.
	if h.pos.distance_to(h.last_pos) < 0.01 and h.goal in ["wander", "patrol", "shop", "drink", "rest"]:
		h.stuck_timer += dt
		if h.stuck_timer > 6.0:
			h.stuck_timer = 0.0
			h.path.clear()
			h.path_goal = Vector2i(-999, -999)
			h.goal = "idle"
			h.think_timer = 0.0
	else:
		h.stuck_timer = 0.0
	h.last_pos = h.pos

static func _update_needs(w: World, h: Hero, dt: float) -> void:
	if h.inside_id == 0:
		var rate := 0.45 if h.has_trait("lazy") else 0.3
		h.fatigue = minf(100.0, h.fatigue + dt * rate)
		h.hp = minf(h.max_hp, h.hp + dt * 0.25)
	h.morale = move_toward(h.morale, 55.0, dt * 0.05)
	if h.hp > h.max_hp * 0.5 and h.has_meta("near_death_flag"):
		h.remove_meta("near_death_flag")

static func _immediate_threat(w: World, h: Hero) -> Unit:
	var attacker := w.get_unit(h.last_attacker_id)
	if attacker != null and attacker.alive and w.time - h.last_hit_time < 3.0 and attacker.pos.distance_to(h.pos) < 6.0:
		return attacker
	var near := w.nearest(h.pos, w.monsters(), 2.5)
	return near

# ---------------------------------------------------------------- deciding

static func think(w: World, h: Hero) -> void:
	var options: Array = []
	var rejected := ""
	var best_rejected_reward := 0

	for f in w.active_flags():
		var o := _score_flag(w, h, f)
		if o.is_empty():
			continue
		options.append(o)
		if o["score"] < 0.3 and f.reward > best_rejected_reward:
			best_rejected_reward = f.reward
			rejected = o["why_not"]

	var risk := _risk_weight(h)
	var health := h.hp_ratio()

	# Hunt: look for trouble nearby without being paid for it.
	var prey := w.nearest(h.pos, w.monsters().filter(func(m): return w.is_explored(Vector2i(m.pos))), h.sight * 2.0)
	if prey != null:
		var danger := w.estimate_danger(prey.pos, h)
		var s := 0.3 + (0.6 if h.has_trait("glory_hound") else 0.0) + (0.15 if h.has_trait("brave") else 0.0)
		s = s * health - danger * risk * 0.4 - h.pos.distance_to(prey.pos) / 60.0
		options.append({"goal": "hunt", "target": prey.id, "score": s, "why": "Hunting a %s for the fun of it." % prey.display_name})

	# Rest.
	var fat := h.fatigue / 100.0
	var rest_s := fat * fat * 2.5 + pow(1.0 - health, 1.5) * 3.0 + (0.4 * fat if h.has_trait("lazy") else 0.0)
	var rest_at := _rest_building(w, h)
	if rest_at != null:
		options.append({"goal": "rest", "target": rest_at.id, "score": rest_s, "why": "Needs a rest at the %s." % rest_at.display_name})

	# Shop.
	var market := w.nearest(h.pos, w.buildings_of("market"))
	if market != null:
		if h.gear < Defs.GEAR_PRICES.size() and h.gold >= Defs.GEAR_PRICES[h.gear]:
			options.append({"goal": "shop", "target": market.id,
				"score": 0.9 + (0.6 if h.has_trait("show_off") else 0.0),
				"why": "Has %d gold burning a hole in their pocket." % h.gold})
		elif h.potions < 2 and h.gold >= Defs.POTION_PRICE:
			options.append({"goal": "shop", "target": market.id, "score": 0.55 + (2 - h.potions) * 0.2,
				"why": "Stocking up on potions."})

	# Drink.
	var tavern := w.nearest(h.pos, w.buildings_of("tavern"))
	if tavern != null and h.gold >= Defs.TAVERN_PRICE:
		var s := (1.0 - h.morale / 100.0) * 1.2 + (0.7 if h.has_trait("drunkard") else 0.0) + 0.1
		options.append({"goal": "drink", "target": tavern.id, "score": s, "why": "Thirsty."})

	# Wander into the unknown.
	if h.has_trait("curious") or h.is_mounted():
		var p := w.random_frontier(h.pos)
		if p.x >= 0.0:
			var s := 0.4 + (0.25 if h.has_trait("curious") else 0.0)
			options.append({"goal": "wander", "pos": p, "score": s * health, "why": "Wondering what's over the next hill."})

	options.append({"goal": "patrol", "score": 0.25, "why": "Loitering near town."})

	var best: Dictionary = options[0]
	for o in options:
		if o["score"] > best["score"]:
			best = o

	# Hysteresis: stick with the current plan unless something is clearly better.
	var current := _matching(options, h)
	if not current.is_empty() and current != best and best["score"] < current["score"] * SWITCH_MARGIN + 0.1:
		h.goal_score = current["score"]
		return
	if not current.is_empty() and current == best:
		h.goal_score = best["score"]
		return
	_commit(w, h, best)
	h.thought = best["why"]
	if rejected != "" and best["goal"] != "flag":
		h.thought += " " + rejected
		if w.rng.randf() < 0.15:
			h.say(Chronicle.bark("reject_cheap", {}, w.rng))

static func _matching(options: Array, h: Hero) -> Dictionary:
	if h.goal == "idle":
		return {}
	for o in options:
		if o["goal"] != h.goal:
			continue
		if h.goal == "flag" and o.get("flag", 0) != h.flag_id:
			continue
		if h.goal in ["hunt", "rest", "shop", "drink"] and o.get("target", 0) != h.goal_target:
			continue
		return o
	return {}

static func _risk_weight(h: Hero) -> float:
	if h.has_trait("coward"):
		return 1.8
	if h.has_trait("brave"):
		return 0.5
	return 1.0

static func _score_flag(w: World, h: Hero, f: RewardFlag) -> Dictionary:
	if f.target_id == h.id:
		return {}  # nobody gets paid to guard themselves
	var target_pos: Vector2 = f.tile
	var others := f.assigned.filter(func(id): return id != h.id)
	var share := f.reward / 100.0
	if f.type == "explore":
		share /= (1.0 + others.size())
	else:
		share /= (1.0 + 0.6 * others.size())
	for id in others:
		var rel := h.relation(id)
		if rel > 40.0:
			share *= 1.3
		elif rel < -30.0:
			share *= 1.1 if h.has_trait("greedy") else 0.7
	var pref: float = h.class_data()["prefs"][f.type]
	var greed := 1.5 if h.has_trait("greedy") else 1.0
	var wealth := 1.0 / (1.0 + h.gold / 500.0)
	var loyal := 0.6 + h.loyalty / 100.0 * 0.8
	var health := h.hp_ratio()
	if health < 0.5:
		health *= 0.6
	var danger := w.estimate_danger(target_pos, h)
	var fear := 0.0
	var lair := w.nearest(target_pos, w.lairs(), 8.0)
	if lair != null:
		fear = h.fears.get(lair.id, 0.0)
	danger *= 1.0 + fear
	var dist := h.pos.distance_to(target_pos)
	var s := share * pref * greed * wealth * loyal * health - danger * _risk_weight(h) * 0.6 - dist / 50.0
	if f.type == "escort":
		var c := w.get_unit(f.caravan_id)
		if c == null:
			return {}
		target_pos = c.pos
	var name := f.label(w)
	var why_not := ""
	if danger * _risk_weight(h) * 0.6 > share * pref * greed:
		why_not = "'%s' isn't worth dying for." % name
	elif fear > 0.3:
		why_not = "Still has nightmares about that place."
	else:
		why_not = "'%s' doesn't pay enough." % name
	var why := "Going after '%s'." % name
	var foe := w.get_unit(f.target_id)
	var foe_weapon := ""
	if foe is Monster:
		foe_weapon = foe.weapon
	elif foe is Lair:
		foe_weapon = Defs.MONSTERS[foe.def_data()["monster"]]["weapon"]
	var tri := Defs.triangle(h.weapon, foe_weapon)
	if tri > 0:
		why += " %ss make short work of %ss." % [h.weapon.capitalize(), foe_weapon]
	elif tri < 0:
		why += " Not keen on fighting %ss with a %s." % [foe_weapon, h.weapon]
	if danger > 0.8:
		why += " Looks dangerous, but the money is good."
	return {"goal": "flag", "flag": f.id, "target": f.target_id, "score": s, "why": why, "why_not": why_not}

static func _rest_building(w: World, h: Hero) -> Building:
	var tavern := w.nearest(h.pos, w.buildings_of("tavern"))
	if tavern != null and h.gold >= Defs.TAVERN_PRICE:
		return tavern
	var guild: Building = w.get_unit(h.guild_id)
	if guild != null and guild.alive and guild.built:
		return guild
	return w.castle()

static func _commit(w: World, h: Hero, o: Dictionary) -> void:
	if h.flag_id != 0 and (o["goal"] != "flag" or o.get("flag", 0) != h.flag_id):
		var old: RewardFlag = w.flags.get(h.flag_id)
		if old != null:
			old.assigned.erase(h.id)
		h.flag_id = 0
	h.goal = o["goal"]
	h.goal_target = o.get("target", 0)
	h.goal_pos = o.get("pos", h.pos)
	h.goal_score = o["score"]
	h.goal_time = 0.0
	h.path_goal = Vector2i(-999, -999)
	match h.goal:
		"flag":
			var f: RewardFlag = w.flags[o["flag"]]
			h.flag_id = f.id
			if not f.assigned.has(h.id):
				f.assigned.append(h.id)
			var key := "take_bounty_greedy" if h.has_trait("greedy") else "take_bounty"
			h.say(Chronicle.bark(key, {"gold": f.reward}, w.rng))
		"hunt":
			if w.rng.randf() < 0.4:
				h.say(Chronicle.bark("hunt", {}, w.rng))
		"rest":
			if w.rng.randf() < 0.4:
				h.say(Chronicle.bark("rest", {}, w.rng))
		"shop":
			h.say(Chronicle.bark("shop", {}, w.rng))
		"drink":
			h.say(Chronicle.bark("drink", {}, w.rng))
		"wander":
			if w.rng.randf() < 0.4:
				h.say(Chronicle.bark("explore", {}, w.rng))
		"patrol":
			h.goal_pos = _patrol_point(w, h)

static func _patrol_point(w: World, h: Hero) -> Vector2:
	var c := w.castle().pos
	var p := c + Vector2(w.rng.randf_range(-6, 6), w.rng.randf_range(-6, 6))
	return Vector2(w.nearest_passable(Vector2i(p))) + Vector2(0.5, 0.5)

static func _start_flee(w: World, h: Hero) -> void:
	if h.flag_id != 0:
		var f: RewardFlag = w.flags.get(h.flag_id)
		if f != null:
			f.assigned.erase(h.id)
		h.flag_id = 0
	var lair := w.nearest(h.pos, w.lairs(), 10.0)
	if lair != null:
		h.fears[lair.id] = minf(1.0, h.fears.get(lair.id, 0.0) + 0.4)
	h.goal = "flee"
	var safe := w.nearest(h.pos, w.buildings().filter(func(b): return b.type_id != "village"))
	h.goal_target = safe.id if safe != null else w.castle_id
	h.path_goal = Vector2i(-999, -999)
	h.thought = "Running for their life."
	h.say(Chronicle.bark("flee", {}, w.rng), 2.5)

# ---------------------------------------------------------------- doing

static func _execute_goal(w: World, h: Hero, dt: float) -> void:
	match h.goal:
		"flag":
			_do_flag(w, h, dt)
		"hunt":
			var t := w.get_unit(h.goal_target)
			if t == null or not t.alive:
				_reset(h)
			else:
				w.engage(h, t, dt)
		"rest", "shop", "drink", "flee":
			var b := w.get_unit(h.goal_target)
			if b == null or not b.alive:
				_reset(h)
				return
			if w.move_unit(h, b.pos, dt, b.radius + 0.3):
				_enter(w, h, b)
		"wander":
			if w.move_unit(h, h.goal_pos, dt, 0.6) or w.is_explored(Vector2i(h.goal_pos)) and h.pos.distance_to(h.goal_pos) < h.sight - 1.0:
				_reset(h)
		"patrol":
			if w.move_unit(h, h.goal_pos, dt, 0.5):
				h.goal_pos = _patrol_point(w, h) if w.rng.randf() < 0.02 else h.goal_pos
		_:
			pass

static func _reset(h: Hero) -> void:
	h.goal = "idle"
	h.think_timer = 0.0

static func _do_flag(w: World, h: Hero, dt: float) -> void:
	var f: RewardFlag = w.flags.get(h.flag_id)
	if f == null or not f.active:
		h.flag_id = 0
		_reset(h)
		return
	match f.type:
		"attack":
			var t := w.get_unit(f.target_id)
			if t == null or not t.alive:
				_reset(h)
				return
			w.engage(h, t, dt)
		"explore":
			if w.move_unit(h, f.tile, dt, 1.5):
				w.complete_explore(f, h)
				_reset(h)
		"defend":
			var b := w.get_unit(f.target_id)
			if b == null:
				_reset(h)
				return
			var raider := w.nearest(b.pos, w.monsters(), 7.0)
			if raider != null:
				w.engage(h, raider, dt)
			elif h.pos.distance_to(b.pos) > 4.0:
				w.move_unit(h, b.pos, dt, 3.0)
			else:
				if w.move_unit(h, h.goal_pos, dt, 0.5) or h.goal_pos.distance_to(b.pos) > 4.0:
					h.goal_pos = b.pos + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(1.5, 3.5)
			if h.pos.distance_to(b.pos) < 5.0:
				f.presence[h.id] = f.presence.get(h.id, 0.0) + dt
		"escort":
			var c := w.get_unit(f.caravan_id)
			if c == null or not c.alive:
				_reset(h)
				return
			var raider := w.nearest(c.pos, w.monsters(), 5.0)
			if raider != null:
				w.engage(h, raider, dt)
			elif h.pos.distance_to(c.pos) > 1.8:
				w.move_unit(h, c.pos + Vector2(0.8, 0.8), dt, 0.6)

static func _enter(w: World, h: Hero, b: Unit) -> void:
	h.inside_id = b.id
	h.path.clear()
	match h.goal:
		"rest", "flee":
			h.busy_timer = 0.0
			if b.type_id == "tavern" and h.gold >= Defs.TAVERN_PRICE:
				h.gold -= Defs.TAVERN_PRICE
				w.gold += Defs.TAVERN_PRICE
				w.stats["hero_spending"] += Defs.TAVERN_PRICE
			h.goal = "rest"
			h.thought = "Resting at the %s." % b.display_name
		"shop":
			h.busy_timer = 3.0
			var spent := 0
			if h.gear < Defs.GEAR_PRICES.size() and h.gold >= Defs.GEAR_PRICES[h.gear]:
				spent += Defs.GEAR_PRICES[h.gear]
				h.gold -= Defs.GEAR_PRICES[h.gear]
				h.gear += 1
				h.recompute_stats()
			while h.potions < Defs.MAX_POTIONS and h.gold >= Defs.POTION_PRICE:
				h.gold -= Defs.POTION_PRICE
				spent += Defs.POTION_PRICE
				h.potions += 1
			w.gold += spent
			w.stats["hero_spending"] += spent
			h.thought = "Spent %d gold at the market." % spent
		"drink":
			h.busy_timer = 5.0
			var cost := Defs.TAVERN_PRICE * (2 if h.has_trait("drunkard") else 1)
			cost = mini(cost, h.gold)
			h.gold -= cost
			w.gold += cost
			w.stats["hero_spending"] += cost
			h.morale = minf(100.0, h.morale + 30.0)
			h.fatigue = maxf(0.0, h.fatigue - 15.0)
			# Drinking together makes friends.
			for o in w.heroes():
				if o != h and o.inside_id == b.id:
					w._change_relation(h.id, o.id, 6.0)
			h.thought = "Having a drink at the %s." % b.display_name

static func _update_inside(w: World, h: Hero, dt: float) -> void:
	var b := w.get_unit(h.inside_id)
	if b == null or not b.alive:
		h.inside_id = 0
		_reset(h)
		return
	h.pos = b.pos
	if h.goal == "rest":
		var rate := 0.05 if b.type_id == "tavern" else 0.03
		h.hp = minf(h.max_hp, h.hp + h.max_hp * rate * dt)
		h.fatigue = maxf(0.0, h.fatigue - dt * 6.0)
		if h.hp >= h.max_hp * 0.95 and h.fatigue < 10.0:
			_leave(w, h, b)
	else:
		h.busy_timer -= dt
		if h.busy_timer <= 0.0:
			_leave(w, h, b)

static func _leave(w: World, h: Hero, b: Unit) -> void:
	h.inside_id = 0
	h.pos = b.pos + Vector2(0, b.radius + 0.4)
	h.pos = Vector2(w.nearest_passable(Vector2i(h.pos))) + Vector2(0.5, 0.5) if not w.passable(Vector2i(h.pos)) else h.pos
	h.last_pos = h.pos
	_reset(h)

# ---------------------------------------------------------------- events

static func on_hurt(w: World, h: Hero) -> void:
	if h.hp > 0.0 and h.hp < h.max_hp * 0.15 and not h.has_meta("near_death_flag"):
		h.set_meta("near_death_flag", true)
		h.near_deaths += 1
		h.say(Chronicle.bark("near_death", {}, w.rng), 3.0)
		w._check_titles(h)

static func gain_xp(w: World, h: Hero, amount: int) -> void:
	h.xp += amount
	while h.xp >= Defs.xp_for_level(h.level):
		h.xp -= Defs.xp_for_level(h.level)
		var before := [h.max_hp, h.atk, h.def, h.acc, h.dodge]
		h.level += 1
		h.recompute_stats()
		var after := [h.max_hp, h.atk, h.def, h.acc, h.dodge]
		var gains := {}
		for i in 5:
			var d := int(round(float(after[i]) - float(before[i])))
			if d > 0:
				gains[["HP", "Atk", "Def", "Hit", "Dodge"][i]] = d
		w.fx("level_up", h, {"level": h.level, "gains": gains})
		h.hp = minf(h.max_hp, h.hp + h.max_hp * 0.25)
		h.say(Chronicle.bark("level_up", {}, w.rng))
		if h.level >= Defs.PROMOTION_LEVEL and not h.promoted:
			var old := h.class_title()
			h.promoted = true
			h.recompute_stats()
			h.hp = h.max_hp
			h.say(Chronicle.bark("promoted", {}, w.rng), 3.0)
			w.fx("promoted", h, {"title": h.class_title()})
			w.chronicle("promoted", {"hero": h.full_name(), "old": old, "new": h.class_title()})
		elif h.level == 5:
			w.chronicle("level_up", {"hero": h.full_name(), "level": h.level})
