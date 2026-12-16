extends SceneTree
## Balance probe: the scripted Captain plays the campaign and this prints one JSON line per
## in-game day ("BAL {...}") and one per act ("ACT {...}") so the economy and hero power can be
## charted. godot --headless --path . -s tools/balance_probe.gd -- --seeds=1,2,3 --days=50 --acts=5

func _init() -> void:
	var seeds: Array = [1, 2, 3, 4, 5]
	var days := 50
	var acts := 5
	var thrift := 1.0   # --bounties=0.3: the Captain posts everyday bounties only that share of the time
	var boss_day := 0   # --boss-day=N: the Captain leaves the act's boss alone until day N
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = Array(a.substr(8).split(",")).map(func(x): return int(x))
		elif a.begins_with("--days="):
			days = int(a.substr(7))
		elif a.begins_with("--acts="):
			acts = int(a.substr(7))
		elif a.begins_with("--bounties="):
			thrift = float(a.substr(11))
		elif a.begins_with("--boss-day="):
			boss_day = int(a.substr(11))
	for seed: int in seeds:
		var w := World.new()
		w.setup(seed)
		var bot := Bot.new(w)
		bot.boss_from_day = boss_day
		bot.bounty_rate = thrift
		while true:
			var steps := int(days * Defs.DAY_LENGTH / World.STEP)
			var last_day := 0
			for i in steps:
				bot.tick(World.STEP)
				w.tick(World.STEP)
				if w.day_number() != last_day:
					last_day = w.day_number()
					print("BAL ", JSON.stringify(_sample(w, seed)))
				if w.game_over:
					break
			var row := _sample(w, seed)
			row["ledger"] = w.ledger()
			row["won"] = w.victory
			row["over"] = w.game_over_reason
			row["deaths"] = int(w.stats["hero_deaths"])
			row["recruits"] = int(w.stats["recruits"])
			row["hero_spending"] = int(w.stats["hero_spending"])
			row["hero_income"] = _hero_income(w)
			row["paid_in"] = {"taxes": int(w.stats.get("paid_in:taxes", 0)), "trade": int(w.stats.get("paid_in:trade", 0))}
			row["uncollected"] = w.uncollected()
			row["stats"] = w.stats
			row["start_gold"] = int(w.get_meta("probe_start_gold", Defs.START_GOLD))
			print("ACT ", JSON.stringify(row))
			if not w.act_won() or w.act >= acts:
				break
			w = World.next_act(w)
			w.set_meta("probe_start_gold", w.gold)
			bot = Bot.new(w)
			bot.boss_from_day = boss_day
			bot.bounty_rate = thrift
	quit(0)

func _hero_income(w: World) -> int:
	var t := 0
	for h: Hero in w.heroes():
		t += h.gold_earned
	return t

func _sample(w: World, seed: int) -> Dictionary:
	var levels: Array = []
	var purses := 0
	var power := 0.0
	var top_power := 0.0
	var gear := {"iron": 0, "steel": 0, "silver": 0, "legendary": 0}
	var weapons := {"none": 0, "iron": 0, "steel": 0, "silver": 0, "keen": 0, "legendary": 0}
	var promoted := 0
	var skills := 0
	for h: Hero in w.heroes():
		levels.append(h.level)
		purses += h.gold
		power += h.power()
		top_power = maxf(top_power, h.power())
		promoted += 1 if h.promoted else 0
		skills += h.skills.size()
		for slot: String in h.gear_slots:
			gear[Defs.GEAR[h.gear_slots[slot]]["tier"]] += 1
		var wt: String = Defs.WEAPONS[h.weapon_item]["tier"] if h.weapon_item != "" else "none"
		weapons[wt] += 1
	levels.sort()
	var n := levels.size()
	var top4: Array = levels.slice(maxi(0, n - 4))
	var lord := w.boss()
	return {"seed": seed, "act": w.act, "day": w.day_number(), "gold": w.gold, "heroes": n,
		"lvl_mean": _mean(levels), "lvl_max": levels[n - 1] if n > 0 else 0, "top4": _mean(top4),
		"purses": purses, "power": power, "top_power": top_power, "boss_power": lord.power() if lord != null and lord.has_method("power") else 0.0,
		"gear": gear, "weapons": weapons, "promoted": promoted, "skills": skills,
		"buildings": w.town_size(), "fort_rank": w.fort_rank}

func _mean(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var t := 0.0
	for x in a:
		t += float(x)
	return t / a.size()
