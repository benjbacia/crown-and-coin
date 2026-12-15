class_name Hero
extends Unit

var level: int = 1
var promoted: bool = false
var xp: int = 0
var gold: int = 30
var potions: int = 2
var gear: int = 0
var traits: Array[String] = []
var fatigue: float = 0.0      # 0..100
var morale: float = 70.0      # 0..100
var loyalty: float = 60.0     # 0..100, how the hero feels about the crown
var sight: float = 5.0
var guild_id: int = 0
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

## Memory: place key -> fear (0..1). Near-death experiences make a place scarier.
var fears: Dictionary = {}
## Relationships: other hero id -> -100 (rival) .. 100 (friend)
var relations: Dictionary = {}

# Current intent, chosen by HeroAI.
var goal: String = "idle"     # idle, flag, hunt, rest, shop, drink, wander, flee, patrol
var goal_target: int = 0      # unit or flag id
var goal_pos: Vector2 = Vector2.ZERO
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

func recompute_stats() -> void:
	var mult := 1.0 + 0.12 * (level - 1)
	var ratio := hp_ratio()
	var promo: Dictionary = class_data()["promotion"] if promoted else {}
	max_hp = round((base_stat("hp") + promo.get("hp", 0)) * mult)
	hp = max_hp * ratio
	var wd: Dictionary = Defs.WEAPONS.get(weapon_item, {})
	var w_might: float = wd.get("might", 0)
	var is_staff: bool = wd.get("type", "") == "staff"
	var base_atk: float = base_stat("atk") + promo.get("atk", 0)
	atk = base_atk * mult + (0.0 if is_staff else w_might) if base_atk > 0.0 else 0.0
	if weapon_item == "" and role() == "fighter":
		atk *= Defs.BARE_HANDED
	def = base_stat("def") + promo.get("def", 0) + floor((level - 1) / 2.0) + gear * 2
	acc = base_stat("acc") + promo.get("acc", 0) + level + float(wd.get("hit", 0))
	dodge = base_stat("dodge") + promo.get("dodge", 0) + level * 0.5
	crit = base_stat("crit") + promo.get("crit", 0) + float(wd.get("crit", 0))
	weapon = class_data()["weapon"]
	if wd.has("type") and not is_staff:
		weapon = wd["type"]
	weapon = promo.get("weapon", weapon) if role() == "healer" else weapon
	attack_range = base_stat("range") + promo.get("range", 0.0)
	heal_power = (float(class_data().get("heal", 0)) + promo.get("heal", 0.0) + (w_might if is_staff else 0.0)) * (1.0 + 0.08 * (level - 1))
	cooldown = base_stat("cooldown")
	speed = base_stat("speed") + promo.get("speed", 0.0)
	sight = base_stat("sight")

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

## Equips the best weapon this hero can wield from their bag. Returns true if it changed.
func equip_best() -> bool:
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

## Uses left on a bag item (full unless it was worn before going in the bag).
func uses_of(item: String) -> int:
	if item == weapon_item and not bag.has(item):
		return weapon_uses
	return int(bag_uses.get(item, max_uses(item)))

## Wears the equipped weapon by one use. Returns the broken weapon's key if it broke, else "".
func wear_weapon() -> String:
	if weapon_item == "":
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
	for it in bag:
		if Defs.WEAPONS.has(it):
			if not could_wield(it) or weapon_score(it) <= weapon_score(weapon_item):
				out.append(it)
		elif Defs.PROMO_ITEMS.has(it) and not item_fits(it):
			out.append(it)
	return out

static func item_name(item: String) -> String:
	if Defs.WEAPONS.has(item):
		return Defs.WEAPONS[item]["name"]
	if Defs.PROMO_ITEMS.has(item):
		return Defs.PROMO_ITEMS[item]["name"]
	return item

static func item_value(item: String) -> int:
	if Defs.WEAPONS.has(item):
		return int(Defs.WEAPONS[item]["value"])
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
	if has_trait("coward"):
		return 0.5
	if has_trait("brave"):
		return 0.15
	return 0.3

func relation(other_id: int) -> float:
	return relations.get(other_id, 0.0)

func change_relation(other_id: int, amount: float) -> void:
	relations[other_id] = clampf(relation(other_id) + amount, -100.0, 100.0)

func say(text: String, duration: float = 3.0) -> void:
	bark = text
	bark_timer = duration
