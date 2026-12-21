class_name Treasure
extends Unit
## Something waiting to be found out in the wilds: a treasure chest, an old barrow, or the grave
## of a fallen hero. Heroes walk up to it and help themselves (see World.open_treasure).
## type_id is a key of Defs.TREASURES. Nothing fights it and it never fights back.

var gold: int = 0
var item: String = ""            # a hero's grave keeps their weapon; chests and barrows roll loot instead
var item_uses: int = -1
var level: int = 1               # chests: 1 near the fort to 3 far out
var trapped: bool = false
var opened: bool = false         # robbed or emptied; a robbed grave stays as a marker
var buried_id: int = 0           # graves: the hero lying in it
var buried_name: String = ""
var buried_level: int = 1        # graves: the level the hero had reached
var mourners: int = 0            # graves: friends who have stood at it
var day: int = 0                 # graves: the day they fell
var opened_by: String = ""
var until: float = 0.0           # wrecks: the day they're picked clean. Graves: the day they're gone
var buried: int = 1              # foes' graves: how many share the hole

func def_data() -> Dictionary:
	return Defs.TREASURES[type_id]

func is_grave() -> bool:
	return type_id == "grave" or type_id == "barrow" or type_id == "foe_grave"

## Graves of heroes and foes weather away; chests and barrows wait as long as it takes.
func fades() -> bool:
	return type_id == "grave" or type_id == "foe_grave"

func team() -> String:
	return "neutral"
