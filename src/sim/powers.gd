class_name Powers
## Guild powers: one per guild, bought from its card once the guild reaches Defs.POWER_LEVEL.
## A power sends that guild's own heroes to do something (Defs.POWERS). Rules only; the state
## lives on Building (power_ready), Hero (call_key, call_pos, call_target, call_until, call_began)
## and World (consecrated).
##   A called hero drops errands (shopping, drinking, wandering, hunting) and walks to the call:
##     their goal is "call" until the work is done or the call lapses. Heroes on a Defend, Rescue
##     or Escort bounty finish that instead, and a hero running for their life keeps running.
##   A called party leader brings the party, through Party's follow rules.

static func power_of(b: Building) -> Dictionary:
	return Defs.POWERS.get(b.type_id, {}) if b != null else {}

## Seconds until this guild can use its power again (0 when ready).
static func wait(w: World, b: Building) -> float:
	return maxf(0.0, b.power_ready - w.time)

## Seconds a guild waits between uses: a day, or two thirds of one at level 3.
static func wait_after(b: Building) -> float:
	return Defs.POWER_WAIT_DAYS * Defs.DAY_LENGTH * (Defs.POWER_WAIT_L3 if b.level >= 3 else 1.0)

## True if this hero is free to answer a call right now.
static func is_free(w: World, h: Hero) -> bool:
	if not h.alive or h.goal == "flee":
		return false
	if h.flag_id != 0:
		var f: RewardFlag = w.flags.get(h.flag_id)
		if f != null and f.active and Defs.POWER_KEEPS.has(f.type):
			return false
	return true

## The heroes who would answer this guild's power now. `at` narrows powers that only reach
## heroes near a spot (Hold the Line, Volley Call); pass no spot to count every candidate.
static func answerers(w: World, b: Building, at := Vector2(-1, -1)) -> Array:
	var d := power_of(b)
	var classes: Array = d.get("heroes", [])
	var out: Array = []
	for h: Hero in w.heroes():
		if not classes.has(h.type_id) or not is_free(w, h):
			continue
		if at.x >= 0.0 and String(d["key"]) in ["hold_line", "volley"] and (h.inside_id != 0 or h.pos.distance_to(at) > float(d["radius"])):
			continue
		out.append(h)
	return out

## "" if this guild's power can be used on this target now, otherwise why not.
## With check_target false, only checks what doesn't depend on where it's aimed.
static func can_use(w: World, b: Building, at: Vector2, target: Unit, check_target := true) -> String:
	var d := power_of(b)
	if d.is_empty() or b == null or not b.alive or not b.built:
		return "This building has no power."
	if w.game_over:
		return "The campaign is over."
	if b.level < Defs.POWER_LEVEL:
		return "Opens when the %s reaches level %d." % [b.display_name, Defs.POWER_LEVEL]
	if wait(w, b) > 0.0:
		return "Ready again in %.1f days." % (wait(w, b) / Defs.DAY_LENGTH)
	if w.gold < int(d["cost"]):
		return "Not enough gold (%d needed)." % int(d["cost"])
	var key := String(d["key"])
	var classes: Array = d["heroes"]
	if not classes.is_empty() and answerers(w, b).is_empty():
		return "No %s is free to answer." % _class_names(classes, " or ")
	match key:
		"press_gang":
			if w.heroes().filter(func(h): return b.recruits.has(h.id)).size() > Defs.MAX_HEROES_PER_GUILD:
				return "The %s is already one over its limit." % b.display_name
		"open_drill":
			if drill_heroes(w).is_empty():
				return "No idle hero in town could use the practice."
		"free_round":
			if round_heroes(w, b).is_empty():
				return "Nobody is in or near the Tavern."
		"word":
			if word_lairs(w, b).is_empty():
				return "There is no word of any lair the company hasn't already found."
	if not check_target:
		return ""
	match String(d["target"]):
		"building":
			if not (target is Building) or not target.alive:
				return "Choose one of your buildings."
		"monster":
			if not (target is Monster) or not target.alive:
				return "Choose a monster."
		"lair":
			if not (target is Lair) or not target.alive:
				return "Choose a lair."
			if not w.is_explored(Vector2i(target.pos)):
				return "The company hasn't found that lair yet."
		"friend":
			if not (target is Hero or target is Building) or not target.alive:
				return "Choose one of your heroes or buildings."
		"point":
			if not d.get("anywhere", false) and not w.is_explored(Vector2i(at)):
				return "Choose ground the company has explored."
			if key in ["hold_line", "volley"] and answerers(w, b, at).is_empty():
				return "No %s is within %d tiles of that spot." % [_class_names(classes, " or "), int(d["radius"])]
	return ""

static func _class_names(classes: Array, sep: String) -> String:
	return sep.join(classes.map(func(c): return String(Defs.HERO_CLASSES[c]["name"])))

## Pays for and uses a guild's power. Returns true if it went off.
static func use(w: World, b: Building, at := Vector2(-1, -1), target: Unit = null) -> bool:
	if can_use(w, b, at, target) != "":
		return false
	var d := power_of(b)
	var key := String(d["key"])
	w.spend("powers", int(d["cost"]))
	b.power_ready = w.time + wait_after(b)
	w.stats["powers"] = int(w.stats.get("powers", 0)) + 1
	var spot := target.pos if target != null else at
	var who: Array = answerers(w, b, at)
	var named := who.size()
	match key:
		"muster", "sky_watch":
			_call(w, who, key, spot, target, Defs.POWER_GUARD_DAYS * Defs.DAY_LENGTH)
		"challenge":
			target.set_meta("challenged", true)
			_call(w, who, key, spot, target, Defs.POWER_CALL_MAX * 2.0)
		"ride_out", "consecrate", "wildfire", "wither", "strafe", "vigil":
			_call(w, who, key, spot, target, Defs.POWER_CALL_MAX)
		"hold_line":
			for h: Hero in who:
				h.add_buff("hold", w.time + Defs.HOLD_SECONDS)
				w.fx("dance", h, {})
		"volley":
			_volley(w, who, at)
		"word":
			var lairs := word_lairs(w, b)
			named = lairs.size()
			for l: Lair in lairs:
				w.reveal(l.pos, 1.5)
		"press_gang":
			named = 1 if _press_gang(w, b) != null else 0
		"open_drill":
			var idle := drill_heroes(w)
			named = idle.size()
			for h: Hero in idle:
				h.trained_day = w.day_number()
				w.stats["training"] = int(w.stats.get("training", 0)) + 1
				HeroAI.gain_xp(w, h, Defs.train_xp(h.level))
				HeroAI.feel(w, h, "learn")
				w.note(h, "Drilled at the Captain's expense.")
		"free_round":
			var there := round_heroes(w, b)
			named = there.size()
			for h: Hero in there:
				h.morale = minf(100.0, h.morale + Defs.FREE_ROUND_MORALE)
				w.fx("dance", h, {})
			for i in there.size():
				for j in range(i + 1, there.size()):
					if Defs.support_rank((there[i] as Hero).relation(there[j].id)) >= 1:
						w._change_relation(there[i].id, there[j].id, Defs.FREE_ROUND_BOND)
	w.fx("power", b, {"power": key, "at": spot})
	w.chronicle("power_" + key, {"guild": b.display_name, "count": named, "target": target.display_name if target != null else "",
		"heroes": w._join(who.map(func(h): return h.display_name)) if not who.is_empty() else "nobody"})
	return true

static func _call(w: World, who: Array, key: String, spot: Vector2, target: Unit, seconds: float) -> void:
	for h: Hero in who:
		if h.inside_id != 0:
			var inside := w.get_unit(h.inside_id)
			if inside != null:
				HeroAI._leave(w, h, inside)
			h.inside_id = 0
		if h.flag_id != 0:
			var f: RewardFlag = w.flags.get(h.flag_id)
			if f != null:
				f.assigned.erase(h.id)
			h.flag_id = 0
		h.call_key = key
		h.call_pos = spot
		h.call_target = target.id if target != null else 0
		h.call_until = w.time + seconds
		h.call_began = -1.0
		h.goal = "call"
		h.goal_target = h.call_target
		h.goal_pos = spot
		h.path.clear()
		h.path_goal = Vector2i(-999, -999)
		h.thought = "Answering the call: %s." % power_name(key)
		w.note(h, "Answered the call: %s." % power_name(key))

static func power_name(key: String) -> String:
	for t: String in Defs.POWERS:
		if String(Defs.POWERS[t]["key"]) == key:
			return String(Defs.POWERS[t]["name"])
	return key

static func end_call(h: Hero) -> void:
	h.call_key = ""
	h.call_target = 0
	h.call_began = -1.0
	if h.goal == "call":
		h.goal = "idle"
		h.goal_target = 0
		h.think_timer = 0.0

## True once a hero sent to do one thing on arrival is close enough to do it.
static func at_call(w: World, h: Hero) -> bool:
	match h.call_key:
		"strafe":
			return h.pos.distance_to(h.call_pos) <= 2.5
		"ride_out", "consecrate":
			return h.pos.distance_to(h.call_pos) <= 1.6
		"wildfire", "wither":
			var t := w.get_unit(h.call_target)
			return t != null and h.pos.distance_to(t.pos) <= h.attack_range + t.radius + 0.1
	return false

## Every hero answering the same call as h (the same power on the same target or spot).
static func _same_call(w: World, h: Hero) -> Array:
	return w.heroes().filter(func(o): return o.call_key == h.call_key and o.call_target == h.call_target and o.call_pos.distance_to(h.call_pos) < 0.1)

## A called hero's turn: walk to the call and do the work. Called from HeroAI while goal is "call".
static func do_call(w: World, h: Hero, dt: float) -> void:
	if h.call_key == "" or w.time > h.call_until:
		end_call(h)
		return
	var target := w.get_unit(h.call_target)
	if h.call_target != 0:
		if target == null or not target.alive:
			end_call(h)
			return
		h.call_pos = target.pos
	match h.call_key:
		"muster":
			_guard(w, h, dt, target.radius + 1.2, "Standing guard at the %s." % target.display_name)
		"sky_watch":
			_guard(w, h, dt, 2.5, "Circling on watch.")
		"challenge":
			h.thought = "Answering the Open Challenge: %s." % target.display_name
			w.engage(h, target, dt)
		"ride_out":
			if w.move_unit(h, h.call_pos, dt, 1.5):
				w.reveal(h.call_pos, Defs.RIDE_OUT_REVEAL)
				for o: Hero in _same_call(w, h):
					end_call(o)
		"consecrate":
			if w.move_unit(h, h.call_pos, dt, 1.5):
				w.consecrated.append({"pos": h.call_pos, "until": w.time + Defs.CONSECRATE_DAYS * Defs.DAY_LENGTH})
				w.fx("power", h, {"power": "consecrated", "at": h.call_pos})
				for o: Hero in _same_call(w, h):
					end_call(o)
		"wildfire":
			if w.move_unit(h, h.call_pos, dt, h.attack_range + target.radius):
				var burn := minf(target.hp, target.max_hp * Defs.WILDFIRE_BURN)
				target.damage_by[h.id] = float(target.damage_by.get(h.id, 0.0)) + burn
				target.hp -= burn
				target.last_hit_time = w.time
				w.fx("hit", target, {"amount": int(round(burn)), "ally": false, "weapon": "anima"})
				var mates := _same_call(w, h)
				if target.hp <= 0.0:
					w._kill(target, h)
				for o: Hero in mates:
					end_call(o)
		"wither":
			if w.move_unit(h, h.call_pos, dt, h.attack_range + target.radius):
				target.set_meta("withered_until", w.time + Defs.WITHER_DAYS * Defs.DAY_LENGTH)
				w.fx("power", target, {"power": "withered", "at": target.pos})
				for o: Hero in _same_call(w, h):
					end_call(o)
		"strafe":
			if w.move_unit(h, h.call_pos, dt, 2.4):
				var r := float(Defs.POWERS["wyvern_roost"]["radius"])
				var foe := w.nearest(h.call_pos, w.monsters() + w.lairs(), r)
				if foe != null:
					w.strike(h, foe, h.atk * Defs.STRAFE_MULT)
				end_call(h)
		"vigil":
			_vigil(w, h, dt, target)

## Muster at the Gate and Sky Watch: stay at the post and go after anything that comes near.
static func _guard(w: World, h: Hero, dt: float, ring: float, thought: String) -> void:
	h.thought = thought
	var foe := w.nearest(h.call_pos, w.monsters(), Defs.POWER_GUARD_RANGE) if h.can_fight() else null
	if foe != null:
		w.engage(h, foe, dt)
		return
	if h.goal_pos.distance_to(h.call_pos) > ring + 0.5 or h.goal_pos.distance_to(h.call_pos) < ring - 0.8:
		h.goal_pos = h.call_pos + Vector2.from_angle(w.rng.randf() * TAU) * ring
	if w.move_unit(h, h.goal_pos, dt, 0.5) and (h.call_key == "sky_watch" or w.rng.randf() < 0.01):
		h.goal_pos = h.call_pos + Vector2.from_angle(w.rng.randf() * TAU) * ring

## Vigil: once beside the one they were sent to, heal everyone there for 30 seconds.
static func _vigil(w: World, h: Hero, dt: float, target: Unit) -> void:
	if h.call_began < 0.0:
		if not w.move_unit(h, h.call_pos, dt, target.radius + 1.5):
			return
		h.call_began = w.time
		h.call_until = w.time + Defs.VIGIL_SECONDS
	h.thought = "Keeping vigil over %s." % target.display_name
	if h.pos.distance_to(h.call_pos) > target.radius + 2.5:
		w.move_unit(h, h.call_pos, dt, target.radius + 1.5)
	var healed := 0.0
	for o: Hero in w.heroes():
		if o.inside_id == 0 and o.pos.distance_to(h.call_pos) <= Defs.VIGIL_RANGE and o.hp < o.max_hp:
			var amount := minf(o.max_hp - o.hp, o.max_hp * Defs.VIGIL_HEAL * dt)
			o.hp += amount
			healed += amount
	if healed > 0.0:
		h.heals_done += 1 if int(w.time) != int(w.time - dt) else 0

static func _volley(w: World, who: Array, at: Vector2) -> void:
	var r := 3.0
	for h: Hero in who:
		for i in Defs.VOLLEY_ARROWS:
			var foes: Array = (w.monsters() + w.lairs()).filter(func(m): return m.alive and m.pos.distance_to(at) <= r)
			if foes.is_empty():
				break
			foes.sort_custom(func(a, b): return a.pos.distance_to(at) < b.pos.distance_to(at))
			w.strike(h, foes[i % foes.size()], h.atk)

## Press Gang: one more of the guild's own on the spot (the class it has fewest of, if it takes several).
static func _press_gang(w: World, b: Building) -> Hero:
	var counts := {}
	for h: Hero in w.heroes():
		if b.recruits.has(h.id):
			counts[h.type_id] = int(counts.get(h.type_id, 0)) + 1
	var cls := ""
	for c: String in b.recruit_classes():
		if cls == "" or int(counts.get(c, 0)) < int(counts.get(cls, 0)):
			cls = c
	var price: int = Defs.HERO_CLASSES[cls]["cost"]
	w.refund("hiring", price)   # the power's own price covers the hire
	var kept := b.recruits.duplicate()
	b.recruits.clear()   # the press gang doesn't ask whether there's a bunk free
	var h := w.recruit(b, cls)
	b.recruits.assign(kept + b.recruits)
	if h == null:
		w.spend("hiring", price)
	return h

## Open Drill: heroes idling in town who haven't trained today and still have something to learn.
static func drill_heroes(w: World) -> Array:
	var c := w.castle()
	if c == null:
		return []
	return w.heroes().filter(func(h): return h.pos.distance_to(c.pos) < Defs.HOME_RANGE and h.goal in ["idle", "patrol", "rest", "drink", "shop"] and h.trained_day != w.day_number() and h.level < Defs.TRAIN_MAX_LEVEL and h.call_key == "")

## Free Round: heroes inside the Tavern or within a few tiles of it.
static func round_heroes(w: World, b: Building) -> Array:
	return w.heroes().filter(func(h): return h.inside_id == b.id or (h.inside_id == 0 and h.pos.distance_to(b.pos) <= Defs.FREE_ROUND_RANGE))

## Word on the Street: lairs near the Den the company hasn't found yet.
static func word_lairs(w: World, b: Building) -> Array:
	return w.lairs().filter(func(l): return l.pos.distance_to(b.pos) <= Defs.WORD_RANGE and not w.is_explored(Vector2i(l.pos)))

# ---------------------------------------------------------------- hooks

## True while this ground is consecrated.
static func consecrated_at(w: World, p: Vector2) -> bool:
	var r := float(Defs.POWERS["lamp_chapel"]["radius"])
	for z: Dictionary in w.consecrated:
		if float(z["until"]) > w.time and (z["pos"] as Vector2).distance_to(p) <= r:
			return true
	return false

## Extra damage against the undead and dark casters standing on consecrated ground.
static func consecrated_bonus(w: World, t: Unit) -> float:
	if t is Monster and HeroAI._unholy(t) and consecrated_at(w, t.pos):
		return Defs.CONSECRATE_DAMAGE
	return 0.0

## A lair that can't spawn right now: under a Withering Curse, or a crypt or Undercroft on consecrated ground.
static func lair_stilled(w: World, l: Lair) -> bool:
	if withered(w, l):
		return true
	return l.type_id in ["old_crypt", "undercroft"] and consecrated_at(w, l.pos)

static func withered(w: World, l: Lair) -> bool:
	return float(l.get_meta("withered_until", -1.0)) > w.time

## Hold the Line: +3 defence while it lasts.
static func hold_def(w: World, t: Unit) -> float:
	return Defs.HOLD_DEF if t.has_buff("hold", w.time) else 0.0

## Open Challenge: the hero who lands the killing blow on the named monster earns extra xp.
static func on_monster_killed(w: World, m: Monster, killer: Unit) -> void:
	if not m.has_meta("challenged"):
		return
	if killer is Hero:
		var bonus := int(round(m.xp_value * Defs.CHALLENGE_XP))
		HeroAI.gain_xp(w, killer, bonus)
		w.note(killer, "Won the Open Challenge against %s." % m.display_name)
		w.chronicle("challenge_won", {"hero": killer.display_name, "monster": m.display_name})

static func update(w: World) -> void:
	if not w.consecrated.is_empty():
		w.consecrated = w.consecrated.filter(func(z): return float(z["until"]) > w.time)
