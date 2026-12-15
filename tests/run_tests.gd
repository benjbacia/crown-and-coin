extends SceneTree
## Headless test runner: godot --headless --path . -s tests/run_tests.gd
## Add `-- --soak` for the long multi-seed fast-forward runs.

var failures := 0
var checks := 0

func _init() -> void:
	var soak := OS.get_cmdline_user_args().has("--soak")
	test_world_setup()
	test_build_and_recruit()
	test_flags_cost_gold_and_cancel_keeps_it()
	test_explore_flag_gets_claimed()
	test_attack_flag_pays_heroes()
	test_heroes_reject_cheap_dangerous_bounties()
	test_lairs_grow_when_ignored()
	test_weapon_triangle_and_promotion()
	if soak:
		test_soak([1, 2, 3, 4, 5], 20)
	else:
		test_soak([7], 6)
	print("\n%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)

func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("  FAIL: ", msg)

func new_world(seed := 42) -> World:
	var w := World.new()
	w.setup(seed)
	return w

func place_near_castle(w: World, type: String) -> Building:
	var c := w.castle().pos
	for i in 500:
		var t := Vector2i(c + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(3.5, 9.0))
		if w.can_place_building(type, t) == "":
			return w.place_building(type, t)
	return null

func test_world_setup() -> void:
	print("world setup")
	for seed in [1, 2, 3, 99, 1234]:
		var w := new_world(seed)
		check(w.castle() != null, "castle exists (seed %d)" % seed)
		check(w.buildings_of("village").size() == 2, "two villages (seed %d)" % seed)
		check(w.lairs().size() == 3, "three lairs (seed %d)" % seed)
		for l in w.lairs():
			var path := w.astar.get_id_path(w.nearest_passable(Vector2i(w.castle().pos)), w.nearest_passable(Vector2i(l.pos)))
			check(not path.is_empty(), "lair %s reachable (seed %d)" % [l.display_name, seed])
		check(w.is_explored(Vector2i(w.castle().pos)), "castle area explored")
		check(w.gold == Defs.START_GOLD, "starting gold")

func test_build_and_recruit() -> void:
	print("build and recruit")
	var w := new_world()
	var g := w.gold
	var hall := place_near_castle(w, "fighters_guild")
	check(hall != null, "fighters' guild placed")
	check(w.gold == g - 280, "guild cost deducted")
	check(not hall.built, "hall starts under construction")
	check(w.recruit(hall) == null, "can't recruit from unfinished hall")
	w.run_for(9.0)
	check(hall.built, "hall finishes building")
	var h := w.recruit(hall)
	check(h != null and h.type_id == "fighter" and h.weapon == "axe", "recruits an axe-wielding fighter")
	check(h.traits.size() >= 2, "hero has traits")
	check(not (h.has_trait("brave") and h.has_trait("coward")), "no opposed traits")
	for i in 3:
		w.gold += 500
		w.recruit(hall)
	w.gold += 500
	check(w.can_recruit(hall) == "This guild is full.", "guild caps at 4 heroes")
	check(w.can_place_building("market", Vector2i(1, 1)) != "", "can't build at the map edge / in fog")

func test_flags_cost_gold_and_cancel_keeps_it() -> void:
	print("flags")
	var w := new_world()
	var lair: Lair = w.lairs()[0]
	var g := w.gold
	var f := w.place_flag("attack", lair, Vector2.ZERO, 200)
	check(f != null, "attack flag placed on lair")
	check(w.gold == g - 200, "reward paid up front")
	check(w.raise_flag(f, 50) and f.reward == 250 and w.gold == g - 250, "raising a reward")
	w.cancel_flag(f)
	check(not f.active and w.gold == g - 250, "cancelling does not refund")
	check(w.place_flag("defend", lair, Vector2.ZERO, 100) == null, "defend flag rejects lairs")
	var guild := w.add_building("fighters_guild", Vector2i(w.castle().pos) + Vector2i(3, 3), true)
	w.gold += 1000
	var vip := w.recruit(guild)
	var guard := w.recruit(guild)
	var bodyguard := w.place_flag("defend", vip, Vector2.ZERO, 150)
	check(bodyguard != null, "defend flag can go on a hero")
	check(HeroAI._score_flag(w, vip, bodyguard).is_empty(), "a hero won't take a bounty to guard themselves")
	w.fx_events.clear()
	HeroAI.gain_xp(w, vip, Defs.xp_for_level(vip.level))
	var lv: Array = w.fx_events.filter(func(e: Dictionary) -> bool: return e["kind"] == "level_up")
	check(lv.size() == 1 and not (lv[0]["gains"] as Dictionary).is_empty(), "levelling up reports the stat gains for the view")
	check(not HeroAI._score_flag(w, guard, bodyguard).is_empty(), "another hero will consider guarding them")
	check(w.place_flag("escort", w.castle(), Vector2.ZERO, 100) == null, "escort needs a village")
	var v: Building = w.buildings_of("village")[0]
	var e := w.place_flag("escort", v, Vector2.ZERO, 100)
	check(e != null and w.get_unit(e.caravan_id) is Caravan, "escort flag spawns a caravan")

func test_explore_flag_gets_claimed() -> void:
	print("explore flag")
	var w := new_world(5)
	var lodge := place_near_castle(w, "cavalry_stable")
	w.run_for(9.0)
	var h := w.recruit(lodge)
	var p := w.random_frontier(w.castle().pos, 18.0)
	check(p.x >= 0.0, "found a frontier tile")
	var f := w.place_flag("explore", null, p, 150)
	check(f != null, "explore flag placed")
	var g0 := h.gold
	w.run_for(60.0)
	check(not f.active, "explore flag claimed within a minute")
	check(h.gold >= g0 + 100, "cavalier got paid (%d -> %d)" % [g0, h.gold])

func test_attack_flag_pays_heroes() -> void:
	print("attack flag on a monster")
	var w := new_world(11)
	var hall := place_near_castle(w, "fighters_guild")
	w.run_for(9.0)
	var heroes: Array[Hero] = []
	for i in 3:
		w.gold += 300
		heroes.append(w.recruit(hall))
	# Put a lone goblin near town and pin a fat bounty on it.
	var lair: Lair = w.lairs()[0]
	var m := w.spawn_monster(lair)
	m.pos = w.castle().pos + Vector2(6, 0)
	m.pos = Vector2(w.nearest_passable(Vector2i(m.pos))) + Vector2(0.5, 0.5)
	m.lair_id = 0
	m.wander_to = m.pos
	w.reveal(m.pos, 3)
	var f := w.place_flag("attack", m, Vector2.ZERO, 300)
	var before := 0
	for h in heroes:
		before += h.gold
	w.run_for(40.0)
	check(not m.alive, "goblin is dead")
	check(not f.active, "flag closed")
	var after := 0
	for h in heroes:
		after += h.gold
	check(after - before >= 250, "heroes collected the bounty (%d gained)" % (after - before))

func test_heroes_reject_cheap_dangerous_bounties() -> void:
	print("cheap bounties")
	var w := new_world(3)
	var hall := place_near_castle(w, "fighters_guild")
	w.run_for(9.0)
	var h := w.recruit(hall)
	var lair: Lair = w.lairs()[0]
	lair.level = 4
	for i in 6:
		var m := w.spawn_monster(lair)
	w.reveal(lair.pos, 8)
	var f := w.place_flag("attack", lair, Vector2.ZERO, 10)
	w.run_for(10.0)
	check(not f.assigned.has(h.id), "a lone level-1 hero ignores a 10g bounty on a level-4 lair")
	w.raise_flag(f, 0)

func test_lairs_grow_when_ignored() -> void:
	print("lair growth")
	var w := new_world(8)
	var lair: Lair = w.lairs()[0]
	var hidden: Lair = w.lairs()[1]
	w.reveal(lair.pos, 3)
	w.run_for(Defs.DAY_LENGTH * 4.2)
	check(lair.level >= 2, "a known lair levels up after a few days (level %d)" % lair.level)
	check(hidden.level == 1 or w.is_explored(Vector2i(hidden.pos)), "an undiscovered lair doesn't grow")
	check(lair.spawned.size() > 0, "lair spawned monsters")

func test_weapon_triangle_and_promotion() -> void:
	print("weapon triangle and promotion")
	check(Defs.triangle("sword", "axe") == 1 and Defs.triangle("axe", "lance") == 1 and Defs.triangle("lance", "sword") == 1, "triangle wins")
	check(Defs.triangle("axe", "sword") == -1 and Defs.triangle("fang", "sword") == 0, "triangle losses and neutral")
	# Average damage over many swings: a sword should hurt an axe-wielder more than a lance-wielder.
	var w := new_world(4)
	var a := Monster.new()
	a.weapon = "sword"; a.acc = 1000; a.crit = 0; a.atk = 10
	var dummy_axe := Monster.new()
	dummy_axe.weapon = "axe"; dummy_axe.max_hp = 1e9; dummy_axe.hp = 1e9
	var dummy_lance := Monster.new()
	dummy_lance.weapon = "lance"; dummy_lance.max_hp = 1e9; dummy_lance.hp = 1e9
	for i in 200:
		w.strike(a, dummy_axe, a.atk)
		w.strike(a, dummy_lance, a.atk)
	var vs_axe := 1e9 - dummy_axe.hp
	var vs_lance := 1e9 - dummy_lance.hp
	check(vs_axe > vs_lance * 1.3, "sword hits axes harder than lances (%.0f vs %.0f)" % [vs_axe, vs_lance])
	var hall := place_near_castle(w, "fencing_hall")
	w.run_for(9.0)
	var h := w.recruit(hall)
	check(h.crit > 10 and h.dodge > 20, "myrmidons are critty and dodgy")
	HeroAI.gain_xp(w, h, 10000)
	check(h.promoted and h.class_title() == "Swordmaster", "promotes at level %d (now %s, level %d)" % [Defs.PROMOTION_LEVEL, h.class_title(), h.level])

func test_soak(seeds: Array, days: int) -> void:
	print("soak: %d seeds x %d days" % [seeds.size(), days])
	for seed in seeds:
		var w := new_world(seed)
		var bot := Bot.new(w)
		var t0 := Time.get_ticks_msec()
		var stuck_max := 0.0
		var stuck := {}
		var steps := int(days * Defs.DAY_LENGTH / World.STEP)
		for i in steps:
			bot.tick(World.STEP)
			w.tick(World.STEP)
			if w.game_over:
				break
			if i % 50 == 0:
				for h in w.heroes():
					var key: int = h.id
					var last: Vector2 = stuck.get(key, Vector2(-1, -1))
					if h.inside_id == 0 and h.goal != "patrol" and last.distance_to(h.pos) < 0.05:
						h.set_meta("stuck_for", h.get_meta("stuck_for", 0.0) + 5.0)
						stuck_max = maxf(stuck_max, h.get_meta("stuck_for"))
					else:
						h.set_meta("stuck_for", 0.0)
					stuck[key] = h.pos
		var ms := Time.get_ticks_msec() - t0
		var s := w.stats
		print("  seed %d: day %d, gold %d, heroes %d (dead %d, deserted %d), kills %d, lairs cleared %d, bounties %d (%dg), spending %dg, explored %.0f%%, game over %s, longest stuck %.0fs, %d ms" % [
			seed, w.day_number(), w.gold, w.heroes().size(), s["hero_deaths"], s["desertions"], s["monster_kills"],
			s["lairs_cleared"], s["bounties_paid"], s["gold_paid"], s["hero_spending"], w.explored_fraction() * 100.0,
			w.game_over, stuck_max, ms])
		check(w.gold >= 0, "gold never negative (seed %d)" % seed)
		check(s["monster_kills"] > 0, "heroes killed monsters (seed %d)" % seed)
		check(s["bounties_paid"] > 0, "bounties got paid (seed %d)" % seed)
		check(stuck_max < 40.0, "no hero stuck for 40s+ (seed %d, %.0fs)" % [seed, stuck_max])
		check(w.log_entries.size() > 5, "chronicle has entries (seed %d)" % seed)
		if seed == seeds[0]:
			print("  chronicle sample:")
			for e in w.log_entries.slice(0, 14):
				print("    Day %d. %s" % [e["day"], e["text"]])
