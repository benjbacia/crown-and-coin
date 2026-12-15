class_name Hero
extends Unit

var level: int = 1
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

func full_name() -> String:
	if title != "":
		return "%s %s" % [display_name, title]
	return display_name

func base_stat(key: String) -> float:
	return float(class_data()[key])

func recompute_stats() -> void:
	var mult := 1.0 + 0.12 * (level - 1)
	var ratio := hp_ratio()
	max_hp = round(base_stat("hp") * mult)
	hp = max_hp * ratio
	atk = base_stat("atk") * mult + gear * 3
	def = base_stat("def") + floor((level - 1) / 2.0) + gear
	attack_range = base_stat("range")
	cooldown = base_stat("cooldown")
	speed = base_stat("speed")
	sight = base_stat("sight")

func power() -> float:
	return (atk / cooldown) * (max_hp + def * 10.0) / 100.0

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
