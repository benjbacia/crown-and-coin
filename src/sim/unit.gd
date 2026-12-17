class_name Unit
extends RefCounted
## Anything on the map that has hit points: heroes, monsters, buildings, lairs, caravans.

var id: int = 0
var kind: String = ""          # "hero", "monster", "building", "lair", "caravan"
var type_id: String = ""       # key into the matching Defs table
var display_name: String = ""
var pos: Vector2 = Vector2.ZERO  # in tiles (float); buildings use their centre
var hp: float = 1.0
var max_hp: float = 1.0
var atk: float = 0.0
var def: float = 0.0
var attack_range: float = 1.2
var cooldown: float = 1.0
var cd_timer: float = 0.0
var speed: float = 0.0
var alive: bool = true
var radius: float = 0.4        # collision/targeting size in tiles
var weapon: String = ""        # sword, lance, axe, fang, bolt (see Defs.WEAPON_BEATS)
var acc: float = 80.0          # hit chance before the target's dodge
var dodge: float = 0.0
var crit: float = 0.0

# Pathing state
var path: Array[Vector2i] = []
var path_goal: Vector2i = Vector2i(-999, -999)
var repath_timer: float = 0.0

## Damage dealt to this unit by each hero id, used to split bounties.
var damage_by: Dictionary = {}
var last_attacker_id: int = 0
var last_hit_time: float = -100.0
## Timed effects from skills and Captain's orders: name -> world time they wear off.
var buffs: Dictionary = {}
## Bleeding from sword cuts: wounds open, damage per wound per second, when they close, who cut.
var bleed_stacks: int = 0
var bleed_rate: float = 0.0
var bleed_until: float = 0.0
var bleed_by: int = 0
var bleed_shown: float = 0.0   # bleed damage not yet shown as a number

## How this unit gets around: foot, fly, wade or climb (see World.move_unit).
func move_type() -> String:
	return "foot"

func is_flying() -> bool:
	return false

func has_buff(key: String, now: float) -> bool:
	return float(buffs.get(key, -1.0)) > now

func add_buff(key: String, until: float) -> void:
	buffs[key] = maxf(until, float(buffs.get(key, -1.0)))

func hp_ratio() -> float:
	return clampf(hp / max_hp, 0.0, 1.0)

func is_hostile_to(other: Unit) -> bool:
	var a := team()
	var b := other.team()
	return a != b and a != "neutral" and b != "neutral"

func team() -> String:
	match kind:
		"monster", "lair":
			return "monsters"
		_:
			return "kingdom"
