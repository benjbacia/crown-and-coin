class_name Critter
extends RefCounted
## A deer, hare or crow: part of the scenery, not of the rules (see Wildlife). Not a Unit: nobody
## can attack it, target it or count it.

var id: int = 0
var kind: String = "deer"          # a key of Defs.WILD
var pos: Vector2 = Vector2.ZERO
var goal: Vector2 = Vector2.ZERO
var mode: String = "graze"         # "graze" or "flee"
var flee_until: float = 0.0        # world time the scare wears off
var rest_until: float = 0.0        # world time it next wanders
var airborne: bool = false         # crows take to the air when startled

func is_flying() -> bool:
	return kind == "crow" and airborne
