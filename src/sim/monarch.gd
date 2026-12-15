class_name Monarch
extends Unit
## Your Majesty in person. Normally safe inside the castle; can ride out and be
## commanded directly. Heroes near the monarch fight harder. If the monarch falls, the reign ends.

var level: int = 1
var xp: int = 0
var inside: bool = true          # in the castle: hidden, healing, untouchable
var returning: bool = false      # riding back to the castle
var order_target_id: int = 0     # attack this
var order_pos: Vector2 = Vector2(-1, -1)  # walk here
var sight: float = 6.0
var kills: int = 0

func recompute_stats() -> void:
	var d: Dictionary = Defs.MONARCH
	var l := level - 1
	var ratio := hp_ratio() if max_hp > 1.0 else 1.0
	max_hp = d["hp"] + d["hp_up"] * l
	hp = max_hp * ratio
	atk = d["atk"] + d["atk_up"] * l
	def = d["def"] + d["def_up"] * l
	acc = d["acc"] + l
	dodge = d["dodge"] + l
	crit = d["crit"]
	speed = d["speed"]
	cooldown = d["cooldown"]
	attack_range = 1.2

func has_orders() -> bool:
	return order_target_id != 0 or order_pos.x >= 0.0 or returning

func clear_orders() -> void:
	order_target_id = 0
	order_pos = Vector2(-1, -1)
	returning = false
