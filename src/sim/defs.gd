class_name Defs
## Static game data: classes, monsters, buildings, traits and tuning numbers.
## Everything balance-related lives here so it can be tuned in one place.

const DAY_LENGTH := 60.0          # seconds of game time per in-game day
const START_GOLD := 1500
const CASTLE_INCOME := 50         # gold per day
const VILLAGE_INCOME := 40        # gold per day at 25% tax, before prosperity
const DEFAULT_TAX := 0.2
const MAX_HEROES_PER_GUILD := 4
const LAIR_GROWTH_DAYS := 4.0     # an uncleared lair levels up this often
const LAIR_MAX_LEVEL := 5
const START_VILLAGES := 6       # two near the castle, the rest out in the wilds
const START_LAIRS := 7
const MIN_LAIRS := 5            # the wilds refill up to this many lairs

const TERRAIN_GRASS := 0
const TERRAIN_FOREST := 1
const TERRAIN_WATER := 2
const TERRAIN_MOUNTAIN := 3

## Weapon triangle: sword beats axe, axe beats lance, lance beats sword.
## Magic has its own triangle: light beats dark, dark beats anima, anima beats light.
## Bows, staves, "fang" and "bolt" (claws, tower crossbows) sit outside both.
const WEAPON_BEATS := {"sword": "axe", "axe": "lance", "lance": "sword",
	"light": "dark", "dark": "anima", "anima": "light"}
const MAGIC := ["anima", "light", "dark"]
const MAGIC_DEF_FACTOR := 0.15    # magic mostly ignores armour (physical uses 0.5)
const TRIANGLE_DAMAGE := 0.2      # +/-20% damage
const TRIANGLE_HIT := 15          # +/-15 hit chance
const CRIT_MULT := 3.0
const PROMOTION_LEVEL := 10       # level a hero must reach before a promotion item works
const GRADUATION_LEVEL := 10      # trainees become a full class at this level
const BOW_VS_FLYING := 2.5        # bows are deadly to anything with wings
const LIGHT_VS_UNDEAD := 2.0
const HEAL_XP := 8
const DANCE_XP := 6

## Hero classes. "move": foot (default), fly (ignores terrain), wade (crosses water), climb (crosses mountains).
## "role": fighter (default), healer (staff, heals instead of fighting) or dancer (refreshes other heroes).
## "promotion" applies when the hero uses a matching promotion item at PROMOTION_LEVEL or higher.
const HERO_CLASSES := {
	"myrmidon": {
		"name": "Myrmidon", "weapons": ["sword"], "guild": "fencing_hall", "weapon": "sword",
		"hp": 52, "atk": 9, "def": 2, "speed": 2.8, "range": 1.3, "cooldown": 0.7, "sight": 5,
		"acc": 100, "dodge": 30, "crit": 15, "cost": 220,
		"prefs": {"attack": 1.3, "explore": 0.8, "defend": 0.8, "escort": 0.9},
		"trait_bias": ["glory_hound", "show_off", "brave"],
		"promotion": {"name": "Swordmaster", "hp": 10, "atk": 3, "def": 2, "acc": 5, "dodge": 5, "crit": 10, "speed": 0.2},
	},
	"cavalier": {
		"name": "Cavalier", "weapons": ["lance"], "guild": "cavalry_stable", "weapon": "lance", "mounted": true,
		"hp": 68, "atk": 11, "def": 4, "speed": 3.5, "range": 1.6, "cooldown": 1.1, "sight": 7,
		"acc": 92, "dodge": 12, "crit": 5, "cost": 260,
		"prefs": {"attack": 1.0, "explore": 1.3, "defend": 1.0, "escort": 1.5},
		"trait_bias": ["loyal", "brave", "curious"],
		"promotion": {"name": "Paladin", "weapons": ["lance", "sword"], "hp": 15, "atk": 3, "def": 3, "acc": 5, "dodge": 3, "crit": 2, "speed": 0.3},
	},
	"fighter": {
		"name": "Fighter", "weapons": ["axe"], "guild": "fighters_guild", "weapon": "axe",
		"hp": 88, "atk": 14, "def": 3, "speed": 2.2, "range": 1.3, "cooldown": 1.3, "sight": 5,
		"acc": 85, "dodge": 5, "crit": 6, "cost": 200,
		"prefs": {"attack": 1.3, "explore": 0.6, "defend": 1.2, "escort": 0.9},
		"trait_bias": ["greedy", "drunkard", "brave"],
		"promotion": {"name": "Warrior", "weapons": ["axe", "bow"], "hp": 20, "atk": 5, "def": 2, "acc": 10, "dodge": 0, "crit": 5, "speed": 0.0},
	},
	"knight": {
		"name": "Knight", "weapons": ["lance"], "guild": "barracks", "weapon": "lance",
		"hp": 95, "atk": 11, "def": 9, "speed": 1.6, "range": 1.5, "cooldown": 1.3, "sight": 4,
		"acc": 85, "dodge": 0, "crit": 2, "cost": 240,
		"prefs": {"attack": 0.9, "explore": 0.3, "defend": 1.8, "escort": 1.1},
		"trait_bias": ["loyal", "brave", "lazy"],
		"promotion": {"name": "General", "weapons": ["lance", "axe"], "hp": 20, "atk": 3, "def": 5, "acc": 5, "dodge": 0, "crit": 2, "speed": 0.2},
	},
	"archer": {
		"name": "Archer", "weapons": ["bow"], "guild": "archery_range", "weapon": "bow",
		"hp": 48, "atk": 9, "def": 2, "speed": 2.5, "range": 4.5, "cooldown": 1.2, "sight": 7,
		"acc": 95, "dodge": 10, "crit": 4, "cost": 220,
		"prefs": {"attack": 1.2, "explore": 0.8, "defend": 1.3, "escort": 1.0},
		"trait_bias": ["coward", "curious", "show_off"],
		"promotion": {"name": "Sniper", "hp": 10, "atk": 3, "def": 2, "acc": 10, "dodge": 3, "crit": 10, "range": 1.0},
	},
	"mage": {
		"name": "Mage", "weapons": ["anima"], "guild": "mage_tower", "weapon": "anima",
		"hp": 42, "atk": 12, "def": 1, "speed": 2.3, "range": 3.5, "cooldown": 1.4, "sight": 6,
		"acc": 90, "dodge": 8, "crit": 3, "cost": 260,
		"prefs": {"attack": 1.3, "explore": 0.7, "defend": 1.0, "escort": 0.8},
		"trait_bias": ["curious", "show_off", "coward"],
		"promotion": {"name": "Sage", "weapons": ["anima", "staff"], "hp": 10, "atk": 4, "def": 2, "acc": 5, "dodge": 3, "crit": 5},
	},
	"monk": {
		"name": "Monk", "weapons": ["light"], "guild": "temple", "weapon": "light",
		"hp": 46, "atk": 10, "def": 2, "speed": 2.4, "range": 3.0, "cooldown": 1.2, "sight": 5,
		"acc": 95, "dodge": 10, "crit": 2, "cost": 240,
		"prefs": {"attack": 1.2, "explore": 0.6, "defend": 1.2, "escort": 0.9},
		"trait_bias": ["loyal", "brave", "lazy"],
		"promotion": {"name": "Lightbringer", "weapons": ["light", "staff"], "hp": 12, "atk": 3, "def": 2, "acc": 5, "dodge": 3, "crit": 3},
	},
	"shaman": {
		"name": "Shaman", "weapons": ["dark"], "guild": "hedge_lodge", "weapon": "dark",
		"hp": 48, "atk": 15, "def": 2, "speed": 2.0, "range": 3.0, "cooldown": 1.8, "sight": 5,
		"acc": 80, "dodge": 3, "crit": 6, "cost": 250,
		"prefs": {"attack": 1.4, "explore": 0.5, "defend": 0.9, "escort": 0.7},
		"trait_bias": ["greedy", "glory_hound", "lazy"],
		"promotion": {"name": "Druid", "weapons": ["dark", "staff"], "hp": 12, "atk": 5, "def": 2, "acc": 8, "dodge": 2, "crit": 4},
	},
	"cleric": {
		"name": "Cleric", "weapons": ["staff"], "guild": "temple", "weapon": "staff", "role": "healer",
		"hp": 40, "atk": 0, "def": 1, "speed": 2.4, "range": 3.0, "cooldown": 2.0, "sight": 5, "heal": 22,
		"acc": 0, "dodge": 15, "crit": 0, "cost": 230,
		"prefs": {"attack": 0.9, "explore": 0.3, "defend": 1.3, "escort": 1.0},
		"trait_bias": ["loyal", "coward", "curious"],
		"promotion": {"name": "Bishop", "weapons": ["staff", "light"], "hp": 12, "atk": 8, "def": 2, "acc": 90, "dodge": 5, "heal": 12, "weapon": "light"},
	},
	"troubadour": {
		"name": "Troubadour", "weapons": ["staff"], "guild": "temple", "weapon": "staff", "role": "healer", "mounted": true,
		"hp": 44, "atk": 0, "def": 2, "speed": 3.3, "range": 3.0, "cooldown": 2.2, "sight": 6, "heal": 18,
		"acc": 0, "dodge": 18, "crit": 0, "cost": 260,
		"prefs": {"attack": 0.9, "explore": 0.6, "defend": 1.1, "escort": 1.4},
		"trait_bias": ["curious", "loyal", "show_off"],
		"promotion": {"name": "Valkyrie", "weapons": ["staff", "anima"], "hp": 14, "atk": 9, "def": 3, "acc": 90, "dodge": 5, "heal": 10, "speed": 0.2, "weapon": "anima"},
	},
	"thief": {
		"name": "Thief", "weapons": ["sword"], "guild": "thieves_den", "weapon": "sword",
		"hp": 44, "atk": 7, "def": 1, "speed": 3.2, "range": 1.2, "cooldown": 0.6, "sight": 8,
		"acc": 95, "dodge": 35, "crit": 8, "cost": 180,
		"prefs": {"attack": 0.9, "explore": 1.6, "defend": 0.5, "escort": 0.7},
		"trait_bias": ["greedy", "curious", "coward"],
		"promotion": {"name": "Assassin", "hp": 10, "atk": 4, "def": 1, "acc": 5, "dodge": 5, "crit": 15},
	},
	"pegasus_knight": {
		"name": "Pegasus Knight", "weapons": ["lance"], "guild": "aerie", "weapon": "lance", "move": "fly", "flying": true,
		"hp": 50, "atk": 9, "def": 2, "speed": 3.6, "range": 1.5, "cooldown": 1.0, "sight": 8,
		"acc": 92, "dodge": 28, "crit": 4, "cost": 300,
		"prefs": {"attack": 0.9, "explore": 1.6, "defend": 1.0, "escort": 1.3},
		"trait_bias": ["loyal", "curious", "show_off"],
		"promotion": {"name": "Sky Knight", "weapons": ["lance", "sword"], "hp": 12, "atk": 3, "def": 2, "acc": 5, "dodge": 5, "crit": 3, "speed": 0.3},
	},
	"wyvern_rider": {
		"name": "Wyvern Rider", "weapons": ["lance"], "guild": "wyvern_roost", "weapon": "lance", "move": "fly", "flying": true,
		"hp": 78, "atk": 13, "def": 7, "speed": 3.0, "range": 1.6, "cooldown": 1.3, "sight": 7,
		"acc": 85, "dodge": 5, "crit": 4, "cost": 340,
		"prefs": {"attack": 1.3, "explore": 1.0, "defend": 1.0, "escort": 1.0},
		"trait_bias": ["brave", "glory_hound", "greedy"],
		"promotion": {"name": "Dragoon", "weapons": ["lance", "axe"], "hp": 18, "atk": 4, "def": 4, "acc": 5, "dodge": 2, "crit": 4, "speed": 0.2},
	},
	"pirate": {
		"name": "Pirate", "weapons": ["axe"], "guild": "mercenary_camp", "weapon": "axe", "move": "wade",
		"hp": 84, "atk": 13, "def": 3, "speed": 2.4, "range": 1.3, "cooldown": 1.2, "sight": 5,
		"acc": 82, "dodge": 10, "crit": 8, "cost": 190,
		"prefs": {"attack": 1.2, "explore": 1.0, "defend": 0.7, "escort": 1.0},
		"trait_bias": ["greedy", "drunkard", "show_off"],
		"promotion": {"name": "Berserker", "hp": 16, "atk": 5, "def": 2, "acc": 5, "dodge": 3, "crit": 15},
	},
	"brigand": {
		"name": "Brigand", "weapons": ["axe"], "guild": "mercenary_camp", "weapon": "axe", "move": "climb",
		"hp": 92, "atk": 15, "def": 2, "speed": 2.3, "range": 1.3, "cooldown": 1.4, "sight": 5,
		"acc": 78, "dodge": 4, "crit": 5, "cost": 180,
		"prefs": {"attack": 1.4, "explore": 0.8, "defend": 0.6, "escort": 0.6},
		"trait_bias": ["greedy", "drunkard", "glory_hound"],
		"promotion": {"name": "Marauder", "hp": 18, "atk": 6, "def": 3, "acc": 8, "dodge": 2, "crit": 6},
	},
	"dancer": {
		"name": "Dancer", "weapons": [], "guild": "tavern", "weapon": "none", "role": "dancer",
		"hp": 38, "atk": 0, "def": 1, "speed": 2.8, "range": 2.0, "cooldown": 1.0, "sight": 6,
		"acc": 0, "dodge": 35, "crit": 0, "cost": 200,
		"prefs": {"attack": 0.6, "explore": 0.5, "defend": 1.0, "escort": 1.0},
		"trait_bias": ["show_off", "loyal", "drunkard"],
	},
	"recruit": {
		"name": "Recruit", "weapons": ["lance"], "guild": "training_yard", "weapon": "lance", "trainee": "knight",
		"hp": 40, "atk": 6, "def": 3, "speed": 2.3, "range": 1.4, "cooldown": 1.1, "sight": 5,
		"acc": 85, "dodge": 10, "crit": 1, "cost": 90,
		"prefs": {"attack": 1.0, "explore": 0.9, "defend": 1.2, "escort": 1.0},
		"trait_bias": ["loyal", "brave", "curious"],
	},
	"journeyman": {
		"name": "Journeyman", "weapons": ["axe"], "guild": "training_yard", "weapon": "axe", "trainee": "fighter",
		"hp": 48, "atk": 7, "def": 1, "speed": 2.2, "range": 1.3, "cooldown": 1.2, "sight": 5,
		"acc": 78, "dodge": 6, "crit": 3, "cost": 80,
		"prefs": {"attack": 1.1, "explore": 0.8, "defend": 1.0, "escort": 1.0},
		"trait_bias": ["greedy", "brave", "drunkard"],
	},
	"pupil": {
		"name": "Pupil", "weapons": ["anima"], "guild": "training_yard", "weapon": "anima", "trainee": "mage",
		"hp": 32, "atk": 7, "def": 0, "speed": 2.3, "range": 3.0, "cooldown": 1.4, "sight": 5,
		"acc": 85, "dodge": 8, "crit": 1, "cost": 90,
		"prefs": {"attack": 1.1, "explore": 0.8, "defend": 0.9, "escort": 0.8},
		"trait_bias": ["curious", "coward", "show_off"],
	},
}

## Weapons are items. A class can only wield the weapon types in its "weapons" list (promotion
## lists add more). Stats add to the hero's own: might to attack (or healing, for staves), hit, crit.
## Higher tiers need a minimum level. Built by _build_weapons() below.
const WEAPON_TYPES := ["sword", "lance", "axe", "bow", "anima", "light", "dark", "staff"]
const WEAPON_NOUNS := {"sword": "Sword", "lance": "Lance", "axe": "Axe", "bow": "Bow"}
const TOME_NAMES := {
	"anima": ["Ember Tome", "Flame Tome", "Inferno Tome", "Wild Ember Tome"],
	"light": ["Glimmer Tome", "Radiance Tome", "Halo Tome", "Wild Glimmer Tome"],
	"dark": ["Shade Tome", "Gloom Tome", "Abyss Tome", "Wild Shade Tome"],
	"staff": ["Mend Staff", "Restore Staff", "Renewal Staff", "Bright Mend Staff"],
}
## tier: [prefix, might, hit, crit, value, min_level, uses]
## Uses: each attack (or heal, for staves) wears a weapon down; at zero it breaks.
const WEAPON_TIERS := {
	"iron": ["Iron", 0, 0, 0, 50, 1, 46],
	"steel": ["Steel", 3, -5, 0, 160, 1, 30],
	"silver": ["Silver", 6, 0, 0, 450, 5, 20],
	"keen": ["Keen", 2, 5, 25, 380, 3, 20],
}
const LEGENDARY_USES := 40
const BARE_HANDED := 0.6     # attack multiplier with no weapon at all
const LEGENDARY := {
	"dawnsplitter": {"name": "Dawnsplitter", "type": "sword", "might": 9, "hit": 10, "crit": 10, "value": 1500, "min_level": 8},
	"stormpike": {"name": "Stormpike", "type": "lance", "might": 10, "hit": 5, "crit": 5, "value": 1500, "min_level": 8},
	"mountainmaw": {"name": "Mountainmaw", "type": "axe", "might": 12, "hit": 0, "crit": 5, "value": 1500, "min_level": 8},
	"whisperwind": {"name": "Whisperwind", "type": "bow", "might": 9, "hit": 15, "crit": 10, "value": 1500, "min_level": 8},
	"emberheart": {"name": "Emberheart", "type": "anima", "might": 10, "hit": 10, "crit": 5, "value": 1500, "min_level": 8},
	"sunsworn": {"name": "Sunsworn", "type": "light", "might": 9, "hit": 15, "crit": 5, "value": 1500, "min_level": 8},
	"gloamtongue": {"name": "Gloamtongue", "type": "dark", "might": 12, "hit": 5, "crit": 8, "value": 1500, "min_level": 8},
	"mercybloom": {"name": "Mercybloom", "type": "staff", "might": 16, "hit": 0, "crit": 0, "value": 1500, "min_level": 8},
}
static var WEAPONS: Dictionary = _build_weapons()

static func _build_weapons() -> Dictionary:
	var out := {}
	for t: String in WEAPON_TYPES:
		var tiers: Array[String] = ["iron", "steel", "silver", "keen"]
		for i in tiers.size():
			var tier := tiers[i]
			var d: Array = WEAPON_TIERS[tier]
			var name: String = "%s %s" % [d[0], WEAPON_NOUNS[t]] if WEAPON_NOUNS.has(t) else TOME_NAMES[t][i]
			var might: int = d[1]
			if t == "staff":
				might *= 2   # staves add healing instead of damage
			out["%s_%s" % [tier, t]] = {"name": name, "type": t, "might": might, "hit": d[2], "crit": d[3] if t != "staff" else 0,
				"value": d[4], "min_level": d[5], "tier": tier, "uses": d[6]}
	for k: String in LEGENDARY:
		var e: Dictionary = LEGENDARY[k].duplicate()
		e["tier"] = "legendary"
		e["uses"] = LEGENDARY_USES
		out[k] = e
	return out

## Loot quality for a village gift: decent items common, great items rare.
## Each row: [kind, weight]. kind is a weapon tier, "gold", "potion", "promo" or "legendary".
const VILLAGE_LOOT := [["steel", 34], ["keen", 16], ["gold", 16], ["potion", 12], ["silver", 13], ["promo", 5], ["legendary", 4]]
const LAIR_LOOT := [["steel", 40], ["keen", 22], ["silver", 26], ["legendary", 12]]
const LAIR_LOOT_CHANCE := 0.35    # chance a cleared lair also gives a weapon
const MAX_BAG := 4                # items a hero can carry besides their equipped weapon
const MARKET_WEAPON_TIER := "steel"
const WAGON_TAX := 0.1            # crown's cut of hero-to-hero trades

## Promotion items: very rare drops. A hero at PROMOTION_LEVEL or above who holds one that
## fits their class uses it at once. Unusable ones get passed to a friend or sold into the royal vault.
const PROMO_ITEMS := {
	"blade_crest": {"name": "Blade Crest", "desc": "A worn duelling crest. Promotes Myrmidons and Fighters.", "classes": ["myrmidon", "fighter"]},
	"knight_seal": {"name": "Knight's Seal", "desc": "A wax seal from an order that no longer exists. Promotes Knights and Cavaliers.", "classes": ["knight", "cavalier"]},
	"hunters_fletch": {"name": "Hunter's Fletch", "desc": "A single arrow that never misses its own quiver. Promotes Archers.", "classes": ["archer"]},
	"wing_spur": {"name": "Wing Spur", "desc": "A spur that makes any mount sit up straighter. Promotes Pegasus Knights and Wyvern Riders.", "classes": ["pegasus_knight", "wyvern_rider"]},
	"sage_ring": {"name": "Sage's Ring", "desc": "A ring that hums with old lectures. Promotes Mages, Monks, Shamans, Clerics and Troubadours.", "classes": ["mage", "monk", "shaman", "cleric", "troubadour"]},
	"sea_charm": {"name": "Sea Charm", "desc": "Smells faintly of salt and bad decisions. Promotes Pirates, Brigands and Thieves.", "classes": ["pirate", "brigand", "thief"]},
	"crown_seal": {"name": "Crown Seal", "desc": "The rarest seal in the realm. Promotes anyone eligible.", "classes": []},
}
const PROMO_DROP_MONSTER := 0.004     # chance per monster kill, times the monster's level
const PROMO_DROP_LAIR := 0.06         # chance per lair cleared, plus PROMO_DROP_LAIR_LEVEL per level
const PROMO_DROP_LAIR_LEVEL := 0.03
const PROMO_DROP_THIEF_MULT := 1.6    # a Thief among the attackers finds more
const PROMO_CROWN_SEAL_SHARE := 0.08  # share of drops that are the universal Crown Seal
const THIEF_PILFER := 0.5             # extra lair gold a Thief pockets

const MONSTERS := {
	"goblin": {"name": "Goblin", "weapon": "axe", "hp": 30, "atk": 7, "def": 1, "speed": 2.2, "range": 1.2, "cooldown": 1.0,
		"acc": 75, "dodge": 10, "crit": 3, "xp": 10, "gold": 12},
	"wolf": {"name": "Wolf", "weapon": "fang", "hp": 24, "atk": 6, "def": 0, "speed": 3.2, "range": 1.1, "cooldown": 0.8,
		"acc": 80, "dodge": 20, "crit": 5, "xp": 8, "gold": 4},
	"skeleton": {"name": "Bone Spearman", "weapon": "lance", "hp": 40, "atk": 8, "def": 3, "speed": 1.8, "range": 1.5, "cooldown": 1.2,
		"acc": 75, "dodge": 5, "crit": 0, "xp": 14, "gold": 10},
	"poacher": {"name": "Poacher", "weapon": "bow", "hp": 28, "atk": 7, "def": 1, "speed": 2.2, "range": 4.0, "cooldown": 1.4,
		"acc": 80, "dodge": 8, "crit": 3, "xp": 13, "gold": 16},
	"cutthroat": {"name": "Cutthroat", "weapon": "sword", "hp": 32, "atk": 8, "def": 1, "speed": 2.4, "range": 1.2, "cooldown": 0.8,
		"acc": 85, "dodge": 20, "crit": 8, "xp": 12, "gold": 18},
}

const LAIRS := {
	"goblin_camp": {"name": "Goblin Camp", "monster": "goblin", "hp": 220, "def": 2, "spawn_every": 14.0},
	"wolf_den": {"name": "Wolf Den", "monster": "wolf", "hp": 180, "def": 1, "spawn_every": 11.0},
	"old_crypt": {"name": "Old Crypt", "monster": "skeleton", "hp": 260, "def": 3, "spawn_every": 16.0},
	"outlaw_hideout": {"name": "Outlaw Hideout", "monster": "cutthroat", "hp": 200, "def": 2, "spawn_every": 13.0},
	"poachers_lodge": {"name": "Poachers' Lodge", "monster": "poacher", "hp": 190, "def": 2, "spawn_every": 14.0},
}

## Buildings the player can place. "size" is the footprint in tiles.
const BUILDINGS := {
	"castle": {"name": "Castle", "desc": "Your seat of power. If it falls, the reign ends. Shoots at nearby monsters.", "cost": 0, "hp": 800, "size": 3, "build_time": 0.0, "buildable": false,
		"atk": 6, "range": 4.0, "cooldown": 1.4, "sight": 10, "weapon": "bolt", "acc": 85},
	"village": {"name": "Village", "desc": "Pays tax every day. Grows richer when left in peace, poorer when raided.", "cost": 0, "hp": 250, "size": 2, "build_time": 0.0, "buildable": false, "sight": 4},
	"fencing_hall": {"name": "Fencing Hall", "desc": "Recruits Myrmidons: fast sword fighters with high dodge and critical hits. Swords beat axes.", "cost": 300, "hp": 260, "size": 2, "build_time": 8.0, "buildable": true,
		"recruits": ["myrmidon"], "sight": 4},
	"cavalry_stable": {"name": "Cavalry Stable", "desc": "Recruits Cavaliers: mounted lancers, the fastest scouts and escorts. Lances beat swords. Slow in forests.", "cost": 350, "hp": 280, "size": 2, "build_time": 9.0, "buildable": true,
		"recruits": ["cavalier"], "sight": 6},
	"fighters_guild": {"name": "Fighters' Guild", "desc": "Recruits Fighters: tough axe wielders who hit hard but miss more. Axes beat lances.", "cost": 280, "hp": 320, "size": 2, "build_time": 8.0, "buildable": true,
		"recruits": ["fighter"], "sight": 4},
	"barracks": {"name": "Barracks", "desc": "Recruits Knights: slow, heavily armoured lancers. Born for Defend bounties.", "cost": 320, "hp": 360, "size": 2, "build_time": 9.0, "buildable": true,
		"recruits": ["knight"], "sight": 4},
	"archery_range": {"name": "Archery Range", "desc": "Recruits Archers: they shoot from long range and are deadly to anything that flies. Weak up close.", "cost": 300, "hp": 240, "size": 2, "build_time": 8.0, "buildable": true,
		"recruits": ["archer"], "sight": 6},
	"mage_tower": {"name": "Mage Tower", "desc": "Recruits Mages: anima magic from range that shrugs off armour. Anima beats light.", "cost": 380, "hp": 240, "size": 2, "build_time": 10.0, "buildable": true,
		"recruits": ["mage"], "sight": 6},
	"temple": {"name": "Temple", "desc": "Recruits Clerics and Troubadours, who heal other heroes, and Monks, whose light magic burns the undead. Light beats dark.", "cost": 400, "hp": 300, "size": 2, "build_time": 10.0, "buildable": true,
		"recruits": ["cleric", "troubadour", "monk"], "sight": 4},
	"hedge_lodge": {"name": "Hedge Lodge", "desc": "Recruits Shamans: slow, accurate-ish dark magic that hits very hard. Dark beats anima.", "cost": 340, "hp": 240, "size": 2, "build_time": 9.0, "buildable": true,
		"recruits": ["shaman"], "sight": 4},
	"thieves_den": {"name": "Thieves' Den", "desc": "Recruits Thieves: fast, sharp-eyed scouts who pocket extra loot from lairs and find rare items more often.", "cost": 260, "hp": 200, "size": 2, "build_time": 7.0, "buildable": true,
		"recruits": ["thief"], "sight": 6},
	"aerie": {"name": "Aerie", "desc": "Recruits Pegasus Knights: fliers who cross water and mountains. Keep them away from bows.", "cost": 450, "hp": 260, "size": 2, "build_time": 11.0, "buildable": true,
		"recruits": ["pegasus_knight"], "sight": 7},
	"wyvern_roost": {"name": "Wyvern Roost", "desc": "Recruits Wyvern Riders: armoured fliers that hit hard. Bows still ruin their day.", "cost": 520, "hp": 320, "size": 2, "build_time": 12.0, "buildable": true,
		"recruits": ["wyvern_rider"], "sight": 7},
	"mercenary_camp": {"name": "Mercenary Camp", "desc": "Recruits Pirates, who wade through water, and Brigands, who climb mountains. Cheap, greedy and hard-hitting.", "cost": 260, "hp": 260, "size": 2, "build_time": 7.0, "buildable": true,
		"recruits": ["pirate", "brigand"], "sight": 4},
	"training_yard": {"name": "Training Yard", "desc": "Recruits cheap, weak trainees who grow into a Knight, Fighter or Mage at level 10.", "cost": 220, "hp": 240, "size": 2, "build_time": 7.0, "buildable": true,
		"recruits": ["recruit", "journeyman", "pupil"], "sight": 4},
	"trading_wagon": {"name": "Trading Wagon", "desc": "Heroes sell loot they can't use and buy what suits them from each other. The crown takes a 10% cut.", "cost": 280, "hp": 200, "size": 2, "build_time": 6.0, "buildable": true, "sight": 4},
	"market": {"name": "Market", "desc": "Heroes buy gear upgrades and potions here. Every coin they spend goes to the treasury.", "cost": 350, "hp": 250, "size": 2, "build_time": 8.0, "buildable": true, "sight": 4},
	"tavern": {"name": "Tavern", "desc": "Heroes rest faster, drink, raise their morale and make friends. Takes their gold too. Dancers can be hired here.", "cost": 250, "hp": 220, "size": 2, "build_time": 7.0, "buildable": true, "sight": 4,
		"recruits": ["dancer"]},
	"guard_tower": {"name": "Guard Tower", "desc": "Shoots monsters in range without needing heroes. Good near villages.", "cost": 200, "hp": 300, "size": 1, "build_time": 6.0, "buildable": true,
		"atk": 9, "range": 5.0, "cooldown": 1.5, "sight": 7, "weapon": "bolt", "acc": 85},
}
const BUILD_ORDER := ["fencing_hall", "cavalry_stable", "fighters_guild", "market", "tavern", "guard_tower",
	"barracks", "archery_range", "mage_tower", "temple", "hedge_lodge", "thieves_den",
	"mercenary_camp", "training_yard", "aerie", "wyvern_roost", "trading_wagon"]

const FLAG_TYPES := {
	"attack": {"name": "Attack", "default_reward": 100, "desc": "Pay for a monster or lair to die. The reward is split by damage dealt."},
	"explore": {"name": "Explore", "default_reward": 80, "desc": "Pay the first hero to reach a spot in the fog. Cavaliers love these."},
	"defend": {"name": "Defend", "default_reward": 150, "days": 2.0, "desc": "Pay heroes to guard a building, hero or caravan for 2 days, split by time on guard."},
	"escort": {"name": "Escort", "default_reward": 120, "desc": "Send a trade caravan to a village. Escorts share the reward, and the crown gets 100 gold of trade."},
	"rescue": {"name": "Rescue", "default_reward": 120, "days": 1.5, "desc": "Pay heroes to reach a wounded hero, patch them up and see them safely home. Lasts a day and a half."},
}

# ---------------------------------------------------------------- seasons and settlements

const SEASON_DAYS := 5
## speed: how fast everyone travels; tax: village income; spawn: how fast lairs breed;
## growth: village prosperity gained per day.
const SEASONS := [
	{"name": "Spring", "speed": 1.0, "tax": 1.0, "spawn": 1.35, "growth": 0.08},
	{"name": "Summer", "speed": 1.05, "tax": 1.0, "spawn": 1.0, "growth": 0.06},
	{"name": "Autumn", "speed": 1.0, "tax": 1.5, "spawn": 1.0, "growth": 0.05},
	{"name": "Winter", "speed": 0.8, "tax": 0.6, "spawn": 0.6, "growth": 0.0},
]
const PROSPERITY_MAX := 3.0
const TOWN_PROSPERITY := 2.0      # villages this prosperous become towns
const HAMLET_PROSPERITY := 0.8    # and below this they're struggling hamlets
const TOWN_HP_BONUS := 120

# ---------------------------------------------------------------- the monarch in the field

const MONARCH := {"hp": 70, "hp_up": 7, "atk": 10, "atk_up": 1.2, "def": 4, "def_up": 0.6, "acc": 88, "dodge": 12,
	"crit": 6, "speed": 2.6, "cooldown": 1.0, "weapon": "sword"}
const MONARCH_AURA := 6.0        # tiles: heroes this close fight harder
const MONARCH_HIT := 8.0
const MONARCH_DODGE := 6.0
const MONARCH_MORALE := 2.0      # morale per second for heroes in the aura
const MONARCH_LOYALTY := 4.0     # loyalty for each hero who shares a kill with the monarch
const MONARCH_HEAL := 0.05       # share of max HP per second inside the castle
const MONARCH_AUTO_RANGE := 3.5  # an idle monarch defends themself against monsters this close

# ---------------------------------------------------------------- hero care

const TROUBLE_HP := 0.3          # below this share of HP, far from town, the crown hears about it
const TROUBLE_DIST := 14.0       # tiles from the castle that count as "far from town"
const RESCUE_HOME := 6.0         # a rescued hero within this many tiles of the castle is home
const RESCUE_POTION_HEAL := 0.4  # share of max HP a rescuer's potion restores
const TEMPLE_AURA := 7.0         # tiles: heroes near a temple heal on their own
const TEMPLE_REGEN := 0.012      # share of max HP per second inside the aura
const TEMPLE_REST_RATE := 0.07   # resting inside a temple, share of max HP per second
const TRAIN_PRICE := 50
const TRAIN_TIME := 8.0
const TRAIN_MAX_LEVEL := 15
## Support bonds: relation needed for each rank, and the bonus per rank when a partner is close.
const SUPPORT_RANKS := [40.0, 65.0, 85.0]
const SUPPORT_LETTERS := ["", "C", "B", "A"]
const SUPPORT_RANGE := 3.5
const SUPPORT_HIT := 5.0
const SUPPORT_DODGE := 4.0
const SUPPORT_CRIT := 2.0
const SHARED_FIGHT_BOND := 3.0   # relation gained by heroes who killed something together
const RESCUE_BOND := 25.0
const HISTORY_MAX := 40

static func train_xp(level: int) -> int:
	return 20 + 3 * level

static func support_rank(relation: float) -> int:
	var r := 0
	for need: float in SUPPORT_RANKS:
		if relation >= need:
			r += 1
	return r

## Gear upgrade prices at the market, by current gear level.
const GEAR_PRICES := [100, 200, 350]
const POTION_PRICE := 25
const MAX_POTIONS := 3
const TAVERN_PRICE := 10

const TRAITS := {
	"greedy": {"name": "Greedy", "desc": "Gold speaks louder than danger."},
	"brave": {"name": "Brave", "desc": "Underestimates danger, flees late."},
	"coward": {"name": "Coward", "desc": "Overestimates danger, flees early."},
	"glory_hound": {"name": "Glory-hound", "desc": "Hunts monsters for fame, bounty or not."},
	"lazy": {"name": "Lazy", "desc": "Rests early and often."},
	"loyal": {"name": "Loyal", "desc": "Forgives a stingy crown."},
	"drunkard": {"name": "Drunkard", "desc": "Never met a tavern they didn't like."},
	"show_off": {"name": "Show-off", "desc": "Spends on shiny gear."},
	"curious": {"name": "Curious", "desc": "Can't resist the unexplored."},
}
const OPPOSED_TRAITS := [["brave", "coward"], ["lazy", "glory_hound"]]

## Returns +1 if weapon a beats b, -1 if b beats a, else 0.
static func is_magic(weapon: String) -> bool:
	return MAGIC.has(weapon)

static func triangle(a: String, b: String) -> int:
	if a == "" or b == "":
		return 0
	if WEAPON_BEATS.get(a, "") == b:
		return 1
	if WEAPON_BEATS.get(b, "") == a:
		return -1
	return 0

static func xp_for_level(level: int) -> int:
	return 60 * level
