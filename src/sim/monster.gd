class_name Monster
extends Unit

var lair_id: int = 0
var level: int = 1
var xp_value: int = 0
var gold_value: int = 0
var target_id: int = 0
var wander_to: Vector2 = Vector2.ZERO
var think_timer: float = 0.0
var raiding: bool = false
var warband: bool = false        # sent from Blackspire Hold to march on a settlement; never goes home
var march_id: int = 0            # the building a warband is marching on
var home: Vector2 = Vector2(-1, -1)  # the warlord's post beside the hold
var elite: bool = false          # one of a lair's best (World.make_elite): tougher, richer, always carries loot

## Stands out on the map with a ring, a crest and its name overhead: an elite, or the named
## monster a side mission is after (see Missions).
func marked() -> bool:
	return elite or has_meta("mission_lead")
