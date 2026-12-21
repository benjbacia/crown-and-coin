class_name Townsman
extends RefCounted
## One of the town's ordinary people: a peasant, a hauler, a guard or a child. They are scenery
## with manners: they never fight, never cost gold and never get in a hero's way. They are not
## saved (the town simply turns out again after a load). See TownLife.

var id: int = 0
var slot: String = ""            # which place in the roster this person fills ("peasant:12:0")
var role: String = "peasant"     # peasant, hauler, guard, child
var post: int = 0                # the building they live by (fort or village id)
var pos: Vector2 = Vector2.ZERO
var goal: Vector2 = Vector2.ZERO
var path: Array[Vector2i] = []
var state: String = "idle"       # idle, walk, work, cheer, flee, going_in
var inside: bool = true          # indoors: out of sight
var wait: float = 0.0            # seconds left standing about
var cheer_until: float = 0.0     # world time the cheering stops
var hide_until: float = 0.0      # world time a frightened person comes out again
var speed: float = 1.2
var carrying: bool = false       # a sack or basket in hand
var look: int = 0                # picks hair, coat and hat colours
var facing: Vector2 = Vector2(0, 1)
var follow_id: int = 0           # a child's chosen hero
var stuck: int = 0
var patrol_i: int = 0
var errand: int = 0              # a hauler's other end: the building they carry to
var lantern: bool = false        # night patrol: carries a light
var pri: float = 0.5               # place in the queue to be out of doors (low = out first)
var alarm: bool = false          # a guard who turns out only when the town is uneasy
