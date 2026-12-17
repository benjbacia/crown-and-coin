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
const VILLAGES := ["Muckle Ford", "Little Dimsby", "Hogsbottom", "Brindle Cross", "Puddlewick", "Sallow End",
	"Thistlewick", "Nether Poke", "Crabtree Halt", "Old Wimple", "Gander's Green", "Far Dimsby"]

## Per-class name pools. A hero's name should sound like their trade: a wyvern rider shouldn't
## share a name with the temple's gentlest cleric. Unknown classes fall back to FIRST/LAST.
const CLASS_NAMES := {
	"myrmidon": {
		"first": ["Valen", "Ines", "Dario", "Siena", "Corso", "Mirela", "Teo", "Aurelio", "Calla", "Lucan", "Rosalind", "Fenn"],
		"last": ["Quickstep", "Edgewater", "Silverthread", "Fairblade", "Lightfoot", "Whetstone", "Riposte", "Keenwell"],
	},
	"cavalier": {
		"first": ["Rodrick", "Ysolde", "Bertrand", "Maud", "Alaric", "Hesper", "Tancred", "Clemence", "Orrin", "Beatrix"],
		"last": ["Stirrup", "Bridlewood", "Horsley", "Greenfield", "Trotter", "Fetlock", "Saddleworth", "Gallowmere"],
	},
	"fighter": {
		"first": ["Brog", "Hilde", "Grim", "Marta", "Ox", "Tamsin", "Dunk", "Greta", "Hamm", "Ragna", "Stig", "Bertha"],
		"last": ["Hewitt", "Axebright", "Thickneck", "Logsplitter", "Broadbelt", "Stoutarm", "Chopwell", "Ironjaw"],
	},
	"knight": {
		"first": ["Edmund", "Aveline", "Godric", "Matilda", "Osmund", "Cecily", "Wystan", "Eleanor", "Humphrey", "Agnes"],
		"last": ["Stonewall", "Holdfast", "Gatewarden", "Steadman", "Castleby", "Shieldsworth", "Bulwark", "Keepwell"],
	},
	"archer": {
		"first": ["Sorrel", "Alder", "Fern", "Hawke", "Teal", "Ash", "Merry", "Bryony", "Rook", "Willa"],
		"last": ["Fletcher", "Longshot", "Greenhill", "Featherstone", "Yewbow", "Sharpeye", "Bowyer", "Farsight"],
	},
	"mage": {
		"first": ["Ambrosius", "Theodora", "Erasmus", "Cassia", "Mordecai", "Philippa", "Ignatius", "Seraphine", "Barnaby", "Ottoline"],
		"last": ["Inkwell", "Spellwright", "Candlewick", "Glimmer", "Quillfeather", "Starling", "Tomesbury", "Sparkwell"],
	},
	"monk": {
		"first": ["Anselm", "Hild", "Benedikt", "Clare", "Ambrose", "Bede", "Agatha", "Wilfrid", "Theda", "Cuthbert"],
		"last": ["Lamplighter", "Brightwater", "Hallowell", "Gracemoor", "Dawnley", "Candlemas", "Stillwater", "Vesper"],
	},
	"shaman": {
		"first": ["Hesk", "Nyra", "Grimble", "Sabeth", "Ulric", "Thessaly", "Vorn", "Mab", "Corvin", "Ysra"],
		"last": ["Mossgrave", "Nightshade", "Bonewhistle", "Hollowroot", "Crowfeather", "Fenwater", "Blackbriar", "Toadstool"],
	},
	"cleric": {
		"first": ["Mercy", "Tobias", "Prudence", "Ansel", "Constance", "Felix", "Honora", "Jonah", "Faith", "Piers"],
		"last": ["Kindly", "Mendwell", "Balmsworth", "Goodbody", "Lavender", "Gentle", "Salveson", "Warmhearth"],
	},
	"troubadour": {
		"first": ["Lirien", "Jasper", "Melisande", "Florian", "Viola", "Cosimo", "Marigold", "Allegra", "Dashiell", "Odette"],
		"last": ["Lutestring", "Songbrook", "Merriweather", "Rhymer", "Harpwood", "Tunewell", "Fairchord", "Lilting"],
	},
	"thief": {
		"first": ["Nim", "Jem", "Tansy", "Fitch", "Magpie", "Kit", "Wick", "Ferret", "Lottie", "Sneck"],
		"last": ["Lightfingers", "Quickpurse", "Shadwell", "Pocket", "Latchkey", "Nimblewick", "Underfoot", "Softstep"],
	},
	"pegasus_knight": {
		"first": ["Aerin", "Celeste", "Skye", "Wynne", "Halcyon", "Seren", "Avis", "Zephyrine", "Dove", "Larkin"],
		"last": ["Cloudmere", "Windward", "Highcrest", "Featherfall", "Brightwing", "Skyhallow", "Updraft", "Swiftmane"],
	},
	"wyvern_rider": {
		"first": ["Drago", "Vesna", "Torsten", "Ragnhild", "Brakka", "Kaine", "Vex", "Hroth", "Ilse", "Skarde"],
		"last": ["Scaleback", "Emberclaw", "Cragborn", "Ashwing", "Talonsby", "Stormhide", "Cinderjaw", "Blackspur"],
	},
	"pirate": {
		"first": ["Bess", "Hob", "Gully", "Marlo", "Neddie", "Rosie", "Silas", "Morwenna", "Jory", "Peg"],
		"last": ["Saltbeard", "Bilgewater", "Driftwood", "Gullcry", "Tidewell", "Barnacle", "Rumsey", "Deepkeel"],
	},
	"brigand": {
		"first": ["Grutt", "Hulda", "Krag", "Mags", "Snorr", "Bodo", "Gertie", "Urk", "Dreg", "Hackett"],
		"last": ["Crackskull", "Mudfoot", "Boulderbelly", "Hillgrim", "Rubblejaw", "Tusk", "Gravelguts", "Ditchwater"],
	},
	"dancer": {
		"first": ["Esmé", "Rafferty", "Coralie", "Tito", "Delphine", "Saffron", "Benno", "Ottavia", "Juniper", "Lucien"],
		"last": ["Twirlwell", "Silkstep", "Tambour", "Ribbonsby", "Lightheel", "Pirouette", "Merrydance", "Spangle"],
	},
	"recruit": {
		"first": ["Hal", "Bets", "Wat", "Annie", "Robb", "Lettie", "Ned", "Molly", "Sim", "Dottie"],
		"last": ["Greenhorn", "Polesby", "Smallshield", "Earnest", "Firstwatch", "Puddleford", "Newbold", "Tallow"],
	},
	"journeyman": {
		"first": ["Bodkin", "Hetty", "Jack", "Nan", "Tuck", "Gwen", "Dob", "Peggy", "Rufus", "Sal"],
		"last": ["Woodchop", "Haftsby", "Splitlog", "Sturdy", "Chipwell", "Kindling", "Notchwood", "Elbowgrease"],
	},
	"pupil": {
		"first": ["Percy", "Imogen", "Wendel", "Pippa", "Eustace", "Clemmie", "Algernon", "Tilly", "Horace", "Minnie"],
		"last": ["Smudge", "Inkblot", "Dogear", "Fizzwick", "Scorchley", "Primer", "Pennib", "Wandsworth"],
	},
}

## A name that suits the class, avoiding names in `taken` where the pools allow.
## Always draws exactly two numbers from `rng`, so naming never shifts the rest of the sim.
static func hero_name(rng: RandomNumberGenerator, cls := "", taken: Array = []) -> String:
	var pools: Dictionary = CLASS_NAMES.get(cls, {})
	var first: Array = pools.get("first", FIRST)
	var last: Array = pools.get("last", LAST)
	var a := rng.randi() % first.size()
	var b := rng.randi() % last.size()
	var picked := ""
	for k in first.size() * last.size():
		picked = "%s %s" % [first[(a + k) % first.size()], last[(b + k / first.size()) % last.size()]]
		if not taken.has(picked):
			break
	return picked

## Names for the lairs' elite spawns, by monster type (see World.make_elite).
const ELITE_NAMES := {
	"goblin": ["Snagtooth", "Grisk", "Murkle", "Old Nubbins", "Gutbucket", "Skreeve"],
	"wolf": ["Ashfang", "Old Greymaw", "Thornpelt", "Hush", "Ragged Ear", "Frostjaw"],
	"skeleton": ["Rattleknee", "Sir Hollowmere", "the Grinning Reeve", "Old Clatter", "Marrowless Ned"],
	"poacher": ["Black Tam", "Ottilie Snare", "Long Wat", "Mother Hask", "Fennick Quill"],
	"cutthroat": ["Gentleman Ruel", "Nan Ninefingers", "Scab Morrow", "Dapper Jory", "Velvet Kett"],
	"cinder_sworn": ["the Ash Cantor", "Brother Ember", "Sister Soot", "the Kindled One"],
}
const ELITE_FALLBACK := ["Grimtusk", "Old Scar", "Bonegnaw", "the Nameless", "Blackhide"]

## A name for an elite monster. Always draws one number from `rng`.
static func elite_name(rng: RandomNumberGenerator, type_id: String) -> String:
	var pool: Array = ELITE_NAMES.get(type_id, ELITE_FALLBACK)
	return pool[rng.randi() % pool.size()]
