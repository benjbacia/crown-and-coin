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

const TERRAIN_GRASS := 0
const TERRAIN_FOREST := 1
const TERRAIN_WATER := 2
const TERRAIN_MOUNTAIN := 3

## Weapon triangle: sword beats axe, axe beats lance, lance beats sword.
## "fang" and "bolt" (claws, tower crossbows) sit outside the triangle.
const WEAPON_BEATS := {"sword": "axe", "axe": "lance", "lance": "sword"}
const TRIANGLE_DAMAGE := 0.2      # +/-20% damage
const TRIANGLE_HIT := 15          # +/-15 hit chance
const CRIT_MULT := 3.0
const PROMOTION_LEVEL := 10

const HERO_CLASSES := {
	"myrmidon": {
		"name": "Myrmidon", "guild": "fencing_hall", "weapon": "sword",
		"hp": 52, "atk": 9, "def": 2, "speed": 2.8, "range": 1.3, "cooldown": 0.7, "sight": 5,
		"acc": 100, "dodge": 30, "crit": 15,
		"cost": 220,
		"prefs": {"attack": 1.3, "explore": 0.8, "defend": 0.8, "escort": 0.9},
		"trait_bias": ["glory_hound", "show_off", "brave"],
		"promotion": {"name": "Swordmaster", "hp": 10, "atk": 3, "def": 2, "acc": 5, "dodge": 5, "crit": 10, "speed": 0.2},
	},
	"cavalier": {
		"name": "Cavalier", "guild": "cavalry_stable", "weapon": "lance", "mounted": true,
		"hp": 68, "atk": 11, "def": 4, "speed": 3.5, "range": 1.6, "cooldown": 1.1, "sight": 7,
		"acc": 92, "dodge": 12, "crit": 5,
		"cost": 260,
		"prefs": {"attack": 1.0, "explore": 1.3, "defend": 1.0, "escort": 1.5},
		"trait_bias": ["loyal", "brave", "curious"],
		"promotion": {"name": "Paladin", "hp": 15, "atk": 3, "def": 3, "acc": 5, "dodge": 3, "crit": 2, "speed": 0.3},
	},
	"fighter": {
		"name": "Fighter", "guild": "fighters_guild", "weapon": "axe",
		"hp": 88, "atk": 14, "def": 3, "speed": 2.2, "range": 1.3, "cooldown": 1.3, "sight": 5,
		"acc": 85, "dodge": 5, "crit": 6,
		"cost": 200,
		"prefs": {"attack": 1.3, "explore": 0.6, "defend": 1.2, "escort": 0.9},
		"trait_bias": ["greedy", "drunkard", "brave"],
		"promotion": {"name": "Warrior", "hp": 20, "atk": 5, "def": 2, "acc": 10, "dodge": 0, "crit": 5, "speed": 0.0},
	},
}

const MONSTERS := {
	"goblin": {"name": "Goblin", "weapon": "axe", "hp": 30, "atk": 7, "def": 1, "speed": 2.2, "range": 1.2, "cooldown": 1.0,
		"acc": 75, "dodge": 10, "crit": 3, "xp": 10, "gold": 12},
	"wolf": {"name": "Wolf", "weapon": "fang", "hp": 24, "atk": 6, "def": 0, "speed": 3.2, "range": 1.1, "cooldown": 0.8,
		"acc": 80, "dodge": 20, "crit": 5, "xp": 8, "gold": 4},
	"skeleton": {"name": "Bone Spearman", "weapon": "lance", "hp": 40, "atk": 8, "def": 3, "speed": 1.8, "range": 1.5, "cooldown": 1.2,
		"acc": 75, "dodge": 5, "crit": 0, "xp": 14, "gold": 10},
	"cutthroat": {"name": "Cutthroat", "weapon": "sword", "hp": 32, "atk": 8, "def": 1, "speed": 2.4, "range": 1.2, "cooldown": 0.8,
		"acc": 85, "dodge": 20, "crit": 8, "xp": 12, "gold": 18},
}

const LAIRS := {
	"goblin_camp": {"name": "Goblin Camp", "monster": "goblin", "hp": 220, "def": 2, "spawn_every": 14.0},
	"wolf_den": {"name": "Wolf Den", "monster": "wolf", "hp": 180, "def": 1, "spawn_every": 11.0},
	"old_crypt": {"name": "Old Crypt", "monster": "skeleton", "hp": 260, "def": 3, "spawn_every": 16.0},
	"outlaw_hideout": {"name": "Outlaw Hideout", "monster": "cutthroat", "hp": 200, "def": 2, "spawn_every": 13.0},
}

## Buildings the player can place. "size" is the footprint in tiles.
const BUILDINGS := {
	"castle": {"name": "Castle", "desc": "Your seat of power. If it falls, the reign ends. Shoots at nearby monsters.", "cost": 0, "hp": 800, "size": 3, "build_time": 0.0, "buildable": false,
		"atk": 6, "range": 4.0, "cooldown": 1.4, "sight": 10, "weapon": "bolt", "acc": 85},
	"village": {"name": "Village", "desc": "Pays tax every day. Grows richer when left in peace, poorer when raided.", "cost": 0, "hp": 250, "size": 2, "build_time": 0.0, "buildable": false, "sight": 4},
	"fencing_hall": {"name": "Fencing Hall", "desc": "Recruits Myrmidons: fast sword fighters with high dodge and critical hits. Swords beat axes.", "cost": 300, "hp": 260, "size": 2, "build_time": 8.0, "buildable": true,
		"recruits": "myrmidon", "sight": 4},
	"cavalry_stable": {"name": "Cavalry Stable", "desc": "Recruits Cavaliers: mounted lancers, the fastest scouts and escorts. Lances beat swords. Slow in forests.", "cost": 350, "hp": 280, "size": 2, "build_time": 9.0, "buildable": true,
		"recruits": "cavalier", "sight": 6},
	"fighters_guild": {"name": "Fighters' Guild", "desc": "Recruits Fighters: tough axe wielders who hit hard but miss more. Axes beat lances.", "cost": 280, "hp": 320, "size": 2, "build_time": 8.0, "buildable": true,
		"recruits": "fighter", "sight": 4},
	"market": {"name": "Market", "desc": "Heroes buy gear upgrades and potions here. Every coin they spend goes to the treasury.", "cost": 350, "hp": 250, "size": 2, "build_time": 8.0, "buildable": true, "sight": 4},
	"tavern": {"name": "Tavern", "desc": "Heroes rest faster, drink, raise their morale and make friends. Takes their gold too.", "cost": 250, "hp": 220, "size": 2, "build_time": 7.0, "buildable": true, "sight": 4},
	"guard_tower": {"name": "Guard Tower", "desc": "Shoots monsters in range without needing heroes. Good near villages.", "cost": 200, "hp": 300, "size": 1, "build_time": 6.0, "buildable": true,
		"atk": 9, "range": 5.0, "cooldown": 1.5, "sight": 7, "weapon": "bolt", "acc": 85},
}
const BUILD_ORDER := ["fencing_hall", "cavalry_stable", "fighters_guild", "market", "tavern", "guard_tower"]

const FLAG_TYPES := {
	"attack": {"name": "Attack", "default_reward": 100, "desc": "Pay for a monster or lair to die. The reward is split by damage dealt."},
	"explore": {"name": "Explore", "default_reward": 80, "desc": "Pay the first hero to reach a spot in the fog. Cavaliers love these."},
	"defend": {"name": "Defend", "default_reward": 150, "days": 2.0, "desc": "Pay heroes to guard a building, hero or caravan for 2 days, split by time on guard."},
	"escort": {"name": "Escort", "default_reward": 120, "desc": "Send a trade caravan to a village. Escorts share the reward, and the crown gets 100 gold of trade."},
}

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
static func triangle(a: String, b: String) -> int:
	if WEAPON_BEATS.get(a, "") == b:
		return 1
	if WEAPON_BEATS.get(b, "") == a:
		return -1
	return 0

static func xp_for_level(level: int) -> int:
	return 60 * level
