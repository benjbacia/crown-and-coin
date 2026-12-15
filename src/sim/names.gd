class_name Names
## Name generation for heroes, lairs and the odd bit of flavour.

const FIRST := [
	"Aldric", "Brenna", "Cedric", "Dagny", "Edda", "Fenwick", "Gilda", "Hobb", "Isolde", "Jory",
	"Kestrel", "Lark", "Mabry", "Nell", "Osric", "Pim", "Quill", "Rowena", "Sable", "Tobin",
	"Ulla", "Vance", "Wren", "Yorick", "Zelda", "Bram", "Corwin", "Dorrit", "Elspeth", "Flint",
	"Gareth", "Hettie", "Ivo", "Jessamy", "Kip", "Linnet", "Morwen", "Nym", "Odo", "Perpetua",
]
const LAST := [
	"Ashdown", "Barrow", "Cobble", "Dunmore", "Elderby", "Fairweather", "Grubb", "Hollin",
	"Ironside", "Juniper", "Kettle", "Longstride", "Mudd", "Nettlebed", "Oakheart", "Pennywhistle",
	"Quarrel", "Rookwood", "Saltmarsh", "Thistle", "Underhill", "Vexley", "Whitlock", "Yarrow",
]
const VILLAGES := ["Muckle Ford", "Little Dimsby", "Hogsbottom", "Brindle Cross", "Puddlewick", "Sallow End"]

static func hero_name(rng: RandomNumberGenerator) -> String:
	return "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()]]
