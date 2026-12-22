class_name Mood
extends RefCounted
## Morale and the bonds between heroes, put to work.
##
## Morale is felt in a fight (high spirits hit and dodge better, low spirits worse) and at dawn
## (loyalty drifts with it), and the view shows it: heroes slump when gloomy and cheer when elated.
##
## Friends and foes: when a hero falls, their friends swear a grudge against whatever killed them
## (a better hit against that kind), and walk out to the grave to pay their respects, which lifts
## their morale and draws mourners together. A mourned grave stands a day longer. Over a drink in
## the tavern, rivals come to blows and friends raise a cup.

## Hit and dodge a hero gains (or loses) from how they feel. The attacker's mood helps them hit,
## the target's mood changes how easy they are to hit, and a grudge helps against its monster.
static func fight_bonus(a: Unit, target: Unit) -> float:
	var bonus := 0.0
	if a is Hero:
		var h: Hero = a
		bonus += _mood_edge(h)
		if target is Monster and h.grudges.has(target.type_id):
			bonus += Defs.GRUDGE_HIT
	if target is Hero:
		bonus -= _mood_edge(target as Hero)
	return bonus

static func _mood_edge(h: Hero) -> float:
	match h.mood():
		"elated":
			return Defs.MOOD_HIT
		"gloomy":
			return -Defs.MOOD_GLOOM_HIT
	return 0.0

## Loyalty a hero gains or loses at dawn from their spirits.
static func dawn_loyalty(h: Hero) -> float:
	match h.mood():
		"elated":
			return Defs.MOOD_LOYALTY
		"gloomy":
			return -Defs.MOOD_LOYALTY
	return 0.0

## A hero has fallen: their friends take it hard and the closest swears a grudge on the killer's kind.
static func on_hero_death(w: World, dead: Hero, killer: Unit) -> void:
	if not (killer is Monster):
		return
	var kind: String = killer.type_id
	if kind == "":
		return
	var closest: Hero = null
	for o in w.heroes():
		var other: Hero = o
		if other == dead or other.relation(dead.id) <= Defs.GRAVE_FRIEND:
			continue
		if other.grudges.has(kind):
			continue
		other.grudges.append(kind)
		while other.grudges.size() > Defs.GRUDGE_MAX:
			other.grudges.remove_at(0)
		w.note(other, "Swore a grudge against every %s, for %s." % [killer.display_name.to_lower(), dead.display_name])
		if closest == null or other.relation(dead.id) > closest.relation(dead.id):
			closest = other
	if closest != null:
		closest.say(Chronicle.bark("grudge", {}, w.rng), 4.0)
		w.chronicle("grudge", {"hero": closest.display_name, "foe": killer.display_name.to_lower(), "dead": dead.display_name})

## A grave worth a walk: a friend's, within reach, not yet visited by this hero, in safe enough country.
static func mourn_option(w: World, h: Hero, health: float, risk: float) -> Dictionary:
	if h.relations.is_empty() or h.pos.distance_to(w.castle().pos) > Defs.MOURN_RANGE * 2.0:
		return {}
	var best: Treasure = null
	var best_score := -INF
	for u in w.treasures():
		var t: Treasure = u
		if t.type_id != "grave" or t.opened or t.buried_id == 0 or h.mourned.has(t.buried_id):
			continue
		var bond := h.relation(t.buried_id)
		if bond <= Defs.GRAVE_FRIEND or not w.is_explored(Vector2i(t.pos)):
			continue
		var d := h.pos.distance_to(t.pos)
		if d > Defs.MOURN_RANGE:
			continue
		var s := (0.8 + bond / 200.0) * health - d / 80.0 - w.estimate_danger(t.pos, h) * risk * 0.4
		if s > best_score:
			best_score = s
			best = t
	if best == null:
		return {}
	return {"goal": "mourn", "target": best.id, "score": best_score,
		"why": "Wants to pay respects at %s." % best.display_name.to_lower().replace("grave of ", "the grave of ")}

## Walk to the grave, stand there a while, and come away lighter.
static func do_mourn(w: World, h: Hero, dt: float) -> void:
	var t := w.get_unit(h.goal_target) as Treasure
	if t == null or not t.alive or t.opened:
		HeroAI._reset(h)
		return
	if h.study_timer < 0.0:
		if w.move_unit(h, t.pos, dt, 0.9):
			h.study_timer = Defs.MOURN_TIME
			h.thought = "Standing at the grave of %s." % t.buried_name
			h.say(Chronicle.bark("mourn", {}, w.rng), 3.0)
		elif h.goal_time > 90.0:
			HeroAI._reset(h)
		return
	h.study_timer -= dt
	if h.study_timer > 0.0:
		return
	h.study_timer = -1.0
	h.mourned[t.buried_id] = true
	h.morale = minf(100.0, h.morale + Defs.MOURN_MORALE)
	for o in w.heroes():
		var other: Hero = o
		if other != h and other.goal == "mourn" and other.goal_target == t.id and other.pos.distance_to(h.pos) < 3.0:
			w._change_relation(h.id, other.id, Defs.MOURN_BOND)
	w.note(h, "Paid respects at the grave of %s." % t.buried_name)
	t.mourners += 1
	if t.mourners == 1:
		t.until += Defs.MOURN_EXTRA_DAYS
		w.stats["graves_mourned"] = int(w.stats.get("graves_mourned", 0)) + 1
		w.chronicle("remembrance_veteran" if t.buried_level >= 5 else "remembrance", {"hero": h.display_name, "dead": t.buried_name})
	HeroAI._reset(h)

## Called as a hero finishes a drink: rivals in the tavern come to blows, friends raise a cup.
static func tavern_round(w: World, h: Hero, tavern: Building) -> void:
	for o in w.heroes():
		var other: Hero = o
		if other == h or other.inside_id != tavern.id:
			continue
		var rel := h.relation(other.id)
		if rel <= Defs.SCUFFLE_RIVAL and w.time - h.scuffled_at > Defs.SCUFFLE_COOLDOWN and w.time - other.scuffled_at > Defs.SCUFFLE_COOLDOWN:
			_scuffle(w, h, other)
			return
		if rel >= Defs.GRAVE_FRIEND and h.morale >= 60.0 and other.morale >= 60.0 and w.rng.randf() < 0.5:
			w._change_relation(h.id, other.id, Defs.TOAST_BOND)
			h.morale = minf(100.0, h.morale + Defs.TOAST_MORALE)
			other.morale = minf(100.0, other.morale + Defs.TOAST_MORALE)
			h.say(Chronicle.bark("toast", {}, w.rng), 3.0)
			if w.rng.randf() < 0.25:
				w.chronicle("tavern_toast", {"a": h.display_name, "b": other.display_name})
			return

static func _scuffle(w: World, a: Hero, b: Hero) -> void:
	a.scuffled_at = w.time
	b.scuffled_at = w.time
	for x: Hero in [a, b]:
		x.hp = maxf(1.0, x.hp - x.max_hp * Defs.SCUFFLE_HP)
		x.morale = maxf(0.0, x.morale - 10.0)
	a.say(Chronicle.bark("scuffle", {}, w.rng), 3.0)
	b.say(Chronicle.bark("scuffle", {}, w.rng), 3.0)
	w._change_relation(a.id, b.id, -4.0)
	w.stats["scuffles"] = int(w.stats.get("scuffles", 0)) + 1
	w.note(a, "Came to blows with %s at the tavern." % b.display_name)
	w.note(b, "Came to blows with %s at the tavern." % a.display_name)
	w.chronicle("tavern_scuffle", {"a": a.display_name, "b": b.display_name})
