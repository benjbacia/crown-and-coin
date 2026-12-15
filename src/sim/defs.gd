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

const HERO_CLASSES := {
	"sellsword": {
		"name": "Sellsword", "guild": "mercenary_hall",
		"hp": 70, "atk": 10, "def": 4, "speed": 2.4, "range": 1.3, "cooldown": 1.0, "sight": 5,
		"cost": 200,
		"prefs": {"attack": 1.3, "explore": 0.6, "defend": 1.1, "escort": 1.0},
		"trait_bias": ["greedy", "brave", "show_off"],
	},
	"hedge_mage": {
		"name": "Hedge Mage", "guild": "arcane_lodge",
		"hp": 40, "atk": 14, "def": 1, "speed": 2.2, "range": 4.0, "cooldown": 1.6, "sight": 6,
		"cost": 250,
		"prefs": {"attack": 1.1, "explore": 1.2, "defend": 0.8, "escort": 0.9},
		"trait_bias": ["curious", "coward", "show_off"],
	},
	"pathfinder": {
		"name": "Pathfinder", "guild": "rangers_lodge",
		"hp": 50, "atk": 8, "def": 2, "speed": 3.2, "range": 5.0, "cooldown": 1.1, "sight": 8,
		"cost": 180,
		"prefs": {"attack": 0.9, "explore": 1.6, "defend": 0.7, "escort": 1.2},
		"trait_bias": ["curious", "lazy", "loyal"],
	},
}

const MONSTERS := {
	"goblin": {"name": "Goblin", "hp": 30, "atk": 7, "def": 1, "speed": 2.2, "range": 1.2, "cooldown": 1.0, "xp": 10, "gold": 12},
	"wolf": {"name": "Wolf", "hp": 24, "atk": 6, "def": 0, "speed": 3.2, "range": 1.1, "cooldown": 0.8, "xp": 8, "gold": 4},
	"skeleton": {"name": "Skeleton", "hp": 40, "atk": 8, "def": 3, "speed": 1.8, "range": 1.2, "cooldown": 1.2, "xp": 14, "gold": 10},
}

const LAIRS := {
	"goblin_camp": {"name": "Goblin Camp", "monster": "goblin", "hp": 220, "def": 2, "spawn_every": 14.0},
	"wolf_den": {"name": "Wolf Den", "monster": "wolf", "hp": 180, "def": 1, "spawn_every": 11.0},
	"old_crypt": {"name": "Old Crypt", "monster": "skeleton", "hp": 260, "def": 3, "spawn_every": 16.0},
}

## Buildings the player can place. "size" is the footprint in tiles.
const BUILDINGS := {
	"castle": {"name": "Castle", "cost": 0, "hp": 800, "size": 3, "build_time": 0.0, "buildable": false,
		"atk": 6, "range": 4.0, "cooldown": 1.4, "sight": 10},
	"village": {"name": "Village", "cost": 0, "hp": 250, "size": 2, "build_time": 0.0, "buildable": false, "sight": 4},
	"mercenary_hall": {"name": "Mercenary Hall", "cost": 300, "hp": 300, "size": 2, "build_time": 8.0, "buildable": true,
		"recruits": "sellsword", "sight": 4},
	"arcane_lodge": {"name": "Arcane Lodge", "cost": 400, "hp": 250, "size": 2, "build_time": 10.0, "buildable": true,
		"recruits": "hedge_mage", "sight": 4},
	"rangers_lodge": {"name": "Rangers' Lodge", "cost": 300, "hp": 260, "size": 2, "build_time": 8.0, "buildable": true,
		"recruits": "pathfinder", "sight": 6},
	"market": {"name": "Market", "cost": 350, "hp": 250, "size": 2, "build_time": 8.0, "buildable": true, "sight": 4},
	"tavern": {"name": "Tavern", "cost": 250, "hp": 220, "size": 2, "build_time": 7.0, "buildable": true, "sight": 4},
	"guard_tower": {"name": "Guard Tower", "cost": 200, "hp": 300, "size": 1, "build_time": 6.0, "buildable": true,
		"atk": 9, "range": 5.0, "cooldown": 1.5, "sight": 7},
}
const BUILD_ORDER := ["mercenary_hall", "arcane_lodge", "rangers_lodge", "market", "tavern", "guard_tower"]

const FLAG_TYPES := {
	"attack": {"name": "Attack", "default_reward": 100},
	"explore": {"name": "Explore", "default_reward": 60},
	"defend": {"name": "Defend", "default_reward": 150, "days": 2.0},
	"escort": {"name": "Escort", "default_reward": 120},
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

static func xp_for_level(level: int) -> int:
	return 60 * level
