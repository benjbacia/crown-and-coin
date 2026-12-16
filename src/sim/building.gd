class_name Building
extends Unit

var size: int = 2
var tile: Vector2i = Vector2i.ZERO   # top-left tile
var built: bool = true
var build_progress: float = 1.0      # 0..1
var prosperity: float = 1.0          # villages only
var visited: bool = false            # villages: has a hero collected its gift yet?
var recruits: Array[int] = []        # hero ids recruited here
var armoury: bool = false            # markets: stocks Silver gear
var coffer: int = 0                  # gold waiting in the strongbox for a tax collector

func def_data() -> Dictionary:
	return Defs.BUILDINGS[type_id]

func is_guild() -> bool:
	return def_data().has("recruits")

func recruit_classes() -> Array:
	return def_data().get("recruits", [])

func contains_tile(t: Vector2i) -> bool:
	return t.x >= tile.x and t.y >= tile.y and t.x < tile.x + size and t.y < tile.y + size
