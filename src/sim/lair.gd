class_name Lair
extends Unit

var level: int = 1
var spawn_timer: float = 0.0
var age_days: float = 0.0
var spawned: Array[int] = []   # living monster ids
var haunt: Vector2 = Vector2(-1, -1)   # where its monsters like to lurk besides home (outlaws: the nearest road)

func def_data() -> Dictionary:
	return Defs.LAIRS[type_id]

func max_monsters() -> int:
	var d := def_data()
	if d.has("max_monsters"):
		return int(d["max_monsters"]) + level - 1
	return 2 + int(level * 1.5)

## Undercrofts and anything else that opens up inside the town.
func is_town() -> bool:
	return bool(def_data().get("town", false))
