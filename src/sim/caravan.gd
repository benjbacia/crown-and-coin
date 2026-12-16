class_name Caravan
extends Unit

var flag_id: int = 0
var dest_id: int = 0
var waiting: float = 0.0   # waits at the gate until an escort shows up or time runs out
var carrying: int = 0      # gold of trade it pays on arrival (see Trade.pay)
var from: Vector2 = Vector2.ZERO
var post_id: int = 0       # the Trading Post that sent it, 0 for a one-off Escort from the Fort
var stops: Array[int] = [] # waystations it has stopped in at
