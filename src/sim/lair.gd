class_name Lair
extends Unit

var level: int = 1
var spawn_timer: float = 0.0
var age_days: float = 0.0
var spawned: Array[int] = []   # living monster ids

func def_data() -> Dictionary:
	return Defs.LAIRS[type_id]

func max_monsters() -> int:
	return 2 + int(level * 1.5)
