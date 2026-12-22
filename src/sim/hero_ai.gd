class_name HeroAI
## Utility AI for heroes. Each hero scores what it could do right now (bounties, hunting,
## resting, shopping, drinking, wandering) through the lens of its class, traits, needs,
## memories and friendships, then commits to the best option for a while.
## A class's temperament (Defs.TEMPERAMENTS) colours all of it: what it likes doing, what it
## hunts, where it loiters, and which events feed its motive (see feel()).

const SWITCH_MARGIN := 1.25

static func update(w: World, h: Hero, dt: float) -> void:
	h.bark_timer -= dt
	h.goal_time += dt
	_update_needs(w, h, dt)

	# Indoors: rest, shop or drink, then come out.
	if h.inside_id != 0:
		_update_inside(w, h, dt)
		return

	# Badly hurt in a fight: a guild skill may get them out of it.
	if h.hp_ratio() < Defs.SKILL_LOW_HP and w.time - h.last_hit_time < 3.0 and not h.skills.is_empty():
		Skills.on_low_hp(w, h)
	# Panic check: drink a potion or run.
	if h.goal != "flee" and h.hp_ratio() < _flee_line(w, h) and w.time - h.last_hit_time < 3.0 and not h.has_buff("hold", w.time):
		if h.potions > 0:
			h.potions -= 1
			h.hp = minf(h.max_hp, h.hp + h.max_hp * 0.4)
			h.say("*glug*", 1.5)
		else:
			_start_flee(w, h)

	h.think_timer -= dt
	if h.call_key != "" and h.goal != "flee":
		# Called by a guild power: no second thoughts until the work is done.
		h.goal = "call"
		h.think_timer = 0.5
	elif h.think_timer <= 0.0 and h.goal != "flee":
		h.think_timer = 1.0 + w.rng.randf() * 0.6
		think(w, h)

	# A called hero who has reached the spot does what they came for before anything else.
	if h.goal == "call" and Powers.at_call(w, h):
		Powers.do_call(w, h, dt)
		h.last_pos = h.pos
		return

	# Self-defence: anything hitting us or right next to us gets dealt with first.
	if h.goal != "flee":
		var threat := _immediate_threat(w, h)
		if threat != null:
			if h.can_fight():
				w.engage(h, threat, dt)
				return
			# Healers and dancers step away from the fighting.
			if threat.pos.distance_to(h.pos) < 2.2:
				var away := h.pos + (h.pos - threat.pos).normalized() * 3.0
				w.move_unit(h, away, dt, 0.3)
				return

	_execute_goal(w, h, dt)

	# Stuck detection: if we're supposed to be moving but haven't, drop the goal.
	if h.pos.distance_to(h.last_pos) < 0.01 and h.goal in ["wander", "prowl", "patrol", "shop", "repair", "drink", "brawl", "rest", "open", "rob"] and h.watch_timer <= 0.0:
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
		if h.hp < h.max_hp and w.time - h.last_hit_time > 3.0:
			for t: Building in w.buildings_of("temple"):
				if t.built and t.pos.distance_to(h.pos) < Defs.TEMPLE_AURA:
					h.hp = minf(h.max_hp, h.hp + h.max_hp * Defs.TEMPLE_REGEN * dt)
					break
	_update_restless(w, h, dt)
	h.morale = move_toward(h.morale, 55.0, dt * 0.05)
	if h.hp > h.max_hp * 0.5 and h.has_meta("near_death_flag"):
		h.remove_meta("near_death_flag")

## Kicking about town builds restlessness; being out of it, or on the way out, wears it off.
static func _update_restless(w: World, h: Hero, dt: float) -> void:
	var c := w.castle()
	if c == null:
		return
	if h.inside_id == 0 and h.pos.distance_to(c.pos) > Defs.HOME_RANGE:
		h.restless = maxf(0.0, h.restless - dt / Defs.RESTLESS_COOL)
	elif not (h.goal in ["flag", "hunt", "wander", "prowl", "visit", "study", "follow", "flee", "open", "rob", "mourn"]):
		var rate: float = h.temperament().get("restless", 1.0)
		if h.has_trait("curious"):
			rate *= 1.3
		if h.has_trait("lazy"):
			rate *= 0.7
		h.restless = minf(Defs.RESTLESS_MAX, h.restless + dt * rate / Defs.RESTLESS_TIME)

## The hp fraction at which this hero runs. Sooner than usual when whatever is hitting them
## holds the weapon triangle over them: that fight only gets worse.
static func _flee_line(w: World, h: Hero) -> float:
	var line := h.flee_threshold()
	var attacker := w.get_unit(h.last_attacker_id)
	if attacker != null and attacker.alive and Defs.triangle(h.weapon, attacker.weapon) < 0:
		line += Defs.TRIANGLE_FLEE
	return line

static func _immediate_threat(w: World, h: Hero) -> Unit:
	var attacker := w.get_unit(h.last_attacker_id)
	if attacker != null and attacker.alive and w.time - h.last_hit_time < 3.0 and attacker.pos.distance_to(h.pos) < 6.0:
		return attacker
	var near := w.nearest(h.pos, w.monsters(), 2.5)
	return near

# ---------------------------------------------------------------- deciding

static func think(w: World, h: Hero) -> void:
	# Being helped home: no second thoughts until we get there.
	var rf := w.rescue_flag_for(h)
	if rf != null and not rf.presence.is_empty() and h.goal in ["flee", "rest"]:
		return
	var options: Array = []
	var rejected := ""
	var best_rejected_reward := 0

	for f in w.bounty_flags():
		var o := _score_flag(w, h, f)
		if o.is_empty():
			continue
		options.append(o)
		if o["score"] < 0.3 and f.reward > best_rejected_reward:
			best_rejected_reward = f.reward
			rejected = o["why_not"]

	var risk := _risk_weight(h)
	var health := h.hp_ratio()
	var tm := h.temperament()
	var night := w.is_night()

	# Hunt: look for trouble without being paid for it, the kind of trouble this hero likes.
	var hunt := _pick_prey(w, h) if h.can_fight() else {}
	if not hunt.is_empty():
		var prey: Monster = hunt["prey"]
		var danger := w.estimate_danger(prey.pos, h)
		var s := 0.3 + float(hunt["bonus"]) + (0.6 if h.has_trait("glory_hound") else 0.0) + (0.15 if h.has_trait("brave") else 0.0)
		s = s * health - danger * risk * 0.4 - h.pos.distance_to(prey.pos) / 60.0
		var why: String = hunt["why"]
		if Defs.triangle(h.weapon, prey.weapon) < 0:
			s -= Defs.TRIANGLE_WARY * risk
			why += " Not keen on fighting %s with %s, mind." % [_weapons(prey.weapon), _a_weapon(h.weapon)]
		if h.on_prowl and danger * risk <= Defs.PROWL_MAX_DANGER:
			s += Defs.PROWL_COMMIT   # this is what they came out for, if it isn't more than they bargained for
		options.append({"goal": "hunt", "target": prey.id, "score": s, "why": why})

	# Rest.
	var fat := h.fatigue / 100.0
	var rest_s := fat * fat * 2.5 + pow(1.0 - health, 1.5) * 3.0 + (0.4 * fat if h.has_trait("lazy") else 0.0)
	var rest_at := _rest_building(w, h)
	if rest_at != null:
		options.append({"goal": "rest", "target": rest_at.id, "score": rest_s, "why": "Needs a rest at the %s." % rest_at.display_name})

	# Shop.
	var market := w.nearest(h.pos, w.buildings_of("market"))
	if market != null:
		var weapon_buy := _market_weapon(h)
		if weapon_buy != "" and (h.weapon_item == "" or h.weapon_worn()):
			options.append({"goal": "shop", "target": market.id, "score": 1.4,
				"why": "Needs a new weapon before the old one gives out." if h.weapon_item != "" else "Fighting with bare hands. Off to buy a weapon."})
		elif weapon_buy != "" or _market_gear_pick(h, market) != "":
			options.append({"goal": "shop", "target": market.id,
				"score": 0.9 + (0.6 if h.has_trait("show_off") else 0.0),
				"why": "Has %d gold burning a hole in their pocket." % h.gold})
		elif h.potions < 2 and h.gold >= Defs.POTION_PRICE:
			options.append({"goal": "shop", "target": market.id, "score": 0.55 + (2 - h.potions) * 0.2,
				"why": "Stocking up on potions."})
	# Repair: a good weapon that is wearing thin gets mended, if there is gold for it.
	var smith := w.nearest(h.pos, w.buildings_of("blacksmith"))
	if smith != null and _repair_budget(h) > 0 and h.needs_repair():
		var urgent := h.weapon_worn()
		options.append({"goal": "repair", "target": smith.id, "score": 1.5 if urgent else 0.85,
			"why": "Weapon is nearly spent. Off to the blacksmith." if urgent else "Taking the %s to the blacksmith before it gives out." % Hero.item_name(h.weapon_item).to_lower()})
	# A waystation closer than the market sells potions over the counter.
	var counter := w.nearest(h.pos, Trade.waystations(w), 12.0)
	if counter != null and h.potions < 2 and h.gold >= Defs.POTION_PRICE and (market == null or h.pos.distance_to(counter.pos) < h.pos.distance_to(market.pos)):
		options.append({"goal": "shop", "target": counter.id, "score": 0.6 + (2 - h.potions) * 0.2,
			"why": "Buying potions at the %s." % counter.display_name})

	# Drink.
	var tavern := w.nearest(h.pos, w.buildings_of("tavern"))
	if tavern != null and h.gold >= Defs.TAVERN_PRICE:
		var s := (1.0 - h.morale / 100.0) * 1.2 + (0.7 if h.has_trait("drunkard") else 0.0) + 0.1
		options.append({"goal": "drink", "target": tavern.id, "score": s, "why": "Thirsty."})

	# Brawl: the rowdier sort start a scrap in the tavern when it's quiet.
	if tm.get("brawls", false) and town_calm_now(w) and h.can_fight() and h.level < Defs.TRAIN_MAX_LEVEL and health >= Defs.BRAWL_MIN_HP \
			and h.fatigue < Defs.BRAWL_MAX_FATIGUE and w.time - h.brawled_at > Defs.BRAWL_COOLDOWN and tavern != null and (tavern as Building).built:
		var s := 0.65 + (0.2 if h.level < 5 else 0.0) + (0.2 if h.has_trait("glory_hound") else 0.0) + (0.2 if h.has_trait("drunkard") else 0.0) - (0.3 if h.has_trait("lazy") else 0.0)
		s = s * health - h.pos.distance_to(tavern.pos) / 80.0
		var whys: Array = Defs.BRAWLS["why"]
		options.append({"goal": "brawl", "target": tavern.id, "score": s, "why": whys[w.rng.randi() % whys.size()]})

	# Wander into the unknown. The wandering sort always might; anyone will once town has
	# bored them enough, and by then they'll go further for it, or settle for a walk outside.
	# Nobody strolls off while there are monsters at the gates.
	var town_calm := w.nearest(w.castle().pos, w.monsters(), Defs.HOME_RANGE) == null
	var stir := h.restless if town_calm else 0.0
	var itchy := stir >= Defs.RESTLESS_START
	if h.has_trait("curious") or h.is_mounted() or h.act_mult("wander") > 1.0 or itchy:
		var p := w.random_frontier(h.pos, 22.0 + 10.0 * minf(stir, 1.0))
		var o := {"goal": "wander", "why": "Wondering what's over the next hill."}
		if itchy:
			o["why"] = "Been in town too long. Off to see what's past the last hill."
			o["keep_why"] = not (h.act_mult("wander") > 1.0)
			o["restless"] = true
		if (p.x < 0.0 or Fort.in_keep_out(w, p)) and itchy:
			p = _outing_point(w, h)
			o["why"] = "Been in town too long. Off for a look around outside."
			o["keep_why"] = true
		if p.x >= 0.0 and not Fort.in_keep_out(w, p):
			var s := 0.4 + (0.25 if h.has_trait("curious") else 0.0) + stir * Defs.RESTLESS_PULL
			o["pos"] = p
			o["score"] = s * health - w.estimate_danger(p, h) * risk * (0.8 if itchy else 0.4)
			options.append(o)

	# Prowl: nothing to fight in sight, so the fighting sort go and look for something.
	if tm.has("prowl") and hunt.is_empty() and h.can_fight() and town_calm and h.fatigue < Defs.PROWL_MAX_FATIGUE:
		var pp := h.goal_pos if h.goal == "prowl" else _prowl_point(w, h, risk)
		if pp.x >= 0.0:
			var s := float(tm["prowl"]) + (0.2 if h.has_trait("glory_hound") else 0.0) + (0.1 if h.has_trait("brave") else 0.0) - (0.2 if h.has_trait("lazy") else 0.0)
			s = s * health - w.estimate_danger(pp, h) * risk * 0.6 - h.pos.distance_to(pp) / 120.0
			options.append({"goal": "prowl", "pos": pp, "score": s, "why": "Out looking for something to fight."})

	# Fieldwork: scholars walk out to a wood, a waterside or a rock face and experiment on it.
	if (tm.get("fieldwork", false) or tm.has("toil")) and town_calm and w.time - h.studied_at > Defs.FIELDWORK_COOLDOWN and h.fatigue < 70.0 \
			and (tm.get("fieldwork", false) or h.level < Defs.TRAIN_MAX_LEVEL):
		var site := _field_site(w, h, tm.get("toil", {}))
		if not site.is_empty():
			var sp: Vector2 = site["pos"]
			var s := 0.7 + stir * Defs.RESTLESS_PULL + (0.2 if h.has_trait("curious") else 0.0)
			s = s * health - w.estimate_danger(sp, h) * risk * 0.8 - h.pos.distance_to(sp) / 80.0
			var whys: Array = Defs.FIELD_STUDIES[site["subject"]]["why"]
			options.append({"goal": "study", "pos": sp, "subject": site["subject"], "seam": site["seam"], "score": s, "why": whys[w.rng.randi() % whys.size()]})

	# Support classes look after the others.
	if h.role() != "fighter":
		var ally := _support_target(w, h, h.sight * 3.0)
		if ally != null:
			var need := (1.0 - ally.hp_ratio()) * 2.5 if h.role() == "healer" else 0.9 + ally.fatigue / 200.0
			var verb := "Patching up" if h.role() == "healer" else "Cheering up"
			options.append({"goal": "support", "target": ally.id, "score": need * maxf(health, 0.4), "why": "%s %s." % [verb, ally.display_name]})

	# Villages nobody has visited yet have a gift waiting.
	var unvisited := w.buildings_of("village").filter(func(v): return not v.visited and w.is_explored(Vector2i(v.pos)))
	var vb := w.nearest(h.pos, unvisited) as Building
	if vb != null:
		var d := h.pos.distance_to(vb.pos)
		var s := (0.75 + (0.3 if h.has_trait("curious") or h.has_trait("greedy") else 0.0)) * health - d / 70.0 - w.estimate_danger(vb.pos, h) * risk * 0.4
		options.append({"goal": "visit", "target": vb.id, "score": s, "why": "Heard %s has something for the first hero through the gate." % vb.display_name})

	# A friend's grave, not yet visited.
	var grave := Mood.mourn_option(w, h, health, risk)
	if not grave.is_empty():
		options.append(grave)

	# A chest out in the wilds, and (for a Thief) a grave nobody is watching.
	var loot := _pick_treasure(w, h, health, risk, night)
	if not loot.is_empty():
		options.append(loot)

	# The trading wagon: sell what we can't use, buy what suits us.
	var wagon := w.nearest(h.pos, w.buildings_of("trading_wagon"))
	if wagon != null:
		var spare := h.spare_items().size()
		var pick := w.wagon_pick(h)
		var s := 0.0
		var why := ""
		if not pick.is_empty():
			s = 0.95 + (0.3 if h.has_trait("show_off") else 0.0)
			why = "Has an eye on the %s at the wagon." % Hero.item_name(pick["item"])
		elif spare > 0:
			s = 0.5 + 0.15 * spare + (0.3 if h.has_trait("greedy") else 0.0)
			why = "Off to sell some loot at the wagon."
		if s > 0.0:
			options.append({"goal": "trade", "target": wagon.id, "score": s, "why": why})

	# Practice at the training yard, once a day, for a fee.
	var yard := w.nearest(h.pos, w.buildings_of("training_yard").filter(func(b): return b.built))
	if yard != null and h.level < Defs.TRAIN_MAX_LEVEL and h.trained_day != w.day_number() \
			and h.gold >= Defs.TRAIN_PRICE + 20 and h.fatigue < 60.0:
		var s := 0.55 + (0.2 if h.level < 5 else 0.0) + (0.2 if h.has_trait("glory_hound") else 0.0) - (0.35 if h.has_trait("lazy") else 0.0)
		s = s * health - h.pos.distance_to(yard.pos) / 80.0
		options.append({"goal": "train", "target": yard.id, "score": s, "why": "Putting in some practice at the %s." % yard.display_name})

	options.append({"goal": "patrol", "score": 0.25, "why": "Loitering near town."})

	# A party member goes where the leader goes, if fit to.
	var follow := Party.follow_option(w, h)
	if not follow.is_empty():
		var merged := false
		for o in options:
			if o["goal"] == follow["goal"] and o.get("target", 0) == follow.get("target", 0) and o.get("flag", 0) == follow.get("flag", 0):
				if o["score"] > -50.0 and o["score"] < follow["score"]:   # -99: too green for this one
					o["score"] = follow["score"]
					o["why"] = follow["why"]
					o["party"] = true
				merged = true
				break
		if not merged:
			options.append(follow)

	# Temperament: what this kind of hero likes doing, and how they think about it.
	var thoughts: Dictionary = tm.get("thoughts", {})
	for o in options:
		var g: String = o["goal"]
		if g == "flag":
			continue
		var sc: float = o["score"]
		if sc > 0.0:
			o["score"] = sc * h.act_mult(g, night)
		if thoughts.has(g) and not o.get("party", false) and not o.get("keep_why", false) and _thought_fits(w, h, o):
			var t: String = thoughts[g]
			if t.contains("%s"):
				var b := w.get_unit(o.get("target", 0))
				t = t % (b.display_name if b != null else "town")
			o["why"] = t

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
		if h.goal in ["hunt", "rest", "shop", "repair", "drink", "brawl", "support", "visit", "trade", "follow", "open", "rob", "mourn"] and o.get("target", 0) != h.goal_target:
			continue
		return o
	return {}

## The best chest (or grave, for a Thief) worth walking to: explored, unopened, not under a
## Keep Out sign, and not the grave of a friend. {} if there's none.
static func _pick_treasure(w: World, h: Hero, health: float, risk: float, night: bool) -> Dictionary:
	var best := {}
	var thief := h.robs_graves()
	for u in w.unopened():
		var t: Treasure = u
		if not w.is_explored(Vector2i(t.pos)) or Fort.in_keep_out(w, t.pos):
			continue
		var s := 0.0
		var goal := "open"
		var why := ""
		if t.type_id == "wreck":
			s = 0.8 + minf(0.4, t.gold / 150.0) + (0.25 if h.has_trait("greedy") else 0.0)
			why = "A caravan's gone over on the road, and the goods are lying there for the taking."
		elif t.type_id == "chest":
			s = 0.7 + 0.1 * t.level + (0.25 if h.has_trait("curious") or h.has_trait("greedy") else 0.0)
			why = "There's a %s out there with nobody's name on it." % t.display_name.to_lower()
		elif thief:
			if t.type_id == "grave" and h.relation(t.buried_id) > Defs.GRAVE_FRIEND:
				continue   # not even a Thief digs up a friend
			goal = "rob"
			s = 0.5 + minf(0.5, t.gold / 400.0) + (0.3 if t.item != "" or t.type_id == "barrow" else 0.0) + (0.2 if h.has_trait("greedy") else 0.0)
			if t.type_id == "foe_grave":
				s -= Defs.FOE_GRAVE_DULL
			if night:
				s *= Defs.ROB_NIGHT
			if t.type_id == "grave":
				why = "%s won't be needing their things any more." % t.buried_name
			elif t.type_id == "foe_grave":
				why = "Somebody buried that lot with their pockets full. It would be a shame to leave it."
			else:
				why = "Old barrows hold old gold. Bring a shovel."
		else:
			continue
		# Somebody else already on the way: it'll likely be empty by the time we get there.
		if w.heroes().any(func(o): return o != h and o.goal in ["open", "rob"] and o.goal_target == t.id):
			s -= 0.4
		s = s * health - h.pos.distance_to(t.pos) / 70.0 - w.estimate_danger(t.pos, h) * risk * 0.4
		if best.is_empty() or s > float(best["score"]):
			best = {"goal": goal, "target": t.id, "score": s, "why": why}
	return best

static func _risk_weight(h: Hero) -> float:
	var r: float = h.temperament().get("risk", 1.0)
	if h.has_trait("coward"):
		return 1.8 * r
	if h.has_trait("brave"):
		return 0.5 * r
	return r

## A temperament's thought only fits if the option is the kind they have in mind: praying needs
## a temple, a book needs the guild, sleeping off the daylight needs daylight.
static func _thought_fits(w: World, h: Hero, o: Dictionary) -> bool:
	if o["goal"] != "rest":
		return true
	var b := w.get_unit(o.get("target", 0)) as Building
	if b == null:
		return false
	match String(h.temperament().get("rest_at", "")):
		"temple":
			return b.type_id == "temple"
		"guild":
			return b.id == h.guild_id
	return not w.is_night()

## What this hero would hunt for its own reasons, chosen by its temperament's "prey" style.
## Returns {} or {"prey": Monster, "bonus": score bonus, "why": thought}.
static func _pick_prey(w: World, h: Hero) -> Dictionary:
	var style: String = h.temperament().get("prey", "nearest")
	var castle := w.castle()
	var reach := h.sight * 2.0
	var best: Monster = null
	var best_v := -INF
	var shy := _risk_weight(h)
	for u in w.monsters():
		var m := u as Monster
		if m == null or w.is_boss(m) or not w.is_explored(Vector2i(m.pos)) or Fort.in_keep_out(w, m.pos):
			continue
		var d := h.pos.distance_to(m.pos)
		var home := castle != null and m.pos.distance_to(castle.pos) < Defs.HOME_RANGE
		if d > reach and not (style == "home" and home):
			continue
		var v := -d / 10.0
		if Defs.triangle(h.weapon, m.weapon) < 0:
			v -= Defs.TRIANGLE_SHY * shy   # a foe with the edge on them is nobody's first choice
		match style:
			"strongest":
				# The toughest thing about, short of the obviously suicidal.
				v += m.level + m.max_hp / 40.0 - maxf(0.0, m.level - h.level - 1) * 3.0
			"weakest":
				v += (1.0 - m.hp_ratio()) * 3.0 - m.level * 0.5
			"effective":
				v += _effectiveness(h, m) * 2.0
			"holy":
				v += 3.0 if _unholy(m) else 0.0
			"home":
				v += 3.0 if home else -2.0
		if v > best_v:
			best_v = v
			best = m
	if best == null:
		return {}
	var n := best.display_name
	match style:
		"strongest":
			if _worthy(h, best):
				return {"prey": best, "bonus": 0.3, "why": "That %s looks like a fair fight. Finally." % n}
			return {"prey": best, "bonus": -0.15, "why": "Nothing worthy about, so a %s will have to do." % n}
		"weakest":
			var hurt := 1.0 - best.hp_ratio()
			if hurt > 0.3:
				return {"prey": best, "bonus": 0.4 * hurt, "why": "That %s is already half beaten. Easy pickings." % n}
			return {"prey": best, "bonus": -0.2, "why": "Picking a fight with a %s. Not their usual style." % n}
		"effective":
			if _effectiveness(h, best) > 0:
				return {"prey": best, "bonus": 0.3, "why": "A %s. Exactly what a %s is for." % [n, h.weapon]}
			return {"prey": best, "bonus": -0.15, "why": "Taking a shot at a %s." % n}
		"holy":
			if _unholy(best):
				return {"prey": best, "bonus": 0.55, "why": "The %s must be laid to rest." % n}
			return {"prey": best, "bonus": -0.1, "why": "Hunting a %s, for want of anything unholier." % n}
		"home":
			if castle != null and best.pos.distance_to(castle.pos) < Defs.HOME_RANGE:
				return {"prey": best, "bonus": 0.7, "why": "A %s is too close to town for comfort." % n}
			return {"prey": best, "bonus": -0.3, "why": "Off to see off a %s, though it's a long way from town." % n}
	return {"prey": best, "bonus": 0.0, "why": "Hunting a %s for the fun of it." % n}

## How well this hero's weapon does against a monster: >0 good, <0 bad.
static func _effectiveness(h: Hero, m: Monster) -> int:
	var e := Defs.triangle(h.weapon, m.weapon)
	if h.weapon == "bow" and m.is_flying():
		e += 2
	if h.weapon == "light" and Defs.is_undead(m.type_id):
		e += 2
	return e

## "swords", "axes", "dark magic".
static func _weapons(weapon: String) -> String:
	return weapon + (" magic" if Defs.is_magic(weapon) else "s")

## "a sword", "an axe", "anima magic".
static func _a_weapon(weapon: String) -> String:
	if Defs.is_magic(weapon):
		return weapon + " magic"
	return ("an " if weapon.left(1) in ["a", "e", "i", "o", "u"] else "a ") + weapon

static func _unholy(m: Monster) -> bool:
	return Defs.is_undead(m.type_id) or m.weapon == "dark"

static func _worthy(h: Hero, m: Monster) -> bool:
	return m.level >= int(ceil(h.level * Defs.WORTHY_FRACTION)) or m.max_hp >= h.max_hp * 0.6

static func _score_flag(w: World, h: Hero, f: RewardFlag) -> Dictionary:
	if f.target_id == h.id:
		return {}  # nobody gets paid to guard themselves
	if (f.target_id == w.boss_id or f.target_id == w.hold_id) and h.level < Defs.BOSS_MIN_LEVEL and not h.promoted:
		# Green recruits know their limits, at least where the warlord is concerned.
		return {"goal": "flag", "flag": f.id, "target": f.target_id, "score": -99.0, "why": "",
			"why_not": "Not ready to face %s yet. Needs level %d." % [w.boss().display_name if w.boss() != null else w.hold_name(), Defs.BOSS_MIN_LEVEL]}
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
	var pref: float = h.class_data()["prefs"].get(f.type, 1.0)
	if f.type == "rescue":
		pref = 1.1 + (0.6 if h.role() == "healer" else 0.0) + (0.5 if h.relation(f.target_id) > 30.0 else 0.0) \
			+ (0.3 if h.has_trait("loyal") or h.has_trait("brave") else 0.0) - (0.6 if h.relation(f.target_id) < -30.0 else 0.0)
	var greed: float = (1.5 if h.has_trait("greedy") else 1.0) * float(h.temperament().get("greed", 1.0))
	var wealth := 1.0 / (1.0 + h.gold / 500.0)
	var loyal := 0.6 + h.loyalty / 100.0 * 0.8
	var health := h.hp_ratio()
	if health < 0.5:
		health *= 0.6
	var danger := w.estimate_danger(target_pos, h, false)   # the Captain's bounty wins over a Keep Out sign
	var fear := 0.0
	var lair := w.nearest(target_pos, w.lairs(), 8.0)
	if lair != null:
		fear = h.fears.get(lair.id, 0.0)
	danger *= 1.0 + fear
	if f.target_id == w.boss_id or f.target_id == w.hold_id:
		danger /= 1.0 + Defs.BOSS_PARTY * others.size()   # nobody storms a fortress alone
	var dist := h.pos.distance_to(target_pos)
	var s := share * pref * greed * wealth * loyal * health - danger * _risk_weight(h) * 0.6 - dist / 50.0
	var foe := w.get_unit(f.target_id)
	var foe_weapon := ""
	if foe is Monster:
		foe_weapon = foe.weapon
	elif foe is Lair:
		foe_weapon = Defs.MONSTERS[foe.def_data()["monster"]]["weapon"]
	var tri := Defs.triangle(h.weapon, foe_weapon)
	# The bounty is on a foe whose weapon beats theirs: it takes more than the usual money.
	var wary := Defs.TRIANGLE_WARY * _risk_weight(h) if tri < 0 and f.type == "attack" else 0.0
	s -= wary
	if f.type == "escort":
		var c := w.get_unit(f.caravan_id)
		if c == null:
			return {}
		target_pos = c.pos
	var name := f.label(w)
	var why_not := ""
	if wary > 0.0 and s < 0.3 and s + wary >= 0.3:
		why_not = "'%s' means fighting %s with %s. No thank you." % [name, _weapons(foe_weapon), _a_weapon(h.weapon)]
	elif danger * _risk_weight(h) * 0.6 > share * pref * greed:
		why_not = "'%s' isn't worth dying for." % name
	elif fear > 0.3:
		why_not = "Still has nightmares about that place."
	else:
		why_not = "'%s' doesn't pay enough." % name
	var why := "Going after '%s'." % name
	if tri > 0:
		why += " %ss make short work of %ss." % [h.weapon.capitalize(), foe_weapon]
	elif tri < 0:
		why += " Not keen on fighting %s with %s." % [_weapons(foe_weapon), _a_weapon(h.weapon)]
	if danger > 0.8:
		why += " Looks dangerous, but the money is good."
	return {"goal": "flag", "flag": f.id, "target": f.target_id, "score": s, "why": why, "why_not": why_not}

static func _rest_building(w: World, h: Hero) -> Building:
	return shelter(w, h, _rest_home(w, h))

## Out in the wilds the fort is a long walk for someone bleeding. A village the company has
## befriended takes in a hero who is much nearer to it than to their own bed.
static func shelter(w: World, h: Hero, home: Building) -> Building:
	var home_d := h.pos.distance_to(home.pos) if home != null else INF
	if home_d < Defs.HOME_RADIUS:
		return home
	var inn := w.nearest(h.pos, w.buildings_of("village").filter(func(v: Building) -> bool: return v.visited), home_d * Defs.VILLAGE_SHELTER) as Building
	return inn if inn != null else home

static func _rest_home(w: World, h: Hero) -> Building:
	match String(h.temperament().get("rest_at", "")):
		"temple":
			var shrine := w.nearest(h.pos, w.buildings_of("temple").filter(func(b): return b.built)) as Building
			if shrine != null:
				return shrine
		"guild":
			var hall := w.get_unit(h.guild_id) as Building
			if hall != null and hall.alive and hall.built:
				return hall
	if h.hp_ratio() < 0.5:
		var temple := w.nearest(h.pos, w.buildings_of("temple").filter(func(b): return b.built))
		if temple != null:
			return temple
	var tavern := w.nearest(h.pos, w.buildings_of("tavern") + Trade.waystations(w))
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
	h.on_prowl = o["goal"] == "prowl" or (o["goal"] == "hunt" and h.on_prowl)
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
		"repair":
			h.say(Chronicle.bark("repair", {}, w.rng))
		"drink":
			h.say(Chronicle.bark("drink", {}, w.rng))
		"wander":
			if w.rng.randf() < 0.4:
				h.say(Chronicle.bark("restless" if o.get("restless", false) else "explore", {}, w.rng))
		"study":
			h.study_timer = -1.0
			h.set_meta("study_subject", o["subject"])
			h.set_meta("study_seam", o.get("seam", Vector2i(-1, -1)))
		"mourn":
			h.study_timer = -1.0
		"brawl":
			h.study_timer = -1.0
			if w.rng.randf() < 0.5:
				h.say(Chronicle.bark("brawl", {}, w.rng))
		"prowl":
			h.watch_timer = 0.0
			if w.rng.randf() < 0.3:
				h.say(Chronicle.bark("prowl", {}, w.rng))
		"open":
			if w.rng.randf() < 0.4:
				h.say(Chronicle.bark("open_chest", {}, w.rng))
		"follow":
			if w.rng.randf() < 0.4:
				h.say(Chronicle.bark("party_follow", {}, w.rng))
		"patrol":
			h.goal_pos = _patrol_point(w, h)

## Somewhere outside town for a bored hero to walk to: a quiet spot in the ring just past
## HOME_RANGE, the least dangerous of a few tries. (-1, -1) if nowhere will do.
static func _outing_point(w: World, h: Hero) -> Vector2:
	var c := w.castle().pos
	var best := Vector2(-1, -1)
	var best_danger := INF
	for i in 8:
		var p := c + Vector2.from_angle(w.rng.randf() * TAU) * (Defs.HOME_RANGE + w.rng.randf_range(Defs.OUTING_NEAR, Defs.OUTING_FAR))
		var t := Vector2i(p)
		if t.x < 2 or t.y < 2 or t.x >= World.W - 2 or t.y >= World.H - 2 or not w.passable_for(t, h.move_type()) or Fort.in_keep_out(w, p):
			continue
		var d := w.estimate_danger(p, h)
		if d < best_danger:
			best_danger = d
			best = Vector2(t) + Vector2(0.5, 0.5)
	return best

## A place worth a field trip: explored ground outside town that is woodland, or beside water or
## mountains. `only` ({terrain subject: study key}) limits it to those and renames them (a brigand's
## "rock" is "mine"). Returns {} or {"pos", "subject" (a key of Defs.FIELD_STUDIES)}.
static func _field_site(w: World, h: Hero, only := {}) -> Dictionary:
	var c := w.castle().pos
	var best := {}
	var best_cost := INF
	for i in 60:
		var p := h.pos + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(5.0, Defs.FIELDWORK_REACH)
		var t := Vector2i(p)
		if not w.is_explored(t) or not w.passable_for(t, h.move_type()) or p.distance_to(c) < Defs.HOME_RANGE or Fort.in_keep_out(w, p):
			continue
		var subject := ""
		var seam := Vector2i(-1, -1)   # a mountain tile beside the site that still has ore in it
		for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var k := w.terrain_at(t + n)
			if k == Defs.TERRAIN_WATER:
				subject = "water"
			elif k == Defs.TERRAIN_MOUNTAIN:
				subject = "rock"
				if seam.x < 0 and w.seam_left(t + n) > 0:
					seam = t + n
		if subject == "" and w.terrain_at(t) == Defs.TERRAIN_FOREST:
			subject = "forest"
		if subject == "":
			continue
		if not only.is_empty():
			if not only.has(subject):
				continue
			subject = only[subject]
			# Digging needs a seam with something left in it.
			if subject == "mine" and seam.x < 0:
				continue
		var cost := w.estimate_danger(p, h) * 3.0 + h.pos.distance_to(p) / 30.0
		if cost < best_cost:
			best_cost = cost
			best = {"pos": Vector2(t) + Vector2(0.5, 0.5), "subject": subject, "seam": seam}
	return best

## Ground worth a look for a hero who wants a fight and can't see one: explored country outside
## town that isn't too dangerous to stand on. Wilds prowlers take the ring past the fields;
## lair and grave prowlers would rather watch the doorstep of a lair they know about.
## (-1, -1) if nowhere will do.
static func _prowl_point(w: World, h: Hero, risk: float) -> Vector2:
	var c := w.castle().pos
	var ground := String(h.temperament().get("prowl_ground", "wilds"))
	var spots: Array = []   # [pos, how much they'd like it, how near the castle it may be]
	if ground != "wilds":
		for l: Lair in w.lairs():
			if l.is_town() or l.id == w.hold_id or not w.is_explored(Vector2i(l.pos)) or l.pos.distance_to(h.pos) > Defs.PROWL_LAIR_REACH:
				continue
			# Only lairs a hero could handle on their own: no vaults, gates or strongholds, nothing out of their league.
			if l.def_data().get("mark", false) or l.def_data().get("boss", false) or l.level * 2 > h.level + 1:
				continue
			var grave := ground == "graves" and bool(Defs.MONSTERS.get(String(l.def_data().get("monster", "")), {}).get("undead", false))
			for i in 2:
				# The near side of the lair, give or take, at a respectful distance.
				var a := (h.pos - l.pos).angle() + w.rng.randf_range(-1.2, 1.2)
				spots.append([l.pos + Vector2.from_angle(a) * (Defs.PROWL_STANDOFF + w.rng.randf_range(0.0, 3.0)), 1.5 if grave else 1.0, Defs.HOME_RANGE * 0.5])
	for i in 8:
		spots.append([c + Vector2.from_angle(w.rng.randf() * TAU) * (Defs.HOME_RANGE + w.rng.randf_range(Defs.PROWL_NEAR, Defs.PROWL_FAR)), 0.0, Defs.HOME_RANGE])
	var best := Vector2(-1, -1)
	var best_cost := INF
	for sp: Array in spots:
		var p: Vector2 = sp[0]
		var t := Vector2i(p)
		if t.x < 2 or t.y < 2 or t.x >= World.W - 2 or t.y >= World.H - 2 or not w.is_explored(t) or not w.passable_for(t, h.move_type()) \
				or p.distance_to(c) < float(sp[2]) or Fort.in_keep_out(w, p) or p.distance_to(h.pos) < 4.0:
			continue
		var d := w.estimate_danger(p, h)
		if d * risk > Defs.PROWL_MAX_DANGER:
			continue
		var cost := d * 2.0 + h.pos.distance_to(p) / 30.0 - float(sp[1]) + w.rng.randf() * 0.4
		if cost < best_cost:
			best_cost = cost
			best = Vector2(t) + Vector2(0.5, 0.5)
	return best

## Where this hero loiters, by its temperament's "patrol" style.
static func _patrol_point(w: World, h: Hero) -> Vector2:
	# Loitering never happens under a Keep Out sign, if there's anywhere else to stand.
	var p := _patrol_spot(w, h)
	for i in 4:
		if not Fort.in_keep_out(w, p):
			break
		p = _patrol_spot(w, h)
	return p

static func _patrol_spot(w: World, h: Hero) -> Vector2:
	var c := w.castle().pos
	var p := c + Vector2(w.rng.randf_range(-6, 6), w.rng.randf_range(-6, 6))
	var style := String(h.temperament().get("patrol", "town"))
	match style:
		"town":
			pass
		"works":
			# Walk the rounds: a circuit of the town, one building after the next.
			var b := _next_on_rounds(w, h)
			if b != null:
				p = b.pos + (b.pos - c).normalized().rotated(w.rng.randf_range(-0.6, 0.6)) * (b.radius + 1.5)
		"range":
			p = c + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(7.0, 11.0)
		"crowd":
			var crowd := w.heroes().filter(func(o): return o != h and o.inside_id == 0 and o.pos.distance_to(c) < Defs.HOME_RANGE)
			if not crowd.is_empty():
				var o: Hero = crowd[w.rng.randi() % crowd.size()]
				p = o.pos + Vector2.from_angle(w.rng.randf() * TAU) * 2.0
		_:
			# A favourite doorstep: the temple, the tavern, the market.
			var t := w.nearest(h.pos, w.buildings_of(style).filter(func(b): return b.built)) as Building
			if t != null:
				p = t.pos + Vector2.from_angle(w.rng.randf() * TAU) * (t.radius + 1.5)
	return Vector2(w.nearest_passable(Vector2i(p))) + Vector2(0.5, 0.5)

## The next stop on a warden's rounds: the town's buildings in order round the castle, one after
## the last (or the nearest, to start with). Null if there's nothing to walk round.
static func _next_on_rounds(w: World, h: Hero) -> Building:
	var c := w.castle().pos
	var stops: Array = w.buildings().filter(func(b): return b.built and b.type_id != "village" and b.id != w.castle_id and b.pos.distance_to(c) < Defs.HOME_RANGE)
	if stops.is_empty():
		return null
	stops.sort_custom(func(a, b): return (a.pos - c).angle() < (b.pos - c).angle() if (a.pos - c).angle() != (b.pos - c).angle() else a.id < b.id)
	var next: Building = null
	for i in stops.size():
		if stops[i].id == h.rounds_stop:
			next = stops[(i + 1) % stops.size()]
			break
	if next == null:
		next = w.nearest(h.pos, stops) as Building
	h.rounds_stop = next.id
	return next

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
	var safe := shelter(w, h, w.nearest(h.pos, w.buildings().filter(func(b): return b.type_id != "village")) as Building)
	h.goal_target = safe.id if safe != null else w.castle_id
	h.path_goal = Vector2i(-999, -999)
	h.thought = "Running for their life."
	var line := VoiceLines.pick(h, "flee", w.rng)
	h.say(line["text"] if not line.is_empty() else Chronicle.bark("flee", {}, w.rng), 2.5)
	w.fx("flee", h, {"line": line.get("key", ""), "name": h.display_name})

## Heads for the nearest safe building to rest, without the panic of fleeing.
static func go_home(w: World, h: Hero, why: String) -> void:
	if h.flag_id != 0:
		var f: RewardFlag = w.flags.get(h.flag_id)
		if f != null:
			f.assigned.erase(h.id)
		h.flag_id = 0
	var safe := _rest_building(w, h)
	h.goal = "rest"
	h.goal_target = safe.id if safe != null else w.castle_id
	h.path_goal = Vector2i(-999, -999)
	h.thought = why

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
		"support":
			var ally: Hero = w.get_unit(h.goal_target) as Hero
			if ally == null or not ally.alive or ally.inside_id != 0:
				_reset(h)
			else:
				_support(w, h, ally, dt)
				if h.role() == "dancer" and ally.has_meta("danced_at") and w.time - float(ally.get_meta("danced_at")) < 1.0:
					_reset(h)
				elif h.role() == "healer" and ally.hp_ratio() > 0.95:
					_reset(h)
		"call":
			Powers.do_call(w, h, dt)
		"follow":
			if not Party.do_follow(w, h, dt):
				_reset(h)
		"visit":
			var v := w.get_unit(h.goal_target) as Building
			if v == null or not v.alive or v.visited:
				_reset(h)
			else:
				w.move_unit(h, v.pos, dt, v.radius + 1.0)
		"mourn":
			Mood.do_mourn(w, h, dt)
		"open", "rob":
			var t := w.get_unit(h.goal_target) as Treasure
			if t == null or not t.alive or t.opened:
				_reset(h)
			elif w.move_unit(h, t.pos, dt, 0.7):
				w.open_treasure(h, t)
				_reset(h)
		"rest", "shop", "repair", "drink", "flee", "trade", "train":
			var b := w.get_unit(h.goal_target)
			if b == null or not b.alive:
				_reset(h)
				return
			if w.move_unit(h, b.pos, dt, b.radius + 0.3):
				_enter(w, h, b)
		"study":
			_do_study(w, h, dt)
		"brawl":
			_do_brawl(w, h, dt)
		"wander":
			if w.move_unit(h, h.goal_pos, dt, 0.6) or w.is_explored(Vector2i(h.goal_pos)) and h.pos.distance_to(h.goal_pos) < h.sight - 1.0:
				feel(w, h, "discover")
				_reset(h)
		"prowl":
			_do_prowl(w, h, dt)
		"patrol":
			if w.move_unit(h, h.goal_pos, dt, 0.5):
				var restless := String(h.temperament().get("patrol", "town")) in ["works", "range", "crowd"]
				h.goal_pos = _patrol_point(w, h) if w.rng.randf() < (0.06 if restless else 0.02) else h.goal_pos
		_:
			pass

## Walk out to the spot, look about for a moment, and if nothing shows itself think again
## (which, for a hero still in the mood, means the next spot along).
static func _do_prowl(w: World, h: Hero, dt: float) -> void:
	if h.watch_timer > 0.0:
		h.watch_timer -= dt
		if h.watch_timer <= 0.0:
			_reset(h)
		return
	if w.move_unit(h, h.goal_pos, dt, 0.8):
		h.watch_timer = Defs.PROWL_WATCH
	elif h.goal_time > 90.0:
		_reset(h)   # can't get there

## Is the town free of monsters near the castle? (think() works the same out for itself.)
static func town_calm_now(w: World) -> bool:
	return w.nearest(w.castle().pos, w.monsters(), Defs.HOME_RANGE) == null

## Walk to the tavern door, spend a while in a scrap, come out bruised and a little better.
static func _do_brawl(w: World, h: Hero, dt: float) -> void:
	var tavern := w.get_unit(h.goal_target) as Building
	if tavern == null or not tavern.alive or not tavern.built:
		_reset(h)
		return
	if h.study_timer < 0.0:
		if w.move_unit(h, tavern.pos, dt, tavern.radius + 0.6):
			h.study_timer = Defs.BRAWL_TIME
			var doing: Array = Defs.BRAWLS["doing"]
			h.thought = doing[w.rng.randi() % doing.size()]
		elif h.goal_time > 60.0:
			h.brawled_at = w.time
			_reset(h)
		return
	h.study_timer -= dt
	if h.study_timer > 0.0:
		return
	h.brawled_at = w.time
	h.hp = maxf(1.0, h.hp - h.max_hp * Defs.BRAWL_HP)
	h.fatigue = minf(100.0, h.fatigue + Defs.BRAWL_FATIGUE)
	w.stats["brawls"] = w.stats.get("brawls", 0) + 1
	gain_xp(w, h, maxi(1, int(round(Defs.train_xp(h.level) * Defs.BRAWL_XP))))
	feel(w, h, "brawl")
	if w.rng.randf() < 0.5:
		h.say(Chronicle.bark("brawl_done", {}, w.rng))
	if not h.has_meta("brawled"):
		h.set_meta("brawled", true)
		w.note(h, "Started a first fight in the tavern.")
	_reset(h)

## Walk to the site, spend a while on the experiment, come away wiser.
static func _do_study(w: World, h: Hero, dt: float) -> void:
	var studies: Dictionary = Defs.FIELD_STUDIES.get(h.get_meta("study_subject", "forest"), Defs.FIELD_STUDIES["forest"])
	if h.study_timer < 0.0:
		if w.move_unit(h, h.goal_pos, dt, 0.8):
			h.study_timer = Defs.FIELDWORK_TIME
			var doing: Array = studies["doing"]
			h.thought = doing[w.rng.randi() % doing.size()]
			if w.rng.randf() < 0.5:
				h.say(Chronicle.bark(String(studies.get("start", "fieldwork")), {}, w.rng))
		elif h.goal_time > 60.0:
			# Can't get there. Try somewhere else another time.
			h.studied_at = w.time
			_reset(h)
		return
	h.study_timer -= dt
	if h.study_timer > 0.0:
		return
	h.studied_at = w.time
	h.restless = 0.0
	var toil := studies.has("pay")
	w.stats["toil" if toil else "fieldwork"] = w.stats.get("toil" if toil else "fieldwork", 0) + 1
	gain_xp(w, h, maxi(1, int(round(Defs.train_xp(h.level) * Defs.FIELDWORK_XP))))
	if toil:
		var pay: Array = studies["pay"]
		var coin := w.rng.randi_range(int(pay[0]), int(pay[1]))
		if h.get_meta("study_subject", "") == "mine":
			# A seam gives up only what it holds: the last dig is a thin one, then it's bare rock.
			var seam: Vector2i = h.get_meta("study_seam", Vector2i(-1, -1))
			var before := w.seam_left(seam)
			coin = w.dig_seam(seam, coin)
			if before > 0 and w.seam_left(seam) == 0:
				w.stats["seams_spent"] = w.stats.get("seams_spent", 0) + 1
				h.say(Chronicle.bark("mine_dry", {}, w.rng))
				w.note(h, "Dug a seam dry.")
		h.gold += coin
		w.stats["toil_gold"] = w.stats.get("toil_gold", 0) + coin
	feel(w, h, String(studies.get("joy", "learn")))
	if w.rng.randf() < 0.5:
		h.say(Chronicle.bark(String(studies.get("done", "fieldwork_done")), {}, w.rng))
	if not h.has_meta("fieldworked"):
		h.set_meta("fieldworked", true)
		w.note(h, String(studies.get("first", "Ran a first experiment in the field.")))
	_reset(h)

static func _reset(h: Hero) -> void:
	h.goal = "idle"
	h.think_timer = 0.0

static func _do_flag(w: World, h: Hero, dt: float) -> void:
	var f: RewardFlag = w.flags.get(h.flag_id)
	if f == null or not f.active:
		h.flag_id = 0
		_reset(h)
		return
	if not h.can_fight() and f.type != "explore" and f.type != "rescue":
		# Support heroes follow the bounty's fighters and keep them going.
		var t0 := w.get_unit(f.target_id)
		if f.type == "attack" and (t0 == null or not t0.alive):
			_reset(h)
			return
		var team: Array = f.assigned.filter(func(id): return id != h.id and w.units.has(id) and w.units[id].alive and w.units[id].can_fight() and w.units[id].inside_id == 0)
		var ally := _support_target(w, h, 12.0)
		if ally != null:
			_support(w, h, ally, dt)
		elif not team.is_empty():
			# Stay a couple of steps from the lead fighter, shifting about rather than standing frozen.
			var lead: Unit = w.units[team[0]]
			if h.goal_pos.distance_to(lead.pos) > 3.0 or h.goal_pos.distance_to(lead.pos) < 1.0:
				h.goal_pos = lead.pos + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(1.5, 2.5)
			if w.move_unit(h, h.goal_pos, dt, 0.5):
				h.goal_pos = lead.pos + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(1.5, 2.5)
		elif t0 != null and h.pos.distance_to(t0.pos) > 4.0:
			w.move_unit(h, t0.pos, dt, 3.0)
		elif t0 != null:
			# Nobody to look after yet: mill about near the post.
			if w.move_unit(h, h.goal_pos, dt, 0.5) or h.goal_pos.distance_to(t0.pos) > 4.0:
				h.goal_pos = t0.pos + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(1.5, 3.5)
		if f.type == "defend" and t0 != null and h.pos.distance_to(t0.pos) < 5.0:
			f.presence[h.id] = f.presence.get(h.id, 0.0) + dt
		return
	match f.type:
		"attack":
			var t := w.get_unit(f.target_id)
			if t == null or not t.alive:
				_reset(h)
				return
			if (t.id == w.boss_id or t.id == w.hold_id) and not _boss_charge(w, h, f, dt):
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
		"rescue":
			var t: Hero = w.get_unit(f.target_id)
			if t == null or not t.alive:
				_reset(h)
				return
			var d := h.pos.distance_to(t.pos)
			if not f.presence.has(h.id):
				if d > 1.8:
					w.move_unit(h, t.pos, dt, 1.2)
				else:
					w.reach_rescue(f, h, t)
				return
			var raider := w.nearest(t.pos, w.monsters(), 5.0)
			if raider != null and h.can_fight():
				w.engage(h, raider, dt)
			elif h.role() == "healer" and t.hp_ratio() < 0.9:
				_support(w, h, t, dt)
			elif d > 1.8:
				w.move_unit(h, t.pos + Vector2(0.8, 0.8), dt, 0.6)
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

## Nobody storms Blackspire alone: heroes on the warlord's bounty gather at a muster point just
## out of reach, and charge together once enough of them are there. Returns true once charging.
static func _boss_charge(w: World, h: Hero, f: RewardFlag, dt: float) -> bool:
	var rally := w.muster_point()
	var fighters: Array = f.assigned.filter(func(id): return w.units.has(id) and w.units[id].alive and w.units[id].can_fight())
	if f.charging:
		# Everyone who went in is down or running: the next attempt musters again.
		var lord := w.boss()
		var hold := w.hold()
		var at := lord.pos if lord != null else (hold.pos if hold != null else rally)
		var in_fight := fighters.filter(func(id): return w.units[id].pos.distance_to(at) < Defs.BOSS_LEASH + 3.0 and w.units[id].goal == "flag")
		if in_fight.is_empty() and h.pos.distance_to(at) > Defs.BOSS_LEASH + 3.0:
			f.charging = false
		else:
			return true
	var here := fighters.filter(func(id): return w.units[id].pos.distance_to(rally) < 3.0)
	var need := mini(Defs.BOSS_MUSTER, maxi(1, fighters.size()))
	if fighters.size() < Defs.BOSS_MUSTER:
		need = Defs.BOSS_MUSTER   # wait for more to sign on
	if here.size() >= need:
		f.charging = true
		h.say(Chronicle.bark("charge", {}, w.rng), 2.0)
		return true
	if w.move_unit(h, rally, dt, 1.5):
		h.thought = "Waiting at the muster point for the others (%d of %d here)." % [here.size(), need]
	else:
		h.thought = "Heading for the muster point. Nobody storms %s alone." % (w.hold_name() if w.hold_name() != "" else "a dragon")
	return false

static func _enter(w: World, h: Hero, b: Unit) -> void:
	h.inside_id = b.id
	h.path.clear()
	match h.goal:
		"rest", "flee":
			h.busy_timer = 0.0
			if Trade.is_inn(b) and h.gold >= Defs.TAVERN_PRICE:
				h.gold -= Defs.TAVERN_PRICE
				w.pay_in(b, Defs.TAVERN_PRICE)
				w.stats["hero_spending"] += Defs.TAVERN_PRICE
			h.goal = "rest"
			h.thought = "Resting at the %s." % b.display_name
		"trade":
			h.busy_timer = 2.0
			var sold := w.wagon_sell(h)
			var pick := w.wagon_pick(h)
			if not pick.is_empty():
				w.wagon_buy(h, pick)
				h.thought = "Bought a %s at the wagon." % Hero.item_name(pick["item"])
			elif sold > 0:
				h.thought = "Put %d item%s up for sale at the wagon." % [sold, "" if sold == 1 else "s"]
			else:
				h.thought = "Browsed the wagon. Nothing doing."
		"shop":
			h.busy_timer = 3.0
			var spent := 0
			# The market stocks plain iron and steel. Buy steel if we can, iron if we must.
			var want := _market_weapon(h) if b.type_id == "market" else ""
			if want != "":
				var price: int = Defs.WEAPONS[want]["value"]
				h.gold -= price
				spent += price
				h.bag.append(want)
				h.equip_best()
			while h.potions < 2 and h.gold >= Defs.POTION_PRICE:
				h.gold -= Defs.POTION_PRICE
				spent += Defs.POTION_PRICE
				h.potions += 1
			# Gear: the best value for money, while there's gold to spare beyond the reserve.
			var bought := 0
			var piece := _market_gear_pick(h, b) if b.type_id == "market" else ""
			while piece != "" and bought < 3:
				var price: int = Defs.GEAR[piece]["value"]
				h.gold -= price
				spent += price
				w.stats["gear_bought"] = w.stats.get("gear_bought", 0) + 1
				w.stats["gear_spending"] = w.stats.get("gear_spending", 0) + price
				h.bag.append(piece)
				w.put_on_gear(h)
				bought += 1
				piece = _market_gear_pick(h, b)
			while h.potions < Defs.MAX_POTIONS and h.gold >= Defs.POTION_PRICE:
				h.gold -= Defs.POTION_PRICE
				spent += Defs.POTION_PRICE
				h.potions += 1
			w.pay_in(b, spent)
			w.stats["hero_spending"] += spent
			h.thought = "Spent %d gold at the %s." % [spent, b.display_name.to_lower()]
		"repair":
			h.busy_timer = Defs.REPAIR_TIME
			var mended := h.repair_weapons(_repair_budget(h))
			h.gold -= mended
			w.pay_in(b, mended)
			w.stats["hero_spending"] += mended
			w.stats["repairs"] = w.stats.get("repairs", 0) + (1 if mended > 0 else 0)
			w.stats["repair_spending"] = w.stats.get("repair_spending", 0) + mended
			h.thought = "Had the %s seen to at the %s for %d gold." % [Hero.item_name(h.weapon_item).to_lower() if h.weapon_item != "" else "kit", b.display_name.to_lower(), mended]
		"train":
			h.busy_timer = Defs.TRAIN_TIME
			h.gold -= Defs.TRAIN_PRICE
			w.pay_in(b, Defs.TRAIN_PRICE)
			w.stats["hero_spending"] += Defs.TRAIN_PRICE
			w.stats["training"] = w.stats.get("training", 0) + 1
			h.trained_day = w.day_number()
			gain_xp(w, h, Defs.train_xp(h.level))
			feel(w, h, "learn")
			h.thought = "Drilling at the %s." % b.display_name
		"drink":
			h.busy_timer = 5.0
			var cost := Defs.TAVERN_PRICE * (2 if h.has_trait("drunkard") else 1)
			cost = mini(cost, h.gold)
			h.gold -= cost
			w.pay_in(b, cost)
			w.stats["hero_spending"] += cost
			h.morale = minf(100.0, h.morale + 30.0)
			h.fatigue = maxf(0.0, h.fatigue - 15.0)
			# Drinking together makes friends.
			for o in w.heroes():
				if o != h and o.inside_id == b.id:
					w._change_relation(h.id, o.id, 6.0)
					Party.try_team_up(w, h, o, Defs.PARTY_TAVERN_CHANCE)
			Mood.tavern_round(w, h, b)
			h.thought = "Having a drink at the %s." % b.display_name

static func _update_inside(w: World, h: Hero, dt: float) -> void:
	var b := w.get_unit(h.inside_id)
	if b == null or not b.alive:
		h.inside_id = 0
		_reset(h)
		return
	h.pos = b.pos
	if h.goal == "rest":
		var rate := 0.05 if Trade.is_inn(b) else 0.03
		if b.type_id == "temple":
			rate = Defs.TEMPLE_REST_RATE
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

## Something happened that this hero's temperament cares about (see Defs.TEMPERAMENTS "joys"):
## a lift in morale, and a day that counts toward their loyalty at dawn.
static func feel(w: World, h: Hero, joy: String) -> void:
	var tm := h.temperament()
	if not h.alive or not (tm.get("joys", []) as Array).has(joy):
		return
	h.morale = minf(100.0, h.morale + Defs.MOTIVE_MORALE)
	var first := h.motive_fed_day != w.day_number()
	h.motive_fed_day = w.day_number()
	w.stats["motives_fed"] = w.stats.get("motives_fed", 0) + 1
	if w.rng.randf() < Defs.MOTIVE_BARK_CHANCE * (2.0 if first else 1.0):
		h.say(Chronicle.bark("joy_" + String(h.class_data().get("temperament", "")), {}, w.rng), 2.5)

## A hero landed the killing blow: which of their joys that was.
static func on_kill(w: World, h: Hero, m: Monster) -> void:
	feel(w, h, "kill")
	if _worthy(h, m) or w.is_boss(m):
		feel(w, h, "worthy_kill")
	if _effectiveness(h, m) > 0:
		feel(w, h, "clean_kill")
	if _unholy(m):
		feel(w, h, "smite")
	if w.is_night():
		feel(w, h, "night_kill")
	var c := w.castle()
	if c != null and m.pos.distance_to(c.pos) < Defs.HOME_RANGE:
		feel(w, h, "guard")

static func on_hurt(w: World, h: Hero) -> void:
	if h.hp > 0.0 and h.hp < h.max_hp * 0.15 and not h.has_meta("near_death_flag"):
		h.set_meta("near_death_flag", true)
		h.near_deaths += 1
		h.say(Chronicle.bark("near_death", {}, w.rng), 3.0)
		w.note(h, "Nearly died.")
		w._check_titles(h)
	# Badly hurt and far from town: the crown hears about it, once a day.
	if h.hp > 0.0 and h.hp < h.max_hp * Defs.TROUBLE_HP and h.trouble_day != w.day_number() \
			and h.pos.distance_to(w.castle().pos) > Defs.TROUBLE_DIST and w.rescue_flag_for(h) == null:
		h.trouble_day = w.day_number()
		w.fx("trouble", h, {"text": "%s is in trouble!" % h.display_name})

## Adds xp that may be a fraction of a point (from a hit or a heal); whole points go to gain_xp.
static func gain_partial_xp(w: World, h: Hero, amount: float) -> void:
	h.xp_carry += amount
	var whole := int(h.xp_carry)
	if whole > 0:
		h.xp_carry -= whole
		gain_xp(w, h, whole)

static func gain_xp(w: World, h: Hero, amount: int) -> void:
	# Trainees learn fast: everything is new to them.
	if h.class_data().has("trainee"):
		amount *= Defs.TRAINEE_XP_MULT
	var drill := h.skill_bonus("xp_pct")
	if drill > 0.0:
		amount = int(round(amount * (1.0 + drill)))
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
		# A gifted hero says so, which gives attentive players a hint before any research.
		var gift := h.gifted_stat()
		if gift != "" and w.rng.randf() < Defs.GROWTH_HINT_CHANCE:
			h.say(Chronicle.bark("growth_hint_" + gift, {}, w.rng))
			if not h.has_meta("growth_hinted"):
				h.set_meta("growth_hinted", true)
				w.chronicle("growth_hint", {"hero": h.full_name(), "quality": Defs.GROWTH_HINT_WORDS[gift]})
		else:
			h.say(Chronicle.bark("level_up", {}, w.rng))
		var grad: String = h.class_data().get("trainee", "")
		if grad != "" and h.level >= Defs.GRADUATION_LEVEL:
			_graduate(w, h, grad)
		elif try_promote(w, h):
			pass
		elif h.level == 5:
			w.chronicle("level_up", {"hero": h.full_name(), "level": h.level})

## Trainees grow into a full class at GRADUATION_LEVEL.
static func _graduate(w: World, h: Hero, cls: String) -> void:
	var old := h.class_title()
	h.type_id = cls
	if not h.can_wield(h.weapon_item):
		h.bag.append(h.weapon_item)
		var allowed: Array = h.weapons_allowed()
		h.weapon_item = "iron_" + str(allowed[0])
		h.weapon_uses = Hero.max_uses(h.weapon_item)
	h.give_iron_kit()
	h.recompute_stats()
	h.equip_best()
	h.hp = h.max_hp
	h.say(Chronicle.bark("graduated", {}, w.rng), 3.0)
	w.fx("promoted", h, {"title": h.class_title()})
	w.chronicle("graduated", {"hero": h.full_name(), "old": old, "new": h.class_title()})
	w.note(h, "Graduated from %s to %s." % [old, h.class_title()])

## Uses a promotion item from the bag if the hero qualifies. Returns true if they promoted.
static func try_promote(w: World, h: Hero) -> bool:
	if h.promoted or h.level < Defs.PROMOTION_LEVEL or not h.class_data().has("promotion"):
		return false
	var use := ""
	for it in h.bag:
		if Defs.PROMO_ITEMS.has(it) and h.can_use_item(it):
			# Prefer a class item over the universal seal.
			if use == "" or use == "crown_seal":
				use = it
	if use == "":
		return false
	h.bag.erase(use)
	var old := h.class_title()
	h.promoted = true
	h.recompute_stats()
	h.equip_best()
	h.hp = h.max_hp
	w.stats["promotions"] += 1
	h.say(Chronicle.bark("promoted", {}, w.rng), 3.0)
	w.fx("promoted", h, {"title": h.class_title()})
	w.chronicle("promoted", {"hero": h.full_name(), "old": old, "new": h.class_title(), "item": Hero.item_name(use)})
	w.note(h, "Promoted to %s with the %s." % [h.class_title(), Hero.item_name(use)])
	return true

# ---------------------------------------------------------------- support classes

## Healers and dancers: the hero most in need of their help nearby, or null.
static func _support_target(w: World, h: Hero, max_dist: float) -> Hero:
	var best: Hero = null
	var best_need := 0.0
	for o in w.heroes():
		var other: Hero = o
		if other == h or other.inside_id != 0:
			continue
		var d := h.pos.distance_to(other.pos)
		if d > max_dist:
			continue
		var need := 0.0
		if h.role() == "healer":
			need = 1.0 - other.hp_ratio()
			if need < 0.3:
				continue
		else:
			need = maxf(other.fatigue / 100.0 - 0.4, 0.0) + maxf(0.5 - other.morale / 100.0, 0.0)
			if need < 0.15 or other.has_meta("danced_at") and w.time - float(other.get_meta("danced_at")) < 30.0:
				continue
		need -= d / 80.0
		if need > best_need:
			best_need = need
			best = other
	return best

## Heal or dance for an ally if in range. Returns true if it moved or acted.
static func _support(w: World, h: Hero, ally: Hero, dt: float) -> void:
	h.support_cd -= dt
	if h.pos.distance_to(ally.pos) > h.attack_range:
		w.move_unit(h, ally.pos, dt, h.attack_range * 0.8)
		return
	if h.support_cd > 0.0:
		return
	h.support_cd = h.cooldown
	Skills.on_support(w, h)
	if h.role() == "healer":
		if ally.hp_ratio() >= 0.95:
			return
		var amount := minf(h.heal_power, ally.max_hp - ally.hp)
		ally.hp += amount
		w._wear(h)
		h.heals_done += 1
		w.stats["heals"] += 1
		w.fx("heal", ally, {"amount": int(round(amount))})
		# Healing counts toward the bounty the patient is chasing.
		var f: RewardFlag = w.flags.get(ally.flag_id)
		if f != null and f.active and f.type == "attack":
			var t := w.get_unit(f.target_id)
			if t != null:
				t.damage_by[h.id] = t.damage_by.get(h.id, 0.0) + amount * 0.6
		w._change_relation(h.id, ally.id, 2.0)
		if w.rng.randf() < 0.15:
			h.say(Chronicle.bark("heal", {}, w.rng), 1.5)
		gain_xp(w, h, maxi(Defs.HEAL_XP_MIN, int(round(amount * Defs.HEAL_XP_PER_HP))))
		feel(w, h, "heal")
	else:
		var strength := 1.0 + h.gear_bonus("dance") + h.skill_bonus("dance_pct")
		_refresh(w, h, ally, strength)
		# The Midsummer Veils: the dance carries to a second hero nearby.
		if h.has_gear_power("dance_targets"):
			for o in w.heroes():
				var other: Hero = o
				if other != ally and other != h and other.inside_id == 0 and other.pos.distance_to(h.pos) <= h.attack_range * 2.0:
					_refresh(w, h, other, strength)
					break
		h.support_cd = 6.0
		h.say(Chronicle.bark("dance", {}, w.rng), 2.0)
		gain_xp(w, h, Defs.DANCE_XP)

## The gear piece this hero would buy at a market right now, or "". Steel always; Silver once
## the market has an Armoury. Best gain per gold coin wins, keeping a reserve back for potions
## and drinks. Show-offs go for the most visible slot first and love Silver; the Greedy only buy
## with twice the price in their purse.
static func _market_gear_pick(h: Hero, market: Unit) -> String:
	var tiers: Array[String] = ["steel"]
	if market is Building and (market as Building).armoury:
		tiers.append("silver")
	var reserve := World._gear_reserve(h)
	var best := ""
	var best_v := 0.0
	var fams := h.gear_families()
	var slot_rank := {"body": 3.0, "head": 2.0, "extra": 1.0}
	for slot: String in fams:
		for tier in tiers:
			var key := "%s_%s" % [tier, fams[slot]]
			if not h.can_wear(key):
				continue
			var price: int = Defs.GEAR[key]["value"]
			var need := price * 2 if h.has_trait("greedy") else price + reserve
			if h.gold < need:
				continue
			var gain := h.gear_score(key) - h.worn_score(slot)
			if h.worn_score(slot) < 0.0:
				gain = h.gear_score(key)
			if gain <= 0.05:
				continue
			var v := gain / float(price)
			if h.has_trait("show_off"):
				v = slot_rank[slot] * 10.0 + (1.0 if tier == "silver" else 0.0) + v
			if v > best_v:
				best_v = v
				best = key
	return best

static func _refresh(w: World, h: Hero, ally: Hero, strength: float) -> void:
	ally.fatigue = maxf(0.0, ally.fatigue - 40.0 * strength)
	ally.morale = minf(100.0, ally.morale + 20.0 * strength)
	ally.set_meta("danced_at", w.time)
	w.fx("dance", ally, {})
	feel(w, h, "dance")
	w._change_relation(h.id, ally.id, 3.0)

## Gold a hero will put toward repairs: everything but a small reserve for potions.
static func _repair_budget(h: Hero) -> int:
	return maxi(0, mini(h.repair_bill(), h.gold - Defs.POTION_PRICE))

## What the market would sell this hero right now: steel if affordable, else iron, or "".
static func _market_weapon(h: Hero) -> String:
	if h.role() == "dancer":
		return ""
	var allowed: Array = h.weapons_allowed()
	if allowed.is_empty():
		return ""
	var t: String = allowed[0]
	if h.weapon_item != "":
		t = Defs.WEAPONS[h.weapon_item]["type"]
	var tier: String = Defs.WEAPONS.get(h.weapon_item, {}).get("tier", "")
	var steel := "steel_" + t
	var iron := "iron_" + t
	var worn := h.weapon_item == "" or h.weapon_worn()
	var steel_price: int = Defs.WEAPONS[steel]["value"]
	var iron_price: int = Defs.WEAPONS[iron]["value"]
	if worn:
		if h.gold >= steel_price:
			return steel
		if h.gold >= iron_price:
			return iron
		return ""
	if tier == "iron" and h.gold >= steel_price + Defs.POTION_PRICE:
		return steel
	return ""
