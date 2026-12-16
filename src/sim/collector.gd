class_name TaxCollector
extends Unit
## A company clerk who walks the rounds: empties each building's strongbox and carries the gold
## home to the fort. Gold only reaches the war chest once a collector brings it in, so keep them alive.

var inside: bool = true          # at the fort: hidden and safe
var state: String = "home"       # home, rounds (to a strongbox), returning, fleeing
var stop_id: int = 0             # the building they're walking to
var carrying: int = 0
var wait: float = 0.0            # seconds left emptying a strongbox, or resting at the fort
var collected: int = 0           # gold brought home, all told
