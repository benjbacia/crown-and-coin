extends SceneTree
## Headless test runner: godot --headless --path . -s tests/run_tests.gd
## Add `-- --soak` for the long multi-seed fast-forward runs (5 seeds x 30 days, long enough to win the first level).

var failures := 0
var checks := 0

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var soak := args.has("--soak")
	# Tuning: `-- --soak-only --days=30 --seeds=1,2,3` runs just the soak with those settings.
	if args.has("--campaign-only"):
		var cdays := 50
		var cseeds: Array = [1, 2, 3, 4, 5]
		for a in args:
			if a.begins_with("--days="):
				cdays = int(a.substr(7))
			elif a.begins_with("--seeds="):
				cseeds = Array(a.substr(8).split(",")).map(func(x): return int(x))
		test_campaign_soak(cseeds, cdays)
		print("\n%d checks, %d failures" % [checks, failures])
		quit(1 if failures > 0 else 0)
		return
	# `-- --only=graves_chests_and_elites` runs one test function (without the test_ prefix).
	for a in args:
		if a.begins_with("--only="):
			call("test_" + a.substr(7))
			print("\n%d checks, %d failures" % [checks, failures])
			quit(1 if failures > 0 else 0)
			return
	if args.has("--soak-only"):
		var days := 20
		var seeds: Array = [1, 2, 3, 4, 5]
		for a in args:
			if a.begins_with("--days="):
				days = int(a.substr(7))
			elif a.begins_with("--seeds="):
				seeds = Array(a.substr(8).split(",")).map(func(x): return int(x))
		test_soak(seeds, days)
		print("\n%d checks, %d failures" % [checks, failures])
		quit(1 if failures > 0 else 0)
		return
	test_world_setup()
	test_build_and_recruit()
	test_sound_events()
	test_hero_names_fit_class()
	test_flags_cost_gold_and_cancel_keeps_it()
	test_explore_flag_gets_claimed()
	test_attack_flag_pays_heroes()
	test_attack_bounty_splits_equally()
	test_heroes_reject_cheap_dangerous_bounties()
	test_lairs_grow_when_ignored()
	test_weapon_triangle_and_promotion()
	test_triangle_wariness()
	test_all_classes()
	test_combat_rules()
	test_healers_and_dancers()
	test_loot_and_trading()
	test_trainees_graduate()
	test_weapon_durability()
	test_hero_care()
	test_temperaments()
	test_idle_habits()
	test_pirate_wreck()
	test_brawls_and_toil()
	test_parties()
	test_monarch()
	test_seasons_and_villages()
	test_tax_collectors()
	test_trade()
	test_undercrofts()
	test_townsfolk()
	test_save_and_load()
	test_save_slots()
	test_settings()
	test_gear()
	test_first_level()
	test_regions_roads_and_landmarks()
	test_living_wilds()
	test_critters_and_weather()
	test_monster_brawls()
	test_campaign()
	test_keep_out()
	test_fort_ranks_and_upgrades()
	test_guild_skills()
	test_captains_orders()
	test_rival_shrines()
	test_guild_powers()
	test_graves_chests_and_elites()
	test_mood_and_bonds()
	test_side_missions()
	test_field_book()
	test_opening_scenes()
	test_veterans_roll()
	if soak:
		test_soak([1, 2, 3, 4, 5], 30)
		# Two full campaigns keep CI to a sensible length; `-- --campaign-only` still plays all five seeds.
		test_campaign_soak([1, 2], 50)
	else:
		test_soak([7], 6)
	print("\n%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)

func test_opening_scenes() -> void:
	print("opening scenes")
	check(not Scenes.opening(1).is_empty(), "Act I opens with a spoken scene")
	for act: int in Scenes.OPENING:
		check(act >= 1 and act <= Defs.ACTS.size(), "scene for act %d is for a real act" % act)
		for l: Dictionary in Scenes.opening(act):
			check(Scenes.SPEAKERS.has(l["who"]) and String(l["text"]) != "", "act %d: %s has a speaker and a line" % [act, l["who"]])
	for k: String in Scenes.SPEAKERS:
		var sp: Dictionary = Scenes.SPEAKERS[k]
		check(Defs.HERO_CLASSES.has(sp["class"]), "%s is drawn as a real class" % k)

func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("  FAIL: ", msg)

func new_world(seed := 42) -> World:
	var w := World.new()
	w.setup(seed)
	return w

## Sets a building down near the castle without the usual checks (rival shrines, gold).
func force_building(w: World, type: String) -> Building:
	var c := w.castle().pos
	for i in 500:
		var t := Vector2i(c + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(3.5, 11.0))
		if w._footprint_free(t, int(Defs.BUILDINGS[type]["size"]), 0):
			return w.add_building(type, t, false)
	return null

func place_near_castle(w: World, type: String) -> Building:
	var c := w.castle().pos
	for i in 500:
		var t := Vector2i(c + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(3.5, 9.0))
		if w.can_place_building(type, t) == "":
			return w.place_building(type, t)
	return null

## Recruits from a guild, or from a finished twin of it placed near the fort once the guild is full.
func recruit_more(w: World, g: Building, cls := "") -> Hero:
	if w.can_recruit(g, cls) == "This guild is full.":
		var c := w.castle().pos
		for i in 500:
			var t := Vector2i(c + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(3.5, 9.0))
			if w.can_place_building(g.type_id, t) == "":
				g = w.add_building(g.type_id, t, true)
				break
	return w.recruit(g, cls)

func test_world_setup() -> void:
	print("world setup")
	for seed in [1, 2, 3, 99, 1234]:
		var w := new_world(seed)
		check(w.castle() != null, "castle exists (seed %d)" % seed)
		check(w.buildings_of("village").size() == Defs.START_VILLAGES, "%d villages (seed %d)" % [Defs.START_VILLAGES, seed])
		var near := w.lairs().filter(func(l): return l.pos.distance_to(w.castle().pos) < 30.0)
		check(near.size() == Defs.START_LAIRS and near.all(func(l): return l.level == 1 and Defs.STARTER_LAIRS.has(l.type_id)), "%d gentle lairs on the doorstep (seed %d)" % [Defs.START_LAIRS, seed])
		check(w.lairs().size() >= Defs.MIN_LAIRS + 1 and w.lairs().size() <= Defs.MAX_LAIRS, "the regions beyond have lairs of their own, plus the hold (seed %d, %d)" % [seed, w.lairs().size()])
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
	for i in Defs.MAX_HEROES_PER_GUILD - 1:
		w.gold += 500
		w.recruit(hall)
	w.gold += 500
	check(w.can_recruit(hall) == "This guild is full.", "guild caps at %d heroes" % Defs.MAX_HEROES_PER_GUILD)
	check(w.can_place_building("market", Vector2i(1, 1)) != "", "can't build at the map edge / in fog")

func _has_fx(w: World, kind: String, id: int) -> bool:
	return w.fx_events.any(func(e: Dictionary) -> bool: return e["kind"] == kind and int(e["id"]) == id)

## The view plays sounds and chirps from these presentation events.
func test_sound_events() -> void:
	print("sound events")
	var w := new_world()
	var hall := place_near_castle(w, "fighters_guild")
	w.fx_events.clear()
	w.run_for(9.0)
	check(_has_fx(w, "built", hall.id), "a finished building announces itself")
	w.fx_events.clear()
	var h := w.recruit(hall)
	check(_has_fx(w, "recruited", h.id), "a new hire announces themselves")
	check(h.bark != "", "a new hire has something to say")
	var hire_line: Array = w.fx_events.filter(func(e: Dictionary) -> bool: return e["kind"] == "recruited")
	check(String(hire_line[0].get("line", "")).begins_with("hired_") and h.bark in VoiceLines.LINES["fighter"]["hired"], "the hire's line is the fighter's own, and the bubble matches it")
	check(VoiceLines.tier(h) == "green", "a new hero speaks as a greenhorn")
	h.level = 6
	check(VoiceLines.tier(h) == "seasoned", "level 5 and up speaks as a veteran")
	h.promoted = true
	check(VoiceLines.tier(h) == "promoted", "a promoted hero has their own lines")
	h.promoted = false
	h.level = 1
	for cls: String in Defs.HERO_CLASSES:
		var d: Dictionary = VoiceLines.LINES.get(cls, {})
		var tiers := ["green"] if Defs.HERO_CLASSES[cls].has("trainee") else (["green", "seasoned", "promoted"] if Defs.HERO_CLASSES[cls].has("promotion") else ["green", "seasoned"])
		var ok := d.has("hired")
		for t: String in tiers:
			for ev: String in VoiceLines.EVENTS:
				ok = ok and d.has(t) and not (d[t].get(ev, []) as Array).is_empty()
		check(ok, "%s has lines for every tier it can reach" % cls)
	var m := w.spawn_monster(w.lairs()[0])
	m.pos = h.pos + Vector2(0.8, 0)
	w.fx_events.clear()
	h.battle_cry_time = -100.0
	var cries := 0
	for i in 20:
		h.fight_target_id = 0
		h.battle_cry_time = -100.0
		w.fx_events.clear()
		w.strike(h, m, 1.0)
		if _has_fx(w, "engage", h.id):
			cries += 1
	check(cries > 3 and cries < 20, "squaring up to a new foe is sometimes a battle cry (%d of 20)" % cries)
	h.fight_target_id = 0
	h.battle_cry_time = -100.0
	w.fx_events.clear()
	w.strike(h, m, 1.0)
	check(w.fx_events.any(func(e: Dictionary) -> bool: return e["kind"] in ["hit", "crit", "miss"] and int(e.get("by", 0)) == h.id), "a swing says who swung")
	h.battle_cry_time = w.time
	w.fx_events.clear()
	w.strike(h, m, 1.0)
	check(not _has_fx(w, "engage", h.id), "no second battle cry for the same foe")
	HeroAI._start_flee(w, h)
	check(_has_fx(w, "flee", h.id), "running away is heard")
	w.fx_events.clear()
	w._kill(h, m)
	var died: Array = w.fx_events.filter(func(e: Dictionary) -> bool: return e["kind"] == "died" and int(e["id"]) == h.id)
	check(died.size() == 1 and String(died[0].get("name", "")) == h.display_name and String(died[0].get("line", "")).begins_with("green_die_"), "a death is heard, with last words and the hero's name for their voice")

func test_hero_names_fit_class() -> void:
	print("hero names fit their class")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for cls in Defs.HERO_CLASSES:
		check(Names.CLASS_NAMES.has(cls), "%s has its own name pool" % cls)
		var pools: Dictionary = Names.CLASS_NAMES.get(cls, {})
		var n := Names.hero_name(rng, cls)
		var parts := n.split(" ")
		check(parts.size() == 2 and pools["first"].has(parts[0]) and pools["last"].has(parts[1]), "%s gets a %s name (%s)" % [cls, cls, n])
	check(Names.hero_name(rng, "no_such_class") != "", "unknown classes still get a name")
	var taken: Array = []
	for i in 20:
		var n := Names.hero_name(rng, "thief", taken)
		check(not taken.has(n), "no repeat thief names (%s)" % n)
		taken.append(n)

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
	check(h.gold_earned >= 100, "cavalier got paid (%d earned, purse %d -> %d)" % [h.gold_earned, g0, h.gold])

func test_attack_flag_pays_heroes() -> void:
	print("attack flag on a monster")
	var w := new_world(11)
	var hall := place_near_castle(w, "fighters_guild")
	w.run_for(9.0)
	var hall2 := place_near_castle(w, "fighters_guild")
	w.run_for(9.0)
	var heroes: Array[Hero] = []
	for i in 3:
		w.gold += 300
		heroes.append(w.recruit(hall if i < 2 else hall2))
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

func test_attack_bounty_splits_equally() -> void:
	print("attack bounty splits equally at the kill")
	var w := new_world(11)
	var hall := place_near_castle(w, "fighters_guild")
	w.run_for(9.0)
	w.gold += 1000
	var a := w.recruit(hall)
	w.gold += 1000
	var b := w.recruit(hall)
	var hall2 := place_near_castle(w, "fighters_guild")
	w.run_for(9.0)
	w.gold += 1000
	var by := w.recruit(hall2)
	var m := w.spawn_monster(w.lairs()[0])
	m.lair_id = 0
	m.pos = a.pos
	for h in [a, b]:
		h.pos = m.pos + Vector2(1, 0)
		h.inside_id = 0
	by.pos = m.pos + Vector2(Defs.SPOILS_RANGE + 5.0, 0)
	w.gold += 1000
	var f := w.place_flag("attack", m, Vector2.ZERO, 100)
	m.damage_by = {a.id: 1000.0}
	m.gold_value = 0   # only the bounty pays
	var a0 := a.gold
	var b0 := b.gold
	var c0 := by.gold
	w._kill(m, a)
	check(a.gold - a0 == 50 and b.gold - b0 == 50, "the bounty splits equally between the hero who fought and the one beside them (%d/%d)" % [a.gold - a0, b.gold - b0])
	check(by.gold == c0, "a hero far from the kill gets none")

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
	check(not h.promoted, "levelling alone doesn't promote")
	w.give_item(h, "knight_seal", "test")
	check(not h.promoted and h.bag.has("knight_seal"), "a Knight's Seal doesn't promote a Myrmidon")
	w.give_item(h, "blade_crest", "test")
	check(h.promoted and h.class_title() == "Swordmaster" and not h.bag.has("blade_crest"), "a Blade Crest promotes a level %d Myrmidon (now %s)" % [h.level, h.class_title()])
	var low := w.recruit(hall)
	w.give_item(low, "crown_seal", "test")
	check(not low.promoted and low.bag.has("crown_seal"), "promotion items wait until level %d" % Defs.PROMOTION_LEVEL)
	HeroAI.gain_xp(w, low, 10000)
	check(low.promoted, "the held seal is used on reaching level %d" % Defs.PROMOTION_LEVEL)

func test_triangle_wariness() -> void:
	print("heroes are wary of a weapon that beats theirs")
	check(Defs.triangle_threat("axe", "sword") > 1.0 and Defs.triangle_threat("axe", "lance") < 1.0 and is_equal_approx(Defs.triangle_threat("axe", "fang"), 1.0), "a foe with the edge looks bigger, one without looks smaller")
	var w := new_world(11)
	w.gold = 100000
	var hall := place_near_castle(w, "fighters_guild")
	w.run_for(9.0)
	var h := w.recruit(hall)   # a Fighter: axe, so swords beat them and lances don't
	h.traits = [] as Array[String]
	var lair: Lair = w.lairs()[0]
	var spot := Vector2(w.nearest_passable(Vector2i(w.castle().pos + Vector2(7, 0)))) + Vector2(0.5, 0.5)
	var near := w.spawn_monster(lair, "goblin")
	var far := w.spawn_monster(lair, "goblin")
	for m: Monster in [near, far]:
		m.lair_id = 0
	near.pos = spot
	far.pos = spot + Vector2(0, 6)
	near.wander_to = near.pos
	far.wander_to = far.pos
	w.reveal(spot, 10)
	h.pos = spot + Vector2(-3, 0)
	far.pos = Vector2(-50, -50)   # out of the way while we size up the near one
	near.weapon = "fang"
	var even := w.estimate_danger(near.pos, h)
	near.weapon = "lance"
	var good := w.estimate_danger(near.pos, h)
	near.weapon = "sword"
	var bad := w.estimate_danger(near.pos, h)
	check(good < even and even < bad, "the same monster looks more dangerous with a sword than a lance to an axe (%.2f < %.2f < %.2f)" % [good, even, bad])
	# Hunting: the nearer monster is the natural pick, unless it carries the wrong weapon.
	far.pos = spot + Vector2(0, 6)
	far.weapon = "fang"
	near.weapon = "fang"
	var prey := HeroAI._pick_prey(w, h)
	check(not prey.is_empty() and prey["prey"] == near, "with no edge either way a hunter takes the nearer monster")
	near.weapon = "sword"
	prey = HeroAI._pick_prey(w, h)
	check(not prey.is_empty() and prey["prey"] == far, "but walks past a swordsman for something an axe can handle")
	# Bounties: the same money buys less enthusiasm.
	far.pos = Vector2(-50, -50)
	near.weapon = "fang"
	var f := w.place_flag("attack", near, Vector2.ZERO, 60)
	var s_even: float = HeroAI._score_flag(w, h, f)["score"]
	near.weapon = "sword"
	var o := HeroAI._score_flag(w, h, f)
	check(float(o["score"]) < s_even - Defs.TRIANGLE_WARY * 0.5, "a bounty on a foe with the edge scores lower (%.2f vs %.2f)" % [o["score"], s_even])
	check(String(o["why"]).contains("Not keen on fighting swords with an axe"), "and the hero says why: %s" % o["why"])
	h.traits = ["brave"] as Array[String]
	var s_brave: float = HeroAI._score_flag(w, h, f)["score"]
	h.traits = ["coward"] as Array[String]
	check(s_brave > float(HeroAI._score_flag(w, h, f)["score"]), "the brave mind it less than the cowardly")
	h.traits = [] as Array[String]
	# In the fight itself they give up sooner.
	h.last_attacker_id = near.id
	near.weapon = "fang"
	check(is_equal_approx(HeroAI._flee_line(w, h), h.flee_threshold()), "an even fight is run from at the usual point")
	near.weapon = "sword"
	check(is_equal_approx(HeroAI._flee_line(w, h), h.flee_threshold() + Defs.TRIANGLE_FLEE), "a losing match-up is run from sooner")
	near.weapon = "lance"
	check(is_equal_approx(HeroAI._flee_line(w, h), h.flee_threshold()), "and a winning one isn't")

func test_all_classes() -> void:
	print("all classes")
	var w := new_world(8)
	w.gold = 100000
	w.fort_rank = Fort.max_rank()   # some guilds wait for the Citadel
	var guilds := {}   # one building per class, so a guild's hero cap never gets in the way
	for cls: String in Defs.HERO_CLASSES:
		var g: String = Defs.HERO_CLASSES[cls]["guild"]
		check(Defs.BUILDINGS.has(g) and (Defs.BUILDINGS[g]["recruits"] as Array).has(cls), "%s trains at %s" % [cls, g])
		# Only two shrines may be raised; a third is set down directly so every class can be tested.
		guilds[cls] = place_near_castle(w, g) if Shrines.can_place(w, g) == "" else force_building(w, g)
	w.run_for(15.0)
	for cls: String in Defs.HERO_CLASSES:
		var g: Building = guilds[cls]
		var h := w.recruit(g, cls)
		check(h != null and h.type_id == cls, "recruited a %s" % cls)
		if h == null:
			continue
		var allowed: Array = Defs.HERO_CLASSES[cls]["weapons"]
		check(allowed.is_empty() == (h.weapon_item == ""), "%s starts with a weapon it may wield (%s)" % [cls, h.weapon_item])
		if h.weapon_item != "":
			check(h.can_wield(h.weapon_item), "%s can wield its starting %s" % [cls, h.weapon_item])
	w.run_for(30.0)
	check(w.heroes().size() >= Defs.HERO_CLASSES.size() - 1, "the roster survives a quiet half-minute")

func test_combat_rules() -> void:
	print("combat rules")
	var w := new_world(4)
	var archer := Monster.new()
	archer.weapon = "bow"; archer.acc = 1000; archer.crit = 0; archer.atk = 10
	var flier := Hero.new()
	flier.type_id = "pegasus_knight"; flier.max_hp = 1e9; flier.hp = 1e9; flier.weapon = "lance"
	var walker := Hero.new()
	walker.type_id = "cavalier"; walker.max_hp = 1e9; walker.hp = 1e9; walker.weapon = "lance"
	for i in 100:
		w.strike(archer, flier, archer.atk)
		w.strike(archer, walker, archer.atk)
	check(1e9 - flier.hp > (1e9 - walker.hp) * 2.0, "bows are effective against fliers")
	check(Defs.triangle("light", "dark") == 1 and Defs.triangle("dark", "anima") == 1 and Defs.triangle("anima", "light") == 1, "magic triangle")
	var mage := Monster.new()
	mage.weapon = "anima"; mage.acc = 1000; mage.crit = 0; mage.atk = 10
	var brute := Monster.new()
	brute.weapon = "axe"; brute.acc = 1000; brute.crit = 0; brute.atk = 10
	var tank := Monster.new()
	tank.weapon = "fang"; tank.def = 12; tank.max_hp = 1e9; tank.hp = 1e9
	var tank2 := Monster.new()
	tank2.weapon = "fang"; tank2.def = 12; tank2.max_hp = 1e9; tank2.hp = 1e9
	for i in 100:
		w.strike(mage, tank, mage.atk)
		w.strike(brute, tank2, brute.atk)
	check(1e9 - tank.hp > (1e9 - tank2.hp) * 1.5, "magic mostly ignores armour")
	# Axes swing wide: a hero's ordinary blow also catches the foes beside the target.
	for wpn: String in ["axe", "sword"]:
		var swinger := Hero.new()
		swinger.type_id = "fighter"; swinger.weapon = wpn; swinger.acc = 1000; swinger.crit = 0; swinger.atk = 20
		swinger.attack_range = 1.2; swinger.cooldown = 1.0; swinger.pos = Vector2(10, 10)
		var pack: Array[Monster] = []
		for i in 3:
			var foe := w.spawn_monster(w.lairs()[0])
			foe.lair_id = 0; foe.weapon = "fang"; foe.max_hp = 1e6; foe.hp = 1e6; foe.dodge = -1000
			foe.pos = Vector2(11, 10) + Vector2(0, 0.8 * i) if i < 2 else Vector2(16, 10)
			pack.append(foe)
		w.engage(swinger, pack[0], 0.1)
		var main_dmg := 1e6 - pack[0].hp
		var side_dmg := 1e6 - pack[1].hp
		if wpn == "axe":
			check(main_dmg > 0.0 and side_dmg > 0.0 and side_dmg < main_dmg, "an axe swing splashes onto the foe beside the target, for less")
			check(pack[2].hp == 1e6, "but not onto a foe across the field")
		else:
			check(main_dmg > 0.0 and side_dmg == 0.0, "a sword hits only its target")
		for foe in pack:
			foe.alive = false
	# Lances pierce: armour stops less of a hero's lance than of the same blow from a bow.
	var plated: Array[Monster] = []
	for wpn: String in ["lance", "bow"]:
		var poker := Hero.new()
		poker.type_id = "knight"; poker.weapon = wpn; poker.acc = 1000; poker.crit = 0; poker.atk = 20
		var shell := w.spawn_monster(w.lairs()[0])
		shell.lair_id = 0; shell.weapon = "fang"; shell.def = 20; shell.max_hp = 1e6; shell.hp = 1e6; shell.dodge = -1000
		for i in 100:
			w.strike(poker, shell, poker.atk)
		plated.append(shell)
	check(1e6 - plated[0].hp > (1e6 - plated[1].hp) * 1.3, "a lance breaks through armour")
	# Swords bleed: wounds stack up to a cap, drain over time, and close after a while.
	w.gold = 100000
	var hall := place_near_castle(w, "fencing_hall")
	w.run_for(15.0)
	var cutter: Hero = w.recruit(hall)
	cutter.weapon = "sword"; cutter.acc = 1000; cutter.crit = 0; cutter.atk = 20
	var bleeder := w.spawn_monster(w.lairs()[0])
	bleeder.lair_id = 0; bleeder.weapon = "fang"; bleeder.max_hp = 1e6; bleeder.hp = 1e6; bleeder.dodge = -1000
	w.strike(cutter, bleeder, cutter.atk)
	check(bleeder.bleed_stacks == 1, "a sword cut opens a wound")
	var one_hp := bleeder.hp
	w._bleed(bleeder, 1.0)
	var one_wound := one_hp - bleeder.hp
	check(one_wound > 0.0, "the wound bleeds")
	for i in 10:
		w.strike(cutter, bleeder, cutter.atk)
	check(bleeder.bleed_stacks == Defs.BLEED_MAX_STACKS, "wounds build up to a limit")
	var many_hp := bleeder.hp
	w._bleed(bleeder, 1.0)
	check(many_hp - bleeder.hp > one_wound * (Defs.BLEED_MAX_STACKS - 0.5), "more wounds bleed faster")
	check(bleeder.damage_by.get(cutter.id, 0.0) > 0.0, "bleeding counts toward the swordsman's share")
	w.time += Defs.BLEED_SECONDS + 0.1
	w._bleed(bleeder, 1.0)
	check(bleeder.bleed_stacks == 0, "the wounds close when the cutting stops")
	bleeder.hp = 1000.0
	w.strike(cutter, bleeder, cutter.atk)
	bleeder.hp = 0.5
	w._bleed(bleeder, 1.0)
	check(not bleeder.alive, "a foe can bleed out")
	plated.append(bleeder)
	for foe in plated:
		foe.alive = false
	# A pegasus can cross water; a walker can't.
	var water := Vector2i(-1, -1)
	for y in World.H:
		for x in World.W:
			if w.terrain_at(Vector2i(x, y)) == Defs.TERRAIN_WATER:
				water = Vector2i(x, y)
	check(water.x >= 0 and w.passable_for(water, "fly") and w.passable_for(water, "wade") and not w.passable_for(water, "foot"), "fliers and pirates cross water")

func test_healers_and_dancers() -> void:
	print("healers and dancers")
	var w := new_world(6)
	w.gold = 100000
	var temple := place_near_castle(w, "temple")
	var hall := place_near_castle(w, "fighters_guild")
	var tav := place_near_castle(w, "tavern")
	w.run_for(15.0)
	var cleric := w.recruit(temple, "cleric")
	var fighter := w.recruit(hall)
	var dancer := w.recruit(tav, "dancer")
	check(cleric != null and not cleric.can_fight() and cleric.heal_power > 0.0, "clerics heal and don't fight")
	fighter.hp = fighter.max_hp * 0.3
	fighter.fatigue = 90.0
	fighter.pos = cleric.pos + Vector2(1, 0)
	var hp0 := fighter.hp
	var fat0 := fighter.fatigue
	for i in 100:
		fighter.goal = "patrol"; fighter.goal_pos = fighter.pos; fighter.think_timer = 99.0
		w.tick(World.STEP)
	check(fighter.hp > hp0 + cleric.heal_power * 0.9, "a cleric heals a hurt hero nearby (%.0f -> %.0f)" % [hp0, fighter.hp])
	check(fighter.fatigue < fat0 - 20.0, "a dancer refreshes a tired hero (%.0f -> %.0f)" % [fat0, fighter.fatigue])
	check(w.stats["heals"] > 0, "heals are counted")
	# Healers learn by healing: a big heal teaches more than a top-up.
	var xp_before := cleric.xp + cleric.level * 1000
	fighter.hp = fighter.max_hp * 0.2
	cleric.support_cd = 0.0
	cleric.pos = fighter.pos + Vector2(1, 0)
	HeroAI._support(w, cleric, fighter, 0.0)
	check(cleric.xp + cleric.level * 1000 - xp_before >= int(round(cleric.heal_power * Defs.HEAL_XP_PER_HP)), "healers earn xp by the health they restore")
	# Fighters learn from every hit, not only the killing blow.
	var lair: Lair = w.lairs()[0]
	var mob := w.spawn_monster(lair)
	mob.hp = mob.max_hp * 100.0
	mob.max_hp = mob.hp
	mob.xp_value = 1000
	fighter.acc = 999.0
	fighter.crit = 0.0
	var fxp := fighter.xp + fighter.level * 1000
	for i in 5:
		w.strike(fighter, mob, fighter.atk)
	check(mob.alive and fighter.xp + fighter.level * 1000 > fxp, "a hero earns xp from hits that don't kill")

func test_loot_and_trading() -> void:
	print("loot and trading")
	var w := new_world(5)
	w.gold = 100000
	var hall := place_near_castle(w, "fighters_guild")
	var range_b := place_near_castle(w, "archery_range")
	var wagon := place_near_castle(w, "trading_wagon")
	w.run_for(15.0)
	var fighter := w.recruit(hall)
	var archer := w.recruit(range_b)
	check(not fighter.can_wield("iron_bow") and archer.can_wield("iron_bow"), "fighters can't use bows, archers can")
	check(not archer.can_wield("silver_bow"), "silver weapons need level %d" % int(Defs.WEAPONS["silver_bow"]["min_level"]))
	w.give_item(fighter, "steel_bow", "test")
	check(fighter.weapon_item == "iron_axe" and fighter.bag.has("steel_bow"), "a fighter keeps a bow they can't use")
	w.give_item(fighter, "steel_axe", "test")
	check(fighter.weapon_item == "steel_axe", "a better usable weapon is equipped at once")
	var v: Building = w.buildings_of("village")[0]
	check(not v.visited, "villages start unvisited")
	var bag0 := fighter.bag.size()
	var gold0 := fighter.gold
	var pots0 := fighter.potions
	w.visit_village(fighter, v)
	check(v.visited and (fighter.bag.size() > bag0 or fighter.gold > gold0 or fighter.potions > pots0 or fighter.weapon_item != "steel_axe"), "the first visitor gets a village gift")
	# Selling to each other at the wagon.
	fighter.bag = ["steel_bow"]
	w.wagon_sell(fighter)
	check(w.wagon.size() == 1 and fighter.bag.is_empty(), "spare loot goes on the wagon")
	archer.gold = 1000
	var pick := w.wagon_pick(archer)
	check(not pick.is_empty() and pick["item"] == "steel_bow", "the archer wants the bow")
	var fgold := fighter.gold
	var crown := w.gold
	w.wagon_buy(archer, pick)
	check(archer.weapon_item == "steel_bow" and fighter.gold > fgold and w.gold > crown, "the archer buys it, the fighter is paid and the crown takes a cut")
	# Loot rolls: decent items much more common than great ones.
	var counts := {"common": 0, "rare": 0, "promo": 0, "legendary": 0, "none": 0}
	for i in 2000:
		var it := w._roll_loot(Defs.VILLAGE_LOOT, archer)
		var r := "none" if it == "" else World.item_rarity(it)
		counts[r] += 1
	check(counts["common"] > counts["rare"] and counts["rare"] > counts["legendary"] * 3 and counts["legendary"] > 0 and counts["promo"] > 0, "loot rarity (%s)" % str(counts))

func test_trainees_graduate() -> void:
	print("trainees")
	var w := new_world(9)
	w.gold = 100000
	var yard := place_near_castle(w, "training_yard")
	w.run_for(15.0)
	var p := w.recruit(yard, "pupil")
	var grad := Hero.new()
	grad.type_id = "mage"
	var green := Hero.new()
	green.type_id = "pupil"
	HeroAI.gain_xp(w, grad, 10)
	HeroAI.gain_xp(w, green, 10)
	check(green.xp == grad.xp * Defs.TRAINEE_XP_MULT, "trainees earn xp %d times as fast (%d vs %d)" % [Defs.TRAINEE_XP_MULT, green.xp, grad.xp])
	HeroAI.gain_xp(w, p, 10000)
	check(p.type_id == "mage" and not p.promoted, "a Pupil graduates into a Mage (%s)" % p.class_title())

func test_weapon_durability() -> void:
	print("durability")
	var w := new_world(11)
	w.gold = 100000
	var hall := place_near_castle(w, "fighters_guild")
	w.run_for(15.0)
	var f := w.recruit(hall)
	check(f.weapon_item == "iron_axe" and Hero.unbreakable("iron_axe") and not f.weapon_worn(), "recruits start with an iron weapon that never wears out")
	for i in 200:
		w._wear(f)
	check(f.weapon_item == "iron_axe", "two hundred swings don't break an iron axe")
	f.gold = 150
	check(HeroAI._market_weapon(f) == "", "a fighter with an iron axe and little gold isn't in a hurry to replace it")
	var atk0: float = f.atk
	f.bag = ["steel_axe"]
	f.equip_best()
	check(f.weapon_item == "steel_axe" and f.bag == ["iron_axe"], "a steel axe goes in hand and the iron one in the pack")
	check(f.fallback_weapon() == "iron_axe" and not f.spare_items().has("iron_axe"), "the iron axe is kept as a fallback, not sold")
	f.bag.append("iron_axe")
	check(f.spare_items() == ["iron_axe"], "a second iron axe is spare")
	f.bag = ["iron_axe"]
	w._wear(f)
	check(f.weapon_uses == Hero.max_uses("steel_axe") - 1, "each swing wears a steel weapon")
	f.weapon_uses = Defs.WORN_USES - 1
	check(f.weapon_worn(), "a steel weapon near its last use counts as worn")
	f.weapon_uses = 1
	var broken0: int = w.stats.get("weapons_broken", 0)
	w._wear(f)
	check(f.weapon_item == "iron_axe" and int(w.stats["weapons_broken"]) == broken0 + 1, "a weapon at its last use breaks, and the hero falls back on iron")
	f.weapon_item = "steel_axe"
	f.weapon_uses = 1
	f.bag = ["steel_bow"]
	f.recompute_stats()
	w._wear(f)
	check(f.weapon_item == "", "with no spare, a broken weapon leaves bare hands")
	check(f.atk < atk0, "bare hands hit softer (%s < %s)" % [f.atk, atk0])
	check(f.bag.has("steel_bow"), "a broken axe doesn't make a fighter pick up a bow")
	f.gold = 0
	check(HeroAI._market_weapon(f) == "", "no gold, no new weapon")
	f.gold = 1000
	var buy := HeroAI._market_weapon(f)
	check(buy == "steel_axe" or buy == "iron_axe", "an unarmed fighter shops for an axe (%s)" % buy)
	f.bag = ["steel_axe", "steel_bow"]
	f.bag_uses = {"steel_axe": 5}
	f.equip_best()
	check(f.weapon_item == "steel_axe" and f.weapon_uses == 5, "a worn spare keeps its wear when equipped")
	check(Defs.MAX_BAG == 8, "a hero's pack holds eight things")
	# Blacksmith
	check(Defs.repair_cost("iron_axe", 5) == 0 and Defs.repair_cost("steel_axe", 0) == 0, "iron and whole weapons cost nothing to mend")
	check(Defs.repair_cost("steel_axe", 30) == 80, "mending a Steel axe from nothing costs half its price (%d)" % Defs.repair_cost("steel_axe", 30))
	var sm := new_world(33)
	sm.gold = 5000
	var smith := place_near_castle(sm, "blacksmith")
	smith.built = true
	var sg := place_near_castle(sm, "fighters_guild")
	sg.built = true
	var sf := sm.recruit(sg)
	sf.bag = ["steel_axe"]
	sf.equip_best()
	sf.gold = 500
	check(not sf.needs_repair(), "a fresh weapon needs no mending")
	sf.weapon_uses = 10
	check(sf.needs_repair() and sf.repair_bill() == Defs.repair_cost("steel_axe", 20), "a weapon under %d%% uses wants the smith" % int(Defs.REPAIR_BELOW * 100.0))
	var gold0 := sf.gold
	var paid := sf.repair_weapons(HeroAI._repair_budget(sf))
	check(sf.weapon_uses == 30 and sf.gold == gold0 and paid == Defs.repair_cost("steel_axe", 20), "the smith restores every use (paid %d)" % paid)
	sf.weapon_uses = 10
	sf.bag = ["iron_axe"]
	var half := sf.repair_weapons(Defs.repair_cost("steel_axe", 8))
	check(sf.weapon_uses == 18 and half == Defs.repair_cost("steel_axe", 8), "a thin purse buys a partial mend")
	sf.weapon_uses = 5
	sf.gold = 20
	check(HeroAI._repair_budget(sf) == 0, "a hero without gold beyond the potion reserve skips the smith")
	sf.gold = 500
	sf.weapon_uses = 5
	sf.goal = "idle"
	sm.run_for(60.0)
	check(int(sm.stats.get("repairs", 0)) > 0 or sf.weapon_uses > 5, "a hero with a worn weapon and gold actually visits the Blacksmith")
	f.bag.clear()
	for i in Defs.MAX_BAG + 2:
		w.give_item(f, "steel_bow", "test")
	check(f.bag.size() == Defs.MAX_BAG, "an overfull pack drops down to eight (%d)" % f.bag.size())

func test_temperaments() -> void:
	print("temperaments")
	for cls: String in Defs.HERO_CLASSES:
		var tid: String = Defs.HERO_CLASSES[cls].get("temperament", "")
		check(Defs.TEMPERAMENTS.has(tid), "%s has a temperament (%s)" % [cls, tid])
	for tid: String in Defs.TEMPERAMENTS:
		check(Chronicle.BARKS.has("joy_" + tid), "%s has joy barks" % tid)
	var w := new_world(11)
	w.gold = 100000
	var barracks := place_near_castle(w, "barracks")
	var lodge := place_near_castle(w, "hollow_grove")
	var tower := place_near_castle(w, "kindlers_hearth")
	var hall := place_near_castle(w, "fighters_guild")
	place_near_castle(w, "tavern")
	w.run_for(15.0)
	var knight := w.recruit(barracks, "knight")
	var shaman := w.recruit(lodge, "shaman")
	var mage := w.recruit(tower, "mage")
	var fighter := w.recruit(hall, "fighter")
	check(knight != null and shaman != null and mage != null and fighter != null, "recruited one of each temperament under test")
	if knight == null or shaman == null or mage == null or fighter == null:
		return
	check(knight.motive() == "Duty" and fighter.motive() == "Coin", "motives come from the class")
	# A warden goes after whatever threatens the town, even with something nearer to hand.
	var c := w.castle().pos
	var lair: Lair = w.lairs()[0]
	knight.pos = Vector2(w.nearest_passable(Vector2i(c + Vector2(Defs.HOME_RANGE + 8.0, 0)))) + Vector2(0.5, 0.5)
	var by_knight := w.spawn_monster(lair, "goblin")
	by_knight.pos = knight.pos + Vector2(1.5, 0)
	var by_town := w.spawn_monster(lair, "goblin")
	by_town.pos = c + Vector2(4, 0)
	w.reveal(knight.pos, 4.0)
	w.reveal(by_town.pos, 4.0)
	var pick := HeroAI._pick_prey(w, knight)
	check(not pick.is_empty() and pick["prey"] == by_town, "a warden hunts what threatens the town over what's next to them")
	# A duellist would rather fight the strongest thing in reach.
	var myr := Hero.new()
	myr.type_id = "myrmidon"; myr.level = 3; myr.max_hp = 60.0; myr.sight = 6.0; myr.pos = knight.pos
	by_knight.level = 1
	var big := w.spawn_monster(lair, "skeleton")
	big.pos = knight.pos + Vector2(4, 0); big.level = 3
	w.reveal(big.pos, 3.0)
	pick = HeroAI._pick_prey(w, myr)
	check(not pick.is_empty() and pick["prey"] == big, "a duellist picks the strongest foe in reach")
	check(shaman.act_mult("hunt", true) > shaman.act_mult("hunt", false) * 2.0, "a shaman hunts by night")
	check(HeroAI._rest_building(w, mage) == tower, "a scholar rests at their own guild, tavern or no")
	# Motives: a paid sellsword is pleased; a discovery means nothing to them.
	var m0 := fighter.morale
	HeroAI.feel(w, fighter, "discover")
	check(fighter.morale == m0 and fighter.motive_fed_day != w.day_number(), "a sellsword doesn't care about discoveries")
	HeroAI.feel(w, fighter, "paid")
	check(fighter.morale > m0 and fighter.motive_fed_day == w.day_number(), "a sellsword is cheered by pay")
	for x in [by_knight, by_town, big]:
		x.alive = false

	# Restlessness: town bores everyone in the end, and a bored hero goes for a look outside.
	for y in World.H:
		for x in World.W:
			w.reveal(Vector2(x, y), 1.0)   # nothing left to discover: the frontier is gone
	fighter.pos = c + Vector2(2, 2)
	fighter.goal = "patrol"; fighter.restless = 0.0
	HeroAI._update_restless(w, fighter, Defs.RESTLESS_TIME * 0.5)
	knight.pos = c; knight.goal = "patrol"; knight.restless = 0.0
	HeroAI._update_restless(w, knight, Defs.RESTLESS_TIME * 0.5)
	check(fighter.restless > 0.3 and knight.restless < fighter.restless, "loitering in town makes a hero restless, a warden more slowly")
	fighter.restless = 1.2; fighter.fatigue = 0.0; fighter.hp = fighter.max_hp; fighter.gold = 0; fighter.goal = "idle"
	for v in w.buildings_of("village"):
		v.visited = true   # and no village left with a welcome gift to fetch
	for t in w.treasures():
		t.opened = true    # nor a chest to go and open
	HeroAI.think(w, fighter)
	check(fighter.goal == "wander" and fighter.goal_pos.distance_to(c) > Defs.HOME_RANGE, "a restless hero heads out of town even with nothing left to explore (%s)" % fighter.goal)
	fighter.pos = c + Vector2(Defs.HOME_RANGE + 5.0, 0)
	HeroAI._update_restless(w, fighter, Defs.RESTLESS_COOL)
	check(fighter.restless < 0.3, "time out of town works the restlessness off")
	# Fieldwork: a mage walks out to study nature and comes back knowing more.
	mage.pos = c + Vector2(3, 0); mage.goal = "idle"; mage.restless = 0.6; mage.fatigue = 0.0; mage.gold = 0
	var site := HeroAI._field_site(w, mage)
	check(not site.is_empty() and (site["pos"] as Vector2).distance_to(c) >= Defs.HOME_RANGE, "a scholar finds a field site outside town")
	for i in 6:   # the site is a fresh roll each time; a poor one loses to a stroll
		if mage.goal != "study":
			mage.goal = "idle"
			HeroAI.think(w, mage)
	check(mage.goal == "study", "a scholar with time on their hands goes on a field trip (%s)" % mage.goal)
	var xp0 := mage.xp + mage.level * 1000
	mage.pos = mage.goal_pos
	for i in int((Defs.FIELDWORK_TIME + 2.0) / World.STEP):
		HeroAI._do_study(w, mage, World.STEP)
	check(mage.xp + mage.level * 1000 > xp0 and w.stats.get("fieldwork", 0) == 1 and mage.restless == 0.0, "the experiment teaches them something")
	check(mage.motive_fed_day == w.day_number(), "fieldwork feeds a scholar's motive")

## A quiet hour: nothing posted, nothing in sight, no money to spend. Each class fills it its own way.
func test_idle_habits() -> void:
	print("idle habits")
	var w := new_world(11)
	w.gold = 100000
	var barracks := place_near_castle(w, "barracks")
	var range_ := place_near_castle(w, "archery_range")
	var tower := place_near_castle(w, "kindlers_hearth")
	var hall := place_near_castle(w, "fighters_guild")
	place_near_castle(w, "tavern")
	var market := place_near_castle(w, "market")
	var den_ := place_near_castle(w, "thieves_den")
	w.run_for(15.0)
	var thief := w.recruit(den_, "thief")
	var knight := w.recruit(barracks, "knight")
	var archer := w.recruit(range_, "archer")
	var mage := w.recruit(tower, "mage")
	var fighter := w.recruit(hall, "fighter")
	check(knight != null and archer != null and mage != null and fighter != null, "recruited a knight, an archer, a mage and a fighter")
	if knight == null or archer == null or mage == null or fighter == null:
		return
	var c := w.castle().pos
	# A quiet, fully mapped kingdom: no monsters, no gifts, no chests, no frontier.
	for m in w.monsters():
		m.alive = false
	for y in World.H:
		for x in World.W:
			w.reveal(Vector2(x, y), 1.0)
	for v in w.buildings_of("village"):
		v.visited = true
	for t in w.treasures():
		t.opened = true
	for h: Hero in [knight, archer, mage, fighter]:
		h.pos = Vector2(w.nearest_passable(Vector2i(c + Vector2(3, 3)))) + Vector2(0.5, 0.5)
		h.goal = "idle"; h.restless = 0.0; h.fatigue = 0.0; h.hp = h.max_hp; h.gold = 0; h.traits.clear()
		h.studied_at = w.time   # the mage has just been on a field trip
		HeroAI.think(w, h)
	check(knight.goal == "patrol" and knight.goal_pos.distance_to(c) < Defs.HOME_RANGE, "an idle knight patrols the town (%s)" % knight.goal)
	check(archer.goal == "prowl" and archer.goal_pos.distance_to(c) >= Defs.HOME_RANGE, "an idle archer goes out looking for game (%s)" % archer.goal)
	check(mage.goal == "prowl" and mage.goal_pos.distance_to(c) >= Defs.HOME_RANGE, "an idle mage goes out to try a spell on something (%s)" % mage.goal)
	check(fighter.goal == "prowl" and fighter.goal_pos.distance_to(c) >= Defs.HOME_RANGE, "an idle sellsword goes out looking for work (%s)" % fighter.goal)
	check(thief != null, "recruited a thief")
	if thief != null:
		thief.pos = fighter.pos
		check(HeroAI._patrol_point(w, thief).distance_to(market.pos) < market.radius + 3.0, "a thief with nothing on hangs about the market")
	check(archer.thought == Defs.TEMPERAMENTS["marksman"]["thoughts"]["prowl"], "a prowling archer thinks like an archer")
	# The knight's rounds are a circuit: every building in town gets a visit before any gets two.
	var stops := w.buildings().filter(func(b): return b.built and b.type_id != "village" and b.id != w.castle_id and b.pos.distance_to(c) < Defs.HOME_RANGE).size()
	var seen := {}
	for i in stops:
		var b := HeroAI._next_on_rounds(w, knight)
		check(b != null and not seen.has(b.id), "stop %d on the knight's rounds is somewhere new" % i)
		if b == null:
			break
		seen[b.id] = true
	check(stops >= 5 and seen.size() == stops, "the rounds take in the whole town (%d of %d)" % [seen.size(), stops])
	HeroAI._update_restless(w, knight, Defs.RESTLESS_TIME * 2.0)
	check(knight.restless == 0.0, "a knight on patrol doesn't get bored of it")
	# The prowler walks out, looks about, and moves on to another spot.
	var first := archer.goal_pos
	archer.pos = first
	HeroAI._do_prowl(w, archer, World.STEP)
	check(archer.goal == "prowl" and archer.watch_timer > 0.0, "a prowler who reaches their spot stops to look about")
	for i in int(Defs.PROWL_WATCH / World.STEP) + 2:
		HeroAI._do_prowl(w, archer, World.STEP)
	check(archer.goal == "idle", "with nothing there, they think again")
	HeroAI.think(w, archer)
	check(archer.goal == "prowl" and archer.goal_pos.distance_to(first) >= 4.0, "and try another spot (%s)" % archer.goal)
	# Something turns up: the prowler takes it on, where a mage at home might have let it be.
	var lair: Lair = w.lairs()[0]
	var prey := w.spawn_monster(lair, "goblin")
	prey.pos = archer.pos + Vector2(6, 0)
	HeroAI.think(w, archer)
	check(archer.goal == "hunt" and archer.goal_target == prey.id, "a prowler who finds something hunts it (%s)" % archer.goal)
	HeroAI.think(w, archer)
	check(archer.goal == "hunt", "and sees it through (%s)" % archer.goal)
	prey.alive = false
	# Not with monsters at the gates, not when worn out, and not onto ground that's too hot.
	var raider := w.spawn_monster(lair, "goblin")
	raider.pos = c + Vector2(Defs.HOME_RANGE - 2.0, 0)
	mage.pos = c - Vector2(3, 3); mage.goal = "idle"
	HeroAI.think(w, mage)
	check(mage.goal != "prowl", "nobody goes prowling with a monster at the gates (%s)" % mage.goal)
	raider.alive = false
	archer.goal = "idle"; archer.fatigue = Defs.PROWL_MAX_FATIGUE + 5.0
	HeroAI.think(w, archer)
	check(archer.goal != "prowl", "a tired archer stays in (%s)" % archer.goal)
	archer.fatigue = 0.0
	for i in 20:
		var p := HeroAI._prowl_point(w, archer, 1.0)
		if p.x < 0.0:
			continue
		check(w.estimate_danger(p, archer) <= Defs.PROWL_MAX_DANGER and not Fort.in_keep_out(w, p) and p.distance_to(c) >= Defs.HOME_RANGE * 0.5 - 1.0, "prowling ground is outside town and not too dangerous")
	# A duelist would rather watch a lair's doorstep than the open fields.
	var fencing := place_near_castle(w, "fencing_hall")
	w.run_for(15.0)
	var duelist := w.recruit(fencing, "myrmidon")
	check(duelist != null, "recruited a myrmidon")
	if duelist != null:
		for m in w.monsters():
			m.alive = false
		var den: Lair = null
		for l: Lair in w.lairs():
			if not l.is_town() and l.id != w.hold_id and l.pos.distance_to(c) > 40.0 and (den == null or l.pos.distance_to(c) < den.pos.distance_to(c)):
				den = l
		duelist.level = 12; duelist.atk = 60; duelist.max_hp = 400; duelist.hp = 400   # seasoned enough not to mind a lair
		duelist.pos = Vector2(w.nearest_passable(Vector2i(den.pos + (c - den.pos).normalized() * 20.0))) + Vector2(0.5, 0.5)
		var by_lair := 0
		for i in 20:
			var p := HeroAI._prowl_point(w, duelist, 0.5)
			if p.x >= 0.0 and w.nearest(p, w.lairs(), Defs.PROWL_STANDOFF + 4.0) != null:
				by_lair += 1
		check(by_lair >= 12, "a duelist prowls the doorstep of a lair they know (%d of 20)" % by_lair)
	check(Chronicle.BARKS.has("prowl"), "prowlers have something to say on the way out")

## Pirates come from the Pirates' Wreck and Brigands from the Brigand Camp, each with its own Press Gang.
func test_pirate_wreck() -> void:
	print("pirate wreck")
	var w := new_world(12)
	w.gold = 100000
	var camp := force_building(w, "mercenary_camp")
	var wreck := force_building(w, "pirate_wreck")
	camp.built = true; camp.hp = camp.max_hp
	wreck.built = true; wreck.hp = wreck.max_hp
	check(Defs.BUILD_ORDER.has("pirate_wreck") and Fort.building_rank("pirate_wreck") == Fort.building_rank("mercenary_camp"), "the wreck is on the build list at the camp's Fort rank")
	check(camp.recruit_classes() == ["brigand"] and wreck.recruit_classes() == ["pirate"], "each building recruits one class")
	check(w.recruit(camp, "pirate") == null and w.recruit(wreck, "brigand") == null, "neither hires the other's")
	var p := w.recruit(wreck)
	var b := w.recruit(camp)
	check(p != null and p.type_id == "pirate" and p.guild_id == wreck.id, "the wreck hires a Pirate")
	check(b != null and b.type_id == "brigand" and b.guild_id == camp.id, "the camp hires a Brigand")
	check(Defs.GUILD_SKILLS["pirate_wreck"] == Defs.GUILD_SKILLS["mercenary_camp"], "Pirates keep the skills they had at the camp")
	for g: Building in [wreck, camp]:
		g.level = Defs.POWER_LEVEL
		g.power_ready = 0.0
		var n := w.heroes().size()
		var want: String = g.recruit_classes()[0]
		check(Powers.use(w, g, Vector2(-1, -1), null) and w.heroes().size() == n + 1 and (w.heroes().filter(func(h): return h.guild_id == g.id and h.type_id == want)).size() == 2, "Press Gang at the %s brings one more %s" % [g.display_name, want])

## Brigands and pirates fill a quiet hour with tavern scraps, and with digging or fishing outside town.
func test_brawls_and_toil() -> void:
	print("brawls and toil")
	var w := new_world(11)
	w.gold = 100000
	var camp := force_building(w, "mercenary_camp")   # a rank 2 building: no waiting for the Fort
	var tavern := place_near_castle(w, "tavern")
	place_near_castle(w, "market")
	w.run_for(15.0)
	var wreck := force_building(w, "pirate_wreck")
	camp.built = true; camp.hp = camp.max_hp
	wreck.built = true; wreck.hp = wreck.max_hp
	tavern.built = true
	var brigand := w.recruit(camp, "brigand")
	var pirate := w.recruit(wreck, "pirate")
	check(brigand != null and pirate != null, "recruited a brigand and a pirate")
	if brigand == null or pirate == null:
		return
	check(pirate.temperament().get("motive", "") == "Salt and spoils" and brigand.temperament().get("brawls", false), "pirates and brigands have their own temperaments")
	var c := w.castle().pos
	for m in w.monsters():
		m.alive = false
	for y in World.H:
		for x in World.W:
			w.reveal(Vector2(x, y), 1.0)
	for v in w.buildings_of("village"):
		v.visited = true
	for t in w.treasures():
		t.opened = true
	for h: Hero in [brigand, pirate]:
		h.pos = Vector2(w.nearest_passable(Vector2i(c + Vector2(3, 3)))) + Vector2(0.5, 0.5)
		h.goal = "idle"; h.fatigue = 0.0; h.hp = h.max_hp; h.gold = 0; h.traits.clear(); h.restless = 0.0
	# A scrap: they walk to the tavern, trade blows, and come out bruised and a little better.
	for h: Hero in [brigand, pirate]:
		var xp0 := h.xp + h.level * 1000
		var hp0 := h.hp
		h.goal = "brawl"; h.goal_target = tavern.id; h.study_timer = -1.0; h.goal_time = 0.0
		h.pos = tavern.pos + Vector2(0, tavern.radius + 0.5)
		for i in int((Defs.BRAWL_TIME + 3.0) / World.STEP):
			HeroAI._do_brawl(w, h, World.STEP)
		check(h.xp + h.level * 1000 > xp0 and h.hp < hp0 and h.hp >= h.max_hp * (1.0 - Defs.BRAWL_HP) - 0.01 and h.goal == "idle", "%s comes out of the tavern bruised and better" % h.type_id)
		check(w.time - h.brawled_at < 1.0 or h.brawled_at > -999.0, "and won't start another straight away")
		check(h.motive_fed_day == w.day_number(), "a good scrap feeds a %s's motive" % h.type_id)
	check(int(w.stats.get("brawls", 0)) == 2, "scraps are counted")
	# They don't start one when hurt, tired, or on cooldown, nor once they're veterans.
	brigand.goal = "idle"; brigand.hp = brigand.max_hp * 0.4; brigand.brawled_at = -999.0
	HeroAI.think(w, brigand)
	check(brigand.goal != "brawl", "a hurt brigand doesn't pick a fight (%s)" % brigand.goal)
	brigand.hp = brigand.max_hp; brigand.goal = "idle"; brigand.brawled_at = w.time
	HeroAI.think(w, brigand)
	check(brigand.goal != "brawl", "nor one who just had one (%s)" % brigand.goal)
	# Left to themselves they do pick fights, and go out to dig and fish.
	var picked := {"brawl": 0, "study": 0}
	for i in 30:
		for h: Hero in [brigand]:
			h.goal = "idle"; h.brawled_at = -999.0; h.studied_at = -999.0; h.hp = h.max_hp; h.fatigue = 0.0
			HeroAI.think(w, h)
			picked[h.goal] = picked.get(h.goal, 0) + 1
	check(int(picked["brawl"]) >= 5, "an idle brigand often starts a scrap (%s)" % str(picked))
	for who: Array in [[brigand, "rock", "mine"], [pirate, "water", "fish"]]:
		var h: Hero = who[0]
		h.pos = Vector2(w.nearest_passable(Vector2i(c + Vector2(3, 3)))) + Vector2(0.5, 0.5)
		var site := HeroAI._field_site(w, h, h.temperament().get("toil", {}))
		for retry in 6:   # the site is a fresh roll of sixty each time, and a bad roll shouldn't fail the test
			if not site.is_empty():
				break
			site = HeroAI._field_site(w, h, h.temperament().get("toil", {}))
		check(not site.is_empty() and site["subject"] == who[2] and (site["pos"] as Vector2).distance_to(c) >= Defs.HOME_RANGE - 1.0, "a %s finds somewhere to %s (%s)" % [h.type_id, who[2], str(site)])
		if site.is_empty():
			continue
		var edge := false
		var sp: Vector2 = site["pos"]
		for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			edge = edge or w.terrain_at(Vector2i(sp) + n) == (Defs.TERRAIN_MOUNTAIN if who[1] == "rock" else Defs.TERRAIN_WATER)
		check(edge, "and it really is by the %s" % who[1])
		h.goal = "study"; h.goal_pos = sp; h.study_timer = -1.0; h.goal_time = 0.0
		h.set_meta("study_subject", who[2])
		h.set_meta("study_seam", site.get("seam", Vector2i(-1, -1)))
		h.pos = sp
		var g0 := h.gold
		var xp0 := h.xp + h.level * 1000
		for i in int((Defs.FIELDWORK_TIME + 3.0) / World.STEP):
			HeroAI._do_study(w, h, World.STEP)
		var pay: Array = Defs.FIELD_STUDIES[who[2]]["pay"]
		check(h.gold - g0 >= int(pay[0]) and h.gold - g0 <= int(pay[1]) and h.xp + h.level * 1000 > xp0, "%s earns xp and a little coin (%dg)" % [who[2], h.gold - g0])
		check(h.goal == "idle" and w.stats.get("toil", 0) >= 1 and w.stats.get("toil_gold", 0) > 0, "and it's counted as toil, not science")
	# Seams run out: dig one until it's dry.
	var mh := brigand
	mh.pos = Vector2(w.nearest_passable(Vector2i(c + Vector2(3, 3)))) + Vector2(0.5, 0.5)
	var msite := HeroAI._field_site(w, mh, mh.temperament().get("toil", {}))
	for retry in 6:
		if not msite.is_empty():
			break
		msite = HeroAI._field_site(w, mh, mh.temperament().get("toil", {}))
	check(not msite.is_empty(), "a brigand finds a seam to work")
	if not msite.is_empty():
		var seam: Vector2i = msite["seam"]
		var stock := w.seam_stock(seam)
		check(stock >= int(Defs.SEAM_STOCK[0]) and stock <= int(Defs.SEAM_STOCK[1]) and w.seam_left(seam) == stock, "the seam holds %dg" % stock)
		mh.gold = 0
		var digs := 0
		while w.seam_left(seam) > 0 and digs < 50:
			mh.goal = "study"; mh.goal_pos = msite["pos"]; mh.study_timer = -1.0; mh.goal_time = 0.0
			mh.set_meta("study_subject", "mine"); mh.set_meta("study_seam", seam)
			mh.pos = msite["pos"]
			for i in int((Defs.FIELDWORK_TIME + 3.0) / World.STEP):
				HeroAI._do_study(w, mh, World.STEP)
			digs += 1
		check(w.seam_left(seam) == 0 and mh.gold == stock and digs < 50, "digging pays out exactly what the seam held (%dg in %d digs)" % [mh.gold, digs])
		check(int(w.stats.get("seams_spent", 0)) == 1, "and the dry seam is counted")
		var again := HeroAI._field_site(w, mh, mh.temperament().get("toil", {}))
		check(again.is_empty() or (again["seam"] as Vector2i) != seam, "nobody goes back to a seam that's run dry")
		mh.gold = 0
		mh.goal = "study"; mh.study_timer = -1.0; mh.pos = msite["pos"]
		for i in int((Defs.FIELDWORK_TIME + 3.0) / World.STEP):
			HeroAI._do_study(w, mh, World.STEP)
		check(mh.gold == 0, "a worked-out seam pays nothing")
	# A scholar's field trips stay what they were: no pay.
	check(not Defs.FIELD_STUDIES["forest"].has("pay") and not Defs.FIELD_STUDIES["water"].has("pay"), "science doesn't pay")
	check(Chronicle.BARKS.has("joy_buccaneer") and Chronicle.BARKS.has("brawl") and Chronicle.BARKS.has("mine") and Chronicle.BARKS.has("fish_done"), "the new barks exist")

func test_parties() -> void:
	print("parties")
	var w := new_world(21)
	w.gold = 100000
	var hall := place_near_castle(w, "fighters_guild")
	var temple := place_near_castle(w, "temple")
	var tav := place_near_castle(w, "tavern")
	w.run_for(15.0)
	var a := w.recruit(hall)
	var b := w.recruit(hall)
	var c := w.recruit(temple, "cleric")
	var d := recruit_more(w, hall)
	a.level = 6
	a.recompute_stats()
	# Strangers don't team up; friends who share a drink do.
	check(not Party.try_team_up(w, a, b, 1.0), "strangers don't form a party")
	w._change_relation(a.id, b.id, Defs.PARTY_BOND)
	for h in [a, b]:
		h.inside_id = tav.id
	a.goal = "drink"
	a.gold = 100
	HeroAI._enter(w, a, tav)
	var tries := 0
	while a.party_id == 0 and tries < 20:
		HeroAI._enter(w, a, tav)
		tries += 1
	check(a.party_id != 0 and a.party_id == b.party_id, "friends drinking together form a party")
	var p := Party.of(w, a)
	check(int(p["leader"]) == a.id, "the stronger fighter leads")
	check(String(p["name"]).begins_with("The "), "the party has a name (%s)" % p["name"])
	check(w.log_entries.any(func(e): return String(e["text"]).contains(String(p["name"]))), "the Chronicle notes the new party")
	for h in [a, b]:
		h.inside_id = 0
		h.pos = w.castle().pos + Vector2(2, 2)
	# A friend of the leader is welcomed; a rival of a member is not.
	w._change_relation(c.id, a.id, Defs.PARTY_BOND)
	check(Party.try_team_up(w, c, a, 1.0) and c.party_id == a.party_id, "the leader's friend joins")
	w._change_relation(d.id, a.id, Defs.PARTY_BOND)
	w._change_relation(d.id, b.id, -60.0)
	check(not Party.welcomes(w, p, d), "nobody joins a party with their rival in it")
	# Followers go where the leader goes.
	var lair: Lair = w.lairs()[0]
	var f := w.place_flag("attack", lair, Vector2.ZERO, 500)
	a.think_timer = 99.0
	HeroAI._commit(w, a, {"goal": "flag", "flag": f.id, "target": lair.id, "score": 1.0})
	var o := Party.follow_option(w, b)
	check(o.get("goal", "") == "flag" and o.get("flag", 0) == f.id, "a follower is offered the leader's bounty")
	HeroAI.think(w, b)
	check(b.goal == "flag" and b.flag_id == f.id, "a healthy follower takes the leader's bounty (%s)" % b.goal)
	b.fatigue = 100.0
	b.hp = b.max_hp * 0.2
	b.goal = "idle"
	HeroAI.think(w, b)
	check(b.goal != "flag", "a worn-out follower rests instead (%s)" % b.goal)
	HeroAI._commit(w, a, {"goal": "wander", "pos": a.pos + Vector2(8, 0), "score": 1.0})
	check(Party.follow_option(w, c).get("goal", "") == "follow", "a healer follows the leader on a wander")
	# Courage: a party member feels safer than the same hero alone.
	var near := lair.pos
	var alone := 0.0
	var pid := a.party_id
	a.party_id = 0
	alone = w.estimate_danger(near, a)
	a.party_id = pid
	check(w.estimate_danger(near, a) < alone, "a hero with their party at hand fears less")
	# Spoils: the party splits evenly between members who were there.
	var mob := w.spawn_monster(lair)
	mob.pos = a.pos + Vector2(1, 0)
	for h in [a, b, c]:
		h.pos = mob.pos + Vector2(0, 1)
		h.inside_id = 0
	mob.damage_by = {a.id: 90.0, b.id: 10.0}
	var g0 := [a.gold, b.gold, c.gold]
	w._share_spoils(mob, 300, 10)
	var ga := a.gold - int(g0[0])
	var gb := b.gold - int(g0[1])
	var gc := c.gold - int(g0[2])
	check(ga > 0 and ga == gb and gb == gc, "party members split the loot evenly, healer included (%d/%d/%d)" % [ga, gb, gc])
	# Equal split: damage and the killing blow don't matter, and bystanders in the area share too.
	var lone := w.spawn_monster(lair)
	lone.pos = a.pos
	var far_h := b
	far_h.pos = lone.pos + Vector2(Defs.SPOILS_RANGE + 5.0, 0)
	c.pos = lone.pos + Vector2(1, 0)
	a.pos = lone.pos
	lone.damage_by = {a.id: 1000.0}
	var s0 := [a.gold, b.gold, c.gold]
	w._share_spoils(lone, 300, 10)
	var sa := a.gold - int(s0[0])
	var sc := c.gold - int(s0[2])
	check(sa > 0 and sa == sc, "a hero standing by shares the kill equally with the one who did all the damage (%d/%d)" % [sa, sc])
	check(b.gold == int(s0[1]), "a hero far from the kill gets nothing")
	# A falling-out at dawn: the follower walks.
	w._change_relation(b.id, c.id, -200.0)
	Party.daily(w)
	check(a.party_id == pid and (b.party_id == 0 or c.party_id == 0), "rivals don't stay in one party")
	# Saving keeps the party.
	var path := "user://test_party.save"
	SaveGame.save(w, path)
	var w2 := SaveGame.load_world(path)
	SaveGame.delete(path)
	check(w2 != null and w2.parties.has(pid) and (w2.get_unit(a.id) as Hero).party_id == pid, "parties survive a save")
	# Losing the leader: a party of one breaks up.
	var left := Party.mates(w, a)
	w._kill(a, null)
	check(not w.parties.has(pid) and left.all(func(h): return h.party_id == 0), "a party left with one member breaks up")
	# The crown's charter at the Tavern.
	var w3 := new_world(22)
	w3.gold = 100000
	var hall3 := place_near_castle(w3, "fighters_guild")
	var temple3 := place_near_castle(w3, "temple")
	var tav3 := place_near_castle(w3, "tavern")
	w3.run_for(15.0)
	check(Party.can_charter(w3, tav3) != "", "no charter with nobody in town")
	var hs: Array[Hero] = [w3.recruit(hall3), w3.recruit(hall3), w3.recruit(temple3, "cleric"), w3.recruit(temple3, "cleric"), recruit_more(w3, hall3), recruit_more(w3, hall3)]
	for h in hs:
		h.pos = tav3.pos + Vector2(1, 1)
	var gold0 := w3.gold
	check(Party.can_charter(w3, tav3) == "", "a tavern can charter a party from heroes in town")
	var cp := Party.charter(w3, tav3)
	var ms := Party.members(w3, cp)
	check(ms.size() == Defs.PARTY_MAX, "a charter fills the party (%d)" % ms.size())
	check(ms.filter(func(h): return h.role() != "fighter").size() == 1, "a charter takes one healer, not two")
	check(w3.gold == gold0 - Defs.PARTY_CHARTER_COST, "the charter costs the war chest")
	check(ms[0].relation(ms[1].id) >= Defs.PARTY_CHARTER_BOND, "chartered members start on good terms")
	# Parties march on together into the next act.
	for h in ms:
		h.level = 9
	var nw := World.next_act(w3)
	var carried := nw.heroes().filter(func(h): return h.party_id != 0)
	check(carried.size() >= 2 and nw.parties.size() == 1, "a party marches on to the next act together (%d)" % carried.size())

func test_hero_care() -> void:
	print("hero care")
	var w := new_world(12)
	w.gold = 100000
	var hall := place_near_castle(w, "fighters_guild")
	w.run_for(15.0)
	var hurt := w.recruit(hall)
	var friend := w.recruit(hall)
	check(hurt.history.size() == 1 and hurt.history[0].contains("Signed on"), "history starts with signing on")
	# Rescue: a wounded hero far away, a bounty, a rescuer who walks them home.
	var far := w.castle().pos + Vector2(18, 0)
	far = Vector2(w.nearest_passable(Vector2i(far))) + Vector2(0.5, 0.5)
	hurt.pos = far
	hurt.hp = hurt.max_hp * 0.2
	check(w.can_place_flag("rescue", hall, hall.pos, 100) != "", "rescue flags only go on heroes")
	var f := w.place_flag("rescue", hurt, Vector2.ZERO, 300)
	check(f != null and w.can_place_flag("rescue", hurt, hurt.pos, 100) != "", "one rescue bounty per hero")
	friend.pos = far + Vector2(1.0, 0)
	friend.potions = 1
	var hp0 := hurt.hp
	w.reach_rescue(f, friend, hurt)
	check(hurt.hp > hp0 and friend.potions == 0, "the rescuer shares a potion")
	check(hurt.goal == "rest", "the rescued hero heads home (%s)" % hurt.goal)
	var gold0 := friend.gold
	hurt.pos = w.castle().pos + Vector2(2, 0)
	w._update_flags(0.1)
	check(not f.active and friend.gold > gold0 and friend.rescues == 1, "the rescuer is paid once the hero is home")
	check(friend.relation(hurt.id) >= Defs.RESCUE_BOND, "a rescue builds a bond")
	check(hurt.history[-1].contains("Rescued by"), "the rescue goes in the history")
	# Support bonds help in a fight.
	friend.relations[hurt.id] = 90.0
	hurt.relations[friend.id] = 90.0
	friend.pos = hurt.pos + Vector2(1, 0)
	check(w.support_rank_near(hurt) == 3, "an A support with a friend close by")
	friend.pos = hurt.pos + Vector2(10, 0)
	check(w.support_rank_near(hurt) == 0, "no support bonus when the friend is far away")
	# Temple aura and training.
	var temple := place_near_castle(w, "temple")
	var trainer := place_near_castle(w, "training_yard")
	w.run_for(15.0)
	hurt.pos = temple.pos + Vector2(2.5, 0)
	hurt.hp = hurt.max_hp * 0.5
	hurt.last_hit_time = -100.0
	hurt.inside_id = 0
	var before := hurt.hp
	HeroAI._update_needs(w, hurt, 1.0)
	check(hurt.hp - before > hurt.max_hp * Defs.TEMPLE_REGEN * 0.9, "heroes heal faster near a temple (built %s, +%.1f)" % [temple.built, hurt.hp - before])
	friend.gold = 500
	friend.goal = "train"
	friend.goal_target = trainer.id
	var xp0 := friend.xp + Defs.xp_for_level(friend.level) * 0
	var lvl0 := friend.level
	HeroAI._enter(w, friend, trainer)
	check(friend.gold == 500 - Defs.TRAIN_PRICE and (friend.xp > xp0 or friend.level > lvl0) and friend.trained_day == w.day_number(), "training costs gold and gives xp")
	# The fallen are remembered.
	w._kill(hurt, null)
	check(w.fallen.size() == 1 and w.fallen[0]["name"] == hurt.full_name() and (w.fallen[0]["history"] as Array).size() > 2, "the fallen are remembered with their history")

func test_monarch() -> void:
	print("monarch")
	var w := new_world(13)
	w.gold = 100000
	var m := w.monarch()
	check(m != null and m.inside, "the captain starts in the fort")
	var hall := place_near_castle(w, "fighters_guild")
	w.run_for(15.0)
	var h := w.recruit(hall)
	check(not w.in_royal_presence(h), "no captain presence while the captain is inside")
	check(w.ride_out() == "" and not m.inside, "the captain rides out")
	check(w.ride_out() != "", "can't ride out twice")
	h.pos = m.pos + Vector2(2, 0)
	check(w.in_royal_presence(h), "heroes near the captain get the presence bonus")
	# Walk somewhere.
	var dest := Vector2(w.nearest_passable(Vector2i(m.pos + Vector2(6, 3)))) + Vector2(0.5, 0.5)
	w.order_monarch_move(dest)
	w.run_for(8.0)
	check(m.pos.distance_to(dest) < 1.0, "the captain walks where ordered (%.1f away)" % m.pos.distance_to(dest))
	# Fight something.
	var lair: Lair = w.lairs()[0]
	var mob := w.spawn_monster(lair)
	mob.pos = m.pos + Vector2(1.5, 0)
	mob.hp = 1.0
	mob.dodge = 0.0
	w.order_monarch_attack(mob)
	w.run_for(4.0)
	check(not mob.alive and (m.xp > 0 or m.level > 1), "the captain kills and learns")
	# Home again.
	w.recall_monarch()
	w.run_for(30.0)
	check(m.inside, "the captain rides home when recalled")
	# Falling ends the reign.
	w.ride_out()
	w._kill(m, null)
	check(w.game_over and w.game_over_reason.contains("fallen"), "the reign ends if the monarch falls")

func test_seasons_and_villages() -> void:
	print("seasons and villages")
	var w := new_world(14)
	check(w.season() == 0 and w.year() == 1, "the reign starts in spring of year 1")
	w.time = Defs.DAY_LENGTH * Defs.SEASON_DAYS * 3 + 1.0
	check(w.season_data()["name"] == "Winter", "winter comes after three seasons")
	w.time = Defs.DAY_LENGTH * Defs.SEASON_DAYS * 4 + 1.0
	check(w.season() == 0 and w.year() == 2, "then a new year")
	var v: Building = w.buildings_of("village")[0]
	v.visited = true
	v.prosperity = Defs.TOWN_PROSPERITY - 0.01
	var hp0 := v.max_hp
	w.time = Defs.DAY_LENGTH * (Defs.SEASON_DAYS * 4 + 1) + 1.0   # spring, growing season
	w._new_day()
	check(World.settlement_tier(v) == "town" and v.max_hp > hp0, "a prospering village becomes a town")
	var p0 := v.prosperity
	v.set_meta("raided_day", w.day_number())
	w._new_day()
	check(v.prosperity == p0, "a raided village doesn't grow that day")
	# Ruins: a destroyed village becomes a lair.
	var lairs0 := w.lairs().size()
	w._kill(v, null)
	check(w.lairs().size() == lairs0 + 1 and w.lairs()[-1].display_name.begins_with("Ruins of"), "a destroyed village becomes an outlaw lair")

func test_tax_collectors() -> void:
	print("tax collectors")
	var w := new_world(16)
	check(w.collectors().size() == Defs.COLLECTORS_START and (w.collectors()[0] as TaxCollector).inside, "the company starts with its tax collectors at the fort")
	var c: TaxCollector = w.collectors()[0]
	for other in w.collectors():
		if other != c:
			other.alive = false   # one collector, to follow them on their round
	w._cleanup()
	w.next_collector_time = INF
	var market := place_near_castle(w, "market")
	market.built = true
	var g0 := w.gold
	w.pay_in(market, 120)
	var kept := int(round(120 * Defs.TRADE_CROWN_SHARE))
	check(market.coffer == kept and kept < 120 and w.gold == g0, "the company's share of money spent at a building waits in its strongbox")
	w.pay_in(w.castle(), 30)
	check(w.gold == g0 + int(round(30 * Defs.TRADE_CROWN_SHARE)), "money taken at the fort goes straight to the war chest")
	check(int(w.ledger()["in"].get("fort_takings", 0)) == int(round(30 * Defs.TRADE_CROWN_SHARE)), "the ledger records where war chest gold came from")
	w.spend("bounties", 80)
	w.refund("bounties", 30)
	check(int(w.ledger()["out"].get("bounties", 0)) == 50 and w.gold == g0 + int(round(30 * Defs.TRADE_CROWN_SHARE)) - 50, "the ledger records what the war chest was spent on, less refunds")
	check(is_equal_approx(Defs.village_wealth(0.8), 0.8) and is_equal_approx(Defs.village_wealth(1.0), 1.0)
		and Defs.village_wealth(3.0) < 3.0 and Defs.village_wealth(3.0) > Defs.village_wealth(2.0), "a rich village pays more tax, but less than coin for coin")
	var v: Building = w.buildings_of("village")[0]
	v.visited = true
	w._new_day()
	check(v.coffer > 0, "village taxes wait in the village's strongbox")
	v.coffer = 0
	for m in w.monsters():
		m.alive = false   # a quiet town for the rounds
	w._cleanup()
	g0 = w.gold
	var went_out := false
	for i in 600:
		w.tick(World.STEP)
		for mm in w.monsters():
			mm.alive = false
		went_out = went_out or not c.inside
		if market.coffer == 0 and c.inside and c.collected > 0:
			break
	check(went_out and market.coffer == 0, "the collector walks over and empties the strongbox")
	check(c.collected >= kept and int(w.stats.get("taxes_collected", 0)) >= kept, "and carries the gold home to the war chest")
	# Monsters go for a collector out on the rounds, and take the purse.
	var lair: Lair = w.lairs().filter(func(l): return l.id != w.hold_id)[0]
	var m := w.spawn_monster(lair)
	c.inside = false
	c.carrying = 150
	c.state = "returning"
	m.pos = c.pos + Vector2(2, 0)
	m.lair_id = 0   # no lair leash: this one has wandered into town
	m.wander_to = m.pos
	m.think_timer = 0.0
	w._update_monster(m, World.STEP)
	check(m.target_id == c.id, "monsters attack a tax collector on the rounds")
	check(w.can_place_flag("defend", c, c.pos, 100) == "", "a Defend bounty can go on a tax collector")
	var gv := m.gold_value
	w._kill(c, m)
	check(m.gold_value == gv + 150 and int(m.get_meta("purse", 0)) == 150, "the killer runs off with the collector's purse")
	var h := w.recruit(place_near_castle(w, "fighters_guild"), "fighter")
	if h != null:
		var hg := h.gold
		m.damage_by[h.id] = 10.0
		w._kill(m, h)
		check(h.gold > hg + 100 and int(w.stats.get("purses_recovered", 0)) == 150, "the hero who kills the thief finds the purse")
	w._cleanup()
	check(w.collectors().is_empty(), "a fallen collector is gone")
	w.next_collector_time = w.time + Defs.COLLECTOR_HIRE_DAYS * Defs.DAY_LENGTH
	w._staff_collectors()
	check(w.collectors().is_empty(), "and isn't replaced straight away")
	w.time += Defs.COLLECTOR_HIRE_DAYS * Defs.DAY_LENGTH + 1.0
	g0 = w.gold
	w._staff_collectors()
	check(w.collectors().size() == 1 and w.gold == g0 - Defs.COLLECTOR_HIRE_COST, "a replacement is hired a day later, for a fee")
	check(w.collectors_wanted() == Defs.COLLECTORS_START + w.town_size() / Defs.COLLECTOR_PER_BUILDINGS, "a bigger town wants more collectors")

## Runs the world with every monster struck down as it appears and the days not turning: a quiet road.
func _quiet(w: World, seconds: float, until: Callable = Callable()) -> void:
	var t := 0.0
	while t < seconds:
		for m in w.monsters():
			m.alive = false
		w.time += World.STEP
		w.last_day = w.day_number()   # and no dawn, so nothing leaves the posts but what the test sends
		w.time -= World.STEP
		w.tick(World.STEP)
		t += World.STEP
		if until.is_valid() and until.call():
			return

func _caravans(w: World) -> Array:
	return w.units.values().filter(func(u): return u is Caravan and u.alive)

func test_trade() -> void:
	print("trading posts and waystations")
	var w := new_world(16)
	w.gold = 5000
	w.next_collector_time = INF
	var vs: Array = w.buildings_of("village")
	var v: Building = vs[0]
	v.prosperity = 1.0
	check(Trade.pay(v.pos + Vector2(10, 0), v) == 50 and Trade.pay(v.pos + Vector2(40, 0), v) == 140, "a caravan pays 20 gold and 3 a tile: 50 for ten tiles, 140 for forty")
	v.prosperity = Defs.TOWN_PROSPERITY
	check(Trade.pay(v.pos + Vector2(40, 0), v) == 175, "a town pays a quarter more")
	v.prosperity = Defs.HAMLET_PROSPERITY - 0.1
	check(Trade.pay(v.pos + Vector2(40, 0), v) == 105, "a struggling hamlet a quarter less")
	v.prosperity = 1.0
	# The one-off Escort from the Fort follows the same rule.
	for x in vs:
		x.visited = true
		x.prosperity = 1.0
	var gate := w.castle().pos + Vector2(0, 2.2)
	var one := w.place_flag("escort", v, Vector2.ZERO, 100)
	var oc := w.get_unit(one.caravan_id) as Caravan
	check(oc != null and oc.carrying == Trade.pay(gate, v) and oc.post_id == 0, "an Escort bounty's caravan is worth its distance from the Fort")
	var g0 := w.gold
	_quiet(w, 400.0, func(): return not oc.alive)
	check(not oc.alive and w.gold == g0 + oc.carrying + 100 and int(w.ledger()["in"].get("caravans", 0)) == oc.carrying, "it pays that on arrival, and an unclaimed bounty comes back (%d)" % (w.gold - g0))
	# Trading Posts wait for the Stone Keep, and the company runs two.
	check(w.can_place_building("trading_post", Vector2i(w.castle().pos) + Vector2i(4, 4)).contains("Stone Keep"), "a Trading Post needs the Stone Keep")
	w.fort_rank = 2
	var post := place_near_castle(w, "trading_post")
	check(post != null and w.gold == g0 + oc.carrying + 100 - 400, "and costs 400 gold")
	var post2 := place_near_castle(w, "trading_post")
	check(post2 != null and place_near_castle(w, "trading_post") == null, "the company can run two posts and no more")
	post.built = true
	post2.alive = false
	w._cleanup()
	var all := Trade.routes(w, post)
	check(all.size() == vs.size() and Trade.route(w, post) == all[0] and post.pos.distance_to(all[0].pos) <= post.pos.distance_to(all[1].pos), "a post trades with the nearest village unless told otherwise")
	(all[2] as Building).visited = false
	check(not Trade.set_route(w, post, all[2]) and Trade.routes(w, post).size() == all.size() - 1, "it can't trade with a village no hero has found")
	(all[2] as Building).visited = true
	check(Trade.next_route(w, post) == all[1] and Trade.route(w, post) == all[1], "the Captain can step the route out to the next village")
	check(Trade.set_route(w, post, all[0]) and Trade.route(w, post) == all[0], "or name the village outright")
	# Dawn: one caravan a day, unpaid unless the standing escort is on.
	var near: Building = all[0]
	var door := post.pos + Vector2(0, post.radius + 0.6)
	g0 = w.gold
	var flags0 := w.active_flags().size()
	Trade.dawn(w)
	var cs := _caravans(w)
	check(cs.size() == 1 and (cs[0] as Caravan).post_id == post.id and (cs[0] as Caravan).dest_id == near.id and w.gold == g0 and w.active_flags().size() == flags0, "at dawn the post sends a caravan to its village, with no bounty on it")
	var c: Caravan = cs[0]
	check(c.carrying == Trade.pay(door, near) and c.pos.distance_to(door) < 0.01, "it leaves from the post and is worth the road from there")
	_quiet(w, Defs.CARAVAN_WAIT - 2.0)
	check(c.pos.distance_to(door) < 0.01, "it waits at the post for volunteers")
	_quiet(w, 400.0, func(): return not c.alive)
	check(not c.alive and w.gold == g0 + c.carrying and int(w.stats.get("caravans_arrived", 0)) == 2, "then sets out alone, pays on arrival and is gone (%d)" % (w.gold - g0))
	w._cleanup()
	# Standing escort.
	Trade.set_standing(post, true)
	g0 = w.gold
	Trade.dawn(w)
	c = _caravans(w)[0]
	var sf: RewardFlag = w.flags.get(c.flag_id)
	check(sf != null and sf.type == "escort" and sf.reward == Defs.POST_ESCORT_REWARD and w.gold == g0 - Defs.POST_ESCORT_REWARD and sf.caravan_id == c.id and c.post_id == post.id, "with the standing escort on, each caravan carries a 60 gold Escort bounty")
	check(_caravans(w).size() == 1, "and it is still one caravan a day")
	w.cancel_flag(sf)
	check(c.alive and w.units.has(c.id), "withdrawing the bounty doesn't stop a post's caravan")
	_quiet(w, 400.0, func(): return not c.alive)
	check(w.gold == g0 - Defs.POST_ESCORT_REWARD + c.carrying, "it rolls on and trades all the same")
	w._cleanup()
	w.gold = 30
	Trade.dawn(w)
	c = _caravans(w)[0]
	check(c.flag_id == 0 and w.gold == 30, "a war chest too thin for the bounty sends the caravan unpaid")
	w.gold = 5000
	# Lost cargo.
	var lair: Lair = w.lairs().filter(func(l): return l.id != w.hold_id)[0]
	var m := w.spawn_monster(lair)
	m.lair_id = 0
	m.pos = c.pos + Vector2(2, 0)
	m.wander_to = m.pos
	m.think_timer = 0.0
	w._update_monster(m, World.STEP)
	check(m.target_id == c.id, "monsters go for a caravan on the road")
	Trade.set_standing(post, true)
	w._kill(c, m)
	m.alive = false
	w._cleanup()
	var wrecks := w.treasures().filter(func(t): return t.type_id == "wreck")
	check(wrecks.size() == 1 and (wrecks[0] as Treasure).gold == int(c.carrying * Defs.WRECK_SHARE) and int(w.stats.get("caravans_lost", 0)) == 1, "a caravan that dies leaves a wreck with half its trade in it")
	var wreck: Treasure = wrecks[0]
	var hall := place_near_castle(w, "fighters_guild")
	hall.built = true
	var h := w.recruit(hall, "fighter")
	var pick := HeroAI._pick_treasure(w, h, 1.0, 1.0, false)
	check(not pick.is_empty() and int(pick["target"]) == wreck.id and pick["goal"] == "open", "a hero thinks the wreck worth the walk")
	var hg := h.gold
	w.open_treasure(h, wreck)
	check(h.gold == hg + wreck.gold and not wreck.alive and int(w.stats.get("wreck_gold", 0)) == wreck.gold, "the first hero there keeps what's left")
	Trade.dawn(w)
	c = _caravans(w)[0]
	g0 = w.gold
	w._kill(c, null)
	check(w.gold == g0 + Defs.POST_ESCORT_REWARD, "the bounty on a lost caravan comes back to the war chest")
	w._cleanup()
	var w2nd: Treasure = w.treasures().filter(func(t): return t.type_id == "wreck")[0]
	_quiet(w, Defs.WRECK_DAYS * Defs.DAY_LENGTH + 2.0)
	check(not w2nd.alive, "a wreck nobody reaches is picked clean within the day")
	for cc in _caravans(w):
		cc.alive = false
	w._cleanup()
	# Waystations.
	var far: Building = all[all.size() - 1]
	check(far.pos.distance_to(w.castle().pos) > 15.0, "(the far village is beyond the Fort's building ground)")
	w.reveal(far.pos, 8.0)
	# On the post's side of the village, so a caravan coming up the route passes it whatever the dice say.
	var spot := w.find_spot(far.pos, 2.0, 3.5, 1, fposmod((post.pos - far.pos).angle(), TAU))
	check(w.can_place_building("guard_tower", spot) == "Too far from the fort.", "ordinary buildings still keep to the Fort")
	check(w.can_place_building("waystation", spot) == "", "a Waystation can go out by a far village")
	var lonely := Vector2i(w.castle().pos)
	for y in World.H:
		for x in World.W:
			var p := Vector2(x + 0.5, y + 0.5)
			if lonely == Vector2i(w.castle().pos) and w.nearest(p, vs, Defs.WAYSTATION_VILLAGE + 1.0) == null and w._footprint_free(Vector2i(x, y), 1, 0):
				lonely = Vector2i(x, y)
	if lonely != Vector2i(w.castle().pos):
		w.reveal(Vector2(lonely), 2.0)
		check(w.can_place_building("waystation", lonely).contains("village"), "but not off in the wilds with no village near")
	g0 = w.gold
	var ws := w.place_building("waystation", spot)
	check(ws != null and w.gold == g0 - 220 and ws.size == 1 and ws.max_hp == 200, "it costs 220 gold and stands on one tile")
	ws.built = true
	ws.hp = ws.max_hp
	check(w.town_size() == w.buildings().filter(func(b): return b.type_id != "village").size() - 1, "a Waystation isn't part of the town the collectors count")
	# Heroes rest and buy potions there.
	h.pos = ws.pos + Vector2(1.5, 0)
	h.hp = h.max_hp * 0.4
	h.fatigue = 80.0
	h.gold = 200
	h.potions = 0
	check(HeroAI._rest_building(w, h) == ws, "a tired hero out there rests at the Waystation")
	h.goal = "rest"
	h.goal_target = ws.id
	hg = h.gold
	HeroAI._enter(w, h, ws)
	check(h.gold == hg - Defs.TAVERN_PRICE and ws.coffer == int(round(Defs.TAVERN_PRICE * Defs.TRADE_CROWN_SHARE)), "at the Tavern's price, into the Waystation's strongbox")
	var hp0 := h.hp
	HeroAI._update_inside(w, h, 1.0)
	check(is_equal_approx(h.hp - hp0, h.max_hp * 0.05), "and at the Tavern's rate")
	h.inside_id = 0
	h.goal = "shop"
	hg = h.gold
	var sword := h.weapon_item
	HeroAI._enter(w, h, ws)
	check(h.potions == Defs.MAX_POTIONS and h.gold == hg - Defs.MAX_POTIONS * Defs.POTION_PRICE and h.weapon_item == sword, "it sells potions at the Market's price, and nothing else")
	h.inside_id = 0
	h.goal = "idle"
	# Caravans that pass close are patched up and pay more.
	Trade.set_standing(post, false)
	Trade.set_route(w, post, far)
	Trade.dawn(w)
	c = _caravans(w)[0]
	c.hp = 40.0
	g0 = int(w.ledger()["in"].get("caravans", 0))
	var base := c.carrying
	_quiet(w, 900.0, func(): return not c.alive)
	check(c.stops == [ws.id] and int(w.stats.get("waystation_stops", 0)) == 1, "a caravan passing within 4 tiles stops in once")
	check(c.hp >= 40.0 + c.max_hp * Defs.WAYSTATION_MEND - 0.01, "the wheelwright patches it up")
	var got := int(w.ledger()["in"].get("caravans", 0)) - g0
	check(not c.alive and got == int(round(base * (1.0 + Defs.WAYSTATION_BONUS))) and got > base, "and it pays a fifth more at the end of the road (%d against %d)" % [got, base])
	w._cleanup()
	check(w.can_place_flag("defend", ws, ws.pos, 100) == "", "a Defend bounty can go on a Waystation")
	# Raiders go for a waystation as they would a village.
	for x in vs:
		x.alive = false
	w._cleanup()
	var r := w.spawn_monster(lair)
	r.raiding = true
	r.think_timer = 0.0
	w._update_monster(r, World.STEP)
	check(r.target_id == ws.id, "night raiders make for the Waystation")
	r.alive = false
	check(Trade.route(w, post) == null, "with no village left there is nowhere to trade")
	var n0 := _caravans(w).size()
	Trade.dawn(w)
	check(_caravans(w).size() == n0, "and no caravan leaves")
	# Save and load.
	var w3 := new_world(16)
	w3.fort_rank = 2
	w3.gold = 3000
	for x in w3.buildings_of("village"):
		x.visited = true
	var p3 := place_near_castle(w3, "trading_post")
	p3.built = true
	Trade.next_route(w3, p3)
	Trade.set_standing(p3, true)
	Trade.dawn(w3)
	var c3: Caravan = _caravans(w3)[0]
	c3.stops.append(7)
	var path := "user://test_trade.save"
	check(SaveGame.save(w3, path), "a trading reign saves")
	var w4 := SaveGame.load_world(path)
	var p4: Building = w4.get_unit(p3.id) if w4 != null else null
	var c4: Caravan = w4.get_unit(c3.id) if w4 != null else null
	check(p4 != null and p4.route_id == p3.route_id and p4.standing, "the post's route and standing escort survive")
	check(c4 != null and c4.carrying == c3.carrying and c4.post_id == p3.id and c4.from == c3.from and c4.stops == c3.stops and c4.flag_id == c3.flag_id, "a caravan on the road survives with its cargo")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _grow_town(w: World, size: int) -> void:
	var types: Array = Defs.BUILD_ORDER.duplicate()
	var i := 0
	while w.town_size() < size and i < types.size():
		var t := w.find_spot(w.castle().pos, 4.0, 10.0, 2)
		w.reveal(Vector2(t), 3.0)
		w.add_building(types[i], t, true)
		i += 1

func test_undercrofts() -> void:
	print("undercrofts")
	var w := new_world(17)
	w.reveal(w.castle().pos, 16.0)
	w.time = Defs.DAY_LENGTH * Defs.UNDERCROFT_FIRST_DAY + 1.0
	w._new_day()
	check(w.undercrofts().is_empty(), "a small town has no undercroft")
	_grow_town(w, Defs.UNDERCROFT_AT[0])
	check(w.undercrofts_allowed() == 1, "a town of %d buildings has room for one" % Defs.UNDERCROFT_AT[0])
	var wild := w.lairs().size()
	w._new_day()
	check(w.undercrofts().size() == 1 and w.lairs().size() == wild + 1, "an undercroft opens once the town grows")
	var u: Lair = w.undercrofts()[0]
	check(u.pos.distance_to(w.castle().pos) < 16.0, "it opens in town (%.1f tiles from the fort)" % u.pos.distance_to(w.castle().pos))
	check(not Defs.common_lairs().has("undercroft"), "undercrofts never appear out in the wilds")
	w._new_day()
	check(w.undercrofts().size() == 1, "only one while the town is that size")
	# Its vermin raid the nearest building, not a far-off village.
	var rat := w.spawn_monster(u)
	check(rat.type_id == "cellar_rat", "an undercroft breeds cellar rats")
	rat.raiding = true
	rat.think_timer = 0.0
	w._update_monster(rat, World.STEP)
	var t := w.get_unit(rat.target_id)
	check(t is Building and t.pos.distance_to(w.castle().pos) < Defs.HOME_RADIUS, "raiders from under the town go for the town (%s, %.0f tiles from the fort)" % [
		t.display_name if t != null else "nothing", t.pos.distance_to(w.castle().pos) if t != null else -1.0])
	u.level = 3
	var big := 0
	for i in 60:
		var mm := w.spawn_monster(u)
		if mm.type_id == "sump_lurker":
			big += 1
		mm.alive = false
	check(big > 0 and big < 60, "a grown undercroft sometimes sends up a sump lurker (%d of 60)" % big)
	# Clear it, and another digs through a few days later.
	w._kill(u, null)
	w._cleanup()
	w._new_day()
	check(w.undercrofts().is_empty(), "a cleared undercroft stays shut for a while")
	w.time += Defs.DAY_LENGTH * Defs.UNDERCROFT_REOPEN_DAYS
	w._new_day()
	check(w.undercrofts().size() == 1, "then the cellars open again")
	_grow_town(w, Defs.UNDERCROFT_AT[1])
	w.time += Defs.DAY_LENGTH
	w._new_day()
	check(w.undercrofts().size() == 2, "a bigger town gets a second undercroft")

func test_save_and_load() -> void:
	print("save and load")
	var w := new_world(15)
	w.gold = 5000
	var hall := place_near_castle(w, "fighters_guild")
	w.run_for(15.0)
	w.recruit(hall)
	w.recruit(hall)
	var bot := Bot.new(w)
	for i in 3000:
		bot.tick(World.STEP)
		w.tick(World.STEP)
	w.ride_out()
	var path := "user://test_reign.save"
	check(SaveGame.save(w, path), "the reign saves")
	var w2 := SaveGame.load_world(path)
	check(w2 != null, "the reign loads")
	if w2 == null:
		return
	check(w2.gold == w.gold and w2.time == w.time and w2.units.size() == w.units.size() and w2.flags.size() == w.flags.size(), "gold, time, units and flags survive")
	check(w.heroes().size() > 0 and w2.heroes().size() == w.heroes().size() and w2.heroes()[0].history == w.heroes()[0].history, "heroes and their histories survive (%d, %d)" % [w.heroes().size(), w2.heroes().size()])
	check(w2.monarch() != null and not w2.monarch().inside, "Your Majesty is still out in the field")
	check(w2.heroes()[0].growth_grades == w.heroes()[0].growth_grades and w2.research_done == w.research_done and w2.research_current == w.research_current, "growth grades and research survive")
	check(w2.terrain == w.terrain and w2.explored == w.explored, "the map and the fog survive")
	check(w2.collectors().size() == w.collectors().size() and w2.uncollected() == w.uncollected() and w2.next_undercroft_day == w.next_undercroft_day, "tax collectors, strongboxes and the cellars survive")
	# The loaded reign carries on exactly as the original would have.
	var bot2 := Bot.new(w2)
	bot2.think_timer = bot.think_timer
	for i in 600:
		bot.tick(World.STEP)
		w.tick(World.STEP)
		bot2.tick(World.STEP)
		w2.tick(World.STEP)
	var same := w2.gold == w.gold and w2.units.size() == w.units.size()
	for id in w.units:
		if not w2.units.has(id) or w2.units[id].pos.distance_to(w.units[id].pos) > 0.001:
			same = false
	check(same, "a loaded reign plays on identically (gold %d vs %d)" % [w2.gold, w.gold])
	SaveGame.delete(path)
	check(not SaveGame.exists(path), "saves can be deleted")

func test_settings() -> void:
	print("test_settings")
	var path := "user://test_settings_headless.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# An old settings file with only the Sound toggle carries over as mute.
	var old := ConfigFile.new()
	old.set_value("audio", "sound", false)
	old.save(path)
	Settings.reset_for_tests(path)
	check(Settings.get_bool("audio/mute") and not Settings.sound_on(), "the old Sound: off becomes Mute")
	check(Settings.get_float("gameplay/pace") == 1.0 and Settings.get_int("gameplay/autosave_days") == 1, "everything else starts at its default")
	Settings.set_value("audio/mute", false)
	Settings.set_value("audio/voice", 0.4)
	Settings.set_value("gameplay/pace", 1.25)
	Settings.set_value("accessibility/colorblind", true)
	Settings.set_value("gameplay/autosave_days", 3)
	var swapped := Hotkeys.rebind("pause", KEY_P)
	check(swapped == "" and Hotkeys.key("pause") == KEY_P and Hotkeys.action_for(KEY_SPACE) == "", "Pause can move to P")
	swapped = Hotkeys.rebind("recruit", KEY_P)
	check(swapped == "pause" and Hotkeys.key("recruit") == KEY_P and Hotkeys.key("pause") == KEY_R, "taking a used key swaps the two")
	check(Hotkeys.rebind("help", KEY_ESCAPE) == "" and Hotkeys.key("help") == KEY_F1, "Esc can't be bound")
	Settings.save()
	# A new session reads it all back.
	Settings.reset_for_tests(path)
	check(Settings.sound_on() and is_equal_approx(Settings.get_float("audio/voice"), 0.4), "volumes persist")
	check(Settings.get_float("gameplay/pace") == 1.25 and Settings.get_int("gameplay/autosave_days") == 3, "gameplay settings persist")
	check(Settings.flag_hex("rescue") == "#cc79a7" and Settings.health_color(0.9) != Color("48bb78"), "colour-blind markers persist and change the colours")
	check(Hotkeys.key("recruit") == KEY_P and Hotkeys.key("pause") == KEY_R, "rebound keys persist")
	var vb := AudioServer.get_bus_index("Voice")
	check(vb >= 0 and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(vb)), 0.4), "the Voice bus takes the voice volume")
	Settings.reset_section("controls")
	check(Hotkeys.key("pause") == KEY_SPACE and Hotkeys.changed_bindings().is_empty(), "restoring Controls puts every key back")
	Settings.set_value("audio/chatter", 0)
	check(Settings.chatter_chance() == 0.0, "heroes can be told to hush")
	# Leave the defaults for anything that runs after.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Settings.reset_for_tests(path)

func test_save_slots() -> void:
	print("save slots")
	SaveGame.dir = "user://test_saves/"
	SaveGame.legacy_path = "user://test_legacy.save"
	for s: String in SaveGame.SLOTS:
		SaveGame.delete(SaveGame.slot_path(s))
	check(SaveGame.latest_slot() == "", "no saves, nothing to continue")
	# A save from before slots becomes the autosave.
	var w := new_world(21)
	w.run_for(Defs.DAY_LENGTH * 1.5)
	SaveGame.save(w, SaveGame.legacy_path)
	var slots := SaveGame.list_slots()
	check(not SaveGame.exists(SaveGame.legacy_path) and not (slots[0]["header"] as Dictionary).is_empty(), "the old single save moves into the autosave")
	check(SaveGame.latest_slot() == SaveGame.AUTO, "Continue picks up the old campaign")
	# Headers describe a slot without loading it.
	w.gold = 1234
	check(SaveGame.save_slot(w, "2"), "a campaign saves to slot 2")
	var h := SaveGame.read_header(SaveGame.slot_path("2"))
	check(int(h.get("day", 0)) == w.day_number() and int(h.get("gold", 0)) == 1234 and int(h.get("heroes", -1)) == w.heroes().size(), "the slot header has the day, war chest and heroes (%s)" % h)
	check(SlotList.describe(h).begins_with("Act I  ·  Day 2"), "a slot row reads like a campaign (%s)" % SlotList.describe(h))
	check(SlotList.describe({}) == "Empty", "an empty slot says so")
	var w2 := SaveGame.load_slot("2")
	check(w2 != null and w2.gold == 1234 and w2.time == w.time, "slot 2 loads back")
	# The newest unfinished campaign is the one to continue.
	var auto := SaveGame.slot_path(SaveGame.AUTO)
	var fa := FileAccess.open(auto, FileAccess.READ)
	fa.get_var()
	var body: Dictionary = fa.get_var()
	fa.close()
	var old_header := SaveGame.header_for(w)
	old_header["saved_at"] = int(old_header["saved_at"]) - 600
	var fw := FileAccess.open(auto, FileAccess.WRITE)
	fw.store_var(old_header)
	fw.store_var(body)
	fw.close()
	check(SaveGame.latest_slot() == "2", "Continue picks the most recent save")
	w.game_over = true
	SaveGame.save_slot(w, "3")
	check(SaveGame.latest_slot() == "2", "a finished campaign isn't offered to continue")
	check(bool(SaveGame.read_header(SaveGame.slot_path("3")).get("game_over", false)), "the header knows a campaign is over")
	# Junk in a slot doesn't break the menu.
	var junk := FileAccess.open(SaveGame.slot_path("1"), FileAccess.WRITE)
	junk.store_string("not a save")
	junk.close()
	check(SaveGame.load_slot("1") == null and SaveGame.list_slots().size() == SaveGame.SLOTS.size(), "a broken slot loads as nothing and still lists")
	for s: String in SaveGame.SLOTS:
		SaveGame.delete(SaveGame.slot_path(s))
	check(SaveGame.latest_slot() == "", "deleted slots are empty")
	SaveGame.dir = SaveGame.DIR
	SaveGame.legacy_path = "user://reign.save"

func test_gear() -> void:
	print("gear")
	# Data: every class (and trainee) has a body and head slot, and every family exists.
	for cls: String in Defs.HERO_CLASSES:
		var fams := Defs.class_gear(cls)
		check(fams.has("body") and fams.has("head"), "%s has body and head slots" % cls)
		for slot in fams:
			check(Defs.GEAR_FAMILIES.has(fams[slot]) and Defs.GEAR_FAMILIES[fams[slot]]["slot"] == slot, "%s %s family %s exists" % [cls, slot, fams[slot]])
	check(Defs.GEAR.size() == Defs.GEAR_FAMILIES.size() * 3 + Defs.LEGENDARY_GEAR.size(), "every family has three tiers, plus nine legendary pieces")
	var w := new_world(21)
	w.gold = 100000
	var barracks := place_near_castle(w, "barracks")
	var guild := place_near_castle(w, "fighters_guild")
	var tower := place_near_castle(w, "kindlers_hearth")
	var market := place_near_castle(w, "market")
	var wagon := place_near_castle(w, "trading_wagon")
	w.run_for(15.0)
	# Hero: recruits arrive in Iron; a Knight in all Silver has +9 defence over the same Knight in Iron.
	var k := w.recruit(barracks)
	check(k.gear_slots == {"body": "iron_armor", "head": "iron_helm", "extra": "iron_shield"}, "a new Knight wears a full Iron kit (%s)" % str(k.gear_slots))
	var def_iron := k.def
	k.gear_slots = {"body": "silver_armor", "head": "silver_helm", "extra": "silver_shield"}
	k.recompute_stats()
	check(is_equal_approx(k.def - def_iron, 9.0), "all Silver gives a Knight +9 defence (%.1f)" % (k.def - def_iron))
	k.gear_slots = {"body": "iron_armor", "head": "iron_helm", "extra": "iron_shield"}
	k.recompute_stats()
	# Growth: a grade per stat, rolled per hero, weighted toward C.
	var lucks := {}
	var counts := {"A": 0, "B": 0, "C": 0, "D": 0, "E": 0}
	for i in 400:
		var kk := Hero.new()
		kk.type_id = "knight"
		kk.roll_growth(w.rng)
		lucks[str(kk.growth_grades)] = true
		for stat in Defs.GROWTH_STATS:
			counts[kk.growth_grade(stat)] += 1
	check(lucks.size() > 1, "heroes of one class grow differently")
	check(counts["C"] > counts["B"] and counts["B"] > counts["A"] and counts["D"] > counts["E"], "growth grades lean toward C (%s)" % str(counts))
	check(counts["A"] > 0 and counts["E"] > 0, "some heroes are gifted and some are slow")
	check(k.growth_grades.size() == 4 and not k.growth_luck.is_empty(), "recruits get a growth roll")
	var gk := Hero.new()
	gk.type_id = "knight"
	gk.growth_grades = {"hp": "C", "atk": "C", "def": "B", "dodge": "A"}
	gk.growth_luck = {"hp": 1.0, "atk": 1.0, "def": 1.2, "dodge": 1.4}
	check(is_equal_approx(gk.growth("def"), 2.4), "a B-grade Knight grows defence at 2.4 (%.2f)" % gk.growth("def"))
	check(gk.growth("dodge") == 0.0 and not gk.grows("dodge"), "a Knight never learns to dodge, whatever the grade")
	check(gk.gifted_stat() == "", "an A in a stat the class can't grow isn't a gift")
	# Old saves: a dice roll becomes the nearest grade; no roll at all gets a fresh one.
	var old_h := Hero.new()
	old_h.type_id = "myrmidon"
	old_h.growth_luck = {"hp": 0.55, "atk": 1.05, "def": 1.15, "dodge": 1.45}
	old_h.ensure_growth(w.rng)
	check(old_h.growth_grades == {"hp": "E", "atk": "C", "def": "B", "dodge": "A"}, "old growth rolls map to grades (%s)" % str(old_h.growth_grades))
	check(old_h.gifted_stat() == "dodge", "a Myrmidon with an A in dodge is gifted at it")
	var new_h := Hero.new()
	new_h.type_id = "mage"
	new_h.ensure_growth(w.rng)
	check(new_h.growth_grades.size() == 4, "heroes with no growth roll one on load")
	# Research: grades are hidden until Muster Rolls, numbers until Royal Ledger. The Kindler's
	# Hearth's blessing would speed it up, so the Hearth goes first.
	w.units.erase(tower.id)
	check(not w.growth_grades_shown(), "growth starts hidden")
	w.gold = 5000
	check(w.can_research("royal_ledger") != "", "Royal Ledger needs Muster Rolls first")
	var g0 := w.gold
	check(w.start_research("muster_rolls"), "the castle can research Muster Rolls")
	check(w.gold == g0 - int(Defs.RESEARCH["muster_rolls"]["cost"]), "research is paid up front")
	check(w.can_research("royal_ledger") != "", "one research at a time")
	w.run_for(Defs.DAY_LENGTH * 1.5)
	check(not w.growth_grades_shown(), "Muster Rolls takes its full time")
	w.run_for(Defs.DAY_LENGTH * 0.6)
	check(w.growth_grades_shown() and not w.growth_numbers_shown(), "Muster Rolls shows grades, not numbers")
	w.gold = 5000
	check(w.start_research("royal_ledger"), "Royal Ledger can start after Muster Rolls")
	w.run_for(Defs.DAY_LENGTH * 4.1)
	check(w.growth_numbers_shown(), "Royal Ledger shows the numbers")
	check(w.can_research("muster_rolls") != "", "research is done once")
	# Saves: old gear numbers become pieces without losing defence.
	for g in 4:
		var f := recruit_more(w, guild)
		SaveGame.convert_gear(f, g)
		f.recompute_stats()
		var expect := {0: {"body": "iron_garb", "head": "iron_helm"}, 1: {"body": "steel_garb", "head": "iron_helm"},
			2: {"body": "steel_garb", "head": "steel_helm"}, 3: {"body": "silver_garb", "head": "steel_helm"}}
		check(f.gear_slots == expect[g], "gear %d converts to %s (got %s)" % [g, str(expect[g]), str(f.gear_slots)])
	var k2 := w.recruit(barracks)
	SaveGame.convert_gear(k2, 3)
	check(k2.gear_slots == {"body": "steel_armor", "head": "steel_helm", "extra": "steel_shield"}, "a Knight at gear 3 gets a Steel kit")
	# A version 1 save loads with real pieces.
	var path := "user://test_v1.save"
	k2.gear_slots.clear()
	SaveGame.save(w, path)
	var f1 := FileAccess.open(path, FileAccess.READ)
	f1.get_var()   # the header; version 1 saves had none
	var data: Dictionary = f1.get_var()
	f1.close()
	data["version"] = 1
	for ud: Dictionary in data["units"]:
		var props: Dictionary = ud["props"]
		if ud["class"] == "Hero":
			props.erase("gear_slots")
			props["gear"] = 2
	var f2 := FileAccess.open(path, FileAccess.WRITE)
	f2.store_var(data)
	f2.close()
	var wl := SaveGame.load_world(path)
	check(wl != null, "a version 1 save still loads")
	if wl != null:
		var ok := true
		for h in wl.heroes():
			var fams: Dictionary = h.gear_families()
			if h.gear_slots.get("body", "") != "steel_" + str(fams["body"]) or h.gear_slots.get("head", "") != "steel_" + str(fams["head"]):
				ok = false
		check(ok and wl.heroes().size() > 0, "old heroes at gear 2 load with Steel body and head pieces")
	SaveGame.delete(path)
	# Market: a rich Show-off buys a body piece before a head piece; Silver needs the Armoury.
	var m := w.recruit(tower)
	m.traits = ["show_off"] as Array[String]
	m.gold = 200
	var pick := HeroAI._market_gear_pick(m, market)
	check(pick == "steel_robe", "a Show-off buys the body piece first (%s)" % pick)
	m.gold = 2000
	m.level = 6
	check(HeroAI._market_gear_pick(m, market).begins_with("steel"), "no Silver without an Armoury")
	check(w.buy_armoury(market) and market.armoury, "the crown can buy an Armoury")
	check(HeroAI._market_gear_pick(m, market) == "silver_robe", "the Armoury sells Silver")
	var plain := w.recruit(tower)
	plain.traits = [] as Array[String]
	plain.gold = 100
	check(HeroAI._market_gear_pick(plain, market) == "", "a hero keeps a reserve before buying gear")
	plain.gold = 300
	check(HeroAI._market_gear_pick(plain, market) != "", "with gold to spare, a hero buys gear")
	# Loot and the Wagon: a Fighter who finds a Silver Hood lists it, and a Mage buys it.
	var guild2 := place_near_castle(w, "fighters_guild")
	var barracks2 := place_near_castle(w, "barracks")
	w.run_for(15.0)
	var fi := w.recruit(guild2)
	w.give_item(fi, "silver_hood", "test")
	check(fi.bag.has("silver_hood") and fi.gear_slots["head"] == "iron_helm", "a Fighter can't wear a Hood")
	w.wagon.clear()
	w.wagon_sell(fi)
	check(w.wagon.size() == 1 and w.wagon[0]["item"] == "silver_hood", "the Fighter lists the Hood")
	var mage := recruit_more(w, tower)
	mage.level = 5
	mage.gold = 1000
	var wp := w.wagon_pick(mage)
	check(not wp.is_empty() and wp["item"] == "silver_hood", "the Mage wants the Hood")
	w.wagon_buy(mage, wp)
	check(mage.gear_slots["head"] == "silver_hood" and mage.acc > 0, "the Mage wears it")
	var gear_rolls := 0
	for i in 400:
		var it := w._roll_loot([["silver", 1]], fi)
		if Defs.GEAR.has(it):
			gear_rolls += 1
	check(gear_rolls > 120 and gear_rolls < 280, "about half of Silver loot is gear (%d of 400)" % gear_rolls)
	# Estates: a fallen hero's pieces can reach the Wagon.
	var dead := w.recruit(barracks2)
	dead.gear_slots = {"body": "silver_armor", "head": "silver_helm", "extra": "hearthward_aegis"}
	w.wagon.clear()
	w._estate_sale(dead)
	var listed: Array = w.wagon.map(func(l): return l["item"])
	check(listed.has("hearthward_aegis") and listed.all(func(it): return int(w.wagon[listed.find(it)]["seller_id"]) == -1), "legendary pieces always reach the Wagon as an estate sale (%s)" % str(listed))
	# Legendary gear: Oathplate gives 10% HP, and only one is out at a time.
	var lk := recruit_more(w, barracks)
	lk.level = 8
	lk.recompute_stats()
	var hp0 := lk.max_hp
	w.give_item(lk, "oathplate", "test")
	check(lk.gear_slots["body"] == "oathplate" and absf(lk.max_hp - hp0 * 1.1) <= 1.0, "Oathplate gives +10%% HP (%.0f -> %.0f)" % [hp0, lk.max_hp])
	var seen_oath := false
	for i in 600:
		if w._roll_legendary_gear(lk) == "oathplate":
			seen_oath = true
	check(not seen_oath, "a second Oathplate never drops while the first is out")
	check(w.legendary_gear_out().has("hearthward_aegis"), "a piece listed at the Wagon counts as out")
	# The Hearthward Aegis: no critical hits.
	var aeg := recruit_more(w, barracks2)
	aeg.gear_slots["extra"] = "hearthward_aegis"
	aeg.recompute_stats()
	var foe := recruit_more(w, guild2)
	foe.crit = 100.0
	foe.acc = 500.0
	var crits := 0
	var before := w.fx_events.size()
	for i in 20:
		aeg.hp = aeg.max_hp
		w.strike(foe, aeg, 1.0)
	for e in w.fx_events.slice(before):
		if e["kind"] == "crit":
			crits += 1
	check(crits == 0, "the Aegis stops critical hits")

func test_first_level() -> void:
	print("first level: Blackspire Hold")
	for seed in [1, 2, 3, 4, 5, 42, 99]:
		var w := new_world(seed)
		var hold := w.hold()
		var lord := w.boss()
		check(hold != null and hold.type_id == Defs.BOSS_LAIR, "the hold exists (seed %d)" % seed)
		check(lord != null and lord.type_id == Defs.BOSS and not hold.spawned.has(lord.id), "the warlord stands at the hold (seed %d)" % seed)
		if hold == null or lord == null:
			continue
		var d := hold.pos.distance_to(w.castle().pos)
		check(d >= 34.0, "the hold is far from the castle (seed %d, %.0f tiles)" % [seed, d])
		check(w.is_explored(Vector2i(hold.pos)), "the hold starts on the map (seed %d)" % seed)
		var path := w.astar.get_id_path(w.nearest_passable(Vector2i(w.castle().pos)), w.nearest_passable(Vector2i(hold.pos)))
		check(not path.is_empty(), "the hold can be reached on foot (seed %d)" % seed)
		check(w.lairs().filter(func(l): return l.type_id == Defs.BOSS_LAIR).size() == 1, "exactly one hold (seed %d)" % seed)
	var w := new_world(42)
	check(w.log_entries.any(func(e): return String(e["text"]).contains("Blackspire Hold")), "the chronicle names the goal on day one")
	# New lairs never roll another hold.
	for i in 40:
		w._spawn_new_lair()
	check(w.lairs().filter(func(l): return l.type_id == Defs.BOSS_LAIR).size() == 1, "random lairs are never a second hold")
	# The warlord holds the gate: a hero standing well outside the leash is ignored.
	w = new_world(42)
	w.gold = 5000
	var hall := place_near_castle(w, "fighters_guild")
	w.run_for(9.0)
	var h := w.recruit(hall)
	var lord := w.boss()
	var post := lord.home
	h.pos = post + Vector2(Defs.BOSS_LEASH + 2.0, 0.0)
	h.inside_id = 0
	for i in 40:
		w._update_monster(lord, World.STEP)
	check(lord.pos.distance_to(post) < 1.0, "the warlord doesn't leave the hold to chase")
	# The warlord recovers between fights while the hold stands.
	lord.hp = lord.max_hp * 0.5
	lord.last_hit_time = -100.0
	w._update_monster(lord, 1.0)
	check(lord.hp > lord.max_hp * 0.5, "the warlord recovers out of a fight")
	# Warbands march from the hold at nightfall once their day comes.
	w = new_world(5)
	w.next_warband_day = w.day_number()
	w._start_raids()
	var band := w.monsters().filter(func(m): return m.warband)
	check(band.size() == Defs.WARBAND_BASE, "a warband musters (%d raiders)" % band.size())
	check(band.all(func(m): return m.raiding and m.march_id != 0), "the warband has a target")
	check(w.next_warband_day == w.day_number() + Defs.WARBAND_EVERY, "the next warband is a few days off")
	var target := w.get_unit(band[0].march_id)
	var start_d: float = band[0].pos.distance_to(target.pos)
	w.run_for(Defs.DAY_LENGTH * 0.6)
	var alive_band := band.filter(func(m): return m.alive)
	check(alive_band.is_empty() or alive_band.any(func(m): return m.pos.distance_to(target.pos) < start_d - 5.0), "the warband marches on its target")
	check(alive_band.all(func(m): return m.raiding), "warbands keep marching by day")
	w.next_warband_day = 99
	# Later warbands are bigger.
	check(w.warband_size() == Defs.WARBAND_BASE, "first warbands are small")
	# Razing the hold stops the warbands but doesn't win the level.
	w = new_world(6)
	var hold := w.hold()
	w._kill(hold, null)
	w._cleanup()
	check(w.hold() == null and w.boss() != null and not w.game_over, "razing the hold leaves the warlord standing")
	w.next_warband_day = w.day_number()
	w._start_raids()
	check(w.monsters().filter(func(m): return m.warband).is_empty(), "no warbands once the hold is gone")
	var lord2 := w.boss()
	lord2.hp = lord2.max_hp * 0.5
	lord2.last_hit_time = -100.0
	w._update_monster(lord2, 1.0)
	check(is_equal_approx(lord2.hp, lord2.max_hp * 0.5), "without the hold the warlord no longer recovers")
	# Slaying the warlord wins, and the bounty on them still pays out.
	w = new_world(7)
	w.gold = 5000
	hall = place_near_castle(w, "fighters_guild")
	w.run_for(9.0)
	h = w.recruit(hall)
	lord = w.boss()
	var f := w.place_flag("attack", lord, Vector2.ZERO, 1000)
	f.assigned.append(h.id)
	h.flag_id = f.id
	var gold_before := h.gold
	w.strike(h, lord, 0.0)   # no damage, just a hit on the record
	lord.damage_by[h.id] = 10.0
	lord.hp = 0.5
	h.acc = 1000
	for i in 5:   # even a sure blow misses one time in a hundred
		if lord.alive:
			w.strike(h, lord, 50.0)
	check(not lord.alive and w.victory and w.game_over, "slaying the warlord wins the level")
	check(w.game_over_reason.begins_with("Victory"), "the ending says victory (%s)" % w.game_over_reason)
	check(h.gold > gold_before and not f.active, "the bounty on the warlord pays out")
	check(h.title == "the Warlord's Bane", "the hero who struck the blow gets a title")
	# Green heroes won't take the warlord's bounty; seasoned ones muster and charge together.
	w = new_world(11)
	w.gold = 20000
	hall = place_near_castle(w, "fighters_guild")
	w.run_for(9.0)
	var party: Array[Hero] = []
	for i in 3:
		party.append(recruit_more(w, hall))
	lord = w.boss()
	f = w.place_flag("attack", lord, Vector2.ZERO, 3000)
	check(HeroAI._score_flag(w, party[0], f)["score"] < 0.0, "a level 1 hero won't take the warlord's bounty")
	for hb in party:
		hb.level = Defs.BOSS_MIN_LEVEL
		hb.flag_id = f.id
		hb.goal = "flag"
		f.assigned.append(hb.id)
	var rally := w.muster_point()
	check(rally.distance_to(lord.home) > Defs.BOSS_LEASH, "the muster point is out of the warlord's reach")
	party[0].pos = rally
	check(not HeroAI._boss_charge(w, party[0], f, World.STEP) and not f.charging, "one hero at the muster point waits for the others")
	check(party[0].thought.contains("muster point"), "a waiting hero says why")
	for hb in party:
		hb.pos = rally
	check(HeroAI._boss_charge(w, party[1], f, World.STEP) and f.charging, "three heroes at the muster point charge")
	check(HeroAI._boss_charge(w, party[2], f, World.STEP), "the rest of the party charges with them")
	# The level's state survives a save.
	w = new_world(9)
	w.next_warband_day = 14
	var spath := "user://test_level.save"
	SaveGame.save(w, spath)
	var w2 := SaveGame.load_world(spath)
	check(w2 != null and w2.hold_id == w.hold_id and w2.boss_id == w.boss_id and w2.next_warband_day == 14 and w2.boss().home == w.boss().home, "the hold, the warlord and the warband clock survive a save")
	SaveGame.delete(spath)

func test_soak(seeds: Array, days: int) -> void:
	print("soak: %d seeds x %d days" % [seeds.size(), days])
	var wins := 0
	var habits := {}   # temperament -> goal -> samples, to see the classes behave differently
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
					var tid: String = h.class_data().get("temperament", "")
					var hb: Dictionary = habits.get(tid, {})
					hb[h.goal] = hb.get(h.goal, 0) + 1
					hb["_n"] = hb.get("_n", 0) + 1
					if w.castle() != null and h.pos.distance_to(w.castle().pos) > Defs.HOME_RANGE:
						hb["_out"] = hb.get("_out", 0) + 1
					habits[tid] = hb
					var key: int = h.id
					var last: Vector2 = stuck.get(key, Vector2(-1, -1))
					# A hero with a foe or a lair in weapon range is fighting, not stuck (an archer can spend a minute sieging a crypt).
					var reach: float = h.attack_range + 1.0
					var fighting := not w.monsters().filter(func(m): return m.alive and m.pos.distance_to(h.pos) <= reach).is_empty() \
						or not w.lairs().filter(func(l): return l.alive and l.pos.distance_to(h.pos) <= reach + 1.0).is_empty()
					if h.inside_id == 0 and h.goal != "patrol" and not fighting and not h.thought.begins_with("Waiting at the muster point") and last.distance_to(h.pos) < 0.05:
						h.set_meta("stuck_for", h.get_meta("stuck_for", 0.0) + 5.0)
						stuck_max = maxf(stuck_max, h.get_meta("stuck_for"))
						if OS.has_environment("DEBUG_STUCK") and h.get_meta("stuck_for") >= 40.0:
							print("    stuck: %s %s goal=%s flag=%d pos=%s thought=%s" % [h.display_name, h.type_id, h.goal, h.flag_id, h.pos, h.thought])
					else:
						h.set_meta("stuck_for", 0.0)
					stuck[key] = h.pos
		var ms := Time.get_ticks_msec() - t0
		var s := w.stats
		print("  seed %d: day %d, gold %d, heroes %d (dead %d, deserted %d), kills %d, lairs cleared %d, bounties %d (%dg), spending %dg, explored %.0f%%, game over %s, longest stuck %.0fs, %d ms" % [
			seed, w.day_number(), w.gold, w.heroes().size(), s["hero_deaths"], s["desertions"], s["monster_kills"],
			s["lairs_cleared"], s["bounties_paid"], s["gold_paid"], s["hero_spending"], w.explored_fraction() * 100.0,
			w.game_over, stuck_max, ms])
		var best_bond := 0
		for h in w.heroes():
			for oid in h.relations:
				best_bond = maxi(best_bond, Defs.support_rank(h.relations[oid]))
		var lord := w.boss()
		print("    level: %s, warbands %d, castle %d/%d hp, buildings lost %d, hold %s, warlord %s" % [
			("WON on day %d" % w.day_number()) if w.victory else ("LOST: " + w.game_over_reason if w.game_over else "still going"),
			s.get("warbands", 0), w.castle().hp if w.castle() != null else 0, w.castle().max_hp if w.castle() != null else 0, s["buildings_lost"],
			("lv %d" % w.hold().level) if w.hold() != null else "razed",
			("%d/%d hp, lv %d" % [lord.hp, lord.max_hp, lord.level]) if lord != null else "slain"])
		print("    field trips %d" % s.get("fieldwork", 0))
		print("    rescues %d, training sessions %d, best support %s, fallen %d, motives fed %d" % [s.get("rescues", 0), s.get("training", 0), Defs.SUPPORT_LETTERS[best_bond] if best_bond > 0 else "none", w.fallen.size(), s.get("motives_fed", 0)])
		var kits := {"iron": 0, "steel": 0, "silver": 0, "legendary": 0}
		var levels := []
		for h in w.heroes():
			levels.append(h.level)
			for slot in h.gear_slots:
				kits[Defs.GEAR[h.gear_slots[slot]]["tier"]] += 1
		print("    gear bought %d (%dg), gear found %d, pieces worn %s, hero levels %s" % [s.get("gear_bought", 0), s.get("gear_spending", 0), s.get("gear_found", 0), str(kits), str(levels)])
		print("    villages found %d, rare finds %d, trades %d, promotions %d, heals %d, weapons broken %d, classes %s" % [
			s["villages_visited"], s["rare_finds"], s["trades"], s["promotions"], s["heals"], s["weapons_broken"],
			str(w.heroes().map(func(h): return h.type_id))])
		var standing: Array[String] = []
		for pid in w.parties:
			var p: Dictionary = w.parties[pid]
			standing.append("%s x%d" % [p["name"], (p["members"] as Array).size()])
		print("    parties formed %d, standing %s, in a party %d of %d heroes" % [int(s.get("parties_formed", 0)), str(standing),
			w.heroes().filter(func(h): return h.party_id != 0).size(), w.heroes().size()])
		check(w.heroes().all(func(h): return h.party_id == 0 or w.parties.has(h.party_id) and (w.parties[h.party_id]["members"] as Array).has(h.id)), "party membership is consistent (seed %d)" % seed)
		var grades := {"A": 0, "B": 0, "C": 0, "D": 0, "E": 0}
		for h in w.heroes():
			for stat in Defs.GROWTH_STATS:
				if h.grows(stat):
					grades[h.growth_grade(stat)] += 1
		var hints := w.heroes().filter(func(h): return h.has_meta("growth_hinted")).size()
		print("    research %s, growth grades %s, gifted heroes hinted %d" % [str(w.research_done), str(grades), hints])
		var lvls := {}
		for b in w.buildings():
			if b.can_upgrade_kind() and b.level > 1:
				lvls[b.display_name] = b.level
		print("    fort: %s (stone keep day %s, citadel day %s), upgrades %d %s, skills learned %d, used %d, orders %d, keep out signs %d" % [
			Fort.rank_name(w), str(s.get("rank2_day", "-")), str(s.get("rank3_day", "-")), s.get("upgrades", 0), str(lvls),
			s.get("skills_learned", 0), s.get("skills_used", 0), s.get("orders", 0), s.get("keep_out_signs", 0)])
		print("    taxes: collected %dg of %dg paid in, uncollected %dg, collectors %d (lost %d), purses stolen %dg (recovered %dg), coffers razed %dg; undercrofts opened %d, open now %d, town size %d" % [
			s.get("taxes_collected", 0), s.get("coffers_in", 0), w.uncollected(), w.collectors().size(), s.get("collectors_lost", 0),
			s.get("purses_stolen", 0), s.get("purses_recovered", 0), s.get("coffers_lost", 0), s.get("undercrofts", 0), w.undercrofts().size(), w.town_size()])
		print("    treasure: chests opened %d of %d rumoured+%d (%dg, traps sprung %d), graves dug %d, robbed %d (%dg), foes' graves %d holding %dg, robbed %d, faded %d, standing now %d, barrows woken %d; elites %d, slain %d, alive %d" % [
			s.get("chests_opened", 0), s.get("chests_rumoured", 0), Defs.START_CHESTS, s.get("chest_gold", 0), s.get("traps_sprung", 0),
			s.get("graves", 0), s.get("graves_robbed", 0), s.get("grave_gold", 0), s.get("foe_graves", 0), s.get("foe_graves_gold", 0), s.get("foe_graves_robbed", 0), s.get("graves_faded", 0),
			w.treasures().filter(func(t): return t.fades()).size(), s.get("barrows_woken", 0),
			s.get("elites", 0), s.get("elites_slain", 0), w.elites().size()])
		print("    trade: posts %d, waystations %d (stops %d), caravans sent %d, arrived %d, lost %d, trade %dg, wrecks salvaged %d (%dg)" % [
			Trade.posts(w).size(), Trade.waystations(w).size(), s.get("waystation_stops", 0), s.get("caravans_sent", 0), s.get("caravans_arrived", 0), s.get("caravans_lost", 0),
			int(w.ledger()["in"].get("caravans", 0)), s.get("wrecks_salvaged", 0), s.get("wreck_gold", 0)])
		check(int(s.get("chests_opened", 0)) > 0, "heroes opened treasure chests (seed %d)" % seed)
		check(w.unopened("chest").size() <= Defs.CHEST_MAX, "chests stay under the cap (seed %d)" % seed)
		check(w.elites().size() <= Defs.ELITE_MAX, "elites stay rare (seed %d)" % seed)
		print("    ledger: in %s, out %s; heroes hold %dg" % [str(w.ledger()["in"]), str(w.ledger()["out"]),
			w.heroes().reduce(func(acc, h): return acc + h.gold, 0)])
		check(int(s.get("taxes_collected", 0)) > 0, "tax collectors brought gold home (seed %d)" % seed)
		check(w.heroes().all(func(h): return h.growth_grades.size() == 4), "every hero has growth grades (seed %d)" % seed)
		check(not w.game_over or w.victory, "the castle stands (seed %d: %s)" % [seed, w.game_over_reason])
		if w.victory:
			wins += 1
		check(w.gold >= 0, "gold never negative (seed %d)" % seed)
		check(s["monster_kills"] > 0, "heroes killed monsters (seed %d)" % seed)
		check(s["bounties_paid"] > 0, "bounties got paid (seed %d)" % seed)
		check(stuck_max < 40.0, "no hero stuck for 40s+ (seed %d, %.0fs)" % [seed, stuck_max])
		check(w.log_entries.size() > 5, "chronicle has entries (seed %d)" % seed)
		if seed == seeds[0]:
			print("  chronicle sample:")
			for e in w.log_entries.slice(0, 14):
				print("    Day %d. %s" % [e["day"], e["text"]])
	print("  first level won in %d of %d seeds within %d days" % [wins, seeds.size(), days])
	print("  habits by temperament (share of time, and time spent beyond HOME_RANGE of the castle):")
	for tid: String in habits:
		var hb: Dictionary = habits[tid]
		var total: int = hb["_n"]
		var goals: Array = hb.keys().filter(func(g): return not String(g).begins_with("_"))
		goals.sort_custom(func(a, b): return hb[a] > hb[b])
		var parts: Array[String] = []
		for g in goals.slice(0, 6):
			parts.append("%s %d%%" % [g, roundi(100.0 * hb[g] / total)])
		print("    %s: out of town %d%%; %s" % [tid, roundi(100.0 * hb.get("_out", 0) / total), ", ".join(parts)])
	if days >= 30 and seeds.size() >= 3:
		check(wins * 2 > seeds.size(), "the scripted player usually wins the first level within %d days (%d of %d)" % [days, wins, seeds.size()])

func test_keep_out() -> void:
	print("keep out flags and likely takers")
	var w := new_world(11)
	w.gold = 100000
	var hall := place_near_castle(w, "fighters_guild")
	w.run_for(9.0)
	var heroes: Array[Hero] = []
	for i in 3:
		heroes.append(w.recruit(hall))
	var h := heroes[0]
	h.traits = ["glory_hound"] as Array[String]
	var lair: Lair = w.lairs()[0]
	var m := w.spawn_monster(lair)
	m.pos = Vector2(w.nearest_passable(Vector2i(w.castle().pos + Vector2(7, 0)))) + Vector2(0.5, 0.5)
	m.lair_id = 0
	m.wander_to = m.pos
	w.reveal(m.pos, 4)
	h.pos = m.pos + Vector2(-4, 0)
	var prey := HeroAI._pick_prey(w, h)
	check(not prey.is_empty() and prey["prey"] == m, "a glory-hound eyes a goblin near town")
	var d0 := w.estimate_danger(m.pos, h)
	var gold0 := w.gold
	var sign := w.place_flag("keepout", null, m.pos)
	check(sign != null and sign.type == "keepout" and w.gold == gold0 - int(Defs.FLAG_TYPES["keepout"]["default_reward"]), "a Keep Out sign costs a little gold")
	check(not w.raise_flag(sign, 50), "a Keep Out sign can't be raised like a bounty")
	check(w.bounty_flags().is_empty(), "a Keep Out sign isn't a bounty")
	prey = HeroAI._pick_prey(w, h)
	check(prey.is_empty() or prey["prey"] != m, "nobody hunts under a Keep Out sign")
	check(w.estimate_danger(m.pos, h) >= d0 + Defs.KEEP_OUT_DANGER - 0.01, "heroes rate the ground inside as dangerous")
	check(is_equal_approx(w.estimate_danger(m.pos, h, false), d0), "but not when sizing up a bounty there")
	# Paths bend around the sign: a walk straight through it costs more than going round.
	var a := Vector2i(sign.tile) + Vector2i(-7, 0)
	var b := Vector2i(sign.tile) + Vector2i(7, 0)
	a = w.nearest_passable(a)
	b = w.nearest_passable(b)
	var inside := func(path: Array) -> int:
		return path.filter(func(t): return Vector2(t).distance_to(sign.tile) <= Defs.KEEP_OUT_RADIUS - 0.5).size()
	var plain: Array = w.grid_for("foot").get_id_path(a, b)
	var bent: Array = w.hero_grid("foot").get_id_path(a, b)
	check(inside.call(bent) < inside.call(plain), "hero paths go round Keep Out ground (%d tiles inside, not %d)" % [inside.call(bent), inside.call(plain)])
	# Patrols stay out too.
	var spots := 0
	for i in 20:
		if Fort.in_keep_out(w, HeroAI._patrol_point(w, h)):
			spots += 1
	check(spots <= 2, "heroes hardly ever loiter under the sign (%d of 20)" % spots)
	# A bounty inside still counts, and the card says who's likely to take it.
	var f := w.place_flag("attack", m, Vector2.ZERO, 400)
	Fort.update(w, Defs.TAKERS_EVERY + 0.1)
	check(f.takers >= 1, "a fat bounty near town has likely takers (%d)" % f.takers)
	var cheap := Fort.takers_if_posted(w, "attack", m, 1)
	check(cheap <= f.takers, "a stingy bounty interests no more heroes than a fat one (%d vs %d)" % [cheap, f.takers])
	w.run_for(40.0)
	check(not m.alive, "heroes still take a bounty posted inside a Keep Out sign")
	for i in Defs.MAX_KEEP_OUT - 1:
		w.place_flag("keepout", null, w.castle().pos + Vector2(20 + i * 3, 20))
	check(w.can_place_flag("keepout", null, w.castle().pos, 25) != "", "only %d Keep Out signs at once" % Defs.MAX_KEEP_OUT)
	w.cancel_flag(sign)
	check(not w.move_grids.has("keep:foot"), "taking a sign down resets hero paths")

func test_fort_ranks_and_upgrades() -> void:
	print("fort ranks and upgrades")
	var w := new_world(4)
	w.gold = 100000
	check(w.fort_rank == 1 and Fort.rank_name(w) == "Stockade", "the fort starts as a Stockade")
	check(w.can_place_building("aerie", Vector2i(w.castle().pos) + Vector2i(5, 0)).begins_with("Needs the Fort"), "an Aerie waits for the Stone Keep")
	check(Fort.can_rank_up(w).begins_with("Needs 2"), "the Stone Keep needs guilds first")
	var hall := place_near_castle(w, "fighters_guild")
	var range_b := place_near_castle(w, "archery_range")
	var tower := place_near_castle(w, "guard_tower")
	w.run_for(10.0)
	check(Fort.can_upgrade(w, hall).begins_with("Needs the Fort"), "guild upgrades wait for the Fort's rank")
	var c := w.castle()
	var hp0 := c.max_hp
	var atk0 := c.atk
	check(Fort.rank_up(w), "the Stone Keep is under way")
	check(not Fort.rank_up(w), "one rank at a time")
	Fort.update(w, float(Defs.FORT_RANKS[1]["days"]) * Defs.DAY_LENGTH + 1.0)
	check(w.fort_rank == 2 and c.max_hp > hp0 and c.atk > atk0, "a Stone Keep is tougher and shoots harder")
	check(Fort.known_orders(w).has("recall") and not Fort.known_orders(w).has("bolt_volley"), "the Stone Keep teaches the recall, not the volley")
	check(w.can_place_building("aerie", Vector2i(-50, -50)) != "" and not w.can_place_building("aerie", Vector2i(-50, -50)).begins_with("Needs the Fort"), "the Stone Keep opens the Aerie")
	var g0 := w.gold
	var cost := Fort.upgrade_cost(hall)
	check(Fort.upgrade(w, hall) and w.gold == g0 - cost, "a guild upgrade starts, paid up front")
	check(hall.upgrade_left > 0.0 and Fort.can_upgrade(w, hall) != "", "one upgrade at a time per building")
	check(Fort.can_upgrade(w, hall) != "" and Fort.upgrade(w, tower), "a guard tower upgrades too")
	var tatk := tower.atk
	Fort.update(w, Defs.DAY_LENGTH * 1.1)
	check(hall.level == 2 and tower.level == 2 and tower.atk > tatk, "upgrades finish after a day")
	check(Fort.can_upgrade(w, hall).begins_with("Needs the Fort"), "level 3 waits for the Citadel")
	place_near_castle(w, "fencing_hall")
	place_near_castle(w, "cavalry_stable")
	w.run_for(10.0)
	check(Fort.rank_up(w), "the Citadel is under way")
	Fort.update(w, float(Defs.FORT_RANKS[2]["days"]) * Defs.DAY_LENGTH + 1.0)
	check(w.fort_rank == 3 and Fort.known_orders(w).size() == Defs.ORDERS.size(), "the Citadel knows every order")
	check(Fort.upgrade(w, tower), "the tower goes to level 3")
	Fort.update(w, Defs.DAY_LENGTH * 2.1)
	check(Fort.tower_shots(tower) == 2, "a level-3 tower shoots twice")
	var lair: Lair = w.lairs()[0]
	var mobs: Array = []
	for i in 2:
		var m := w.spawn_monster(lair)
		m.pos = tower.pos + Vector2(1.5, 0.5 * i)
		m.lair_id = 0
		m.hp = 1000.0
		m.max_hp = 1000.0
		m.dodge = -1000.0
		mobs.append(m)
	tower.cd_timer = 0.0
	w._update_building(tower, 0.0)
	check(mobs.all(func(m): return m.hp < 1000.0), "twin crossbows hit two monsters at once")
	check(Fort.can_upgrade(w, range_b) == "", "every guild can reach level 2 and 3 with the Citadel")
	# Saved and loaded, the fort keeps its rank and the guilds their levels.
	SaveGame.dir = "user://test_saves/"
	SaveGame.save(w, "user://test_saves/fort.save")
	var w2 := SaveGame.load_world("user://test_saves/fort.save")
	check(w2 != null and w2.fort_rank == 3 and (w2.get_unit(hall.id) as Building).level == 2, "fort rank and guild levels survive a save")
	SaveGame.delete("user://test_saves/fort.save")
	SaveGame.dir = SaveGame.DIR

func test_guild_skills() -> void:
	print("guild skills")
	var w := new_world(6)
	w.gold = 100000
	w.fort_rank = Fort.max_rank()
	for t: String in Defs.GUILD_SKILLS:
		var list: Array = Defs.GUILD_SKILLS[t]
		check(list.size() == 2 and Defs.BUILDINGS.has(t) and Defs.BUILDINGS[t].has("recruits"), "%s teaches two skills" % t)
		check(not Defs.SKILLS[list[0]].get("active", false) and Defs.SKILLS[list[1]].get("active", false), "%s: a passive at level 2, an active at level 3" % t)
	var hall := place_near_castle(w, "fighters_guild")
	var lodge := place_near_castle(w, "hollow_grove")
	var temple := place_near_castle(w, "temple")
	var barracks := place_near_castle(w, "barracks")
	w.run_for(15.0)
	var f := w.recruit(hall)
	var def0 := f.def
	var hp0 := f.max_hp
	check(f.skills.is_empty(), "a level-1 guild teaches nothing")
	Fort.upgrade(w, hall)
	Fort.update(w, Defs.DAY_LENGTH * 1.1)
	check(f.has_skill("thick_skin") and f.def >= def0 + 3.0 and f.max_hp > hp0, "a guild upgrade teaches its heroes a passive skill")
	var f2 := w.recruit(hall)
	check(f2.has_skill("thick_skin"), "new recruits learn it on signing")
	Fort.upgrade(w, hall)
	Fort.update(w, Defs.DAY_LENGTH * 2.1)
	check(f.has_skill("cleave"), "level 3 teaches an active skill")
	# Cleave: one swing catches every foe beside the target.
	var lair: Lair = w.lairs()[0]
	var mobs: Array = []
	for i in 3:
		var m := w.spawn_monster(lair)
		m.lair_id = 0
		m.pos = f.pos + Vector2(1.0, -0.6 + 0.6 * i)
		m.hp = 5000.0
		m.max_hp = 5000.0
		m.dodge = -1000.0
		mobs.append(m)
	f.acc = 999.0
	f.cd_timer = 0.0
	f.skill_ready.clear()
	w.engage(f, mobs[1], 0.1)
	check(mobs.all(func(m): return m.hp < 5000.0), "Cleave hits every foe beside the target")
	check(f.skill_ready.get("cleave", 0.0) > w.time, "then it needs time to come back")
	# Hex: the cursed take more damage. Blood Price heals the shaman.
	Fort.upgrade(w, lodge)
	Fort.update(w, Defs.DAY_LENGTH * 1.1)
	Fort.upgrade(w, lodge)
	Fort.update(w, Defs.DAY_LENGTH * 2.1)
	var s := w.recruit(lodge)
	check(s.has_skill("blood_price") and s.has_skill("hex"), "a level-3 guild's recruits know both skills")
	s.hp = s.max_hp * 0.5
	var shp := s.hp
	s.pos = mobs[0].pos + Vector2(-2, 0)
	s.acc = 999.0
	s.cd_timer = 0.0
	w.engage(s, mobs[0], 0.1)
	check(mobs[0].has_buff("hex", w.time), "Hex curses the target")
	check(s.hp > shp, "Blood Price heals the shaman as they hit")
	# Shield Wall: knights make their neighbours harder to hurt.
	Fort.upgrade(w, barracks)
	Fort.update(w, Defs.DAY_LENGTH * 1.1)
	var k := w.recruit(barracks)
	k.pos = f.pos + Vector2(0.5, 0)
	check(k.has_skill("shield_wall") and Skills.ward(w, f) >= 2.0, "a knight's Shield Wall guards the heroes beside them")
	# Sanctuary: a cleric heals everyone nearby when two or more are hurt.
	Fort.upgrade(w, temple)
	Fort.update(w, Defs.DAY_LENGTH * 1.1)
	Fort.upgrade(w, temple)
	Fort.update(w, Defs.DAY_LENGTH * 2.1)
	var cl := w.recruit(temple, "cleric")
	check(cl.has_skill("devotion") and cl.has_skill("sanctuary"), "temple heroes learn Devotion and Sanctuary")
	for o in [f, f2]:
		o.pos = cl.pos + Vector2(1, 0)
		o.hp = o.max_hp * 0.3
	var hurt := f.hp + f2.hp
	cl.skill_ready.clear()
	Skills.on_support(w, cl)
	check(f.hp + f2.hp > hurt, "Sanctuary heals every hurt hero nearby")
	# Skills stay with a hero into the next act.
	w.victory = true
	var nxt := World.next_act(w)
	var carried: Array = nxt.heroes().filter(func(x): return x.display_name == f.display_name)
	check(not carried.is_empty() and (carried[0] as Hero).has_skill("cleave"), "skills march on with the hero")
	check(nxt.fort_rank == 1, "each act's fort starts as a Stockade")

func test_captains_orders() -> void:
	print("captain's orders")
	var w := new_world(9)
	w.gold = 100000
	var hall := place_near_castle(w, "fighters_guild")
	w.run_for(9.0)
	var a := w.recruit(hall)
	var b := w.recruit(hall)
	var spot := Vector2(w.nearest_passable(Vector2i(w.castle().pos + Vector2(9, 3)))) + Vector2(0.5, 0.5)
	w.reveal(spot, 6)
	for h in [a, b]:
		h.pos = spot + Vector2(w.rng.randf_range(-1, 1), 0)
		h.hp = h.max_hp * 0.3
	check(Fort.can_order(w, "recall", spot, a).begins_with("Needs the Fort"), "the recall waits for the Stone Keep")
	var g0 := w.gold
	var before := a.hp + b.hp
	check(Fort.give_order(w, "field_mend", spot, null), "Field Mend is given")
	check(a.hp + b.hp > before and w.gold == g0 - int(Defs.ORDERS["field_mend"]["cost"]), "Field Mend heals heroes nearby, for gold")
	check(not Fort.give_order(w, "field_mend", spot, null) and Fort.order_wait(w, "field_mend") > 0.0, "an order needs time before it can be given again")
	check(Fort.give_order(w, "rallying_horn", spot, null) and a.has_buff("rally", w.time) and Skills.hit_bonus(w, a) > 0.0, "the Rallying Horn steadies heroes nearby")
	check(Fort.can_order(w, "field_mend", Vector2(w.W - 2, w.H - 2), null, false) != "" , "orders can't be given while they recharge")
	w.fort_rank = Fort.max_rank()
	check(Fort.can_order(w, "bolt_volley", Vector2(w.W - 2, w.H - 2), null).contains("explored"), "orders only reach explored land")
	check(Fort.give_order(w, "forced_march", spot, null) and a.has_buff("march", w.time), "Forced March hurries heroes nearby")
	var p0 := a.pos
	for dx in range(-1, 8):   # level ground for a fair race: no road, no trees
		for dy in range(-1, 2):
			var tile := Vector2i(p0) + Vector2i(dx, dy)
			w.terrain[tile.y * World.W + tile.x] = Defs.TERRAIN_GRASS
	for i in 5:
		w.move_unit(a, p0 + Vector2(5, 0), 0.1)
	var marched := a.pos.distance_to(p0)
	a.buffs.erase("march")
	a.pos = p0
	a.path.clear()
	a.path_goal = Vector2i(-999, -999)
	for i in 5:
		w.move_unit(a, p0 + Vector2(5, 0), 0.1)
	check(marched > a.pos.distance_to(p0) * 1.3, "marching heroes move faster (%.2f vs %.2f)" % [marched, a.pos.distance_to(p0)])
	# Sound the Recall: out of a losing fight and home to rest.
	var lair: Lair = w.lairs()[0]
	var m := w.spawn_monster(lair)
	m.lair_id = 0
	m.pos = a.pos + Vector2(1, 0)
	m.target_id = a.id
	var f := w.place_flag("attack", m, Vector2.ZERO, 200)
	a.flag_id = f.id
	a.goal = "flag"
	f.assigned.append(a.id)
	check(Fort.give_order(w, "recall", Vector2.ZERO, a), "the recall is sounded")
	check(a.pos.distance_to(w.castle().pos) < Defs.RESCUE_HOME and a.goal == "rest" and m.target_id != a.id and not f.assigned.has(a.id), "a recalled hero is back at the fort, resting, and off the bounty")
	check(Fort.can_order(w, "recall", Vector2.ZERO, a) != "", "nobody needs recalling from the fort")
	# Bolt Volley: every monster in the circle takes a bolt.
	var mobs: Array = []
	for i in 3:
		var mm := w.spawn_monster(lair)
		mm.lair_id = 0
		mm.pos = spot + Vector2(i - 1, 1)
		mobs.append(mm)
	var hps: Array = mobs.map(func(x): return x.hp)
	check(Fort.give_order(w, "bolt_volley", spot, null), "the volley looses")
	var hit := 0
	for i in 3:
		if not mobs[i].alive or mobs[i].hp < hps[i]:
			hit += 1
	check(hit == 3, "every monster under the volley is hit (%d of 3)" % hit)
	check(w.stats.get("orders", 0) == 5, "orders are counted")

## The map: regions round the fort, the Tithe Road and its tracks, landmarks, and lairs where
## their tenants would live.
func test_regions_roads_and_landmarks() -> void:
	print("regions, roads and landmarks")
	check(World.W == Defs.MAP_W and World.H == Defs.MAP_H and World.W * World.H >= 4 * 144 * 108, "the map is four times the size it was (%d x %d)" % [World.W, World.H])
	var crypt_near := 0
	var crypts := 0
	var outlaw_road := 0.0
	var outlaws := 0
	var wolf_road := 0.0
	var wolf_forest := 0.0
	var wolves := 0
	for act in [1, 2, 4]:
		for seed in [1, 2, 3, 11]:
			var w := act_world(act, seed)
			var c := w.castle().pos
			var tag := "act %d seed %d" % [act, seed]
			check(w.regions.size() == 10 and w.region_at(c) == 0 and w.region_name_at(c) == "the Fort Commons", "nine regions round the Fort Commons (%s)" % tag)
			var names := {}
			var seen := {}
			for r: Dictionary in w.regions:
				names[r["name"]] = true
			for y in range(0, World.H, 3):
				for x in range(0, World.W, 3):
					seen[w.region_at(Vector2(x, y))] = true
			check(names.size() == w.regions.size() and seen.size() == w.regions.size(), "every region has its own name and its own ground (%s)" % tag)
			var plan: Dictionary = Defs.ACT_MAPS[act - 1]
			if w.hold() != null:
				check(w.region_data(w.region_at(w.hold().pos))["biome"] == plan["hold"] and w.hold().pos.distance_to(c) >= Defs.BOSS_MIN_DIST,
					"the stronghold stands in its own country, far from the fort (%s: %s, %.0f tiles)" % [tag, w.region_data(w.region_at(w.hold().pos))["biome"], w.hold().pos.distance_to(c)])
			# Roads: every village and the stronghold is on one, and a road is quick going.
			var sites: Array = w.buildings_of("village") + ([w.hold()] if w.hold() != null else []) + w.vault_ids.map(func(id): return w.get_unit(id))
			check(sites.all(func(u): return w.road_distance(u.pos) < 4.0), "a road reaches every village and the act's goal (%s)" % tag)
			check(sites.all(func(u): return not w.astar.get_id_path(w.nearest_passable(Vector2i(c)), w.nearest_passable(Vector2i(u.pos))).is_empty()), "and all of them can be walked to (%s)" % tag)
			# Landmarks: one where each region's track ends, plus ruins on the Tithe Road.
			check(w.landmarks.size() >= w.regions.size() - 1, "every region has a landmark (%s, %d)" % [tag, w.landmarks.size()])
			check(w.landmarks.all(func(l): return w.passable(Vector2i(l["pos"])) and Defs.LANDMARKS.has(l["kind"]) and String(l["name"]) != "" and bool(l["found"]) == w.is_explored(Vector2i(l["pos"]))), "landmarks stand on open ground, named, and unfound unless in plain sight (%s)" % tag)
			check(w.landmarks.any(func(l): return l["kind"] == "ruin"), "the Tithe Road has its ruins (%s)" % tag)
			# Lairs: the kind that lives in that country, tougher the further out.
			for l in w.lairs():
				var d: float = l.pos.distance_to(c)
				if l.def_data().get("boss", false) or l.def_data().get("mark", false) or d < 30.0:
					continue
				var table: Array = Defs.BIOMES[w.region_data(w.region_at(l.pos))["biome"]]["lairs"]
				check(table.any(func(e): return e[0] == l.type_id), "a %s belongs in %s (%s)" % [l.display_name, w.region_name_at(l.pos), tag])
				check(l.level == (1 if d < float(MapGen.level_steps(w)[0]) else (2 if d < float(MapGen.level_steps(w)[1]) else 3)), "lairs further out start tougher (%s: level %d at %.0f tiles)" % [tag, l.level, d])
				check(not w.buildings_of("village").any(func(v): return v.pos.distance_to(l.pos) < 13.0), "no lair on a village's doorstep (%s)" % tag)
				var lm := w.landmark_near(l.pos, 9.5)
				match l.type_id:
					"old_crypt":
						crypts += 1
						if not lm.is_empty() and (Defs.LANDMARKS[lm["kind"]]["lairs"] as Array).has("old_crypt"):
							crypt_near += 1
					"outlaw_hideout":
						outlaws += 1
						outlaw_road += w.road_distance(l.pos)
					"wolf_den":
						wolves += 1
						wolf_road += w.road_distance(l.pos)
						wolf_forest += MapGen._share(w, Vector2i(l.pos) - Vector2i(1, 1), Defs.TERRAIN_FOREST, 4)
	print("    crypts by a graveyard, ruin, stones or vent: %d of %d; outlaws %.1f tiles from a road on average (%d), wolves %.1f (%d), forest round a wolf den %.0f%%" % [
		crypt_near, crypts, outlaw_road / maxf(outlaws, 1), outlaws, wolf_road / maxf(wolves, 1), wolves, 100.0 * wolf_forest / maxf(wolves, 1)])
	check(crypts > 0 and crypt_near * 2 >= crypts, "most crypts stand by a graveyard, a ruin or old stones (%d of %d)" % [crypt_near, crypts])
	check(outlaws > 0 and wolves > 0 and outlaw_road / outlaws < 9.0 and wolf_road / wolves > outlaw_road / outlaws, "outlaws keep near the roads and wolves away from them")
	check(wolf_forest / maxf(wolves, 1) > 0.6, "wolves den in deep forest")
	# Roads are quick, marsh is slow.
	var w := new_world(4)
	var h := Hero.new()
	h.type_id = "fighter"
	h.speed = 2.0
	var dist := {}
	for kind: int in [Defs.TERRAIN_GRASS, Defs.TERRAIN_ROAD, Defs.TERRAIN_MARSH]:
		var p0 := w.castle().pos + Vector2(6.5, 0.5)
		for dx in range(-1, 6):
			w.terrain[int(p0.y) * World.W + int(p0.x) + dx] = kind
		h.pos = p0
		h.path.clear()
		h.path_goal = Vector2i(-999, -999)
		for i in 5:
			w.move_unit(h, p0 + Vector2(4, 0), 0.1)
		dist[kind] = h.pos.distance_to(p0)
	check(dist[Defs.TERRAIN_ROAD] > dist[Defs.TERRAIN_GRASS] * 1.2 and dist[Defs.TERRAIN_MARSH] < dist[Defs.TERRAIN_GRASS] * 0.9, "roads are quick going and marsh is slow (%s)" % dist)
	# Outlaws lurk by the road.
	var w2 := new_world(2)
	var road := w2.nearest_road(w2.castle().pos + Vector2(40, 0))
	var den_at := Vector2i(-1, -1)
	for i in 200:
		var t := Vector2i(road) + Vector2i(w2.rng.randi_range(-6, 6), w2.rng.randi_range(-6, 6))
		if w2._footprint_free(t, 2, 1) and Vector2(t).distance_to(road) > 3.0:
			den_at = t
			break
	var den := w2.add_lair("outlaw_hideout", den_at)
	check(den.haunt.x >= 0.0 and den.haunt.distance_to(den.pos) <= Defs.HAUNT_RANGE and w2.terrain_at(Vector2i(den.haunt)) == Defs.TERRAIN_ROAD, "an outlaw hideout picks a stretch of road to watch")
	check(w2.add_lair("wolf_den", w2.find_spot(w2.castle().pos, 20.0, 30.0, 2)).haunt.x < 0.0, "wolves have no interest in the road")
	# Finding things: landmarks and regions go in the Chronicle once.
	var lm: Dictionary = w2.landmarks.filter(func(l): return not l["found"])[0]
	var n0 := w2.log_entries.size()
	w2.reveal(lm["pos"], 2.0)
	w2._discover()
	w2._discover()
	check(lm["found"] and w2.log_entries.size() == n0 + 1 and String(w2.log_entries[-1]["text"]).contains(lm["name"]), "finding a landmark is news, once (%d -> %d: %s)" % [n0, w2.log_entries.size(), w2.log_entries[-1]["text"]])
	# Saving keeps the lot.
	var path := "user://test_regions.save"
	check(SaveGame.save(w2, path), "a world with regions saves")
	var w3 := SaveGame.load_world(path)
	var kept: bool = w3 != null and w3.region == w2.region and w3.regions.size() == w2.regions.size() and w3.landmarks.size() == w2.landmarks.size()
	check(kept and w3.landmarks.any(func(l): return l["name"] == lm["name"] and l["found"]) and w3.explored_count == w2.explored_count and World.W == Defs.MAP_W, "regions, landmarks and the fog survive a save")
	var den3 := w3.get_unit(den.id) as Lair
	check(den3 != null and den3.haunt == den.haunt and w3.road_distance(den3.haunt) < 2.0, "a lair remembers its haunt, and the roads are still there")
	SaveGame.delete(path)

## The wilds change: lairs raid only what they know of, spread when neglected, move back into
## the old places, and a region left with none goes quiet.
func test_living_wilds() -> void:
	print("the living wilds")
	var w := new_world(9)
	var c := w.castle().pos
	# Raids: an unknown lair keeps to itself, and so does one with nothing of the company's in reach.
	var far: Lair = null
	for l in w.lairs():
		if l.level >= 2 and not l.def_data().get("boss", false) and (far == null or l.pos.distance_to(c) > far.pos.distance_to(c)):
			far = l
	for i in 3:
		w.spawn_monster(far)
	var raiding := func() -> bool: return far.spawned.any(func(id): return w.units[id].raiding)
	for i in 60:
		w._start_raids()
	check(not raiding.call(), "a lair the company has never seen doesn't raid")
	w.reveal(far.pos, 3.0)
	for v in w.buildings(false):
		if v.id != w.castle_id and v.pos.distance_to(far.pos) < Defs.RAID_RANGE + 2.0:
			w._kill(v, null)
	for i in 60:
		w._start_raids()
	check(not raiding.call(), "nor one with nothing of the company's within reach")
	var post := w.add_building("guard_tower", w.find_spot(far.pos, 12.0, 20.0, 1), true)
	for i in 60:
		w._start_raids()
	check(raiding.call(), "build within its reach and it comes calling (%.0f tiles)" % post.pos.distance_to(far.pos))
	# Warbands leave villages the company hasn't found alone.
	var w4 := new_world(9)
	var t := w4._warband_target(w4.hold().pos)
	check(t != null and (t.type_id != "village" or t.visited), "a warband marches on what the company holds, not on villages it has never found")
	# Shelter: a hurt hero far from home makes for a village the company has found.
	var wsh := new_world(9)
	var hero := _hero_for(wsh)
	var home := wsh.castle()
	var inn: Building = null
	for v: Building in wsh.buildings_of("village"):
		if v.pos.distance_to(home.pos) > 50.0 and (inn == null or v.pos.distance_to(home.pos) < inn.pos.distance_to(home.pos)):
			inn = v
	hero.pos = inn.pos + Vector2(4, 0)
	for v: Building in wsh.buildings_of("village"):
		v.visited = false
	check(HeroAI.shelter(wsh, hero, home) == home, "a village nobody has called at is no shelter")
	inn.visited = true
	check(HeroAI.shelter(wsh, hero, home) == inn, "a hero far from the fort shelters at a village the company has found")
	hero.pos = home.pos + Vector2(6, 0)
	check(HeroAI.shelter(wsh, hero, home) == home, "close to the fort they go home")
	# Refill: the new lair is one that belongs where it appears.
	var before := w.lairs().size()
	for i in 6:
		w._spawn_new_lair()
	var fresh: Array = w.lairs().slice(before)
	check(fresh.size() >= 4, "the wilds refill (%d new lairs)" % fresh.size())
	var fits := func(l: Lair) -> bool:
		var table: Array = Defs.BIOMES[w.region_data(w.region_at(l.pos))["biome"]]["lairs"]
		return l.pos.distance_to(c) >= 30.0 and (table.any(func(e): return e[0] == l.type_id) or not w.landmark_near(l.pos, 9.5).is_empty())
	check(fresh.all(fits), "each new lair suits its region or the landmark it moved into")
	# Spread: a full-grown lair the company knows about founds another of its kind nearby.
	w = new_world(9)
	c = w.castle().pos
	var old: Lair = w.lairs()[0]
	w._set_lair_level(old, Defs.LAIR_MAX_LEVEL)
	w.reveal(old.pos, 3.0)
	for l in w.lairs():
		if l != old and l.level >= Defs.LAIR_MAX_LEVEL:
			l.level = Defs.LAIR_MAX_LEVEL - 1
	var count := w.lairs().size()
	for i in 80:
		if w.lairs().size() == count:
			w._spread_lairs()
	var young: Lair = w.lairs()[-1]
	var gap := young.pos.distance_to(old.pos)
	check(w.lairs().size() == count + 1 and young.type_id == old.type_id and young.level == 1 and gap <= Defs.LAIR_SPREAD_DIST[1] + 2.0 and gap >= Defs.LAIR_SPACING,
		"a neglected lair founds another of its kind a short way off (%.0f tiles)" % young.pos.distance_to(old.pos))
	check(String(w.log_entries[-1]["text"]).contains(old.display_name), "and the Chronicle says so")
	while w.lairs().filter(func(l): return not l.is_town()).size() < Defs.MAX_LAIRS:
		w.add_lair("goblin_camp", w.find_spot(c, 30.0, 90.0, 2))
	count = w.lairs().size()
	for i in 40:
		w._spread_lairs()
	check(w.lairs().size() == count, "lairs stop spreading once the wilds are full")
	# Quiet: clear a region and it settles down; its villages do better for it.
	var w5 := new_world(9)
	var reg: Dictionary = w5.regions[1]
	for v in w5.buildings_of("village"):
		if w5.region_at(v.pos) != 1:
			continue
	reg["found"] = true
	for l in w5.lairs_in(1):
		w5._kill(l, null)
	w5._cleanup()
	for i in Defs.QUIET_DAYS - 1:
		w5._update_regions()
	check(not reg["quiet"], "a cleared region isn't quiet on the first morning")
	w5._update_regions()
	check(reg["quiet"] and String(w5.log_entries[-1]["text"]).contains(reg["name"]), "after a few days with no lair a region goes quiet, and the Chronicle notes it")
	var hamlet := w5.add_building("village", w5.find_spot(reg["centre"], 0.0, 10.0, 2), true)
	var away := w5.buildings_of("village").filter(func(v): return not w5.region_data(w5.region_at(v.pos))["quiet"])[0] as Building
	for v: Building in [hamlet, away]:
		v.visited = true
		v.prosperity = 1.0
	w5._new_day()
	check(hamlet.prosperity > away.prosperity, "villages in a quiet region grow faster (%.3f vs %.3f)" % [hamlet.prosperity, away.prosperity])
	var newcomer := w5._settle(1)
	w5._lair_news(newcomer, "lair_settled", {"lair": newcomer.display_name, "region": reg["name"]})
	check(not reg["quiet"] and String(w5.log_entries[-1]["text"]).contains(reg["name"]), "a new lair ends the quiet, and that is news even unseen")
	# Hold's own region never counts as quiet while the hold stands.
	var hr := w5.region_at(w5.hold().pos)
	w5.regions[hr]["found"] = true
	for l in w5.lairs_in(hr):
		if l.id != w5.hold_id:
			w5._kill(l, null)
	w5._cleanup()
	for i in Defs.QUIET_DAYS + 1:
		w5._update_regions()
	check(not w5.regions[hr]["quiet"], "the stronghold's own region is never quiet while it stands")

## A world for one act of the campaign, as if the company had just marched in.
func act_world(act: int, seed := 42, story := {}) -> World:
	var w := World.new()
	w.story = story
	w.setup(seed, act)
	return w

## Kills a unit as a hero's blow would, with that hero on the damage record.
func slay(w: World, target: Unit, by: Hero) -> void:
	target.damage_by[by.id] = 10.0
	target.hp = 0.5
	by.acc = 1000
	var tries := 0
	while target.alive and tries < 50:
		w.strike(by, target, 5000.0)
		tries += 1

func test_campaign() -> void:
	print("the campaign: five acts")
	check(Defs.ACTS.size() == 5, "five acts")
	for i in Defs.ACTS.size():
		var a: Dictionary = Defs.ACTS[i]
		var n := i + 1
		check(Defs.act_text(n, "intro").length() > 100 and not Defs.act_text(n, "intro").contains("{"), "act %d has a briefing" % n)
		if n < Defs.ACTS.size():
			check(Defs.act_text(n, "outro").length() > 100, "act %d has an ending" % n)
		if a["goal"] == "boss":
			check(Defs.MONSTERS.has(a["boss"]) and Defs.MONSTERS[a["boss"]].get("boss", false), "act %d's boss exists" % n)
			check(Defs.LAIRS.has(a["boss_lair"]) and Defs.LAIRS[a["boss_lair"]].get("boss", false), "act %d's stronghold exists" % n)
			check(Defs.MONSTERS.has(Defs.LAIRS[a["boss_lair"]]["monster"]), "act %d's garrison exists" % n)
		else:
			check(Defs.LAIRS.has(a["vault"]) and Defs.LAIRS[a["vault"]].get("mark", false), "act %d's vaults exist" % n)
	for kind in ["slay", "pay", "hire"]:
		check(Defs.ENDINGS.has(kind) and String(Defs.ENDINGS[kind]["text"]).length() > 100, "the %s ending is written" % kind)
	check(Defs.common_lairs().all(func(k): return not Defs.LAIRS[k].get("boss", false) and not Defs.LAIRS[k].get("mark", false)), "random lairs are never strongholds or vaults")
	# Every act's map has its goal on it from day one, far from the fort and reachable on foot.
	for act in range(1, 6):
		for seed in [1, 2, 3, 42]:
			var w := act_world(act, seed)
			var a := w.act_data()
			var c := w.castle().pos
			if a["goal"] == "boss":
				var hold := w.hold()
				var lord := w.boss()
				check(hold != null and hold.type_id == a["boss_lair"] and lord != null and lord.type_id == a["boss"], "act %d: the stronghold and its boss stand (seed %d)" % [act, seed])
				if hold != null:
					check(hold.pos.distance_to(c) >= 34.0 and w.is_explored(Vector2i(hold.pos)), "act %d: the stronghold is far off and on the map (seed %d)" % [act, seed])
					check(not w.astar.get_id_path(w.nearest_passable(Vector2i(c)), w.nearest_passable(Vector2i(hold.pos))).is_empty(), "act %d: the stronghold can be reached on foot (seed %d)" % [act, seed])
				check(w.vault_ids.is_empty() and w.marks_total == 0, "act %d: no vaults (seed %d)" % [act, seed])
			else:
				check(w.hold() == null and w.boss() == null, "act %d: no stronghold (seed %d)" % [act, seed])
				check(w.vault_ids.size() == int(a["vaults"]) and w.marks_total == w.vault_ids.size(), "act %d: %d Cinder Vaults (seed %d)" % [act, w.vault_ids.size(), seed])
				for vid in w.vault_ids:
					var v := w.get_unit(vid)
					check(v.pos.distance_to(c) >= 24.0 and w.is_explored(Vector2i(v.pos)), "act %d: a vault is far off and on the map (seed %d, %.0f tiles)" % [act, seed, v.pos.distance_to(c)])
					check(not w.astar.get_id_path(w.nearest_passable(Vector2i(c)), w.nearest_passable(Vector2i(v.pos))).is_empty(), "act %d: a vault can be reached on foot (seed %d)" % [act, seed])
			if act > 1:
				check(w.log_entries.any(func(e): return String(e["text"]).contains(String(a["title"]))), "act %d: the chronicle opens the act (seed %d)" % [act, seed])
	# The first act's map is the same as before the campaign existed.
	var w1 := new_world(42)
	var w1b := act_world(1, 42)
	check(w1.hold().pos == w1b.hold().pos and w1.lairs().size() == w1b.lairs().size(), "act I is the first level, unchanged")

	# Act III: outlawed. The fort pays nothing, Princess Elowen joins.
	var w := act_world(3, 5)
	var elowen := w.story_hero("elowen")
	check(elowen != null and elowen.type_id == "cleric" and elowen.level == 5 and elowen.display_name == "Princess Elowen", "Princess Elowen joins in act III")
	check(w.log_entries.any(func(e): return String(e["text"]).contains("Elowen")), "the chronicle notes Elowen joining")
	for b in w.buildings_of("village"):
		b.visited = false
	var g0 := w.gold
	w._new_day()
	check(w.gold == g0, "outlawed, the fort earns nothing (%d to %d)" % [g0, w.gold])
	var wa := act_world(1, 5)
	for b in wa.buildings_of("village"):
		b.visited = false
	g0 = wa.gold
	wa._new_day()
	check(wa.gold == g0 + Defs.CASTLE_INCOME, "in act I the fort still pays")
	# Ysolde joins act IV only if no village fell in act III.
	w.stats["villages_lost"] = 0
	w._win_act("test")
	var w4 := World.next_act(w)
	check(w4.act == 4 and w4.story_hero("ysolde") != null and w4.story_hero("ysolde").promoted, "Ysolde Marr joins act IV when every village stood")
	check(w4.story_hero("elowen") != null, "Elowen marches on with the company")
	w = act_world(3, 5)
	w.stats["villages_lost"] = 1
	w._win_act("test")
	check(World.next_act(w).story_hero("ysolde") == null, "Ysolde stays away if a village fell in act III")
	var vt := act_world(3, 6)
	var vill: Building = vt.buildings_of("village")[0]
	vt._kill(vill, null)
	check(int(vt.stats.get("villages_lost", 0)) == 1, "a ruined village is counted")

	# Act IV: interest, and the Marks that slow it.
	w = act_world(4, 7)
	check(w.story_hero("ysolde") == null, "Ysolde only comes when earned")
	check(is_equal_approx(w.interest_rate(), 0.15), "interest starts at 15%")
	w.gold = 10500
	w.last_interest_day = w.day_number() - Defs.INTEREST_EVERY
	w._charge_interest()
	check(w.gold == 10500 - int(10000 * 0.15), "interest takes its share of the chest above the floor (%d)" % w.gold)
	var g1 := w.gold
	w._charge_interest()
	check(w.gold == g1, "interest waits for its day")
	w.gold = 300
	w.last_interest_day = -10
	w._charge_interest()
	check(w.gold == 300, "interest never takes the last few hundred")
	check(act_world(1, 7).interest_rate() == 0.0 and act_world(3, 7).interest_rate() == 0.0, "no interest before act IV")
	var heroes_in := w.heroes()
	var hall := place_near_castle(w, "fighters_guild")
	hall.built = true
	w.gold = 5000
	var hh := w.recruit(hall)
	var first_vault := w.get_unit(w.vault_ids[0])
	var f := w.place_flag("attack", first_vault, Vector2.ZERO, 500)
	f.assigned.append(hh.id)
	hh.flag_id = f.id
	var hero_gold := hh.gold
	slay(w, first_vault, hh)
	check(w.marks_recovered == 1 and w.vault_ids.size() == 2 and not w.game_over, "razing a vault recovers a Mark")
	check(is_equal_approx(w.interest_rate(), 0.15 - Defs.INTEREST_PER_MARK), "each Mark slows the interest")
	check(hh.gold > hero_gold and not f.active, "the bounty on a vault pays")
	check(w.log_entries.any(func(e): return String(e["text"]).contains("Sovereign Mark")), "the chronicle notes the Mark")
	while not w.vault_ids.is_empty():
		slay(w, w.get_unit(w.vault_ids[0]), hh)
	check(w.victory and w.game_over and w.act_won() and not w.campaign_over(), "recovering every Mark wins act IV, and act V follows")
	check(w.marks_recovered == 3, "three Marks recovered")

	# Act II: the Gilded Lances poach bounties left untaken.
	w = act_world(2, 8)
	var lair: Lair = null
	for l in w.lairs():
		if l.id != w.hold_id:
			lair = l
			break
	var lf := w.place_flag("attack", lair, Vector2.ZERO, 300)
	var gold_after_post := w.gold
	var lord_flag := w.place_flag("attack", w.boss(), Vector2.ZERO, 500)
	w.time += Defs.DAY_LENGTH * (Defs.LANCES_POACH_DAYS + 1)
	for i in 30:
		w._lances_poach()
		if not lf.active:
			break
	check(not lf.active and not lair.alive, "the Gilded Lances clear an untaken bounty's target")
	check(w.gold == gold_after_post - 500, "and keep the reward")
	check(lord_flag.active and w.boss() != null, "they never touch the act's boss")
	check(int(w.stats.get("poached", 0)) == 1 and w.log_entries.any(func(e): return String(e["text"]).contains("Gilded Lances")), "the chronicle notes the poaching")
	# A bounty a hero has taken is safe.
	var hall2 := place_near_castle(w, "fighters_guild")
	hall2.built = true
	w.gold = 5000
	var taker := w.recruit(hall2)
	var lair2: Lair = null
	for l in w.lairs():
		if l.id != w.hold_id and l.alive:
			lair2 = l
			break
	var tf := w.place_flag("attack", lair2, Vector2.ZERO, 300)
	tf.assigned.append(taker.id)
	tf.created_day -= 10.0
	for i in 30:
		w._lances_poach()
	check(tf.active and lair2.alive, "a bounty a hero has taken is never poached")
	check(act_world(1, 8).act_data().get("rule", "") != "lances", "no Lances in act I")

	# Act V: the Steward, then the dragon, and three ways to end it.
	w = act_world(5, 9, {"ysolde": true})
	hall = place_near_castle(w, "fighters_guild")
	hall.built = true
	w.gold = 50000
	hh = w.recruit(hall)
	var steward := w.boss()
	check(steward != null and steward.type_id == "steward", "Corvane holds the Hoard Gate")
	slay(w, steward, hh)
	check(not w.game_over and w.dragon_awake and w.boss() != null and w.boss().type_id == "dragon", "slaying the Steward wakes Morvaunt")
	check(w.boss().pos.distance_to(w.gate_pos) < 2.0, "she wakes at the gate")
	check(w.can_settle("hire") != "", "without Elowen there's no hiring her (%s)" % w.can_settle("hire"))
	check(w.can_settle("pay") == "", "the debt can be paid")
	w.gold = Defs.DEBT_PAY - 1
	check(w.can_settle("pay") != "" and not w.settle("pay"), "paying takes the full sum")
	w.gold = Defs.DEBT_PAY + 100
	check(w.settle("pay") and w.game_over and w.victory and w.ending == "pay" and w.campaign_over(), "paying the debt ends the campaign")
	check(w.gold == 100, "the debt is paid from the war chest")
	# Hiring needs Elowen.
	w = act_world(5, 9)
	w.add_story_hero(Defs.ACTS[2]["joins"][0])
	w.gold = 50000
	hall = place_near_castle(w, "fighters_guild")
	hall.built = true
	hh = w.recruit(hall)
	slay(w, w.boss(), hh)
	var df := w.place_flag("attack", w.boss(), Vector2.ZERO, 1000)
	var g2 := w.gold
	check(w.can_settle("hire") == "" and w.settle("hire"), "with Elowen, Morvaunt can be hired")
	check(w.ending == "hire" and w.campaign_over() and not df.active and w.gold == g2 - Defs.DEBT_HIRE + 1000, "hiring her ends the campaign and refunds her bounty")
	# Or slay her.
	w = act_world(5, 10)
	w.gold = 50000
	hall = place_near_castle(w, "fighters_guild")
	hall.built = true
	hh = w.recruit(hall)
	slay(w, w.boss(), hh)
	slay(w, w.boss(), hh)
	check(w.ending == "slay" and w.victory and w.campaign_over(), "slaying Morvaunt ends the campaign")
	check(hh.title != "", "the dragon's bane gets a title (%s)" % hh.title)
	check(w.can_settle("pay") != "", "nothing to settle once it's over")

	# Marching on: the veterans, the Captain and the war chest carry over.
	w = act_world(1, 11)
	hall = place_near_castle(w, "fighters_guild")
	hall.built = true
	w.gold = 50000
	var crew: Array[Hero] = []
	for i in 6:
		var r := w.recruit(hall) if i < 4 else null
		if r == null:
			var hall3 := place_near_castle(w, "fencing_hall")
			hall3.built = true
			r = w.recruit(hall3)
		r.level = 2 + i
		r.recompute_stats()
		crew.append(r)
	crew[5].change_relation(crew[4].id, 60.0)
	crew[4].change_relation(crew[0].id, 30.0)
	w.monarch().level = 4
	w.gold = 321
	w.research_done.append("muster_rolls")
	slay(w, w.boss(), crew[5])
	check(w.act_won(), "act I won")
	var going := World.veterans_of(w)
	check(going.size() == Defs.VETERANS and going.has(crew[5]) and not going.has(crew[0]), "the best %d heroes march on" % Defs.VETERANS)
	var n2 := World.next_act(w)
	check(n2.act == 2 and not n2.game_over and not n2.victory and n2.seed_value != w.seed_value, "act II is a new map")
	check(n2.heroes().size() == Defs.VETERANS, "the veterans arrive (%d)" % n2.heroes().size())
	var ids := {}
	for u in n2.units.values():
		check(not ids.has(u.id), "unit ids are unique after marching on")
		ids[u.id] = true
	var top: Hero = null
	for h in n2.heroes():
		if h.display_name == crew[5].display_name:
			top = h
	check(top != null and top.level == crew[5].level and top.guild_id == 0 and top.flag_id == 0 and top.hp == top.max_hp, "a veteran keeps their level and starts fresh")
	var friend_id := -1
	for h in n2.heroes():
		if h.display_name == crew[4].display_name:
			friend_id = h.id
	check(top != null and top.relations.size() == 1 and top.relations.has(friend_id), "friendships carry over with the right ids")
	check(n2.gold == Defs.ACT_START_GOLD, "a thin war chest is topped up to %d" % Defs.ACT_START_GOLD)
	check(n2.monarch().level == 4 and n2.research_done.has("muster_rolls"), "the Captain's level and research carry over")
	check(int(n2.campaign.get("days", 0)) == w.day_number() and int(n2.campaign.get("monster_kills", 0)) == int(w.stats["monster_kills"]), "the campaign keeps its totals")
	check(n2.heroes().all(func(h): return h.history.size() > 0 and h.history[-1].contains("Greywater")), "veterans remember marching on")
	n2.run_for(Defs.DAY_LENGTH * 2.0)
	check(not n2.game_over and n2.heroes().size() >= 1, "act II runs")
	# Hask's death weighs on act III.
	n2._win_act("test")
	var morale_before := {}
	for h in n2.heroes():
		morale_before[h.display_name] = h.morale
	var n3 := World.next_act(n2)
	var veterans3 := n3.heroes().filter(func(h): return not h.has_meta("story"))
	check(not veterans3.is_empty() and veterans3.all(func(h): return is_equal_approx(h.morale, maxf(0.0, float(morale_before[h.display_name]) - 20.0))), "Hask's death lowers morale in act III")

	# Saving and loading in the middle of the campaign.
	w = act_world(4, 12)
	slay(w, w.get_unit(w.vault_ids[0]), _hero_for(w))
	w.story["ysolde"] = true
	var spath := "user://test_campaign.save"
	check(SaveGame.save(w, spath), "act IV saves")
	var back := SaveGame.load_world(spath)
	check(back != null and back.act == 4 and back.marks_recovered == 1 and back.vault_ids.size() == 2 and back.marks_total == 3 and bool(back.story.get("ysolde", false)), "the act, its Marks and the story survive a save")
	var hdr := SaveGame.read_header(spath)
	check(int(hdr.get("act", 0)) == 4 and not bool(hdr.get("campaign_over", true)), "the save header knows the act")
	# A won act still counts as a campaign in progress.
	w = act_world(2, 13)
	w._win_act("test")
	SaveGame.save(w, spath)
	hdr = SaveGame.read_header(spath)
	check(bool(hdr.get("game_over", false)) and not bool(hdr.get("campaign_over", true)), "a won act is a campaign in progress")
	back = SaveGame.load_world(spath)
	check(back.act_won() and World.next_act(back).act == 3, "loading a won act marches on")
	w = act_world(5, 13)
	w.end_campaign("pay")
	SaveGame.save(w, spath)
	check(bool(SaveGame.read_header(spath).get("campaign_over", false)), "a finished campaign is over")
	SaveGame.delete(spath)

## The Veterans' Roll: the Captain picks who marches on, the rest wait on the Roll for a rehire.
func test_veterans_roll() -> void:
	print("veterans' roll")
	var w := act_world(1, 21)
	w.gold = 50000
	var crew: Array[Hero] = []
	for i in 7:
		var r := _roll_recruit(w)
		r.level = 2 + i
		r.recompute_stats()
		crew.append(r)
	# crew[6] is the best, crew[0] the weakest. crew[1] is close friends with crew[6].
	w._change_relation(crew[1].id, crew[6].id, 70.0)
	crew[1].gear_slots["body"] = "oathplate"
	slay(w, w.boss(), crew[6])
	check(w.act_won(), "act I won")
	var default_ids := w.march_pick_ids()
	check(default_ids.size() == Defs.VETERANS and default_ids.has(crew[6].id) and not default_ids.has(crew[1].id), "the muster starts with the default four ticked")
	check(not w.toggle_march(crew[1].id), "a fifth hero can't be ticked")
	check(w.toggle_march(crew[3].id) and w.toggle_march(crew[1].id), "untick one, tick another")
	var ids := w.march_pick_ids()
	check(ids.size() == 4 and ids.has(crew[1].id) and not ids.has(crew[3].id), "the Captain's pick stands (%s)" % str(ids))
	var loyalty_before := crew[1].loyalty
	# The pick survives a save on the victory screen.
	var spath := "user://test_roll.save"
	check(SaveGame.save(w, spath), "a won act with a muster pick saves")
	var back := SaveGame.load_world(spath)
	check(back != null and back.march_picked and back.march_pick_ids() == ids, "the muster pick survives a save")

	var n2 := World.next_act(w)
	var names2 := n2.heroes().map(func(h): return h.display_name)
	check(names2.has(crew[1].display_name) and not names2.has(crew[3].display_name) and n2.heroes().size() == 4, "the picked heroes march on")
	check(n2.roll.size() == 3, "the other three wait on the Roll (%d)" % n2.roll.size())
	check(w.roll.is_empty(), "nobody can be rehired in the act they were left behind")
	var f1: Hero = n2.heroes().filter(func(h): return h.display_name == crew[1].display_name)[0]
	check(is_equal_approx(f1.loyalty, minf(100.0, loyalty_before + Defs.MARCH_LOYALTY)), "marching on lifts loyalty")
	var e3 := n2.roll_find(crew[3].uid)
	check(not e3.is_empty() and int(e3["level"]) == crew[3].level and int(e3["left_act"]) == 1, "a Roll entry keeps the hero's level")
	check(World.rehire_cost(e3) == crew[3].level * Defs.ROLL_FEE_PER_LEVEL, "rehiring costs %d gold a level" % Defs.ROLL_FEE_PER_LEVEL)
	check(World.rehire_cost({"level": 10, "promoted": true}) == 650, "a promoted level 10 costs 650")
	check(n2.log_entries.any(func(l): return String(l["text"]).contains(crew[3].display_name)), "the Chronicle names who stayed behind")

	# Act II: crew[3] stays on the Roll; crew[1]'s friend crew[6] marches again into act III. Let crew[0] go.
	n2.gold = 5000
	var e0 := n2.roll_find(crew[0].uid)
	check(n2.release(crew[0].uid) and n2.roll_find(crew[0].uid).is_empty(), "a veteran can be released")
	check(not e0.is_empty(), "the released veteran was on the Roll")
	n2._win_act("test")
	var n3 := World.next_act(n2)
	check(n3.roll.size() == 2, "the Roll carries over, and the newly left join it (%d)" % n3.roll.size())
	check(not n3.roll_find(crew[3].uid).is_empty(), "a veteran left in act I still waits in act III")

	# The Roll keeps a hero's legendary piece out of the loot pool.
	var w2 := act_world(1, 22)
	w2.gold = 50000
	var team: Array[Hero] = []
	for i in 6:
		var r := _roll_recruit(w2)
		r.level = 2 + i
		r.recompute_stats()
		team.append(r)
	team[0].gear_slots["body"] = "oathplate"
	w2._change_relation(team[0].id, team[5].id, 70.0)
	slay(w2, w2.boss(), team[5])
	var m2 := World.next_act(w2)
	var le := m2.roll_find(team[0].uid)
	check(World.roll_legendaries(le) == ["oathplate"] and m2.legendary_gear_out().has("oathplate"), "a veteran on the Roll keeps their legendary piece")
	var bond: float = le["bonds"].get(team[5].uid, 0.0)
	check(is_equal_approx(bond, 70.0 - Defs.LEFT_BEHIND_COOL), "a friend left behind cools by %d toward a friend who marched (%.0f)" % [int(Defs.LEFT_BEHIND_COOL), bond])
	# Rehiring: paid now, arrives at the next dawn.
	m2.gold = 1000
	var cost := World.rehire_cost(le)
	check(m2.can_rehire(team[0].uid) == "" and m2.rehire(team[0].uid), "a veteran can be rehired")
	check(m2.gold == 1000 - cost and bool(le["coming"]), "the fee is paid up front")
	check(m2.can_rehire(team[0].uid) != "", "nobody is rehired twice")
	check(not m2.heroes().any(func(h): return h.uid == team[0].uid), "they're not here yet")
	m2.run_for(Defs.DAY_LENGTH * 1.05)
	var back0: Hero = null
	for h in m2.heroes():
		if h.uid == team[0].uid:
			back0 = h
	check(back0 != null, "the rehired veteran arrives at dawn")
	check(m2.roll_find(team[0].uid).is_empty(), "and leaves the Roll")
	if back0 != null:
		check(back0.level == team[0].level and back0.gear_slots.get("body", "") == "oathplate" and back0.growth_grades == team[0].growth_grades, "a rehired veteran keeps level, gear and growth")
		var friend := m2._hero_by_uid(team[5].uid)
		check(friend != null and back0.relation(friend.id) > 60.0 and friend.relation(back0.id) > 60.0, "old friends know each other again")
		check(back0.guild_id == 0, "a rehired veteran belongs to no guild")
	# Release sends a legendary to the Wagon.
	var w3 := act_world(1, 23)
	w3.gold = 50000
	var trio: Array[Hero] = []
	for i in 6:
		var r := _roll_recruit(w3)
		r.level = 2 + i
		r.recompute_stats()
		trio.append(r)
	trio[0].bag.append("oathplate")
	slay(w3, w3.boss(), trio[5])
	var m3 := World.next_act(w3)
	check(m3.release(trio[0].uid) and m3.wagon_pending == ["oathplate"], "a released veteran's legendary heads for the Wagon")
	var wag := place_near_castle(m3, "trading_wagon")
	wag.built = true
	m3.run_for(Defs.DAY_LENGTH * 1.05)
	check(m3.wagon.any(func(l): return l["item"] == "oathplate") and m3.wagon_pending.is_empty(), "the Wagon lists it at dawn")
	# A rehire still on the road when the act ends is refunded.
	var e1 := m3.roll_find(trio[1].uid)
	m3.gold = 2000
	m3.rehire(trio[1].uid)
	m3._win_act("test")
	var m4 := World.next_act(m3)
	check(m4.gold == maxi(2000, Defs.ACT_START_GOLD) and not bool(m4.roll_find(trio[1].uid).get("coming", true)), "a rehire cut short by the act's end is refunded")
	check(not e1.is_empty(), "the refunded veteran was on the Roll")

	# The Roll's cap: the lowest level leaves.
	var w5 := act_world(1, 24)
	w5.gold = 90000
	var many: Array[Hero] = []
	for i in 18:
		var r := _roll_recruit(w5)
		r.level = 1 + i
		r.recompute_stats()
		many.append(r)
	slay(w5, w5.boss(), many[17])
	var m5 := World.next_act(w5)
	check(m5.roll.size() == Defs.ROLL_MAX, "the Roll holds %d (%d)" % [Defs.ROLL_MAX, m5.roll.size()])
	check(m5.roll_find(many[0].uid).is_empty() and m5.roll_find(many[1].uid).is_empty() and not m5.roll_find(many[2].uid).is_empty(), "the lowest levels leave a full Roll")
	# Long March: one more marches on.
	var w6 := act_world(1, 25)
	w6.gold = 90000
	for i in 7:
		_roll_recruit(w6)
	w6.research_done.append("long_march")
	check(w6.march_limit() == Defs.VETERANS + 1, "Long March adds a marcher")
	slay(w6, w6.boss(), w6.heroes()[0])
	check(World.next_act(w6).heroes().size() == Defs.VETERANS + 1, "five march on with Long March")
	# The Roll survives a save.
	check(SaveGame.save(m5, spath), "an act with a Roll saves")
	back = SaveGame.load_world(spath)
	check(back != null and back.roll.size() == Defs.ROLL_MAX and back.next_uid == m5.next_uid, "the Roll survives a save")
	check(back.can_rehire(many[5].uid) == "" and back.rehire(many[5].uid), "a loaded Roll can still be rehired from")
	back.run_for(Defs.DAY_LENGTH * 1.05)
	check(back._hero_by_uid(many[5].uid) != null, "a veteran rehired from a loaded save arrives")
	SaveGame.delete(spath)

## A level 10 fighter for the Roll tests, from a Fighters' Guild with room (a new one when full).
func _roll_recruit(w: World) -> Hero:
	w.gold += 1000
	for g in w.buildings_of("fighters_guild"):
		if w.can_recruit(g) == "":
			var h0 := w.recruit(g)
			h0.level = 10
			h0.recompute_stats()
			return h0
	return _hero_for(w)

## Rival shrines: two of three, blessings, sole devotion, the price of switching, and the casters' skills.
func test_rival_shrines() -> void:
	print("rival shrines")
	check(Defs.HERO_CLASSES["monk"]["guild"] == "lamp_chapel" and Defs.HERO_CLASSES["mage"]["guild"] == "kindlers_hearth" and Defs.HERO_CLASSES["shaman"]["guild"] == "hollow_grove", "each caster has a shrine")
	check(not (Defs.BUILDINGS["temple"]["recruits"] as Array).has("monk"), "Monks have left the Temple")
	check(not Defs.BUILDINGS.has("mage_tower") and not Defs.BUILDINGS.has("hedge_lodge"), "the shrines replace the Mage Tower and Hedge Lodge")
	check(Defs.GUILD_SKILLS["kindlers_hearth"] == ["kindling", "ember_burst"] and Defs.GUILD_SKILLS["hollow_grove"] == ["blood_price", "hex"], "the Hearth and Grove teach the old tower and lodge skills")
	check(not Defs.SKILLS["devotion"].has("smite"), "the Temple's Devotion keeps only its healing half")
	var w := new_world(31)
	w.gold = 100000
	var hearth := place_near_castle(w, "kindlers_hearth")
	var grove := place_near_castle(w, "hollow_grove")
	check(hearth != null and grove != null, "two shrines can be raised")
	check(w.can_place_building("lamp_chapel", Vector2i(w.castle().pos) + Vector2i(5, 5)).contains("Only 2 shrines"), "a third can't (%s)" % w.can_place_building("lamp_chapel", Vector2i(w.castle().pos) + Vector2i(5, 5)))
	check(place_near_castle(w, "lamp_chapel") == null, "and isn't")
	w.run_for(15.0)
	# Rival shrines' heroes start cooler toward each other.
	var mage := w.recruit(hearth)
	var shaman := w.recruit(grove)
	check(is_equal_approx(shaman.relation(mage.id), -Defs.SHRINE_RIVAL_COOL) and is_equal_approx(mage.relation(shaman.id), -Defs.SHRINE_RIVAL_COOL), "rival shrines' heroes start %d cooler" % int(Defs.SHRINE_RIVAL_COOL))
	# Blessings: with two shrines, single strength.
	check(is_equal_approx(Shrines.work_speed(w), 1.0 + Defs.KINDLED_SPEED), "Kindled Hearths speeds up the Fort's work")
	check(is_equal_approx(Shrines.lair_gold_mult(w), 1.0 + Defs.HOLLOW_BARGAIN), "Hollow Bargain raises lair gold")
	check(Shrines.night_sight(w) == 0.0, "no Lamplight without a Lamp Chapel")
	w.gold = 5000
	w.start_research("muster_rolls")
	var left0 := w.research_left
	w.tick(Defs.DAY_LENGTH * 0.1)
	check(is_equal_approx(left0 - w.research_left, 0.1 * (1.0 + Defs.KINDLED_SPEED)), "research runs %d%% faster (%.3f)" % [int(Defs.KINDLED_SPEED * 100), left0 - w.research_left])
	# A shrine burns: the third may be raised, and the burned shrine's heroes take it badly.
	var loyal0 := shaman.loyalty
	grove.hp = 0.0
	grove.alive = false
	w._on_building_destroyed(grove, null)
	w._cleanup()
	check(w.shrines_burned.has("hollow_grove"), "the burned shrine is remembered")
	w.gold = 100000
	var chapel := place_near_castle(w, "lamp_chapel")
	check(chapel != null, "with one shrine gone, the third can be raised")
	check(is_equal_approx(shaman.loyalty, maxf(0.0, loyal0 - Defs.SHRINE_SWITCH_LOYALTY)), "the Grove's heroes lose %d loyalty when the company switches patrons" % int(Defs.SHRINE_SWITCH_LOYALTY))
	check(w.shrines_burned.is_empty(), "the price is paid once")
	check(w.log_entries.any(func(l): return String(l["text"]).contains(shaman.display_name)), "the Chronicle notices")
	check(shaman.alive and w.heroes().has(shaman), "a Shaman whose shrine burned stays and fights")
	# Rebuilding the same shrine costs nothing.
	var w2 := new_world(32)
	w2.gold = 100000
	var g2 := place_near_castle(w2, "hollow_grove")
	w2.run_for(15.0)
	var s2 := w2.recruit(g2)
	var l2 := s2.loyalty
	g2.alive = false
	w2._on_building_destroyed(g2, null)
	w2._cleanup()
	place_near_castle(w2, "hollow_grove")
	check(is_equal_approx(s2.loyalty, l2) and w2.shrines_burned.is_empty(), "rebuilding your own shrine costs no loyalty")
	# Sole devotion: one shrine alone for a day doubles its blessing.
	var w3 := new_world(33)
	w3.gold = 100000
	var lc := place_near_castle(w3, "lamp_chapel")
	lc.built = true
	w3.tick(World.STEP)
	check(is_equal_approx(Shrines.blessing(w3, "lamp_chapel"), 1.0), "a new shrine blesses once")
	w3.run_for(Defs.DAY_LENGTH * 1.1)
	check(is_equal_approx(Shrines.blessing(w3, "lamp_chapel"), 2.0) and w3.shrine_devoted, "alone for a day, its blessing doubles")
	check(w3.log_entries.any(func(l): return String(l["text"]).contains("Aubrel")), "the Chronicle marks the devotion")
	var skel := w3.spawn_monster(w3.lairs()[0], "skeleton")
	check(is_equal_approx(Shrines.undead_bonus(w3, skel), Defs.LAMPLIGHT_UNDEAD * 2.0), "doubled Lamplight: %d%% against the undead" % int(Defs.LAMPLIGHT_UNDEAD * 200))
	w3.time = Defs.DAY_LENGTH * 2.0 + Defs.DAY_LENGTH * 0.95
	if w3.is_night():
		check(is_equal_approx(Shrines.night_sight(w3), Defs.LAMPLIGHT_SIGHT * 2.0), "doubled Lamplight: further sight at night")
	var second := place_near_castle(w3, "hollow_grove")
	w3.tick(World.STEP)
	check(second != null and is_equal_approx(Shrines.blessing(w3, "lamp_chapel"), 1.0), "a second shrine ends sole devotion")
	# The Lamp Chapel teaches Monks Lamp-Oath and Dawn Litany.
	var w4 := new_world(34)
	w4.gold = 100000
	w4.fort_rank = Fort.max_rank()
	var ch := place_near_castle(w4, "lamp_chapel")
	w4.run_for(15.0)
	var monk := w4.recruit(ch)
	check(monk != null and monk.type_id == "monk", "the Lamp Chapel recruits Monks")
	Fort.upgrade(w4, ch)
	Fort.update(w4, Defs.DAY_LENGTH * 1.1)
	Fort.upgrade(w4, ch)
	Fort.update(w4, Defs.DAY_LENGTH * 2.1)
	check(monk.has_skill("lamp_oath") and monk.has_skill("dawn_litany"), "Monks learn Lamp-Oath and Dawn Litany")
	var bone := w4.spawn_monster(w4.lairs()[0], "skeleton")
	bone.pos = monk.pos + Vector2(1.0, 0)
	check(Skills.damage_mult(w4, monk, bone) >= 1.0 + Defs.SKILLS["lamp_oath"]["smite"], "Lamp-Oath hits the undead harder")
	monk.skill_ready.erase("dawn_litany")
	Skills.on_swing(w4, monk, bone)
	check(bone.has_buff("dim", w4.time) and is_equal_approx(Skills.hit_bonus(w4, bone), -Defs.DIM_HIT), "Dawn Litany dims nearby foes")
	# Old saves: the Mage Tower and Hedge Lodge become their shrines.
	var old := {"class": "Building", "props": {"type_id": "mage_tower", "display_name": "Mage Tower", "kind": "building"}, "meta": {}}
	var ob := SaveGame._make_unit(old) as Building
	check(ob != null and ob.type_id == "kindlers_hearth" and ob.display_name == "Kindler's Hearth", "an old Mage Tower loads as the Kindler's Hearth")
	var old2 := {"class": "Building", "props": {"type_id": "hedge_lodge", "display_name": "Hedge Lodge", "kind": "building"}, "meta": {}}
	check((SaveGame._make_unit(old2) as Building).type_id == "hollow_grove", "an old Hedge Lodge loads as the Hollow Grove")

## A finished guild at the given level, with n heroes of its first class standing at the fort.
func _power_guild(w: World, type: String, level: int, n: int) -> Array:
	var g := place_near_castle(w, type) if Shrines.can_place(w, type) == "" else force_building(w, type)
	g.built = true
	g.level = level
	var hs: Array = []
	for i in n:
		w.gold += 1000
		var h := w.recruit(g)
		h.level = 8
		h.recompute_stats()
		h.hp = h.max_hp
		h.pos = w.castle().pos + Vector2(2.0 + i, 3.0)
		h.last_pos = h.pos
		hs.append(h)
	return [g, hs]

## Guild special powers: one per guild, bought at level 2, carried out by the guild's own heroes.
func test_guild_powers() -> void:
	print("guild powers")
	for t: String in Defs.POWERS:
		var pd: Dictionary = Defs.POWERS[t]
		check(Defs.BUILDINGS.has(t) and Defs.BUILDINGS[t].has("recruits") and int(pd["cost"]) > 0 and Chronicle.ENTRIES.has("power_" + String(pd["key"])), "%s has a power with a price and a Chronicle line" % t)
	for t: String in Defs.BUILDINGS:
		if Defs.BUILDINGS[t].has("recruits"):
			check(Defs.POWERS.has(t), "%s, a guild, has a power" % t)
	check(not Defs.POWERS.has("market") and not Defs.POWERS.has("guard_tower") and not Defs.POWERS.has("trading_wagon"), "the Market, Wagon and Guard Tower have none")
	var w := new_world(41)
	w.fort_rank = Fort.max_rank()
	w.gold = 100000
	var c := w.castle()
	w.reveal(c.pos, 20)
	# Unlock, price, wait.
	var bar: Array = _power_guild(w, "barracks", 1, 2)
	var barracks: Building = bar[0]
	var knights: Array = bar[1]
	check(Powers.can_use(w, barracks, Vector2.ZERO, c).contains("level 2"), "a power opens at guild level 2")
	barracks.level = 2
	check(Powers.answerers(w, barracks).size() == 2, "the card can say how many would answer")
	var g0 := w.gold
	check(Powers.use(w, barracks, Vector2(-1, -1), c), "Muster at the Gate is given")
	check(w.gold == g0 - 160, "it's paid up front")
	check(Powers.can_use(w, barracks, Vector2.ZERO, c).contains("Ready again"), "once a day per guild")
	check(is_equal_approx(Powers.wait(w, barracks), Defs.DAY_LENGTH), "a level 2 guild waits a day")
	barracks.level = 3
	check(is_equal_approx(Powers.wait_after(barracks), Defs.DAY_LENGTH * Defs.POWER_WAIT_L3), "a level 3 guild waits two thirds of a day")
	check(knights.all(func(h): return h.call_key == "muster" and h.goal == "call"), "every Knight answers")
	w.run_for(20.0)
	check(knights.all(func(h): return h.goal == "call" and h.pos.distance_to(c.pos) < c.radius + 4.0), "the Knights stand guard at the Fort")
	var raider := w.make_monster("goblin", 1, c.pos + Vector2(3.5, 0))
	w.run_for(12.0)
	check(not raider.alive or raider.hp < raider.max_hp, "and go after what comes near")
	w.run_for(Defs.DAY_LENGTH)
	check(knights.all(func(h): return h.call_key == ""), "the muster ends after a day")
	# A hero on a Defend bounty finishes that instead; a hero with nobody free can't be called.
	var w2 := new_world(42)
	w2.fort_rank = Fort.max_rank()
	w2.gold = 100000
	w2.reveal(w2.castle().pos, 20)
	var fen: Array = _power_guild(w2, "fencing_hall", 2, 2)
	var hall: Building = fen[0]
	var myr: Array = fen[1]
	var flag := w2.place_flag("defend", w2.castle(), Vector2.ZERO, 200)
	(myr[0] as Hero).flag_id = flag.id
	(myr[0] as Hero).goal = "flag"
	flag.assigned.append(myr[0].id)
	var prey := w2.make_monster("goblin", 1, w2.castle().pos + Vector2(6, 2))
	prey.max_hp = 400.0
	prey.hp = 400.0
	check(Powers.answerers(w2, hall).size() == 1, "a hero on a Defend bounty doesn't answer")
	check(Powers.can_use(w2, hall, Vector2.ZERO, null) != "", "Open Challenge needs a monster")
	check(Powers.use(w2, hall, Vector2(-1, -1), prey), "Open Challenge is given")
	check(myr[1].call_key == "challenge" and myr[0].call_key == "" and myr[0].flag_id == flag.id, "only the free Myrmidon goes")
	var xp0: int = (myr[1] as Hero).xp + (myr[1] as Hero).level * 100000
	prey.hp = 1.0
	slay(w2, prey, myr[1])
	w2.run_for(1.0)
	check(not prey.alive and myr[1].call_key == "", "the challenge ends when the monster dies")
	check((myr[1] as Hero).xp + (myr[1] as Hero).level * 100000 > xp0 and w2.log_entries.any(func(l): return String(l["text"]).contains("Open Challenge")), "the killer earns the challenge's xp")
	(myr[1] as Hero).goal = "flee"
	hall.power_ready = 0.0
	var prey2 := w2.make_monster("goblin", 1, w2.castle().pos + Vector2(6, 2))
	check(Powers.can_use(w2, hall, Vector2.ZERO, prey2).contains("free to answer"), "with nobody free, the power can't be bought")
	# Ride Out: Cavaliers ride into the fog and uncover it.
	var w3 := new_world(43)
	w3.fort_rank = Fort.max_rank()
	w3.gold = 100000
	var st: Array = _power_guild(w3, "cavalry_stable", 2, 1)
	var far := Vector2(w3.nearest_passable(Vector2i(w3.castle().pos + Vector2(22, 0)))) + Vector2(0.5, 0.5)
	var seen0 := w3.is_explored(Vector2i(far + Vector2(6, 0)))
	check(Powers.use(w3, st[0], far, null), "Ride Out can aim into the fog")
	w3.run_for(60.0)
	check(not seen0 and w3.is_explored(Vector2i(far + Vector2(6, 0))) and st[1][0].call_key == "", "the Cavalier uncovers the land around the spot")
	# Hold the Line and Volley Call reach only heroes near the spot.
	var fg: Array = _power_guild(w3, "fighters_guild", 2, 2)
	var f0: Hero = fg[1][0]
	var f1: Hero = fg[1][1]
	f1.pos = w3.castle().pos + Vector2(14, 0)
	check(Powers.use(w3, fg[0], f0.pos, null), "Hold the Line is given")
	check(f0.has_buff("hold", w3.time) and not f1.has_buff("hold", w3.time), "only Fighters within 8 tiles hold")
	check(is_equal_approx(Powers.hold_def(w3, f0), Defs.HOLD_DEF), "they gain +3 defence")
	f0.hp = f0.max_hp * 0.05
	f0.last_hit_time = w3.time
	HeroAI.update(w3, f0, World.STEP)
	check(f0.goal != "flee", "and won't flee")
	f0.hp = f0.max_hp
	var ar: Array = _power_guild(w3, "archery_range", 2, 2)
	var mark := w3.make_monster("goblin", 1, w3.castle().pos + Vector2(7, 3))
	mark.max_hp = 2000.0
	mark.hp = 2000.0
	for a: Hero in ar[1]:
		a.acc = 1000.0
	w3.reveal(w3.castle().pos + Vector2(40, 0), 3)
	check(Powers.can_use(w3, ar[0], w3.castle().pos + Vector2(40, 0), null).contains("within"), "Volley Call needs Archers near the spot")
	check(Powers.use(w3, ar[0], mark.pos, null) and mark.hp < 2000.0, "Volley Call hits what stands on the spot")
	# Vigil: the Temple's healers go to a hurt hero and heal them.
	var tp: Array = _power_guild(w3, "temple", 2, 1)
	f0.hp = f0.max_hp * 0.3
	f0.goal = "idle"
	check(Powers.use(w3, tp[0], Vector2(-1, -1), f0), "Vigil is given")
	var hp0 := f0.hp
	for i in int(20.0 / World.STEP):
		f0.think_timer = 5.0
		w3.tick(World.STEP)
	check(f0.hp > hp0 + f0.max_hp * 0.1, "the healers keep vigil and heal (%.0f to %.0f)" % [hp0, f0.hp])
	w3.run_for(Defs.VIGIL_SECONDS + 5.0)
	check(tp[1][0].call_key == "", "the vigil ends after 30 seconds")
	# Consecrate: ground where the undead take more damage and a crypt stops spawning.
	var w4 := new_world(44)
	w4.fort_rank = Fort.max_rank()
	w4.gold = 100000
	w4.reveal(w4.castle().pos, 24)
	var lc: Array = _power_guild(w4, "lamp_chapel", 2, 1)
	var spot := Vector2(w4.nearest_passable(Vector2i(w4.castle().pos + Vector2(8, 4)))) + Vector2(0.5, 0.5)
	var crypt := w4.add_lair("old_crypt", Vector2i(spot) + Vector2i(1, 1))
	check(Powers.use(w4, lc[0], spot, null), "Consecrate is given")
	w4.run_for(40.0)
	check(Powers.consecrated_at(w4, spot) and lc[1][0].call_key == "", "the Monk blesses the spot")
	var bones := w4.make_monster("skeleton", 1, spot + Vector2(1, 0))
	var gob := w4.make_monster("goblin", 1, spot + Vector2(-1, 0))
	check(is_equal_approx(Powers.consecrated_bonus(w4, bones), Defs.CONSECRATE_DAMAGE) and Powers.consecrated_bonus(w4, gob) == 0.0, "the undead there take 30% more damage")
	check(Powers.lair_stilled(w4, crypt), "a crypt on consecrated ground stops spawning")
	var before := crypt.spawned.size()
	crypt.spawn_timer = 9999.0
	w4._update_lair(crypt, 0.1)
	check(crypt.spawned.size() == before, "and it really doesn't spawn")
	w4.time += Defs.CONSECRATE_DAYS * Defs.DAY_LENGTH + 1.0
	Powers.update(w4)
	check(not Powers.consecrated_at(w4, spot), "the blessing fades after two days")
	# Wildfire and the Withering Curse.
	var kh: Array = _power_guild(w4, "kindlers_hearth", 2, 1)
	var camp := w4.add_lair("goblin_camp", Vector2i(w4.nearest_passable(Vector2i(w4.castle().pos + Vector2(-9, 5)))))
	var camp_hp := camp.hp
	check(Powers.use(w4, kh[0], Vector2(-1, -1), camp), "Wildfire is given")
	for i in int(60.0 / World.STEP):
		w4.tick(World.STEP)
		if kh[1][0].call_key == "":
			break
	check(camp.hp <= camp_hp - camp.max_hp * Defs.WILDFIRE_BURN + 1.0 and kh[1][0].call_key == "", "the Mage burns a fifth of the lair (%.0f of %.0f)" % [camp.hp, camp_hp])
	var hg: Array = _power_guild(w4, "hollow_grove", 2, 1)
	check(Powers.use(w4, hg[0], Vector2(-1, -1), camp), "the Withering Curse is given")
	w4.run_for(40.0)
	check(Powers.withered(w4, camp) and Powers.lair_stilled(w4, camp), "the cursed lair stops spawning")
	var age := camp.age_days
	w4.time = ceilf(w4.time / Defs.DAY_LENGTH) * Defs.DAY_LENGTH - 0.5
	w4.last_day = w4.day_number()
	w4.run_for(1.5)
	check(is_equal_approx(camp.age_days, age), "and stops growing")
	# Word on the Street.
	var w5 := new_world(45)
	w5.fort_rank = Fort.max_rank()
	w5.gold = 100000
	var td: Array = _power_guild(w5, "thieves_den", 2, 1)
	var den: Building = td[0]
	var unseen := Powers.word_lairs(w5, den)
	check(not unseen.is_empty(), "there are lairs the company hasn't found (%d)" % unseen.size())
	check(Powers.use(w5, den, Vector2(-1, -1), null) and unseen.all(func(l): return w5.is_explored(Vector2i(l.pos))), "Word on the Street marks them on the map")
	den.power_ready = 0.0
	check(Powers.can_use(w5, den, Vector2.ZERO, null) != "", "with nothing new to tell, it can't be bought")
	# Sky Watch and Strafing Run.
	var ae: Array = _power_guild(w5, "aerie", 2, 1)
	var post := w5.castle().pos + Vector2(9, -6)
	check(Powers.use(w5, ae[0], post, null), "Sky Watch is given")
	w5.run_for(30.0)
	check(ae[1][0].call_key == "sky_watch" and ae[1][0].pos.distance_to(post) < 5.0, "the Pegasus Knight circles the spot")
	var wr: Array = _power_guild(w5, "wyvern_roost", 2, 1)
	w5.reveal(post, 6)
	var ogre := w5.make_monster("goblin", 1, post + Vector2(12, 0))
	ogre.max_hp = 3000.0
	ogre.hp = 3000.0
	ogre.def = 0.0
	ogre.dodge = -1000.0
	w5.reveal(ogre.pos, 4)
	var rider: Hero = wr[1][0]
	check(Powers.use(w5, wr[0], ogre.pos, null), "a Strafing Run is given")
	for i in int(40.0 / World.STEP):
		ogre.pos = post + Vector2(12, 0)
		w5.tick(World.STEP)
		if rider.call_key == "":
			break
	check(rider.call_key == "" and ogre.hp < 3000.0, "the Wyvern Rider dives on the spot (%s, goal %s, %.1f away, ogre %.0f, alive %s)" % [rider.call_key, rider.goal, rider.pos.distance_to(rider.call_pos), ogre.hp, rider.alive])
	# Press Gang, Open Drill, Free Round.
	var mc: Array = _power_guild(w5, "mercenary_camp", 2, Defs.MAX_HEROES_PER_GUILD)
	var camp5: Building = mc[0]
	var gold5 := w5.gold
	var n5 := w5.heroes().size()
	check(w5.can_recruit(camp5) != "", "the camp is full")
	check(Powers.use(w5, camp5, Vector2(-1, -1), null) and w5.heroes().size() == n5 + 1 and w5.gold == gold5 - 100, "Press Gang hires one more for 100 gold")
	camp5.power_ready = 0.0
	check(Powers.can_use(w5, camp5, Vector2.ZERO, null).contains("over its limit"), "but only one past the limit")
	var ty: Array = _power_guild(w5, "training_yard", 2, 0)
	var idlers := Powers.drill_heroes(w5)
	check(not idlers.is_empty(), "idle heroes in town can be drilled (%d)" % idlers.size())
	var purse: int = (idlers[0] as Hero).gold
	check(Powers.use(w5, ty[0], Vector2(-1, -1), null) and idlers.all(func(h): return h.trained_day == w5.day_number()) and (idlers[0] as Hero).gold == purse, "Open Drill trains them for free")
	var tv: Array = _power_guild(w5, "tavern", 2, 0)
	var tavern: Building = tv[0]
	var a5: Hero = mc[1][0]
	var b5: Hero = mc[1][1]
	a5.pos = tavern.pos + Vector2(2, 2)
	b5.pos = tavern.pos + Vector2(-2, 2)
	a5.morale = 40.0
	w5._change_relation(a5.id, b5.id, 50.0 - a5.relation(b5.id))
	var rel5 := a5.relation(b5.id)
	check(Powers.use(w5, tavern, Vector2(-1, -1), null), "a Free Round is stood")
	check(is_equal_approx(a5.morale, 65.0) and is_equal_approx(a5.relation(b5.id), rel5 + Defs.FREE_ROUND_BOND), "morale rises and friends grow closer")
	# A called party leader brings the party along.
	var w6 := new_world(46)
	w6.fort_rank = Fort.max_rank()
	w6.gold = 100000
	w6.reveal(w6.castle().pos, 20)
	var kb: Array = _power_guild(w6, "barracks", 2, 1)
	var fb: Array = _power_guild(w6, "fighters_guild", 2, 1)
	var lead: Hero = kb[1][0]
	var mate: Hero = fb[1][0]
	w6._change_relation(lead.id, mate.id, 60.0)
	Party.form(w6, [lead, mate], "tavern")
	var pl := Party.of(w6, lead)
	pl["leader"] = lead.id
	var village: Building = w6.buildings_of("village")[0]
	check(Powers.use(w6, kb[0], Vector2(-1, -1), village), "a party leader is mustered")
	w6.run_for(8.0)
	check(mate.goal == "follow" and mate.goal_target == lead.id, "the party follows the called leader (%s)" % mate.goal)
	# Saves keep a call under way.
	var spath := "user://test_powers.save"
	check(SaveGame.save(w6, spath), "a world with a call under way saves")
	var back := SaveGame.load_world(spath)
	var lead2: Hero = back.get_unit(lead.id)
	check(lead2 != null and lead2.call_key == "muster" and lead2.call_target == village.id and (back.get_unit(kb[0].id) as Building).power_ready > back.time, "the call and the guild's wait survive a save")
	SaveGame.delete(spath)

## A level 10 fighter at the fort, for tests that need a hero's blow.
func _hero_for(w: World) -> Hero:
	var hall := place_near_castle(w, "fighters_guild")
	hall.built = true
	w.gold += 1000
	var h := w.recruit(hall)
	h.level = 10
	h.recompute_stats()
	return h

## The scripted Captain plays the whole campaign, act by act.
func test_campaign_soak(seeds: Array, days_per_act: int) -> void:
	print("campaign soak: %d seeds, up to %d days an act" % [seeds.size(), days_per_act])
	var finished := 0
	var acts_won := 0
	var missions_offered := 0
	var missions_done := 0
	for seed in seeds:
		var w := new_world(seed)
		var bot := Bot.new(w)
		var t0 := Time.get_ticks_msec()
		var line := []
		while true:
			var steps := int(days_per_act * Defs.DAY_LENGTH / World.STEP)
			for i in steps:
				bot.tick(World.STEP)
				w.tick(World.STEP)
				if w.game_over:
					break
			var s := w.stats
			var lv: Array = w.heroes().map(func(h): return h.level)
			print("  seed %d act %d: %s, gold %d, heroes %d %s, dead %d, interest %d, poached %d, villages lost %d, marks %d/%d" % [
				seed, w.act, ("WON on day %d" % w.day_number()) if w.victory else ("LOST: " + w.game_over_reason if w.game_over else "still going on day %d" % w.day_number()),
				w.gold, w.heroes().size(), str(lv), s["hero_deaths"], int(s.get("interest_paid", 0)), int(s.get("poached", 0)), int(s.get("villages_lost", 0)),
				w.marks_recovered, w.marks_total])
			print("    ledger: in %s, out %s" % [str(w.ledger()["in"]), str(w.ledger()["out"])])
			if OS.has_environment("DEBUG_DEATHS"):
				var by := {}
				for d in w.fallen:
					by[str(d.get("killer", "?"))] = by.get(str(d.get("killer", "?")), 0) + 1
				print("    killers: ", by)
			var skilled := w.heroes().filter(func(h): return not h.skills.is_empty()).size()
			print("    fort: %s, upgrades %d, heroes with skills %d of %d, skills used %d, orders %d, keep out signs %d" % [
				Fort.rank_name(w), s.get("upgrades", 0), skilled, w.heroes().size(), s.get("skills_used", 0), s.get("orders", 0), s.get("keep_out_signs", 0)])
			print("    treasure: chests %d, traps %d, graves robbed %d of %d, barrows woken %d, elites %d (slain %d)" % [
				s.get("chests_opened", 0), s.get("traps_sprung", 0), s.get("graves_robbed", 0), s.get("graves", 0), s.get("barrows_woken", 0),
				s.get("elites", 0), s.get("elites_slain", 0)])
			var casters := {}
			for h in w.heroes():
				if h.type_id in ["monk", "mage", "shaman"]:
					casters[h.type_id] = int(casters.get(h.type_id, 0)) + 1
			print("    guild powers used: %d" % int(s.get("powers", 0)))
			print("    shrines: %s, sole devotion %s, casters %s" % [str(Shrines.standing(w).map(func(b): return b.display_name)), w.shrine_devoted, str(casters)])
			check(Shrines.standing(w).size() <= Defs.SHRINE_MAX, "no more than %d shrines stand (seed %d, act %d)" % [Defs.SHRINE_MAX, seed, w.act])
			print("    trade: posts %d, waystations %d (stops %d), caravans sent %d, arrived %d, lost %d, trade %dg, wrecks salvaged %d (%dg)" % [
				Trade.posts(w).size(), Trade.waystations(w).size(), s.get("waystation_stops", 0), s.get("caravans_sent", 0), s.get("caravans_arrived", 0), s.get("caravans_lost", 0),
				int(w.ledger()["in"].get("caravans", 0)), s.get("wrecks_salvaged", 0), s.get("wreck_gold", 0)])
			var by_state := {"done": [], "failed": [], "active": []}
			for sm: Dictionary in w.missions:
				(by_state[sm["state"]] as Array).append(sm["key"])
			missions_offered += w.missions.size()
			missions_done += (by_state["done"] as Array).size()
			print("    missions: offered %d, done %s, failed %s, open %s, gold %d" % [
				w.missions.size(), str(by_state["done"]), str(by_state["failed"]), str(by_state["active"]), int(s.get("mission_gold", 0))])
			check(int(s.get("mission_gold", 0)) <= 1000, "side missions pay modestly (seed %d, act %d: %d gold)" % [seed, w.act, int(s.get("mission_gold", 0))])
			check(w.gold >= 0, "gold never negative (seed %d, act %d)" % [seed, w.act])
			# A lost act is noted, not failed: the campaign passes on the share of seeds that finish (below).
			if w.game_over and not w.victory:
				print("    note: the fort fell (seed %d, act %d: %s)" % [seed, w.act, w.game_over_reason])
			if w.act == 5 and w.dragon_awake:
				print("    the dragon woke on day %d; ending %s" % [int(w.stats.get("dragon_day", 0)), w.ending if w.ending != "" else "none yet"])
			if not w.act_won():
				break
			acts_won += 1
			line.append(w.act)
			w = World.next_act(w)
			print("    marching on: %d heroes march, %d on the Veterans' Roll %s" % [w.heroes().size(), w.roll.size(), str(w.roll.map(func(e): return int(e["level"])))])
			check(w.roll.size() <= Defs.ROLL_MAX, "the Roll keeps its cap (seed %d, act %d)" % [seed, w.act])
			bot = Bot.new(w)
		if w.campaign_over() and w.victory:
			finished += 1
			acts_won += 1
			print("    campaign finished: %s, %d days in all, %d ms" % [w.ending, int(w.campaign.get("days", 0)) + w.day_number(), Time.get_ticks_msec() - t0])
	print("  campaign: %d of %d seeds finished, %d acts won" % [finished, seeds.size(), acts_won])
	print("  side missions: %d offered, %d done" % [missions_offered, missions_done])
	if seeds.size() >= 2 and days_per_act >= 40:
		check(missions_offered >= acts_won and missions_done * 4 >= missions_offered, "the scripted Captain is offered side missions and finishes a fair share (%d of %d)" % [missions_done, missions_offered])
	# Each campaign is five acts. The run passes when 80% or more of them are won, so one seed
	# stalling at the dragon doesn't fail it but a company that collapses early does.
	if seeds.size() >= 2 and days_per_act >= 40:
		var acts := seeds.size() * 5
		check(acts_won * 5 >= acts * 4, "the scripted Captain wins 80%% or more of the campaign's acts (%d of %d, %d of %d campaigns finished)" % [acts_won, acts, finished, seeds.size()])

func test_graves_chests_and_elites() -> void:
	print("graves, treasure chests and elite spawns")
	for seed in [1, 2, 3, 42]:
		var w := new_world(seed)
		var chests := w.unopened("chest")
		var barrows := w.unopened("barrow")
		check(chests.size() == Defs.START_CHESTS, "%d chests hidden in the wilds (seed %d, got %d)" % [Defs.START_CHESTS, seed, chests.size()])
		check(barrows.size() == Defs.START_BARROWS, "%d old barrows (seed %d, got %d)" % [Defs.START_BARROWS, seed, barrows.size()])
		var c := w.castle().pos
		check(w.treasures().all(func(t): return t.pos.distance_to(c) >= 14.0 and w.passable(Vector2i(t.pos))), "treasure lies out in the wilds, on open ground (seed %d)" % seed)
		check(w.treasures().all(func(t): return not w.astar.get_id_path(w.nearest_passable(Vector2i(c)), Vector2i(t.pos)).is_empty()), "every treasure can be reached on foot (seed %d)" % seed)
		check(chests.all(func(t): return t.level == (1 if t.pos.distance_to(c) < 40.0 else (2 if t.pos.distance_to(c) < 75.0 else 3))), "chests further out are richer (seed %d)" % seed)
	# Treasure draws on its own numbers: the map is the same as it would be without it.
	var a := new_world(8)
	var b := new_world(8)
	check(a.lairs().map(func(l): return l.pos) == b.lairs().map(func(l): return l.pos) and a.rng.state == b.rng.state, "setting out treasure doesn't shift the rest of the map")

	var w := new_world(11)
	w.gold = 100000
	w.fort_rank = 3
	w.reveal(w.castle().pos, 14.0)
	var den := place_near_castle(w, "thieves_den")
	den.built = true
	var hall := place_near_castle(w, "fighters_guild")
	hall.built = true
	var thief := w.recruit(den)
	var fighter := w.recruit(hall)
	check(thief.robs_graves() and not fighter.robs_graves(), "only Thieves rob graves")

	# Chests: anyone can open one. A trap hurts a fighter but never kills; a Thief spots it and finds more.
	var chest: Treasure = w._hide_chest(false)
	chest.trapped = true
	chest.gold = 100
	fighter.hp = fighter.max_hp
	var g0 := fighter.gold
	w.open_treasure(fighter, chest)
	check(fighter.gold - g0 >= 100 and fighter.hp < fighter.max_hp and fighter.hp >= 1.0, "a trapped chest hurts whoever opens it, and pays out")
	check(not chest.alive and chest.opened, "an opened chest is gone")
	g0 = thief.gold
	w.open_treasure(thief, chest)
	check(thief.gold == g0, "an empty chest pays nobody twice")
	var chest2: Treasure = w._hide_chest(false)
	chest2.trapped = true
	chest2.gold = 100
	thief.hp = thief.max_hp
	g0 = thief.gold
	w.open_treasure(thief, chest2)
	check(thief.hp == thief.max_hp and thief.gold - g0 >= 100 + int(100 * Defs.THIEF_CHEST_BONUS), "a Thief spots the trap and finds the false bottom")
	check(int(w.stats.get("chests_opened", 0)) == 2, "chests opened are counted")
	w._cleanup()

	# Heroes go for chests they know about; a hero won't walk under a Keep Out sign for one.
	for t in w.treasures():
		t.alive = false
	w._cleanup()
	var near := w._add_treasure("chest", Vector2(w.nearest_passable(Vector2i(w.castle().pos + Vector2(9, 0)))) + Vector2(0.5, 0.5))
	near.gold = 60
	w.reveal(near.pos, 3.0)
	var opt := HeroAI._pick_treasure(w, fighter, 1.0, 1.0, false)
	check(opt.get("goal", "") == "open" and opt.get("target", 0) == near.id, "a hero considers a chest they know about")
	check(HeroAI._pick_treasure(w, fighter, 1.0, 1.0, false).get("goal", "") != "rob", "a fighter never thinks about robbing graves")

	# Graves: a fallen hero is buried with their weapon and half their purse.
	var doomed := w.recruit(hall)
	doomed.gold = 200
	doomed.weapon_item = "steel_sword"
	doomed.weapon_uses = 11
	doomed.pos = w.castle().pos + Vector2(12, 3)
	var friend := w.recruit(den)
	friend.relations[doomed.id] = 60.0
	w._kill(doomed, null)
	var graves := w.unopened("grave")
	check(graves.size() == 1, "a fallen hero gets a grave")
	var grave: Treasure = graves[0]
	check(grave.gold == 100 and grave.item == "steel_sword" and grave.buried_name == doomed.full_name(), "buried with their weapon and half their purse")
	check(grave.pos.distance_to(doomed.pos) < 2.0, "buried where they fell")
	w.reveal(grave.pos, 3.0)
	# Fighters walk past graves; the Thief sees an opportunity, unless it's a friend.
	var fopt := HeroAI._pick_treasure(w, fighter, 1.0, 1.0, false)
	check(fopt.is_empty() or fopt["target"] != grave.id, "a fighter leaves the grave alone")
	near.alive = false
	w._cleanup()
	thief.relations[doomed.id] = 50.0
	check(HeroAI._pick_treasure(w, thief, 1.0, 1.0, false).is_empty(), "a Thief won't rob a friend's grave")
	thief.relations[doomed.id] = 0.0
	var day_opt := HeroAI._pick_treasure(w, thief, 1.0, 1.0, false)
	var night_opt := HeroAI._pick_treasure(w, thief, 1.0, 1.0, true)
	check(day_opt.get("goal", "") == "rob" and day_opt.get("target", 0) == grave.id, "a Thief eyes a stranger's grave")
	check(float(night_opt.get("score", 0.0)) > float(day_opt.get("score", 0.0)), "and likes it better after dark")
	# Walk them there and let them dig.
	thief.pos = grave.pos + Vector2(4, 0)
	thief.goal = "rob"
	thief.goal_target = grave.id
	g0 = thief.gold
	var friend_before := friend.relation(thief.id)
	for i in 200:
		HeroAI._execute_goal(w, thief, World.STEP)
		if grave.opened:
			break
	check(grave.opened and grave.alive, "the Thief digs it up, and the grave stays as a marker")
	check(thief.gold - g0 == 100 and (thief.bag.has("steel_sword") or thief.weapon_item == "steel_sword"), "the Thief takes the gold and the weapon")
	check(is_equal_approx(friend.relation(thief.id), friend_before), "the dead hero's friend holds no grudge over it (%.0f)" % friend.relation(thief.id))
	check(w.log_entries.any(func(e): return String(e["text"]).contains(doomed.full_name()) and String(e["text"]).contains(thief.display_name)), "the Chronicle tells on the grave robber")
	check(HeroAI._pick_treasure(w, thief, 1.0, 1.0, true).is_empty(), "a robbed grave is not robbed twice")
	# Graves don't last: a hero's is gone after two days, robbed or not.
	check(is_equal_approx(grave.until - w.day(), Defs.GRAVE_DAYS), "a hero's grave has two days")
	w.time += Defs.DAY_LENGTH * (Defs.GRAVE_DAYS - 0.1)
	w._weather_graves()
	check(grave.alive, "the grave is still there late on its last day")
	w.time += Defs.DAY_LENGTH * 0.2
	w._weather_graves()
	check(not grave.alive, "and gone once its two days are up")
	w._cleanup()

	# Foes get a shallow grave with a little gold and nothing else, and it lasts a day.
	var foe_lair: Lair = w.lairs()[0]
	var foe := w.make_monster(foe_lair.def_data()["monster"], 1, w.castle().pos + Vector2(14, 6))
	foe.gold_value = 40
	w._kill(foe, null)
	var fgs := w.unopened("foe_grave")
	check(fgs.size() == 1, "a slain foe gets a grave")
	var fg: Treasure = fgs[0]
	check(fg.gold == int(40 * Defs.FOE_GRAVE_GOLD) and fg.item == "" and fg.gold < 100, "with less in it than a hero's (%d gold, no weapon)" % fg.gold)
	check(is_equal_approx(fg.until - w.day(), Defs.FOE_GRAVE_DAYS) and Defs.FOE_GRAVE_DAYS < Defs.GRAVE_DAYS, "and less time than a hero's")
	var foe2 := w.make_monster(foe_lair.def_data()["monster"], 1, foe.pos + Vector2(1, 0))
	foe2.gold_value = 40
	w._kill(foe2, null)
	check(w.unopened("foe_grave").size() == 1 and fg.buried == 2 and fg.gold == 2 * int(40 * Defs.FOE_GRAVE_GOLD), "foes that fall together share a grave")
	w.reveal(fg.pos, 3.0)
	var fg_fighter := HeroAI._pick_treasure(w, fighter, 1.0, 1.0, false)
	check(fg_fighter.is_empty() or fg_fighter["target"] != fg.id, "a fighter leaves a foe's grave alone")
	var fg_thief := HeroAI._pick_treasure(w, thief, 1.0, 1.0, false)
	check(fg_thief.get("goal", "") == "rob" and fg_thief.get("target", 0) == fg.id, "a Thief will go through a foe's grave")
	check(float(fg_thief.get("score", 0.0)) < float(day_opt.get("score", 0.0)), "but thinks less of it than a hero's")
	g0 = thief.gold
	w.open_treasure(thief, fg)
	check(fg.opened and thief.gold - g0 == 2 * int(40 * Defs.FOE_GRAVE_GOLD), "and pockets what's in it")
	var foe3 := w.make_monster(foe_lair.def_data()["monster"], 1, foe.pos)
	foe3.gold_value = 40
	w._kill(foe3, null)
	check(w.unopened("foe_grave").size() == 1 and fg.buried == 2, "a dug-up grave takes no more foes")
	var old_barrow := w._add_treasure("barrow", fg.pos + Vector2(3, 0))
	w.time += Defs.DAY_LENGTH * (Defs.FOE_GRAVE_DAYS + 0.1)
	w._weather_graves()
	check(w.treasures().filter(func(t): return t.type_id == "foe_grave").is_empty(), "foes' graves are gone after a day")
	check(old_barrow.alive, "old barrows stay put")
	old_barrow.alive = false
	w._cleanup()

	# Barrows: old gold, and sometimes an old guardian.
	var woke := 0
	var paid := 0
	for i in 40:
		var bw := w._add_treasure("barrow", grave.pos + Vector2(0.5, 0.5))
		bw.gold = 80
		bw.level = 2
		var before := w.monsters().size()
		g0 = thief.gold
		w.open_treasure(thief, bw)
		paid += thief.gold - g0
		if w.monsters().size() > before:
			woke += 1
		for m in w.monsters():
			if m.display_name == "Barrow Guardian":
				m.alive = false
		w._cleanup()
	check(paid >= 80 * 40, "barrows pay out (%d gold from 40)" % paid)
	check(woke > 0 and woke < 40, "some barrows have a guardian (%d of 40)" % woke)

	# Chests turn up over time, up to a limit.
	for t in w.treasures():
		t.alive = false
	w._cleanup()
	for d in 60:
		w.time += Defs.DAY_LENGTH
		w._new_day()
	var n := w.unopened("chest").size()
	check(n > 0 and n <= Defs.CHEST_MAX, "word comes of new chests, up to %d (%d)" % [Defs.CHEST_MAX, n])

	# Elites: rare, one per lair, tougher, and they always carry something.
	var ew := new_world(21)
	ew.time = Defs.DAY_LENGTH * (Defs.ELITE_FIRST_DAY + 1)
	var lair: Lair = null
	for l in ew.lairs():
		if not l.def_data().get("boss", false) and not l.is_town():
			lair = l
			break
	lair.level = 3
	var made := 0
	var tries := 400
	for i in tries:
		var m := ew.spawn_monster(lair)
		if m.elite:
			made += 1
		else:
			m.alive = false
			ew._cleanup()
	check(made == 1, "a lair has one elite out at a time (%d)" % made)
	var elite: Monster = ew.elites()[0]
	var plain: Dictionary = Defs.MONSTERS[elite.type_id]
	check(elite.max_hp > float(plain["hp"]) * 2.0 and elite.gold_value > int(plain["gold"]) * 3, "an elite is much tougher and richer than its kin")
	check(elite.display_name.contains(String(Defs.ELITES.get(elite.type_id, "Champion"))), "an elite has a name and a title (%s)" % elite.display_name)
	check(ew.log_entries.any(func(e): return String(e["text"]).contains(elite.display_name)), "the Chronicle reports an elite")
	var hold := ew.hold()
	var any_hold_elite := false
	for i in 300:
		var hm := ew.spawn_monster(hold)
		any_hold_elite = any_hold_elite or hm.elite
		hm.alive = false
	ew._cleanup()
	check(not any_hold_elite, "the act's stronghold never sends an elite")
	# Chance per spawn, roughly what Defs says.
	var ew2 := new_world(22)
	ew2.time = Defs.DAY_LENGTH * (Defs.ELITE_FIRST_DAY + 1)
	var l2: Lair = null
	for l in ew2.lairs():
		if not l.def_data().get("boss", false) and not l.is_town():
			l2 = l
			break
	var hits := 0
	for i in 2000:
		var m := ew2.spawn_monster(l2)
		if m.elite:
			hits += 1
		m.alive = false
		ew2._cleanup()
	check(hits > 20 and hits < 120, "elites are rare: %d in 2000 spawns at level 1" % hits)
	# Nothing before ELITE_FIRST_DAY.
	var ew3 := new_world(23)
	var early := false
	for i in 500:
		var m := ew3.spawn_monster(ew3.lairs().filter(func(l): return not l.def_data().get("boss", false))[0])
		early = early or m.elite
		m.alive = false
	check(not early, "no elites in the first days")
	# Slaying one: the hero who did the most gets its loot.
	ew.gold = 100000
	var ehall := place_near_castle(ew, "fighters_guild")
	ehall.built = true
	var slayer := ew.recruit(ehall)
	var helper := ew.recruit(ehall)
	elite.damage_by[slayer.id] = 100.0
	elite.damage_by[helper.id] = 10.0
	var items0 := slayer.bag.size() + (1 if slayer.weapon_item != "" else 0)
	var g1 := slayer.gold + slayer.potions
	ew._kill(elite, slayer)
	check(slayer.bag.size() + (1 if slayer.weapon_item != "" else 0) > items0 or slayer.gold + slayer.potions > g1, "the slayer gets the elite's loot")
	check(int(ew.stats.get("elites_slain", 0)) == 1, "elites slain are counted")

	# Live: a full Den of Thieves, left to themselves, find the barrows and dig them up, without getting stuck.
	var lw0 := new_world(12)
	lw0.gold = 100000
	lw0.fort_rank = 3
	lw0.reveal(lw0.castle().pos, 14.0)
	var lden := place_near_castle(lw0, "thieves_den")
	lden.built = true
	var thieves: Array[Hero] = []
	for i in Defs.MAX_HEROES_PER_GUILD:
		var th := lw0.recruit(lden)
		check(th != null, "the Thieves' Den signs on Thief %d of %d" % [i + 1, Defs.MAX_HEROES_PER_GUILD])
		if th != null:
			thieves.append(th)
	for t in lw0.treasures():
		lw0.reveal(t.pos, 4.0)
	var stuck_for := 0.0
	var last := {}
	for i in int(4 * Defs.DAY_LENGTH / World.STEP):
		lw0.tick(World.STEP)
		if i % 50 == 0:
			for th in thieves:
				if th.alive and th.inside_id == 0 and th.goal in ["open", "rob"] and Vector2(last.get(th.id, Vector2(-9, -9))).distance_to(th.pos) < 0.05:
					stuck_for += 5.0
				last[th.id] = th.pos
	var ls := lw0.stats
	print("    live thieves: chests %d, barrows/graves robbed %d (%dg), barrows woken %d, stuck %.0fs" % [ls.get("chests_opened", 0), ls.get("graves_robbed", 0), ls.get("grave_gold", 0), ls.get("barrows_woken", 0), stuck_for])
	check(int(ls.get("graves_robbed", 0)) > 0, "Thieves go grave robbing on their own")
	check(int(ls.get("chests_opened", 0)) > 0, "and open chests")
	check(stuck_for < 40.0, "nobody gets stuck on the way to a chest or a grave (%.0fs)" % stuck_for)

	# Save and load keep treasure and elites.
	var sw := new_world(31)
	sw.time = Defs.DAY_LENGTH * (Defs.ELITE_FIRST_DAY + 1)
	var sl: Lair = sw.lairs().filter(func(l): return not l.def_data().get("boss", false))[0]
	var se := sw.spawn_monster(sl)
	if not se.elite:
		sw.make_elite(se)
	var gr := sw._add_treasure("grave", Vector2(40.5, 40.5))
	gr.buried_name = "Someone Brave"
	gr.gold = 77
	gr.item = "steel_lance"
	var path := "user://test_treasure.save"
	check(SaveGame.save(sw, path), "a world with treasure saves")
	var lw := SaveGame.load_world(path)
	check(lw != null and lw.treasures().size() == sw.treasures().size(), "treasure survives a save and load")
	var lg: Treasure = lw.get_unit(gr.id) if lw != null else null
	check(lg != null and lg.gold == 77 and lg.item == "steel_lance" and lg.buried_name == "Someone Brave", "a grave keeps what's in it")
	var le: Monster = lw.get_unit(se.id) if lw != null else null
	check(le != null and le.elite and le.display_name == se.display_name, "an elite stays elite")
	SaveGame.delete(path)

# ---------------------------------------------------------------- side missions

## Jumps a world to the morning of a day without playing the days between.
func _to_day(w: World, d: int) -> void:
	w.time = Defs.DAY_LENGTH * (d - 1) + 1.0
	w.last_day = d

## Offers a side mission now, whatever the day.
func _offer(w: World, key: String) -> Dictionary:
	return Missions.offer(w, Defs.side_mission(key))

func _visit_all(w: World) -> Array:
	var vs := w.buildings_of("village")
	for v: Building in vs:
		v.visited = true
	return vs

func test_side_missions() -> void:
	print("side missions")
	# The definitions: several an act, each one complete and modest.
	var keys := {}
	for n in range(1, Defs.ACTS.size() + 1):
		var list := Defs.side_missions(n)
		check(list.size() >= 3, "act %d has several side missions (%d)" % [n, list.size()])
		var kinds := {}
		for d: Dictionary in list:
			var k: String = d["key"]
			check(not keys.has(k), "side mission keys are unique (%s)" % k)
			keys[k] = true
			kinds[d["kind"]] = true
			for field in ["title", "giver", "goal", "how", "offer", "win", "reward"]:
				check(d.has(field), "%s has its %s" % [k, field])
			check(int(d.get("days", 0)) == 0 or d.has("lose"), "%s says what happens when time runs out" % k)
			check(int((d["reward"] as Dictionary).get("gold", 0)) <= 400, "%s pays modestly" % k)
			check(Missions.reward_text(d) != "", "%s's reward can be put in words" % k)
			if d.has("monster"):
				check(Defs.MONSTERS.has(d["monster"]), "%s's monster exists" % k)
			if d.has("lair"):
				check(Defs.LAIRS.has(d["lair"]) and not Defs.common_lairs().has(d["lair"]), "%s's lair exists and never turns up at random" % k)
			if d.has("raid"):
				check(Defs.MONSTERS.has((d["raid"] as Dictionary)["monster"]), "%s's raiders exist" % k)
		check(kinds.size() >= 3, "act %d's side missions are different kinds of job (%s)" % [n, str(kinds.keys())])
	check(Defs.side_mission("no_such_mission").is_empty(), "an unknown side mission is nothing")

	# Offering: nothing on day 1, the first job on its day, one new job a morning, and the map is untouched.
	var w := new_world(42)
	var plain := new_world(42)
	Missions.daily(w)
	check(w.missions.is_empty(), "no side mission on the first morning")
	var units0 := w.units.size()
	_to_day(w, 2)
	var log0 := w.log_entries.size()
	Missions.daily(w)
	check(w.missions.size() == 1 and w.missions[0]["key"] == "hask_stores" and Missions.active(w).size() == 1, "the first side mission is offered on its day")
	check(w.log_entries.size() == log0 + 1 and String(w.log_entries[-1]["text"]).contains("The Missing Stores"), "the Chronicle announces it (%s)" % w.log_entries[-1]["text"])
	check(w.fx_events.any(func(e): return e["kind"] == "alert" and String(e["text"]).contains("The Missing Stores")), "and the Captain is told")
	check(w.units.size() == units0 and w.terrain == plain.terrain, "a job to find something adds nothing to the map")
	var m: Dictionary = w.missions[0]
	var site: Vector2 = m["pos"]
	check(not w.is_explored(Vector2i(site)) and site.distance_to(w.castle().pos) >= 10.0 and w.passable(Vector2i(site)), "the lost wagon is out in the fog (%s)" % site)
	check(Missions.letter(w, m).contains("Hask") and Missions.letter(w, m).contains("Reward: 150 gold") and not Missions.letter(w, m).contains("{"), "its letter tells the story, the job and the pay")
	Missions.daily(w)
	check(w.missions.size() == 1, "a side mission is only offered once")
	_visit_all(w)
	_to_day(w, 9)
	Missions.daily(w)
	check(w.missions.size() == 2 and w.missions[1]["key"] == "toll_keeper", "one new side mission a morning, in order")
	Missions.daily(w)
	Missions.daily(w)
	check(w.missions.size() == 3 and Missions.active(w).size() == Defs.MISSION_MAX_ACTIVE, "never more than %d open at once" % Defs.MISSION_MAX_ACTIVE)

	# Find: exploring the spot finishes the job and pays.
	var h := _hero_for(w)
	h.potions = 0
	var g0 := w.gold
	Missions.update(w)
	check(m["state"] == "active", "an unexplored spot is still a job")
	check(w.can_place_flag("explore", null, site, 100) == "", "an Explore bounty can go on the marker")
	w.reveal(site, 2.0)
	Missions.update(w)
	check(m["state"] == "done" and w.gold == g0 + 150 and h.potions == 1, "finding the wagon pays 150 gold and a potion each (%d, %d)" % [w.gold - g0, h.potions])
	check(int(w.stats.get("missions_done", 0)) == 1 and int(w.stats.get("mission_gold", 0)) == 150, "the tally counts it")
	check(String(w.log_entries[-1]["text"]).contains("stores wagon"), "the Chronicle tells how it ended")
	check(Missions.letter(w, m).contains("seen to smile"), "a finished job's letter has its ending")

	# Slay: a named monster with guards beside a village; killing it pays, and the village does better.
	var toll := Missions.find(w, "toll_keeper")
	var pinch: Monster = w.get_unit(int(toll["target_id"]))
	var tv: Building = w.get_unit(int(toll["village_id"]))
	check(pinch != null and pinch.display_name == "Tolliver Pinch, Toll-Keeper" and pinch.marked() and not pinch.elite, "the toll-keeper is a named monster, marked on the map")
	check(pinch.max_hp > float(Defs.MONSTERS["cutthroat"]["hp"]) * 3.0 and (toll["ids"] as Array).size() == 2, "he is tough and has two friends")
	check(tv != null and tv.visited and pinch.pos.distance_to(tv.pos) < 10.0 and w.is_explored(Vector2i(pinch.pos)), "he is camped beside a village the company knows (%.1f tiles)" % pinch.pos.distance_to(tv.pos))
	check(String(toll["village"]) == tv.display_name and Missions.text(w, toll, "goal").contains(tv.display_name), "the job names the village")
	check(Missions.is_target(w, pinch.id) and Missions.mission_of(w, pinch) == toll, "the game knows whose job he is")
	check(w.elites().is_empty(), "a mission monster doesn't count as an elite")
	var post := pinch.pos
	for i in 600:
		w._update_monster(pinch, World.STEP)
	check(pinch.pos.distance_to(post) < 8.0, "he keeps to his post (%.1f tiles)" % pinch.pos.distance_to(post))
	check(w.can_place_flag("attack", pinch, pinch.pos, 100) == "", "an Attack bounty can go on him")
	var p0 := tv.prosperity
	g0 = w.gold
	slay(w, pinch, h)
	w._cleanup()
	Missions.update(w)
	check(toll["state"] == "done" and w.gold >= g0 + 200 and is_equal_approx(tv.prosperity, p0 + 0.2), "slaying him pays, and the village prospers")
	check(not Missions.is_target(w, pinch.id), "a finished job has no target")

	# Slay, out of time: he leaves with the takings.
	var w2 := new_world(43)
	_visit_all(w2)
	_to_day(w2, 4)
	var toll2 := _offer(w2, "toll_keeper")
	var pinch2: Monster = w2.get_unit(int(toll2["target_id"]))
	var tv2: Building = w2.get_unit(int(toll2["village_id"]))
	var guard_ids: Array = toll2["ids"]
	check(Missions.days_left(w2, toll2) == 7 and Missions.text(w2, toll2, "how").contains("7 days"), "the job says how long there is")
	_to_day(w2, 10)
	Missions.update(w2)
	check(toll2["state"] == "active" and Missions.days_left(w2, toll2) == 1 and Missions.text(w2, toll2, "how").contains("In 1 day he"), "still open on the last day")
	p0 = tv2.prosperity
	_to_day(w2, 11)
	Missions.update(w2)
	w2._cleanup()
	check(toll2["state"] == "failed" and w2.get_unit(pinch2.id) == null and guard_ids.all(func(id): return w2.get_unit(id) == null), "out of time, he and his friends are gone")
	check(is_equal_approx(tv2.prosperity, p0 - 0.2) and int(w2.stats.get("missions_failed", 0)) == 1, "and the village is the poorer for it")
	check(String(w2.log_entries[-1]["text"]).contains("taken down his gate"), "the Chronicle says so")

	# Raze a new lair: the supply depot on the road to the hold; burning it delays the warband.
	_to_day(w2, 12)
	var larder := _offer(w2, "vargas_larder")
	var depot: Lair = w2.get_unit(int(larder["target_id"]))
	check(depot != null and depot.type_id == "supply_depot" and depot.display_name == "Raiders' Supply Depot" and depot.spawned.size() == 2, "the depot is on the map with a garrison")
	var mid := w2.castle().pos.lerp(w2.hold().pos, 0.5)
	check(depot.pos.distance_to(mid) < 12.0 and w2.is_explored(Vector2i(depot.pos)), "it stands on the road to the hold, in plain sight (%.1f tiles from halfway)" % depot.pos.distance_to(mid))
	check(w2._reachable(Vector2i(w2.castle().pos), Vector2i(depot.pos)), "heroes can walk to it")
	var wb0 := w2.next_warband_day
	var h2 := _hero_for(w2)
	g0 = w2.gold
	slay(w2, depot, h2)
	w2._cleanup()
	Missions.update(w2)
	check(larder["state"] == "done" and w2.next_warband_day == maxi(wb0, 12) + 4 and w2.gold >= g0 + 250, "razing it pays and delays the next warband (%d to %d)" % [wb0, w2.next_warband_day])
	check(String(w2.log_entries[-1]["text"]).contains("4 days late"), "the Chronicle counts the days")

	# Act II. Ysolde's wager is on a lair already on the map; the Lances never poach it early, and take it when time is up.
	var a2 := act_world(2, 42)
	check(Missions.offer(a2, Defs.side_mission("ysolde_wager")).is_empty(), "no wager until the company knows of a lair")
	var known: Lair = null
	for l: Lair in a2.lairs():
		if l.id != a2.hold_id and (known == null or l.pos.distance_to(a2.castle().pos) < known.pos.distance_to(a2.castle().pos)):
			known = l
	a2.reveal(known.pos, 3.0)
	_to_day(a2, 2)
	Missions.daily(a2)
	var wager := Missions.find(a2, "ysolde_wager")
	check(not wager.is_empty() and int(wager["target_id"]) == known.id and Missions.text(a2, wager, "offer").contains(known.display_name), "Ysolde bets on the nearest lair the company knows")
	a2.gold = 5000
	var af := a2.place_flag("attack", known, Vector2.ZERO, 300)
	_to_day(a2, 6)
	a2.rng.seed = 1
	for i in 40:
		a2._lances_poach()
	check(af.active and known.alive, "the Lances leave a wagered lair alone until the wager is up")
	g0 = a2.gold
	_to_day(a2, 7)
	Missions.update(a2)
	check(wager["state"] == "failed" and not known.alive, "when time is up the Lances clear it")
	check(not af.active and a2.gold == g0 - 100 + 300, "the Captain pays the 100 gold wager and gets the bounty back (%d)" % (a2.gold - g0))
	# ...and winning the wager.
	var a2b := act_world(2, 42)
	for l: Lair in a2b.lairs():
		a2b.reveal(l.pos, 3.0)
	var wager2 := _offer(a2b, "ysolde_wager")
	var hb := _hero_for(a2b)
	hb.morale = 50.0
	g0 = a2b.gold
	slay(a2b, a2b.get_unit(int(wager2["target_id"])), hb)
	a2b._cleanup()
	Missions.update(a2b)
	check(wager2["state"] == "done" and a2b.gold >= g0 + 250 and hb.morale > 50.0, "beating the Lances to it wins the wager")

	# Escort: a caravan that reaches the village finishes the job. Another village's caravan doesn't.
	var vs := _visit_all(a2b)
	_to_day(a2b, 4)
	var books := _offer(a2b, "ferry_books")
	var far: Building = a2b.get_unit(int(books["village_id"]))
	check(vs.all(func(v): return v.pos.distance_to(a2b.castle().pos) <= far.pos.distance_to(a2b.castle().pos) + 0.01), "the ferryman lives at the far end of the river")
	var other: Building = vs.filter(func(v): return v.id != far.id)[0]
	a2b.gold = 5000
	for dest: Building in [other, far]:
		var ef := a2b.place_flag("escort", dest, Vector2.ZERO, 120)
		var car: Caravan = a2b.get_unit(ef.caravan_id)
		car.pos = dest.pos + Vector2(dest.radius + 0.3, 0)
		car.waiting = 30.0
		g0 = a2b.gold
		Trade.update_caravan(a2b, car, World.STEP)
		check(not car.alive, "the caravan arrives")
		check((books["state"] == "done") == (dest == far), "only a caravan to %s counts" % far.display_name)
	check(a2b.gold >= g0 + 200, "the ferryman's books pay 200 gold")

	# Defend: raiders march on the village two days later; beat them and it pays.
	_to_day(a2b, 6)
	var raid := _offer(a2b, "lances_elsewhere")
	var rv: Building = a2b.get_unit(int(raid["village_id"]))
	Missions.update(a2b)
	check(not raid["raided"] and (raid["ids"] as Array).is_empty(), "the raid takes two days to arrive")
	check(a2b.can_place_flag("defend", rv, rv.pos, 150) == "", "a Defend bounty can go on the village")
	_to_day(a2b, 8)
	a2b.time += 10.0
	Missions.update(a2b)
	var raiders: Array = (raid["ids"] as Array).map(func(id): return a2b.get_unit(id))
	check(raid["raided"] and raiders.size() == 4 and raiders.all(func(r): return r.warband and r.march_id == rv.id and r.type_id == "marsh_raider"), "four raiders march on the village")
	check(raiders.all(func(r): return r.pos.distance_to(rv.pos) > 8.0 and r.pos.distance_to(rv.pos) < 24.0), "they start a march away")
	Missions.update(a2b)
	check(raid["state"] == "active", "the job is open while a raider lives")
	p0 = rv.prosperity
	g0 = a2b.gold
	for r: Monster in raiders:
		slay(a2b, r, hb)
	a2b._cleanup()
	Missions.update(a2b)
	check(raid["state"] == "done" and a2b.gold >= g0 + 300 and rv.prosperity > p0, "seeing off the raid pays, and the village prospers")
	# ...and losing the village.
	var a2c := act_world(2, 44)
	_visit_all(a2c)
	var raid2 := _offer(a2c, "lances_elsewhere")
	var rv2: Building = a2c.get_unit(int(raid2["village_id"]))
	rv2.hp = 0.0
	rv2.alive = false
	Missions.update(a2c)
	check(raid2["state"] == "failed" and String(a2c.log_entries[-1]["text"]).contains("has burned"), "if the village falls, the job is lost")

	# Act III. Villages found and standing; and the letter that lets Ysolde forgive one lost village.
	var a3 := act_world(3, 42)
	_to_day(a3, 2)
	Missions.daily(a3)
	var tithe := Missions.find(a3, "outlaws_tithe")
	check(not tithe.is_empty() and Missions.progress(tithe) == "0 of 4", "Elowen's job counts villages (%s)" % Missions.progress(tithe))
	var a3v := a3.buildings_of("village")
	for i in 3:
		(a3v[i] as Building).visited = true
	Missions.update(a3)
	check(tithe["state"] == "active" and Missions.progress(tithe) == "3 of 4", "three villages are not four")
	(a3v[3] as Building).visited = true
	g0 = a3.gold
	Missions.update(a3)
	check(tithe["state"] == "done" and a3.gold == g0 + 250, "four villages found and standing does it")
	_to_day(a3, 6)
	var note := _offer(a3, "letter_for_ysolde")
	check(not note.is_empty() and not bool(a3.story.get("ysolde_letter", false)), "the letter is a job, not yet a fact")
	Missions.on_escort(a3, a3.get_unit(int(note["village_id"])))
	check(note["state"] == "done" and bool(a3.story.get("ysolde_letter", false)), "delivering it is remembered")
	a3.victory = true
	a3.game_over = true
	a3.stats["villages_lost"] = 1
	var a4 := World.next_act(a3)
	check(bool(a4.story.get("ysolde", false)) and a4.story_hero("ysolde") != null, "with the letter delivered, Ysolde forgives one lost village")
	check(a4.log_entries.any(func(e): return String(e["text"]).contains("I can count")), "and says why she came")
	check(int(a4.campaign.get("missions_done", 0)) == 2 and a4.missions.is_empty(), "the campaign remembers the jobs done, and the new act starts with none")
	a3.stats["villages_lost"] = 2
	check(not bool(World.next_act(a3).story.get("ysolde", true)), "two lost villages is more than a letter can mend")
	a3.stats["villages_lost"] = 1
	a3.story.erase("ysolde_letter")
	check(not bool(World.next_act(a3).story.get("ysolde", true)), "without the letter she still wants every village standing")
	a3.stats["villages_lost"] = 0
	var a4clean := World.next_act(a3)
	check(bool(a4clean.story.get("ysolde", false)) and a4clean.log_entries.any(func(e): return String(e["text"]).contains("You kept every village standing")), "a clean record needs no letter")
	# Out of time with too few villages.
	var a3b := act_world(3, 42)
	var tithe2 := _offer(a3b, "outlaws_tithe")
	_to_day(a3b, 11)
	Missions.update(a3b)
	check(tithe2["state"] == "failed", "the tithe job fails if the villages aren't found in time")

	# Act IV. The cull counts kills; the town job counts buildings and delays the interest.
	_to_day(a4, 2)
	var cull := _offer(a4, "feral_season")
	var h4 := _hero_for(a4)
	var prey: Array = []
	for i in 20:
		prey.append(a4.make_monster("wolf", 1, a4.castle().pos + Vector2(12, 0)))
	for i in 19:
		slay(a4, prey[i], h4)
	Missions.update(a4)
	check(cull["state"] == "active" and Missions.progress(cull) == "19 of 20", "the cull keeps a tally (%s)" % Missions.progress(cull))
	slay(a4, prey[19], h4)
	Missions.update(a4)
	check(cull["state"] == "done", "twenty monsters finishes the cull")
	_to_day(a4, 3)
	var coin := _offer(a4, "cold_coin")
	var want := int(coin["need"])
	check(want >= 5 and Missions.progress(coin) == "%d of %d" % [a4.town_size(), want], "the town job counts what is built (%s)" % Missions.progress(coin))
	a4.gold = 20000
	for t in ["market", "tavern", "temple", "barracks", "archery_range", "guard_tower", "kindlers_hearth", "fencing_hall"]:
		if a4.town_size() < want - 1:
			place_near_castle(a4, t).built = true
	Missions.update(a4)
	check(coin["state"] == "active" and a4.town_size() == want - 1, "one building short is not enough")
	var due0 := a4.interest_due_in()
	var last0 := a4.last_interest_day
	place_near_castle(a4, "cavalry_stable").built = true
	Missions.update(a4)
	check(coin["state"] == "done" and a4.last_interest_day == last0 + 2 and a4.interest_due_in() == due0 + 2, "a big enough town puts the interest off by two days")
	_to_day(a4, 5)
	var parole := _offer(a4, "brasks_parole")
	var camp: Lair = a4.get_unit(int(parole["target_id"]))
	check(camp != null and camp.type_id == "deserters_camp" and not a4.vault_ids.has(camp.id), "Brask's deserters have a camp, and it's no Cinder Vault")
	var marks0 := a4.marks_recovered
	slay(a4, camp, h4)
	a4._cleanup()
	Missions.update(a4)
	check(parole["state"] == "done" and a4.marks_recovered == marks0 and not a4.victory, "razing it finishes the job, and wins no Mark")
	# A job left to run out leaves its lair standing.
	var a4b := act_world(4, 42)
	var parole2 := _offer(a4b, "brasks_parole")
	var camp2: Lair = a4b.get_unit(int(parole2["target_id"]))
	_to_day(a4b, 11)
	Missions.update(a4b)
	check(parole2["state"] == "failed" and camp2.alive and not Missions.is_target(a4b, camp2.id), "out of time, the camp stays as an ordinary lair")

	# Act V. The charter needs Elowen, and takes 500 gold off hiring the dragon.
	var a5 := act_world(5, 42)
	_to_day(a5, 2)
	Missions.daily(a5)
	check(Missions.find(a5, "elowens_charter").is_empty(), "no charter without Princess Elowen")
	a5.add_story_hero({"key": "elowen", "class": "cleric", "name": "Princess Elowen", "level": 5})
	Missions.daily(a5)
	var charter := Missions.find(a5, "elowens_charter")
	check(not charter.is_empty() and a5.hire_cost() == Defs.DEBT_HIRE, "with her, the charter is offered; the price is still full")
	_visit_all(a5)
	Missions.update(a5)
	check(charter["state"] == "done" and a5.hire_cost() == Defs.DEBT_HIRE - Defs.CHARTER_DISCOUNT, "the charter takes %d gold off hiring Morvaunt" % Defs.CHARTER_DISCOUNT)
	a5._wake_dragon()
	a5.gold = Defs.DEBT_HIRE - Defs.CHARTER_DISCOUNT
	check(a5.can_settle("hire") == "" and a5.settle("hire") and a5.gold == 0 and a5.ending == "hire", "and the discount is honoured at the gate")
	var a5b := act_world(5, 42)
	_to_day(a5b, 4)
	var reeve := _offer(a5b, "tithe_reeve")
	var vane: Monster = a5b.get_unit(int(reeve["target_id"]))
	check(vane != null and vane.type_id == "cinder_sworn" and vane.display_name.begins_with("Osric Vane") and vane.pos.distance_to(a5b.castle().pos) >= 18.0, "the Tithe-Reeve camps out in the wilds")
	_to_day(a5b, 6)
	var account := _offer(a5b, "hasks_account")
	check(not account.is_empty() and Missions.days_left(a5b, account) == -1, "Hask's chest waits as long as it takes")

	# Saving and loading keeps the jobs, their targets and their marks.
	var spath := "user://test_missions.save"
	check(SaveGame.save(a5b, spath), "a campaign with side missions saves")
	var l5 := SaveGame.load_world(spath)
	check(l5 != null and l5.missions.size() == 2 and Missions.active(l5).size() == 2, "the jobs load")
	if l5 != null:
		var lreeve := Missions.find(l5, "tithe_reeve")
		var lvane: Monster = l5.get_unit(int(lreeve["target_id"]))
		check(lvane != null and lvane.marked() and Missions.is_target(l5, lvane.id) and lvane.home == vane.home, "the Tithe-Reeve is still the target, at his post")
		check((Missions.find(l5, "hasks_account")["pos"] as Vector2) == (account["pos"] as Vector2), "Hask's chest is where it was")
		slay(l5, lvane, _hero_for(l5))
		l5._cleanup()
		Missions.update(l5)
		check(lreeve["state"] == "done", "a loaded job can still be finished")
	SaveGame.delete(spath)
	# A save from before side missions loads with none and picks them up the next morning, one a day.
	var old := new_world(42)
	_to_day(old, 9)
	_visit_all(old)
	old._new_day()
	check(old.missions.size() == 1, "a campaign already under way is offered its jobs one morning at a time")

	# A short live run: the scripted Captain takes the jobs on with ordinary bounties.
	var live := new_world(3)
	var bot := Bot.new(live)
	for i in int(12 * Defs.DAY_LENGTH / World.STEP):
		bot.tick(World.STEP)
		live.tick(World.STEP)
		if live.game_over:
			break
	var done := live.missions.filter(func(x): return x["state"] == "done").size()
	print("    live run: day %d, offered %d, done %d, failed %d" % [live.day_number(), live.missions.size(), done, int(live.stats.get("missions_failed", 0))])
	check(live.missions.size() >= 2 and done >= 1, "twelve days of play offers side missions and finishes one (%d offered, %d done)" % [live.missions.size(), done])

func test_field_book() -> void:
	print("field book: lore and typing for every class and monster")
	check(Codex.classes().size() == Defs.HERO_CLASSES.size(), "every hero class has a page (%d of %d)" % [Codex.classes().size(), Defs.HERO_CLASSES.size()])
	check(Codex.monsters().size() == Defs.MONSTERS.size(), "every monster type has a page (%d of %d)" % [Codex.monsters().size(), Defs.MONSTERS.size()])
	for cid: String in Defs.HERO_CLASSES:
		var e := Codex.class_entry(cid)
		check(String(e["lore"]).length() > 80, "%s has lore" % cid)
		check(not (e["tags"] as Array).is_empty(), "%s has typing" % cid)
	for mid: String in Defs.MONSTERS:
		var e := Codex.monster_entry(mid)
		check(String(e["lore"]).length() > 80, "%s has lore" % mid)
		check((e["tags"] as Array).size() >= 1 and e["tags"][0]["name"] == Codex.WEAPON_NAMES[Defs.MONSTERS[mid]["weapon"]], "%s's typing starts with its weapon" % mid)
	var names := func(e: Dictionary) -> Array: return (e["tags"] as Array).map(func(t): return t["name"])
	# Typing follows the rules the fights actually use.
	var lance := Codex.weapon_tag("lance")
	check(String(lance["good"][0]).contains("swords") and String(lance["bad"][0]).contains("axes"), "lances beat swords and lose to axes")
	check(String(Codex.weapon_tag("bow")["good"][0]).contains("fliers"), "bows are good against fliers")
	check(names.call(Codex.class_entry("pegasus_knight")).has("Flier") and names.call(Codex.class_entry("wyvern_rider")).has("Flier"), "fliers are typed as fliers")
	check(names.call(Codex.class_entry("cavalier")).has("Mounted") and names.call(Codex.class_entry("troubadour")).has("Mounted") and not names.call(Codex.class_entry("knight")).has("Mounted"), "riders are typed as mounted")
	check(names.call(Codex.class_entry("cleric")).has("Healer") and names.call(Codex.class_entry("dancer")).has("Dancer"), "healers and dancers are typed by role")
	check(names.call(Codex.class_entry("pirate")).has("Wader") and names.call(Codex.class_entry("brigand")).has("Climber"), "pirates wade and brigands climb")
	check(names.call(Codex.class_entry("recruit")).has("Trainee") and names.call(Codex.class_entry("myrmidon")).has("Promotion"), "trainees and promotions are listed")
	check(names.call(Codex.monster_entry("skeleton")).has("Undead") and not names.call(Codex.monster_entry("goblin")).has("Undead"), "only the undead are typed undead")
	check(names.call(Codex.monster_entry("cinder_sworn")).has("Dark caster"), "dark casters are typed")
	check(names.call(Codex.monster_entry("warlord")).has("Boss"), "bosses are typed")
	# The undead tag drives the fights: light still hits a Bone Spearman twice as hard.
	var w := new_world(5)
	var at := w.castle().pos + Vector2(6, 0)
	var bones := w.make_monster("skeleton", 1, at)
	var gob := w.make_monster("goblin", 1, at + Vector2(1, 0))
	check(Defs.is_undead("skeleton") and not Defs.is_undead("goblin"), "skeletons are undead and goblins aren't")
	var temple := place_near_castle(w, "lamp_chapel")
	temple.built = true
	w.gold = 100000
	var monk := w.recruit(temple, "monk")
	check(HeroAI._effectiveness(monk, bones) > HeroAI._effectiveness(monk, gob), "a Monk rates light effective against the undead")
	check(HeroAI._unholy(bones) and not HeroAI._unholy(gob), "the undead count as unholy for Devotion")
	# Campaign foes stay out of the book until the company meets them.
	check(Codex.monster_known(w, "goblin") and Codex.monster_known(w, "cellar_rat"), "the wilds' monsters are in the book from the start")
	check(Codex.monster_known(w, "warlord") and not Codex.monster_known(w, "kharrow_pike") and not Codex.monster_known(w, "dragon"), "later acts' foes are hidden in act 1")
	w.act = 5
	check(Codex.monster_known(w, "steward") and not Codex.monster_known(w, "dragon"), "the dragon stays hidden until she wakes")
	w.dragon_awake = true
	check(Codex.monster_known(w, "dragon"), "and appears once she does")

func test_critters_and_weather() -> void:
	print("critters and weather")
	var w := new_world(21)
	w.run_for(1.0)
	var want := Wildlife.target_count(w)
	check(w.critters.size() == want and want > 10, "the wilds start with %d creatures (want %d)" % [w.critters.size(), want])
	var kinds := {}
	for c: Critter in w.critters:
		kinds[c.kind] = true
		check(w.passable(Vector2i(c.pos)) and Defs.WILD.has(c.kind), "a creature stands on open ground")
	check(kinds.size() == 3, "deer, hares and crows all live here")
	# Their dice are their own: the game's random numbers come out the same.
	var a := new_world(21)
	var b := new_world(21)
	b.wildlife_seeded = true   # no creatures at all
	for i in 300:
		a.tick(World.STEP)
		b.tick(World.STEP)
	check(a.rng.state == b.rng.state, "creatures never touch the main random numbers")
	# A hero walking up scatters the nearest deer.
	var deer: Critter = null
	for c: Critter in w.critters:
		if c.kind == "deer":
			deer = c
			break
	var hall := place_near_castle(w, "fighters_guild")
	w.gold = 5000
	w.run_for(15.0)
	var h := w.recruit(hall)
	check(h != null, "recruited a hero to walk about")
	if h != null and deer != null:
		h.pos = deer.pos + Vector2(2.0, 0.0)
		w.units[h.id].inside_id = 0
		Wildlife.update(w, 1.0)
		check(deer.mode == "flee", "a deer bolts from a hero two tiles away")
		deer.flee_until = w.time - 1.0
		h.pos = Vector2(1.0, 1.0)
		for i in 30:
			w.critter_rng.randf()
		Wildlife.update(w, 1.0)
		check(deer.mode == "graze", "and settles once they have gone")
	# Crows take to the air when startled and land again.
	for c: Critter in w.critters:
		if c.kind == "crow":
			c.mode = "flee"
			c.airborne = true
			check(c.is_flying(), "a startled crow is in the air")
			c.mode = "graze"
			c.airborne = false
			check(not c.is_flying(), "a settled crow is on the ground")
			break
	# Back to full strength by the next days.
	for i in 5:
		w.critters.pop_back()
	var short := Wildlife.target_count(w) - w.critters.size()
	for i in 3:
		Wildlife.new_day(w)
	check(w.critters.size() > Wildlife.target_count(w) - short, "the wilds fill back up")
	# They save and load.
	var path := "user://test_critters.save"
	check(SaveGame.save(w, path), "a world with creatures saves")
	var w2 := SaveGame.load_world(path)
	check(w2 != null and w2.critters.size() == w.critters.size() and w2.critters[0].kind == w.critters[0].kind and w2.critters[0].pos == w.critters[0].pos, "creatures survive a save")
	SaveGame.delete(path)
	# An old save without creatures gets a fresh set.
	if w2 != null:
		w2.critters.clear()
		w2.wildlife_seeded = false
		Wildlife.update(w2, 1.0)
		check(w2.critters.size() == Wildlife.target_count(w2), "a world from before the wilds is populated on the next tick")
	# Weather: only ever one of the known skies, fair at first, winter brings snow and never rain.
	var seen := {}
	var snow_in_winter := false
	var rain_in_winter := false
	for spell in 2 * Defs.SEASON_DAYS * 4 * 2:
		var k := Weather.kind_of(w, spell)
		seen[k["kind"]] = true
		var day := int(float(spell) * 0.5) + 1
		if spell < 2 * Defs.WEATHER_FAIR_DAYS:
			check(k["kind"] == "clear", "the first days are fair")
		var season := int((day - 1) / Defs.SEASON_DAYS) % 4
		if season != 3 and k["kind"] == "snow":
			check(false, "snow out of season (day %d)" % day)
		if season == 3 and k["kind"] == "snow":
			snow_in_winter = true
		if season == 3 and k["kind"] == "rain" and Defs.WEATHER_CHANCE[3]["rain"] == 0.0:
			rain_in_winter = true
	check(seen.has("rain") and seen.has("fog") and seen.has("clear") and snow_in_winter, "over two years it rains, fogs, snows and clears (%s)" % str(seen.keys()))
	check(not rain_in_winter, "no unexpected rain")
	w.time = Defs.DAY_LENGTH * 30.0
	var sky := Weather.at(w)
	check(sky.has("kind") and float(sky["amount"]) >= 0.0 and float(sky["amount"]) <= 1.0, "the sky reports a kind and an amount")
	check(Weather.at(w) == sky, "the same moment always has the same sky")

func test_monster_brawls() -> void:
	print("monster brawls")
	var w := new_world(23)
	var far := w.castle().pos + Vector2(40, 0)
	var wolf_den := w.add_lair("wolf_den", Vector2i(w.nearest_passable(Vector2i(far))))
	var camp := w.add_lair("goblin_camp", Vector2i(w.nearest_passable(Vector2i(far + Vector2(3, 0)))))
	var wolf := w.make_monster("wolf", 1, far, wolf_den.id)
	var goblin := w.make_monster("goblin", 1, far + Vector2(2.5, 0), camp.id)
	w.explored.fill(1)
	for i in 600:
		w.rng.randf()
		wolf.think_timer = minf(wolf.think_timer, 0.0)
		goblin.think_timer = minf(goblin.think_timer, 0.0)
		w._update_monster(wolf, 0.1)
		w._update_monster(goblin, 0.1)
		w.time += 0.1
		if not wolf.alive or not goblin.alive:
			break
	check(int(w.stats.get("monster_brawls", 0)) >= 1, "a wolf and a goblin from rival lairs brawl")
	check(wolf.hp < wolf.max_hp or goblin.hp < goblin.max_hp or not wolf.alive or not goblin.alive, "someone got hurt")
	check(w.log_entries.any(func(e): return String(e["text"]).contains("Wolf") or String(e["text"]).contains("Goblin") or String(e["text"]).contains("wolf") or String(e["text"]).contains("goblin")), "the Chronicle notes it")
	# Packmates never fight each other, and a lone monster has no quarrel.
	var w2 := new_world(23)
	var den := w2.add_lair("wolf_den", Vector2i(w2.nearest_passable(Vector2i(far))))
	var a := w2.make_monster("wolf", 1, far, den.id)
	var b := w2.make_monster("wolf", 1, far + Vector2(1, 0), den.id)
	check(w2._rival_near(a) == null and w2._rival_near(b) == null, "wolves of one den leave each other alone")
	var c := w2.make_monster("goblin", 1, far + Vector2(1.5, 0), den.id)
	check(w2._rival_near(a) == null, "monsters of one lair never rival")


func test_townsfolk() -> void:
	print("townsfolk and the town's mood")
	var w := new_world(7)
	w.gold = 3000
	var hall := place_near_castle(w, "fighters_guild")
	w.run_for(60.0 * 0.25)   # a morning: the doors open
	var out: Array = TownLife.folk_out(w)
	check(w.folk.size() >= 8, "the town has people (%d)" % w.folk.size())
	check(out.size() > 0, "some of them are out of doors by morning (%d)" % out.size())
	var roles := {}
	for f: Townsman in w.folk:
		roles[f.role] = true
	check(roles.has("peasant") and roles.has("hauler") and roles.has("guard") and roles.has("child"), "peasants, haulers, guards and children all live here")
	# They keep to open ground and never stand in a building.
	var bad := 0
	for i in 600:
		w.tick(World.STEP)
		for f: Townsman in TownLife.folk_out(w):
			if not TownLife._walkable(w, f.pos):
				bad += 1
	check(bad == 0, "townsfolk only stand on open ground (%d bad steps)" % bad)
	var moved := false
	for f: Townsman in TownLife.folk_out(w):
		moved = moved or f.state == "walk" or f.carrying
	check(moved, "folk are walking about")
	# Folk are show: their own dice, so the campaign is the same with or without them.
	var a := new_world(11)
	var b := new_world(11)
	b.town_life_on = false
	for w2: World in [a, b]:
		var g := place_near_castle(w2, "fighters_guild")
		w2.gold = 2000
		w2.run_for(10.0)
		w2.recruit(g)
	for i in 3000:
		a.tick(World.STEP)
		b.tick(World.STEP)
	check(a.gold == b.gold and a.rng.state == b.rng.state and a.heroes().size() == b.heroes().size(), "the same seed plays the same with the townsfolk or without (gold %d vs %d)" % [a.gold, b.gold])
	check(a.folk.size() > 0 and b.folk.is_empty(), "and only one of them has a crowd")
	# Mood: good news lifts the spirit, bad news and monsters at the gate sink it.
	var m := new_world(5)
	for mon: Monster in m.monsters():
		m.units.erase(mon.id)   # a quiet day: nothing prowling near the town
	m.run_for(5.0)
	var start := m.town_spirit
	check(TownLife.mood(m) == "steady", "a quiet town is steady (%.0f)" % start)
	TownLife.celebrate(m, "boss", "the fall of Test")
	check(TownLife.festive(m) and m.town_spirit > start, "a big win puts the bunting up")
	check(_has_fx(m, "bells", m.castle_id), "and rings the bells")
	m.run_for(30.0)
	check(TownLife.mood(m) == "thriving", "the town is thriving (%.0f)" % m.town_spirit)
	m.town_festival_until = 0.0
	TownLife.mourn(m, "hero")
	m.run_for(30.0)
	check(TownLife.gloomy(m) or m.town_spirit < 70.0, "a death in the company dampens things")
	m.town_gloom_until = 0.0
	m.town_spirit = 58.0
	m.run_for(0.6)
	var lair: Lair = m.lairs()[0]
	for i in 3:
		m.make_monster("goblin", 1, m.castle().pos + Vector2(4 + i, 4), lair.id)
	m.run_for(1.0)
	check(m.folk_frightened >= 2, "monsters at the gate are counted (%d)" % m.folk_frightened)
	m.run_for(14.0)
	check(m.town_spirit < 55.0, "and frighten the town (%s, %.0f)" % [TownLife.mood(m), m.town_spirit])
	# A bad enough day: the shutters go up, the guard doubles and the rest keep indoors.
	m.time = 60.0 * 0.3
	m.town_gloom_until = m.time + 999.0
	m.town_spirit = 10.0
	m.run_for(60.0 * 0.3)
	check(TownLife.mood(m) == "dire", "a dark day leaves the town dire (%.0f)" % m.town_spirit)
	var guards := TownLife.folk_out(m).filter(func(f: Townsman) -> bool: return f.role == "guard")
	check(guards.size() >= 3, "the guard doubles (%d out)" % guards.size())
	var shut := TownLife.folk_out(m).filter(func(f: Townsman) -> bool: return f.role != "guard")
	check(shut.size() <= 4, "while nearly everyone else keeps indoors (%d out)" % shut.size())
	# A returning company draws a crowd.
	var h := new_world(9)
	h.gold = 3000
	var g2 := place_near_castle(h, "fighters_guild")
	h.run_for(60.0 * 0.2)
	var hero1 := h.recruit(g2)
	var hero2 := h.recruit(g2)
	hero1.pos = h.castle().pos + Vector2(30, 0)
	hero2.pos = h.castle().pos + Vector2(30, 1)
	h.time = 60.0 * 0.3
	h.run_for(1.0)
	h.fx_events.clear()
	hero1.pos = h.castle().pos + Vector2(4, 3)
	hero2.pos = h.castle().pos + Vector2(4, 4)
	h.run_for(1.5)
	check(_has_fx(h, "homecoming", h.castle_id), "two heroes home from afar bring the crowd out")
	var cheering := h.folk.filter(func(f: Townsman) -> bool: return not f.inside and f.cheer_until > h.time)
	check(cheering.size() >= 2, "and they cheer (%d)" % cheering.size())
	# Night: the doors close and the guards carry lanterns.
	h.time = 60.0 * 0.752
	h.run_for(22.0)
	var night_out := TownLife.folk_out(h)
	check(night_out.all(func(f: Townsman) -> bool: return f.role == "guard" or f.state == "going_in"), "at night only the guards are out, bar the last few heading home (%d)" % night_out.size())
	check(night_out.all(func(f: Townsman) -> bool: return f.lantern), "and they carry lanterns")
	# Saves keep the mood, and old saves with none load as a steady town.
	var path := "user://test_town.save"
	m.town_spirit = 33.0
	m.town_festival_until = 999.0
	check(SaveGame.save(m, path), "a town with a mood saves")
	var m2 := SaveGame.load_world(path)
	check(m2 != null and is_equal_approx(m2.town_spirit, 33.0) and m2.town_festival_until == 999.0, "the spirit and the bunting survive a load")
	if m2 != null:
		m2.run_for(3.0)
		check(m2.folk.size() > 0, "and the town turns out again")
	SaveGame.delete(path)
	var old := new_world(3)
	old.town_spirit = Defs.TOWN_SPIRIT_START
	check(TownLife.mood(old) == "steady", "a new town begins steady")

func test_mood_and_bonds() -> void:
	print("mood, grudges, mourning and the tavern")
	var w := new_world(31)
	w.gold = 100000
	w.fort_rank = 3
	w.reveal(w.castle().pos, 30.0)
	var hall := place_near_castle(w, "fighters_guild")
	hall.built = true
	var tav := place_near_castle(w, "tavern")
	tav.built = true
	var a := w.recruit(hall)
	var b := recruit_more(w, hall)
	var c := recruit_more(w, hall)
	# Mood is read off morale, and it matters in a fight and at dawn.
	a.morale = 90.0
	b.morale = 10.0
	c.morale = 55.0
	check(a.mood() == "elated" and b.mood() == "gloomy" and c.mood() == "content", "morale reads as elated, gloomy or content")
	var foe := Monster.new()
	foe.type_id = "goblin"
	check(Mood.fight_bonus(a, foe) > 0.0 and Mood.fight_bonus(b, foe) < 0.0 and Mood.fight_bonus(c, foe) == 0.0, "high spirits help a hero hit, low spirits hurt")
	check(Mood.fight_bonus(foe, b) > 0.0 and Mood.fight_bonus(foe, a) < 0.0, "a gloomy hero is easier to hit and an elated one harder")
	check(Mood.dawn_loyalty(a) > 0.0 and Mood.dawn_loyalty(b) < 0.0 and Mood.dawn_loyalty(c) == 0.0, "loyalty drifts with spirits at dawn")
	# A friend's death swears a grudge on the killer's kind, which then helps against that kind.
	w._change_relation(a.id, b.id, 60.0)
	var g: Lair = w.lairs()[0]
	var killer := w.spawn_monster(g, "goblin")
	a.pos = c.pos
	w._kill(b, killer)
	check(a.grudges == ["goblin"], "a friend of the fallen swears a grudge against the killer's kind (%s)" % [a.grudges])
	check(c.grudges.is_empty(), "a stranger swears nothing")
	a.morale = 55.0
	check(Mood.fight_bonus(a, killer) == Defs.GRUDGE_HIT, "a grudge helps against that kind")
	var wolf := Monster.new()
	wolf.type_id = "wolf"
	check(Mood.fight_bonus(a, wolf) == 0.0, "but not against others")
	for k in 4:
		a.grudges.append("x%d" % k)
		while a.grudges.size() > Defs.GRUDGE_MAX:
			a.grudges.remove_at(0)
	check(a.grudges.size() <= Defs.GRUDGE_MAX, "grudges are capped")
	# The friend walks to the grave, pays respects, feels better, and the grave stands longer.
	var grave: Treasure = w.unopened("grave")[0]
	check(grave.buried_id == b.id and grave.buried_level == b.level, "the grave knows who lies in it")
	a.mourned.clear()
	a.morale = 40.0
	var opt := Mood.mourn_option(w, a, 1.0, 1.0)
	check(not opt.is_empty() and opt["goal"] == "mourn" and opt["target"] == grave.id, "a friend considers visiting the grave")
	check(Mood.mourn_option(w, c, 1.0, 1.0).is_empty(), "a stranger doesn't")
	a.pos = grave.pos + Vector2(0.5, 0.0)
	a.goal = "mourn"
	a.goal_target = grave.id
	var until0 := grave.until
	var log0 := w.log_entries.size()
	for i in 80:
		Mood.do_mourn(w, a, 0.1)
	check(a.mourned.has(b.id) and a.morale >= 40.0 + Defs.MOURN_MORALE - 0.01, "paying respects lifts morale (%.0f)" % a.morale)
	check(grave.until == until0 + Defs.MOURN_EXTRA_DAYS and grave.mourners == 1, "a mourned grave stands longer")
	check(w.log_entries.size() > log0, "the Chronicle remembers")
	check(Mood.mourn_option(w, a, 1.0, 1.0).is_empty(), "they visit each grave once")
	# Rivals scuffle in the tavern; friends toast.
	var d := recruit_more(w, hall)
	var e := recruit_more(w, hall)
	w._change_relation(d.id, e.id, -80.0)
	d.inside_id = tav.id
	e.inside_id = tav.id
	var hp0 := d.hp
	Mood.tavern_round(w, d, tav)
	check(d.hp < hp0 and e.hp < e.max_hp and int(w.stats.get("scuffles", 0)) == 1, "rivals in the tavern come to blows")
	Mood.tavern_round(w, d, tav)
	check(int(w.stats.get("scuffles", 0)) == 1, "but not twice running")
	var f := recruit_more(w, hall)
	w._change_relation(c.id, f.id, 70.0)
	c.inside_id = tav.id
	f.inside_id = tav.id
	c.morale = 70.0
	f.morale = 70.0
	var rel0 := c.relation(f.id)
	for i in 20:
		Mood.tavern_round(w, c, tav)
	check(c.relation(f.id) > rel0 and c.morale > 70.0, "friends in good spirits raise a cup together")
	# The new fields survive a save.
	a.grudges = ["goblin"]
	var path := "user://test_mood.save"
	SaveGame.save(w, path)
	var w2 := SaveGame.load_world(path)
	SaveGame.delete(path)
	var a2 := w2.get_unit(a.id) as Hero
	check(a2 != null and a2.grudges == ["goblin"] and a2.mourned.has(b.id), "grudges and mourning survive a save")

