class_name Skills
## Guild skills in a fight. Plain stat skills are folded into Hero.recompute_stats; the rest hook
## in here: actives fire when a hero's swing comes off cooldown (or, for healers and dancers, when
## they tend someone), Smoke Bomb and Second Wind when a hero is badly hurt, and World.strike asks
## for Riposte, Shield Wall, Hex, Blood Price, Devotion and the buffs from Captain's orders.

static func is_ready(w: World, h: Hero, key: String) -> bool:
	return h.has_skill(key) and w.time >= float(h.skill_ready.get(key, 0.0))

static func _use(w: World, h: Hero, key: String) -> void:
	var d: Dictionary = Defs.SKILLS[key]
	h.skill_ready[key] = w.time + float(d.get("cd", 10.0))
	w.stats["skills_used"] = int(w.stats.get("skills_used", 0)) + 1
	w.fx("skill", h, {"skill": key})
	h.say("%s!" % d["name"], 1.2)

## A hero's attack is ready. Returns true if an active skill took the swing in place of the
## ordinary strike; buffs and curses return false so the ordinary strike still lands.
static func on_swing(w: World, h: Hero, target: Unit) -> bool:
	for key: String in h.skills:
		var d: Dictionary = Defs.SKILLS[key]
		if not d.get("active", false) or not is_ready(w, h, key):
			continue
		match String(d["effect"]):
			"strike":
				_use(w, h, key)
				_skill_strike(w, h, target, d)
				return true
			"hex":
				if target is Monster:
					_use(w, h, key)
					target.add_buff("hex", w.time + float(d["seconds"]))
			"frenzy":
				_use(w, h, key)
				h.add_buff("frenzy", w.time + float(d["seconds"]))
			"taunt":
				var r: float = d["radius"]
				var foes := w.monsters().filter(func(m): return m.alive and m.pos.distance_to(h.pos) <= r and not w.is_boss(m))
				var friends := w.heroes().filter(func(o): return o != h and o.inside_id == 0 and o.pos.distance_to(h.pos) <= r)
				if foes.size() >= 2 or (not foes.is_empty() and not friends.is_empty()):
					_use(w, h, key)
					for m in foes:
						m.target_id = h.id
						m.last_attacker_id = h.id
						m.last_hit_time = w.time
			"mend":
				_mend(w, h, key, d)
			"dim":
				var r: float = d["radius"]
				var foes := w.monsters().filter(func(m): return m.alive and m.pos.distance_to(h.pos) <= r)
				if not foes.is_empty():
					_use(w, h, key)
					for m in foes:
						m.add_buff("dim", w.time + float(d["seconds"]))
	return false

static func _skill_strike(w: World, h: Hero, target: Unit, d: Dictionary) -> void:
	var hits := int(d.get("hits", 1))
	var mult: float = d.get("mult", 1.0)
	var at := target.pos
	for i in hits:
		if target.alive:
			w.strike(h, target, h.atk * mult)
	var splash: float = d.get("splash", 0.0)
	if splash > 0.0:
		for m in w.monsters():
			if m != target and m.alive and m.pos.distance_to(at) <= splash:
				w.strike(h, m, h.atk * float(d["splash_mult"]))
	var extra := int(d.get("extra", 0))
	if extra > 0:
		var reach := h.attack_range + 0.5
		var others := w.monsters().filter(func(m): return m != target and m.alive and m.pos.distance_to(h.pos) <= reach)
		others.sort_custom(func(a, b): return a.pos.distance_to(h.pos) < b.pos.distance_to(h.pos))
		for m in others.slice(0, extra):
			w.strike(h, m, h.atk * float(d["extra_mult"]))

## Healers and dancers tending someone: Sanctuary and Rousing Reel go off when they'd help.
static func on_support(w: World, h: Hero) -> void:
	for key: String in h.skills:
		var d: Dictionary = Defs.SKILLS[key]
		if not d.get("active", false) or not is_ready(w, h, key):
			continue
		match String(d["effect"]):
			"mend":
				_mend(w, h, key, d)
			"reel":
				var r: float = d["radius"]
				var tired := w.heroes().filter(func(o): return o != h and o.inside_id == 0 and o.pos.distance_to(h.pos) <= r)
				if tired.size() >= 2:
					_use(w, h, key)
					var strength := 1.0 + h.gear_bonus("dance") + h.skill_bonus("dance_pct")
					for o in tired:
						HeroAI._refresh(w, h, o, strength)

## Sanctuary: heals everyone nearby, but only when at least two of them are hurt.
static func _mend(w: World, h: Hero, key: String, d: Dictionary) -> bool:
	var r: float = d["radius"]
	var near := w.heroes().filter(func(o): return o.inside_id == 0 and o.pos.distance_to(h.pos) <= r)
	if near.filter(func(o): return o.hp_ratio() < 0.7).size() < 2:
		return false
	_use(w, h, key)
	for o in near:
		var amount := minf(o.max_hp - o.hp, o.max_hp * float(d["amount"]))
		if amount > 0.0:
			o.hp += amount
			w.fx("heal", o, {"amount": int(round(amount))})
	return true

## Badly hurt and under attack: Smoke Bomb or Second Wind, if they have them. True if one went off.
static func on_low_hp(w: World, h: Hero) -> bool:
	for key: String in h.skills:
		var d: Dictionary = Defs.SKILLS[key]
		if not d.get("active", false) or not is_ready(w, h, key):
			continue
		match String(d["effect"]):
			"vanish":
				_use(w, h, key)
				h.add_buff("vanish", w.time + float(d["seconds"]))
				for m in w.monsters():
					if m.target_id == h.id:
						m.target_id = 0
					if m.last_attacker_id == h.id:
						m.last_attacker_id = 0
				h.last_attacker_id = 0
				return true
			"second_wind":
				_use(w, h, key)
				var amount := h.max_hp * float(d["amount"])
				h.hp = minf(h.max_hp, h.hp + amount)
				w.fx("heal", h, {"amount": int(round(amount))})
				return true
	return false

# ---------------------------------------------------------------- hooks for World.strike

## Extra hit chance for an attacker (Rallying Horn).
## Less for a foe dazzled by Dawn Litany.
static func hit_bonus(w: World, a: Unit) -> float:
	return (Defs.RALLY_HIT if a.has_buff("rally", w.time) else 0.0) - (Defs.DIM_HIT if a.has_buff("dim", w.time) else 0.0)

## Extra dodge for a defender (Rallying Horn, Smoke Bomb).
static func dodge_bonus(w: World, t: Unit) -> float:
	var b := 0.0
	if t.has_buff("rally", w.time):
		b += Defs.RALLY_DODGE
	if t.has_buff("vanish", w.time):
		b += Defs.VANISH_DODGE
	return b

## Extra defence for a hero standing near a Shield Wall.
static func ward(w: World, t: Unit) -> float:
	if not (t is Hero):
		return 0.0
	var best := 0.0
	for o in w.heroes():
		if o.inside_id != 0 or o.pos.distance_to(t.pos) > Defs.WARD_RANGE:
			continue
		best = maxf(best, (o as Hero).skill_bonus("ward"))
	return best

## Damage multiplier from skills and curses for this attacker against this target.
static func damage_mult(w: World, a: Unit, t: Unit) -> float:
	var m := 1.0
	if t.has_buff("hex", w.time):
		m += Defs.HEX_DAMAGE
	if a is Hero and t is Monster and HeroAI._unholy(t):
		m += (a as Hero).skill_bonus("smite") if (a as Hero).role() == "fighter" else 0.0
	if a is Hero:
		m += Shrines.undead_bonus(w, t)
	m += Powers.consecrated_bonus(w, t)
	return m

## After a hit lands: Blood Price heals the attacker.
static func after_hit(a: Unit, dealt: float) -> void:
	if a is Hero and dealt > 0.0:
		var ls := (a as Hero).skill_bonus("lifesteal")
		if ls > 0.0:
			a.hp = minf(a.max_hp, a.hp + dealt * ls)

## A foe just missed a hero: Riposte may strike back.
static func on_miss(w: World, a: Unit, t: Unit) -> void:
	if not (t is Hero) or not (a is Monster) or not a.alive or not t.alive:
		return
	var h := t as Hero
	var chance := h.skill_bonus("riposte")
	if chance <= 0.0 or a.pos.distance_to(h.pos) > h.attack_range + a.radius + 0.3:
		return
	if w.rng.randf() < chance:
		w.fx("skill", h, {"skill": "riposte"})
		w.strike(h, a, h.atk * Defs.RIPOSTE_MULT)

## Attack cooldown multiplier (Frenzy).
static func haste(w: World, a: Unit) -> float:
	return 0.5 if a.has_buff("frenzy", w.time) else 1.0
