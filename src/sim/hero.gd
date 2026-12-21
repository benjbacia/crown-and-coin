class_name Hero
extends Unit

var level: int = 1
## Stays the same from act to act, unlike id, so friendships survive the Veterans' Roll. 0 until needed.
var uid: int = 0
var promoted: bool = false
var xp: int = 0
var xp_carry: float = 0.0  # fractions of xp from hits, paid out as they add up to whole points
var gold: int = 30
var potions: int = 2
var gear_slots: Dictionary = {}  # slot ("body", "head", "extra") -> gear key, e.g. "steel_armor"
var traits: Array[String] = []
## This hero's own growth: a grade (A to E) for each of hp, atk, def and dodge, rolled at
## recruitment, and the grade's factor on the class's leaning. Hidden until the crown researches it.
var growth_grades: Dictionary = {}
var growth_luck: Dictionary = {}
var fatigue: float = 0.0      # 0..100
var morale: float = 70.0      # 0..100
var loyalty: float = 60.0     # 0..100, how the hero feels about the crown
var sight: float = 5.0
var guild_id: int = 0
var party_id: int = 0          # adventuring party (World.parties), 0 for none
var title: String = ""
var kills: int = 0
var lairs_cleared: int = 0
var bounties_won: int = 0
var gold_earned: int = 0
var near_deaths: int = 0
var recruited_day: float = 0.0
var weapon_item: String = ""    # equipped weapon (key of Defs.WEAPONS), "" for none
var bag: Array[String] = []     # carried loot: weapon keys and promotion item keys
var weapon_uses: int = 0         # uses left on the equipped weapon
var bag_uses: Dictionary = {}    # item key -> uses left, for part-worn weapons in the bag
var heal_power: float = 0.0
var heals_done: int = 0
var support_cd: float = 0.0     # healer/dancer cooldown
var history: Array[String] = []  # notable moments, oldest first, for the roster
var trained_day: int = -1        # one practice session a day
var rescues: int = 0             # times this hero saved someone
var trouble_day: int = -1        # last day the crown was told this hero was in trouble
var motive_fed_day: int = -1     # last day something fed this hero's motive (see HeroAI.feel)
var restless: float = 0.0        # 0..RESTLESS_MAX: builds while loitering in town, fades outside it
var studied_at: float = -999.0   # world time of the last field trip
var brawled_at: float = -999.0   # world time of the last tavern scrap
var study_timer: float = -1.0    # time left on the experiment at hand, or -1 while walking to it
var fight_target_id: int = 0     # the last thing this hero swung at, so a new foe gets a battle cry
var battle_cry_time: float = -100.0

## Guild skills this hero has learned (keys of Defs.SKILLS), and when each active one is ready again.
var skills: Array[String] = []
## A guild power that has called this hero (see Powers): the power's key ("" for none), where or
## whom it sends them to, when it lapses, and when their work there began (-1 until they arrive).
var call_key: String = ""
var call_pos: Vector2 = Vector2.ZERO
var call_target: int = 0
var call_until: float = 0.0
var call_began: float = -1.0
var skill_ready: Dictionary = {}

## Memory: place key -> fear (0..1). Near-death experiences make a place scarier.
var fears: Dictionary = {}
## Relationships: other hero id -> -100 (rival) .. 100 (friend)
var relations: Dictionary = {}
## Kinds of monster (keys of Defs.MONSTERS) this hero has sworn to avenge a friend on: a better hit against them.
var grudges: Array[String] = []
var mourned: Dictionary = {}     # fallen hero id -> true, once this hero has stood at their grave
var scuffled_at: float = -999.0  # world time of the last tavern fight with a rival

# Current intent, chosen by HeroAI.
var goal: String = "idle"     # idle, flag, hunt, rest, shop, drink, wander, flee, patrol
var goal_target: int = 0      # unit or flag id
var goal_pos: Vector2 = Vector2.ZERO
var rounds_stop: int = 0       # the building a warden last walked to on their rounds (not saved: they start from the nearest)
var on_prowl := false          # out looking for a fight, or in the one they found (not saved)
var watch_timer: float = 0.0   # a prowler standing at their spot, looking about (not saved: they just look again)
var goal_score: float = 0.0
var goal_time: float = 0.0
var flag_id: int = 0
var think_timer: float = 0.0
var thought: String = "Just arrived."
var bark: String = ""
var bark_timer: float = 0.0
var stuck_timer: float = 0.0
var inside_id: int = 0       # building the hero is resting/shopping in (hidden from monsters)
var busy_timer: float = 0.0  # time left on an in-building activity
var last_pos: Vector2 = Vector2.ZERO

func class_data() -> Dictionary:
	return Defs.HERO_CLASSES[type_id]

## What this hero's class wants out of life: an entry of Defs.TEMPERAMENTS.
func temperament() -> Dictionary:
	return Defs.TEMPERAMENTS.get(class_data().get("temperament", ""), {})

func motive() -> String:
	return temperament().get("motive", "")

## How much this hero's temperament likes doing `act` right now (1.0 = no opinion).
func act_mult(act: String, night := false) -> float:
	var tm := temperament()
	var m: float = tm.get("acts", {}).get(act, 1.0)
	var key := "night_acts" if night else "day_acts"
	m *= float(tm.get(key, {}).get(act, 1.0))
	return m

## Only a Thief would dig up a grave (see World.open_treasure).
func robs_graves() -> bool:
	return String(class_data().get("temperament", "")) == "scoundrel"

func has_trait(t: String) -> bool:
	return traits.has(t)

func class_title() -> String:
	if promoted and class_data().has("promotion"):
		return class_data()["promotion"]["name"]
	return class_data()["name"]

func is_mounted() -> bool:
	return class_data().get("mounted", false)

func full_name() -> String:
	if title != "":
		return "%s %s" % [display_name, title]
	return display_name

func base_stat(key: String) -> float:
	return float(class_data()[key])

## Per-level growth for a stat: the class's leaning times this hero's own roll.
func growth(stat: String) -> float:
	var g: Dictionary = Defs.GROWTH.get(type_id, {})
	return float(g.get(stat, 1.0)) * float(growth_luck.get(stat, 1.0))

## Rolls this hero's growth: one grade per stat, weighted so most heroes are typical for their
## class (C) and a few are gifted (A) or slow (E).
func roll_growth(rng: RandomNumberGenerator) -> void:
	for stat: String in Defs.GROWTH_STATS:
		var r := rng.randf()
		var pick: Dictionary = Defs.GROWTH_GRADES[-1]
		for g: Dictionary in Defs.GROWTH_GRADES:
			r -= float(g["chance"])
			if r < 0.0:
				pick = g
				break
		growth_grades[stat] = pick["grade"]
		growth_luck[stat] = float(pick["factor"])

## Gives a hero from an older save grades: the nearest grade to their old roll, or a fresh roll.
func ensure_growth(rng: RandomNumberGenerator) -> void:
	if growth_grades.size() == Defs.GROWTH_STATS.size():
		return
	if growth_luck.is_empty():
		roll_growth(rng)
		return
	for stat: String in Defs.GROWTH_STATS:
		var luck: float = growth_luck.get(stat, 1.0)
		var best: Dictionary = Defs.GROWTH_GRADES[2]
		for g: Dictionary in Defs.GROWTH_GRADES:
			if absf(float(g["factor"]) - luck) < absf(float(best["factor"]) - luck):
				best = g
		growth_grades[stat] = best["grade"]
		growth_luck[stat] = float(best["factor"])

## The grade for a stat, or "" before the roll.
func growth_grade(stat: String) -> String:
	return growth_grades.get(stat, "")

## True if this stat actually grows for the class (a Knight's dodge or a Cleric's attack never does).
func grows(stat: String) -> bool:
	var g: Dictionary = Defs.GROWTH.get(type_id, {})
	return float(g.get(stat, 1.0)) > 0.0

## The stat this hero is most gifted in, if any is grade A and actually grows; else "".
func gifted_stat() -> String:
	for stat: String in Defs.GROWTH_STATS:
		if growth_grade(stat) == "A" and grows(stat):
			return stat
	return ""

func recompute_stats() -> void:
	var ratio := hp_ratio()
	var promo: Dictionary = class_data()["promotion"] if promoted else {}
	var hp_mult := 1.0 + Defs.LEVEL_GROWTH * growth("hp") * (level - 1)
	var atk_g := growth("atk") if base_stat("atk") > 0.0 else 1.0
	var atk_mult := 1.0 + Defs.LEVEL_GROWTH * atk_g * (level - 1)
	max_hp = round((base_stat("hp") + promo.get("hp", 0)) * hp_mult * (1.0 + gear_bonus("hp_pct") + skill_bonus("hp_pct")))
	hp = max_hp * ratio
	var wd: Dictionary = Defs.WEAPONS.get(weapon_item, {})
	var w_might: float = wd.get("might", 0)
	var is_staff: bool = wd.get("type", "") == "staff"
	var base_atk: float = base_stat("atk") + promo.get("atk", 0)
	atk = base_atk * atk_mult + (0.0 if is_staff else w_might) if base_atk > 0.0 else 0.0
	if weapon_item == "" and role() == "fighter":
		atk *= Defs.BARE_HANDED
	def = base_stat("def") + promo.get("def", 0) + floor((level - 1) / 2.0 * growth("def")) + gear_bonus("def")
	acc = base_stat("acc") + promo.get("acc", 0) + level + float(wd.get("hit", 0))
	dodge = base_stat("dodge") + promo.get("dodge", 0) + level * 0.5 * growth("dodge") + gear_bonus("dodge")
	crit = base_stat("crit") + promo.get("crit", 0) + float(wd.get("crit", 0)) + gear_bonus("crit")
	weapon = class_data()["weapon"]
	if wd.has("type") and not is_staff:
		weapon = wd["type"]
	weapon = promo.get("weapon", weapon) if role() == "healer" else weapon
	attack_range = base_stat("range") + promo.get("range", 0.0)
	heal_power = (float(class_data().get("heal", 0)) + promo.get("heal", 0.0) + (w_might if is_staff else 0.0)) * (1.0 + 0.08 * (level - 1))
	cooldown = base_stat("cooldown")
	speed = base_stat("speed") + promo.get("speed", 0.0) + gear_bonus("speed")
	sight = base_stat("sight") + gear_bonus("sight")
	# Passive guild skills.
	atk *= 1.0 + skill_bonus("atk_pct")
	def += skill_bonus("def")
	acc += skill_bonus("acc")
	dodge += skill_bonus("dodge")
	crit += skill_bonus("crit")
	speed += skill_bonus("speed")
	sight += skill_bonus("sight")
	attack_range += skill_bonus("range")
	heal_power *= 1.0 + skill_bonus("heal_pct")
	# A Hood's focus sharpens whatever the hero does best.
	var focus := gear_bonus("focus")
	match role():
		"healer": heal_power *= 1.0 + Defs.FOCUS_HEAL * focus
		"dancer": dodge += Defs.FOCUS_DODGE * focus
		_: acc += Defs.FOCUS_HIT * focus

# ---------------------------------------------------------------- skills

func has_skill(key: String) -> bool:
	return skills.has(key)

## The sum of one passive field over every skill this hero knows.
func skill_bonus(stat: String) -> float:
	var total := 0.0
	for k: String in skills:
		total += float(Defs.SKILLS.get(k, {}).get(stat, 0.0))
	return total

## Learns a skill. Returns false if they already knew it.
func learn_skill(key: String) -> bool:
	if skills.has(key) or not Defs.SKILLS.has(key):
		return false
	skills.append(key)
	recompute_stats()
	return true

# ---------------------------------------------------------------- gear

static func is_gear(item: String) -> bool:
	return Defs.GEAR.has(item)

## Slot -> family for this hero's class.
func gear_families() -> Dictionary:
	return Defs.class_gear(type_id)

## The family fits one of this hero's slots.
func fits_gear(item: String) -> bool:
	if not Defs.GEAR.has(item):
		return false
	var d: Dictionary = Defs.GEAR[item]
	return gear_families().get(d["slot"], "") == d["family"]

## Fits, and the hero is high enough level to wear it.
func can_wear(item: String) -> bool:
	return fits_gear(item) and level >= int(Defs.GEAR[item]["min_level"])

## Total of one stat over every worn piece.
func gear_bonus(stat: String) -> float:
	var total := 0.0
	for slot in gear_slots:
		var d: Dictionary = Defs.GEAR.get(gear_slots[slot], {})
		var st: Dictionary = d.get("stats", {})
		total += float(st.get(stat, 0.0))
	return total

func has_gear_power(stat: String) -> bool:
	return gear_bonus(stat) > 0.0

## How much a piece is worth to this hero, in defence points. Traits bend the weights.
func gear_score(item: String) -> float:
	if not Defs.GEAR.has(item):
		return 0.0
	var d: Dictionary = Defs.GEAR[item]
	var st: Dictionary = d["stats"]
	var wts: Dictionary = Defs.GEAR_WEIGHTS
	var careful := 1.5 if has_trait("coward") else 1.0
	var bold := 1.5 if has_trait("brave") or has_trait("glory_hound") else 1.0
	var s := 0.0
	s += float(st.get("def", 0.0)) * wts["def"] * careful
	s += float(st.get("dodge", 0.0)) * wts["dodge"] * careful
	s += float(st.get("crit", 0.0)) * wts["crit"] * bold
	s += float(st.get("speed", 0.0)) * wts["speed"]
	s += float(st.get("dance", 0.0)) * wts["dance"]
	s += float(st.get("hp_pct", 0.0)) * wts["hp_pct"]
	s += float(st.get("sight", 0.0)) * wts["sight"]
	var focus := float(st.get("focus", 0.0))
	match role():
		"healer": s += focus * Defs.FOCUS_HEAL * wts["heal"]
		"dancer": s += focus * Defs.FOCUS_DODGE * wts["dodge"] * careful
		_: s += focus * Defs.FOCUS_HIT * wts["hit"] * bold
	s += float(d.get("power", 0.0))
	return s

## Score of whatever is worn in a slot now (nothing scores -1, so even Iron is an upgrade).
func worn_score(slot: String) -> float:
	var it: String = gear_slots.get(slot, "")
	return gear_score(it) if it != "" else -1.0

## Puts a full Iron kit in any empty slot: on recruitment, after graduating and after loading
## an old save. Pieces that no longer fit (a trainee who graduated) go in the bag unless Iron.
func give_iron_kit() -> void:
	var fams := gear_families()
	for slot: String in gear_slots.keys():
		var old: String = gear_slots[slot]
		if fams.has(slot) and fits_gear(old):
			continue
		gear_slots.erase(slot)
		if Defs.GEAR.get(old, {}).get("tier", "iron") != "iron":
			bag.append(old)
	for slot: String in fams:
		if not gear_slots.has(slot):
			gear_slots[slot] = "iron_" + String(fams[slot])

## Puts on the best wearable piece in the bag for each slot. The replaced piece goes in the
## bag, unless it's Iron, which is thrown away. Returns the slot keys that changed.
func equip_best_gear() -> Array[String]:
	var changed: Array[String] = []
	for slot: String in gear_families():
		var best := ""
		var best_s := worn_score(slot)
		for it in bag:
			if Defs.GEAR.has(it) and Defs.GEAR[it]["slot"] == slot and can_wear(it) and gear_score(it) > best_s + 0.01:
				best = it
				best_s = gear_score(it)
		if best == "":
			continue
		bag.erase(best)
		var old: String = gear_slots.get(slot, "")
		if old != "" and Defs.GEAR[old]["tier"] != "iron":
			bag.append(old)
		gear_slots[slot] = best
		changed.append(slot)
	if not changed.is_empty():
		recompute_stats()
	return changed

## True when every slot holds Silver or better.
func full_silver() -> bool:
	if gear_slots.is_empty():
		return false
	for slot in gear_slots:
		if Defs.GEAR.get(gear_slots[slot], {}).get("tier", "iron") in ["iron", "steel"]:
			return false
	return true

## Display name for a worn piece, in the class's own words ("Steel Furs", "Oathplate").
func gear_display(slot: String) -> String:
	var it: String = gear_slots.get(slot, "")
	if it == "":
		return ""
	var d: Dictionary = Defs.GEAR[it]
	if d["tier"] == "legendary":
		return d["name"]
	return "%s %s" % [String(d["tier"]).capitalize(), Defs.gear_noun(type_id, slot)]

func role() -> String:
	return class_data().get("role", "fighter")

func can_fight() -> bool:
	return atk > 0.0

func move_type() -> String:
	return class_data().get("move", "foot")

func is_flying() -> bool:
	return class_data().get("flying", false)

## Weapon types this hero's class (and promotion) may wield.
func weapons_allowed() -> Array:
	var out: Array = class_data().get("weapons", []).duplicate()
	if promoted and class_data().has("promotion"):
		for t in class_data()["promotion"].get("weapons", []):
			if not out.has(t):
				out.append(t)
	return out

static func is_weapon(item: String) -> bool:
	return Defs.WEAPONS.has(item)

## Can this hero wield the weapon now (class requirement and level requirement)?
func can_wield(item: String) -> bool:
	if not Defs.WEAPONS.has(item):
		return false
	var d: Dictionary = Defs.WEAPONS[item]
	return weapons_allowed().has(d["type"]) and level >= int(d["min_level"])

## Could this hero ever use the weapon (class fits, level may not yet)?
func could_wield(item: String) -> bool:
	return Defs.WEAPONS.has(item) and weapons_allowed().has(Defs.WEAPONS[item]["type"])

static func weapon_score(item: String) -> float:
	if not Defs.WEAPONS.has(item):
		return -1.0
	var d: Dictionary = Defs.WEAPONS[item]
	return float(d["might"]) + float(d["hit"]) * 0.15 + float(d["crit"]) * 0.2

## Equips the best weapon (and gear) this hero can use from their bag. Returns true if the weapon changed.
func equip_best() -> bool:
	equip_best_gear()
	var best := weapon_item
	var best_s := weapon_score(weapon_item) if can_wield(weapon_item) else -1.0
	if weapon_item != "" and not can_wield(weapon_item):
		best = ""
	for it in bag:
		if can_wield(it) and weapon_score(it) > best_s:
			best = it
			best_s = weapon_score(it)
	if best == weapon_item:
		return false
	bag.erase(best)
	var new_uses: int = bag_uses.get(best, max_uses(best))
	if not bag.has(best):
		bag_uses.erase(best)
	if weapon_item != "":
		bag.append(weapon_item)
		if weapon_uses < max_uses(weapon_item):
			bag_uses[weapon_item] = weapon_uses
	weapon_item = best
	weapon_uses = new_uses
	recompute_stats()
	return true

static func max_uses(item: String) -> int:
	return int(Defs.WEAPONS.get(item, {}).get("uses", 0))

## True for a weapon that never wears out (Iron).
static func unbreakable(item: String) -> bool:
	return Defs.WEAPONS.has(item) and max_uses(item) <= 0

## The weapon in hand is close to breaking.
func weapon_worn() -> bool:
	return weapon_item != "" and not unbreakable(weapon_item) and weapon_uses < Defs.WORN_USES

## Gold it would take to mend every worn weapon this hero carries.
func repair_bill() -> int:
	var total := 0
	if weapon_item != "":
		total += Defs.repair_cost(weapon_item, max_uses(weapon_item) - weapon_uses)
	for it in bag:
		total += Defs.repair_cost(it, max_uses(it) - uses_of(it))
	return total

## The weapon in hand is a good one that has seen enough use to be worth a trip to the smith.
func needs_repair() -> bool:
	if weapon_item == "" or unbreakable(weapon_item):
		return false
	return float(weapon_uses) < float(max_uses(weapon_item)) * Defs.REPAIR_BELOW

## Mends the weapon in hand first, then the pack, as far as `budget` gold goes (a use at a time).
## Returns the gold spent.
func repair_weapons(budget: int) -> int:
	var spent := 0
	if weapon_item != "":
		var missing := max_uses(weapon_item) - weapon_uses
		var n := _affordable_uses(weapon_item, missing, budget - spent)
		if n > 0:
			spent += Defs.repair_cost(weapon_item, n)
			weapon_uses += n
	for it in bag:
		if unbreakable(it) or uses_of(it) >= max_uses(it):
			continue
		var n := _affordable_uses(it, max_uses(it) - uses_of(it), budget - spent)
		if n <= 0:
			continue
		spent += Defs.repair_cost(it, n)
		var now := uses_of(it) + n
		if now >= max_uses(it):
			bag_uses.erase(it)
		else:
			bag_uses[it] = now
	return spent

static func _affordable_uses(item: String, missing: int, budget: int) -> int:
	var n := missing
	while n > 0 and Defs.repair_cost(item, n) > budget:
		n -= 1
	return n

## The weapon this hero keeps in the pack for the day the one in hand breaks: the best
## unbreakable one they can wield. "" if the weapon in hand never breaks, or they have none.
func fallback_weapon() -> String:
	if weapon_item == "" or unbreakable(weapon_item):
		return ""
	var best := ""
	for it in bag:
		if unbreakable(it) and can_wield(it) and weapon_score(it) > weapon_score(best):
			best = it
	return best

## Uses left on a bag item (full unless it was worn before going in the bag).
func uses_of(item: String) -> int:
	if item == weapon_item and not bag.has(item):
		return weapon_uses
	return int(bag_uses.get(item, max_uses(item)))

## Wears the equipped weapon by one use. Returns the broken weapon's key if it broke, else "".
func wear_weapon() -> String:
	if weapon_item == "" or unbreakable(weapon_item):
		return ""
	weapon_uses -= 1
	if weapon_uses > 0:
		return ""
	var broken := weapon_item
	weapon_item = ""
	weapon_uses = 0
	equip_best()
	recompute_stats()
	return broken

## Items in the bag this hero has no use for, now or later: candidates for selling.
func spare_items() -> Array[String]:
	var out: Array[String] = []
	var keep := fallback_weapon()
	for it in bag:
		if it == keep:
			keep = "-"   # one is enough; a second of the same goes to the wagon
		elif Defs.WEAPONS.has(it):
			if not could_wield(it) or weapon_score(it) <= weapon_score(weapon_item):
				out.append(it)
		elif Defs.PROMO_ITEMS.has(it) and not item_fits(it):
			out.append(it)
		elif Defs.GEAR.has(it):
			var slot: String = Defs.GEAR[it]["slot"]
			if not fits_gear(it) or gear_score(it) <= worn_score(slot):
				out.append(it)
	return out

static func item_name(item: String) -> String:
	if Defs.WEAPONS.has(item):
		return Defs.WEAPONS[item]["name"]
	if Defs.PROMO_ITEMS.has(item):
		return Defs.PROMO_ITEMS[item]["name"]
	if Defs.GEAR.has(item):
		return Defs.GEAR[item]["name"]
	return item

static func item_value(item: String) -> int:
	if Defs.WEAPONS.has(item):
		return int(Defs.WEAPONS[item]["value"])
	if Defs.GEAR.has(item):
		return int(Defs.GEAR[item]["value"])
	return 900 if item != "crown_seal" else 1500

## True if this hero could use the given promotion item right now.
func can_use_item(item: String) -> bool:
	if promoted or level < Defs.PROMOTION_LEVEL or not class_data().has("promotion"):
		return false
	var fits: Array = Defs.PROMO_ITEMS[item]["classes"]
	return item == "crown_seal" or fits.has(type_id)

## True if the item fits this hero's class at all (now or once they level up).
func item_fits(item: String) -> bool:
	if promoted or not class_data().has("promotion"):
		return false
	var fits: Array = Defs.PROMO_ITEMS[item]["classes"]
	return item == "crown_seal" or fits.has(type_id)

func power() -> float:
	if not can_fight():
		return (max_hp + def * 10.0) / 100.0 * 0.6
	return (atk / cooldown) * (max_hp + def * 10.0) / 100.0 * (acc / 80.0) * (1.0 + dodge / 100.0)

func flee_threshold() -> float:
	var base := 0.3
	if has_trait("coward"):
		base = 0.5
	elif has_trait("brave"):
		base = 0.15
	return clampf(base + float(temperament().get("flee", 0.0)), 0.1, 0.6)

## "elated", "content" or "gloomy", from morale. What the view draws and the fight reads.
func mood() -> String:
	if morale >= Defs.MOOD_HIGH:
		return "elated"
	if morale <= Defs.MOOD_LOW:
		return "gloomy"
	return "content"

func relation(other_id: int) -> float:
	return relations.get(other_id, 0.0)

func change_relation(other_id: int, amount: float) -> void:
	relations[other_id] = clampf(relation(other_id) + amount, -100.0, 100.0)

func say(text: String, duration: float = 3.0) -> void:
	bark = text
	bark_timer = duration
