class_name RewardFlag
extends RefCounted
## A bounty the crown has posted. Gold is paid up front into the flag.

var id: int = 0
var type: String = "attack"     # attack, explore, defend, escort, rescue, keepout (a sign, not a bounty)
var reward: int = 0
var target_id: int = 0          # unit id for attack/defend/escort
var tile: Vector2 = Vector2.ZERO  # position for explore; refreshed for unit targets
var created_day: float = 0.0
var expires_day: float = -1.0   # defend and rescue flags
var active: bool = true
var assigned: Array[int] = []   # hero ids currently pursuing this
var presence: Dictionary = {}   # defend: hero id -> seconds on guard; rescue: heroes who reached the target
var caravan_id: int = 0         # escort
var charging: bool = false      # attack on the warlord or the hold: the party has mustered and gone in
var takers: int = 0             # heroes this bounty interests, refreshed by Fort.update

func is_bounty() -> bool:
	return type != "keepout"

func label(world) -> String:
	var t: String = Defs.FLAG_TYPES[type]["name"]
	if type == "keepout":
		return "%s (%d tiles)" % [t, int(Defs.KEEP_OUT_RADIUS)]
	var name := ""
	if type == "explore":
		name = "the unknown"
	else:
		var u = world.get_unit(target_id)
		name = u.display_name if u != null else "?"
	return "%s: %s (%dg)" % [t, name, reward]
