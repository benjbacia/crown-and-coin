class_name Codex
## The Captain's field book: a page for every hero class and monster type, with a little
## lore and its "typing". Typing is built from the rules the simulation already uses
## (the weapon triangles, effective damage, movement, roles), so it can't drift from them.
## Lore is plain text; the view decides how it looks.

## Classes in the order the book lists them: the guild heroes, then the Training Yard's trainees.
const CLASS_ORDER := ["myrmidon", "cavalier", "fighter", "knight", "archer", "mage", "monk", "shaman", "cleric",
	"troubadour", "thief", "pegasus_knight", "wyvern_rider", "pirate", "brigand", "dancer", "recruit", "journeyman", "pupil"]
## Monsters in the order the book lists them: the wilds, the cellars, then the campaign's foes act by act.
const MONSTER_ORDER := ["goblin", "wolf", "skeleton", "poacher", "cutthroat", "cellar_rat", "sump_lurker",
	"raider", "warlord", "marsh_raider", "raider_captain", "kharrow_pike", "warmarshal", "cinder_sworn", "steward", "dragon"]

const CLASS_LORE := {
	"myrmidon": "Fencing Hall graduates who treat every fight as a performance with a very small, very dead audience. They wear almost no armour on principle, and the principle is that being hit is for other people. Ask one to guard a granary and watch their face fall.",
	"cavalier": "Second sons and third daughters of minor houses, with a good horse, a better lance and no land at all. They sign with the company to see the world, and the world, mostly, is the far side of the next hill. Unfailingly polite to villagers, even the ones throwing turnips.",
	"fighter": "Honest axe-work for honest pay, and the Fighters' Guild will tell you all about the pay. Fighters hit harder than anyone else in the company and miss a fair bit too, which they put down to the weather. Ask them their price before you ask their name; they'll respect you for it.",
	"knight": "A Knight is a wall that has learned to hold a lance. They are slow, they are loud, and nothing on the Marches has yet found the gap in their plate. Old Hask used to say a Knight on the gate was worth three on a bounty, and the Knights agreed so strongly they stopped taking bounties.",
	"archer": "Patient folk who would much rather be a long way from whatever they're shooting. The Archery Range teaches them to hit a rabbit at two hundred paces and a wyvern at three; the wyvern is the easier target and the Archers are quietly proud of it.",
	"mage": "Kindlers of the Hearth, sworn to Oriel and schooled in anima, the raw fire beneath all things. Steel and plate mean little to them, for their flame burns through both. Their patron asks only that the hearth never go cold.",
	"monk": "Lamp-bearers of the Chapel of Saint Aubrel, who keep vigil through the long nights. Their light falls hardest on the restless dead, and a Monk will walk into an Old Crypt as calmly as into a chapel.",
	"shaman": "Children of the Hollow Grove, who trade with the Hollow Mother in whispers and blood. Their dark curses land slowly and strike hard, and every one of them has a price.",
	"cleric": "The Temple's healers, who follow the company because somebody has to and the company never stops needing it. A Cleric carries a staff, a satchel of bandages and an opinion about everything you did to earn them. They will not fight, but they will absolutely stand behind you and sigh.",
	"troubadour": "Healers on horseback, riding wherever the wounded are and a few places they aren't, for the view. They patch up the company between verses and insist both are equally important.",
	"thief": "The Thieves' Den does not officially exist, and its members are officially on the books as \"scouts\". They see further than anyone, run faster than anyone, and come back from every lair a little heavier than they went in. Don't ask about the graves.",
	"pegasus_knight": "Riders of the Aerie's winged horses, who scout and fight over water and mountain alike. They are light, quick and very hard to hit, right up until someone below remembers they own a bow.",
	"wyvern_rider": "Armoured lancers on the back of a wyvern, which is like a horse in the way a war is like an argument. The Wyvern Roost smells terrible and its riders have stopped noticing. Arrows remain the one thing that makes them nervous.",
	"pirate": "Sailors who ran their ship aground, liked the look of the Captain's gold, and never got round to refloating her. Rivers don't stop them and neither does good sense. They insist on calling the fort \"the ship\".",
	"brigand": "Hill-folk and ex-bandits who climb mountains for the shortcut and fight with whatever axe is heaviest. The Mercenary Camp doesn't ask about their past, mostly because it's the same past as everyone else's there.",
	"dancer": "The tavern's star turn, hired for morale and worth every coin. A Dancer never lifts a weapon; they dance beside tired heroes until the heroes forget how tired they are. Monsters find this deeply confusing.",
	"recruit": "Farmhands and runaways in borrowed mail, learning which end of the lance goes forward. The Training Yard swears that with a few seasons and a lot of shouting, a Recruit becomes a Knight.",
	"journeyman": "Apprentice sellswords with a cheap axe and big ideas about what they'll buy with their first bounty. Survive long enough and they come back from the Training Yard as Fighters, still with the big ideas.",
	"pupil": "Young scholars who have learned exactly one fire spell and are eager to show you. Pupils burn their eyebrows off often and their foes less often, but they grow into Mages if the company keeps them breathing.",
}

const MONSTER_LORE := {
	"goblin": "Small, green and endlessly confident, goblins raid for anything shiny and several things that aren't. A Goblin Camp left alone gets louder, then braver, then much, much bigger. Their Big-Boss is the one with the second-best hat.",
	"wolf": "The Bramble Marches' wolves are lean, clever and fast, and they hunt in the gaps between villages. Their fangs and claws sit outside every weapon triangle, so nothing has the edge on them but quick hands. A Greymane Alpha leads the worst of the packs.",
	"skeleton": "Old soldiers who never heard the war was over, still drilling with rusted spears in the dark of the Old Crypts. They are tireless and patient and, frankly, a bit sad. Light magic undoes them twice as fast as anything else.",
	"poacher": "Hunters who stopped asking whose forest it was. Poachers shoot from cover, keep their distance, and take a dim view of anyone with wings. A Master Poacher can put an arrow through a Pegasus Knight's stirrup from across a lake.",
	"cutthroat": "Outlaws with good knives and bad manners, who think the company's tax collectors are a kind of delivery service. Quick on their feet and quicker to run, they gather in hideouts the villages pretend not to know about.",
	"cellar_rat": "Grown fat on the town's grain and the town's spilled ale, the rats of the Undercroft come up after dark to see what else is on the menu. Individually, a nuisance. Collectively, a very determined nuisance.",
	"sump_lurker": "Something large lives at the bottom of the Undercroft's flooded cellars, and every so often it comes up for air and a snack. Nobody has seen all of one at once, which nobody minds.",
	"raider": "Varga Blackspire's warband: hard men and women who took the Marches by force and mean to keep them. They march on the nearest village at night and leave it poorer and quieter.",
	"warlord": "Varga Blackspire, who holds the far edge of the Bramble Marches as if it were his by birth. It isn't, but he has a fortress, a warband, and an unexplained supply of new coin. Heals quickly while Blackspire Hold still stands.",
	"marsh_raider": "River raiders out of Reedmarsh Camp, who strike Greywater's villages with a remarkable sense of timing: always the days the Gilded Lances are somewhere else.",
	"raider_captain": "Sable Merrow captains the Reedmarsh raiders and laughs at everything, including things that are not funny, such as you. Someone in the High Kingdom is paying her very well.",
	"kharrow_pike": "Kharrow's mountain infantry fight in tight ranks behind long pikes, and they believe every word of the war they were told they were fighting. Heavier and steadier than any raider.",
	"warmarshal": "Hrodna Kell, Warmarshal of Kharrow, who leads her people's invasion with a great axe and a soldier's honour. She is fighting the wrong enemy, and she is very good at it.",
	"cinder_sworn": "Ash-grey cultists who have sworn themselves to Morvaunt's hoard and guard the vaults where the Sovereign Marks are sinking. They throw dark magic from a distance and smell faintly of smoke.",
	"steward": "Lord-Steward Corvane Dell, Regent of the High Kingdom, author of two wars and a great many letters. He wields dark magic, a stolen crown and a very good lawyer, in that order.",
	"dragon": "Morvaunt, the Hoard-Mother, who lent the first king his gold three hundred years ago and has come to collect, with interest. She can be slain, paid, or (with the right princess on your side) hired.",
}

## The names of the weapons, for typing lines.
const WEAPON_NAMES := {"sword": "Sword", "lance": "Lance", "axe": "Axe", "bow": "Bow", "anima": "Anima magic",
	"light": "Light magic", "dark": "Dark magic", "staff": "Staff", "fang": "Fangs and claws", "none": "Unarmed"}

## Every class key in the book.
static func classes() -> Array:
	return CLASS_ORDER.filter(func(k): return Defs.HERO_CLASSES.has(k))

## Every monster key in the book.
static func monsters() -> Array:
	return MONSTER_ORDER.filter(func(k): return Defs.MONSTERS.has(k))

## The first act a monster turns up in, or 0 if it can turn up anywhere.
static func monster_act(mid: String) -> int:
	for i in Defs.ACTS.size():
		var a: Dictionary = Defs.ACTS[i]
		var keys: Array = [a.get("boss", ""), a.get("dragon", "")]
		for lk in [a.get("boss_lair", ""), a.get("vault", "")]:
			if Defs.LAIRS.has(lk):
				keys.append(Defs.LAIRS[lk]["monster"])
		if keys.has(mid):
			return i + 1
	return 0

## Whether the company has heard of this monster yet: campaign foes stay hidden until their act,
## and the dragon until she wakes. With no world, everything is known.
static func monster_known(w: World, mid: String) -> bool:
	if w == null:
		return true
	var at := monster_act(mid)
	if at == 0:
		return true
	if mid == "dragon":
		return w.dragon_awake or w.act > at
	return w.act >= at

## A class's book page: {"name", "kind", "lore", "where", "tags": [...]}. Each tag is
## {"name", "desc", "good": [lines], "bad": [lines]} and sometimes "notes": [lines] that are neither.
static func class_entry(cid: String) -> Dictionary:
	var c: Dictionary = Defs.HERO_CLASSES[cid]
	var tags: Array = []
	var ws: Array = c.get("weapons", [])
	for wk: String in ws:
		tags.append(weapon_tag(wk))
	match c.get("role", "fighter"):
		"healer": tags.append({"name": "Healer", "desc": "Heals other heroes instead of fighting.", "good": ["Mends the wounded nearby."], "bad": ["Can't attack until promoted to a class that fights."]})
		"dancer": tags.append({"name": "Dancer", "desc": "Refreshes tired heroes; never fights.", "good": ["Restores other heroes' energy."], "bad": ["Can't attack at all."]})
	tags.append_array(_move_tags(c))
	if c.has("trainee"):
		tags.append({"name": "Trainee", "desc": "Cheap to hire and still learning.", "good": [], "bad": [],
			"notes": ["Becomes a %s at level %d." % [Defs.HERO_CLASSES[c["trainee"]]["name"], Defs.GRADUATION_LEVEL]]})
	if c.has("promotion"):
		var pr: Dictionary = c["promotion"]
		var extra: Array = (pr.get("weapons", []) as Array).filter(func(x): return not ws.has(x))
		var line := "Promotes to %s at level %d with the right promotion item" % [pr["name"], Defs.PROMOTION_LEVEL]
		if not extra.is_empty():
			line += ", and learns %s" % ", ".join(extra.map(func(x): return String(WEAPON_NAMES.get(x, x)).to_lower()))
		tags.append({"name": "Promotion", "desc": "", "good": [], "bad": [], "notes": [line + "."]})
	var guild: String = c.get("guild", "")
	var where := "Hero class."
	if Defs.BUILDINGS.has(guild):
		where += " Recruited at the %s." % Defs.BUILDINGS[guild]["name"]
	return {"id": cid, "kind": "class", "name": c["name"], "lore": CLASS_LORE.get(cid, ""), "where": where, "tags": tags}

## A monster's book page, in the same shape as class_entry().
static func monster_entry(mid: String) -> Dictionary:
	var m: Dictionary = Defs.MONSTERS[mid]
	var tags: Array = [weapon_tag(m["weapon"])]
	if Defs.is_undead(mid):
		tags.append({"name": "Undead", "desc": "Dead, and not as much as it ought to be.",
			"good": [], "bad": ["Light magic deals %sx damage." % _num(Defs.LIGHT_VS_UNDEAD), "Monks with Lamp-Oath hit it %d%% harder." % int(round(_smite() * 100))]})
	elif m["weapon"] == "dark":
		tags.append({"name": "Dark caster", "desc": "Draws on the same dark the Lamp Chapel keeps vigil against.",
			"good": [], "bad": ["Monks with Lamp-Oath hit it %d%% harder." % int(round(_smite() * 100))]})
	if m.get("flying", false):
		tags.append({"name": "Flier", "desc": "", "good": [], "bad": ["Bows deal %sx damage." % _num(Defs.BOW_VS_FLYING)]})
	if m.get("boss", false):
		tags.append({"name": "Boss", "desc": "A named foe at the heart of an act.", "good": [], "bad": [],
			"notes": ["Heroes rate it %sx as dangerous as its numbers suggest." % _num(Defs.BOSS_DREAD), "Heroes below level %d won't take a bounty on it." % Defs.BOSS_MIN_LEVEL]})
	var where := "Monster."
	for lk: String in Defs.LAIRS:
		var ld: Dictionary = Defs.LAIRS[lk]
		if ld["monster"] == mid or ld.get("big", "") == mid:
			where = "Monster. Comes out of the %s." % ld["name"]
			break
	if Defs.ELITES.has(mid):
		where += " Its elite is the %s." % Defs.ELITES[mid]
	return {"id": mid, "kind": "monster", "name": m["name"], "lore": MONSTER_LORE.get(mid, ""), "where": where, "tags": tags}

## Typing for a weapon: what it beats, what beats it, and anything it's especially good against.
static func weapon_tag(wk: String) -> Dictionary:
	var good: Array = []
	var bad: Array = []
	var desc := ""
	if Defs.WEAPON_BEATS.has(wk):
		var pct := int(round(Defs.TRIANGLE_DAMAGE * 100))
		good.append("Beats %s: +%d%% damage and +%d hit." % [_plural(Defs.WEAPON_BEATS[wk]), pct, Defs.TRIANGLE_HIT])
		for other: String in Defs.WEAPON_BEATS:
			if Defs.WEAPON_BEATS[other] == wk:
				bad.append("Loses to %s: -%d%% damage and -%d hit." % [_plural(other), pct, Defs.TRIANGLE_HIT])
	if Defs.is_magic(wk):
		desc = "Magic. Armour stops only a little of it."
	match wk:
		"axe":
			good.append("A hero's swing also hits other foes beside the target for %d%% damage." % int(round(Defs.AXE_SPLASH_MULT * 100)))
		"lance":
			good.append("A hero's lance pierces: armour stops half as much of the blow.")
		"sword":
			good.append("A hero's cuts bleed: up to %d wounds, each draining the foe for %d seconds after the last cut." % [Defs.BLEED_MAX_STACKS, int(Defs.BLEED_SECONDS)])
		"bow":
			desc = "Outside the weapon triangle. Shoots from range."
			good.append("Deals %sx damage to fliers." % _num(Defs.BOW_VS_FLYING))
		"light":
			good.append("Deals %sx damage to the undead." % _num(Defs.LIGHT_VS_UNDEAD))
		"staff":
			desc = "Heals rather than hurts."
		"fang":
			desc = "Outside both weapon triangles: no weapon has the edge on it, and it has the edge on none."
	return {"name": WEAPON_NAMES.get(wk, wk.capitalize()), "desc": desc, "good": good, "bad": bad}

static func _move_tags(c: Dictionary) -> Array:
	var tags: Array = []
	if c.get("flying", false) or c.get("move", "") == "fly":
		tags.append({"name": "Flier", "desc": "Flies over water, mountains and forest.",
			"good": ["Crosses any terrain at full speed."], "bad": ["Bows deal %sx damage." % _num(Defs.BOW_VS_FLYING)]})
	if c.get("mounted", false):
		tags.append({"name": "Mounted", "desc": "Rides a horse.",
			"good": ["Fast, and likes to roam into the unknown."], "bad": ["Forests slow them to %d%% speed (%d%% on foot)." % [int(round(Defs.FOREST_SLOW_MOUNTED * 100)), int(round(Defs.FOREST_SLOW * 100))]]})
	match c.get("move", "foot"):
		"wade": tags.append({"name": "Wader", "desc": "", "good": ["Wades across rivers and lakes."], "bad": []})
		"climb": tags.append({"name": "Climber", "desc": "", "good": ["Climbs over mountains."], "bad": []})
	return tags

static func _smite() -> float:
	return float(Defs.SKILLS["lamp_oath"]["smite"])

static func _num(x: float) -> String:
	return str(int(x)) if is_equal_approx(x, round(x)) else "%.1f" % x

static func _plural(wk: String) -> String:
	match wk:
		"sword": return "swords"
		"lance": return "lances"
		"axe": return "axes"
		"anima": return "anima magic"
		"light": return "light magic"
		"dark": return "dark magic"
	return wk
