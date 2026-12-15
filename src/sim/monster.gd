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
