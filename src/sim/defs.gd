class_name Defs
## Static game data: classes, monsters, buildings, traits and tuning numbers.
## Everything balance-related lives here so it can be tuned in one place.

const DAY_LENGTH := 60.0          # seconds of game time per in-game day
const START_GOLD := 1500
const CASTLE_INCOME := 50         # gold per day
const VILLAGE_INCOME := 40        # gold per day at 25% tax, before prosperity
const DEFAULT_TAX := 0.2
## A village's taxable wealth follows its prosperity, but not coin for coin: each point of
## prosperity above 1.0 adds this much to its tax (a town at 2.0 pays half as much again).
const PROSPERITY_TAX := 0.5
## What heroes spend at the Market, Tavern and Training Yard is the company's turnover, not its
## profit: this share reaches the building's strongbox, and the rest pays for stock, ale and staff.
const TRADE_CROWN_SHARE := 0.85
## Trade. A caravan pays on arrival: CARAVAN_BASE plus CARAVAN_PER_TILE for each tile between where
## it set out and the village, more for a town and less for a hamlet (Trade.pay).
const CARAVAN_BASE := 20
const CARAVAN_PER_TILE := 3
const CARAVAN_TOWN := 1.25        # a town buys a quarter more
const CARAVAN_HAMLET := 0.75      # a struggling hamlet a quarter less
const CARAVAN_WAIT := 25.0        # seconds a caravan waits at the gate for an escort before it rolls
const CARAVAN_HP := 140
const POST_MAX := 2               # Trading Posts the company can run
const POST_ESCORT_REWARD := 60    # the standing Escort bounty on each of a post's caravans, when switched on
const WAYSTATION_MAX := 2
const WAYSTATION_RANGE := 4.0     # a caravan passing this close stops in
const WAYSTATION_BONUS := 0.2     # and pays this much more at the end of the road
const WAYSTATION_MEND := 0.5      # share of its health the waystation's wheelwright puts back
const WAYSTATION_VILLAGE := 12.0  # a waystation is built within this many tiles of a village the company knows
const WRECK_SHARE := 0.5          # share of a lost caravan's trade left in the wreck
const WRECK_DAYS := 1.0           # days before the wreck is picked clean by somebody else
const MAX_HEROES_PER_GUILD := 2
const LAIR_GROWTH_DAYS := 4.0     # an uncleared lair levels up this often
const LAIR_MAX_LEVEL := 5
const START_VILLAGES := 8       # two near the castle, three a march away, the rest deep in the wilds
const START_LAIRS := 3          # on the fort's doorstep; every region beyond adds its own (see MapGen)
const MIN_LAIRS := 10           # the wilds refill up to this many lairs
const MAX_LAIRS := 22           # and neglected lairs stop founding new ones at this many

## Tax collectors. Village taxes and what heroes spend at your buildings go into each building's
## strongbox; it only reaches the war chest once a collector walks over and carries it home.
## Fort income, the crown's cut of loot and the Wagon's cut still go straight to the war chest.
const COLLECTOR := {"hp": 60, "def": 1, "speed": 2.4, "dodge": 10, "acc": 0}
const COLLECTOR_PER_BUILDINGS := 7   # one more collector for every this many buildings in town
const COLLECTORS_START := 2         # the company starts each act with this many
const COLLECTORS_MAX := 4
const COLLECTOR_HIRE_COST := 60      # a fallen collector is replaced automatically, for a fee

## Townsfolk and the town's spirit (see TownLife). All of it is show and mood: none of it touches gold, heroes or fights.
const TOWN_SPIRIT_START := 60.0       # 0..100; where a new campaign's town begins
const TOWN_SPIRIT_DRIFT := 1.5        # points a second the spirit moves toward what the news says it should be
const TOWN_THRIVING := 75.0           # at or above: banners, crowds, a busy square
const TOWN_STEADY := 45.0             # at or above: ordinary days; below it the town is uneasy
const TOWN_UNEASY := 25.0             # at or above: folk keep to the doors and guards double; below it the town is dire
const TOWN_FOLK_OUT := {"thriving": 1.0, "steady": 0.85, "uneasy": 0.5, "dire": 0.15}   # the share of folk out of doors
const TOWN_MONSTER_RADIUS := 8.0     # a monster this close to a settlement frightens it
const TOWN_FEAR_EACH := 12.0          # spirit lost for each such monster (up to two count)
const TOWN_FEAR_FLEE := 4.5           # folk this close to a monster run for their door
const TOWN_FESTIVAL := {"lair": 30.0, "elite": 40.0, "boss": 70.0, "victory": 120.0}   # seconds of bunting after a big win
const TOWN_GLOOM := {"hero": 40.0, "building": 70.0, "collector": 30.0}                 # seconds of dread after a loss
const TOWN_HOMECOMING_COOLDOWN := 25.0   # seconds between crowds turning out for returning heroes
const TOWN_HOME_RADIUS := 8.0         # heroes this near the fort are "home"
const TOWN_AWAY_RADIUS := 24.0        # heroes this far from it have "been away"
const TOWN_MAX_FOLK := 40
const COLLECTOR_HIRE_DAYS := 0.5     # and after this long
const COLLECTOR_MIN_PICKUP := 25     # not worth the walk for less than this
const COLLECTOR_CARRY := 400         # heads home once the purse holds this much
const COLLECTOR_STOP_TIME := 1.5     # seconds to empty a strongbox
const COLLECTOR_REST := 4.0          # seconds at the fort between rounds
const COLLECTOR_FLEE := 2.5          # runs for the fort when a monster comes this close (bows: once in range)
const COLLECTOR_SAFE := 6.0          # and goes back to work once none is this close
const COLLECTOR_LAIR_BERTH := 9.0   # near a known lair (this close), a strongbox has to hold
const COLLECTOR_RISK_MIN := 150     # at least this much before a collector risks the walk (unless guarded)
const COLLECTOR_DESPERATE := 300    # with less than this in the war chest they risk it anyway
const COLLECTOR_LURE := 1.5          # monsters notice a collector with a full purse from this much further away

## Undercrofts: as the town grows, the cellars under it fill with things. A new one opens each
## time the town reaches one of these sizes (built buildings, villages not counted, fort counted).
## Clear one and another digs through a few days later, as long as the town is that big.
const UNDERCROFT_AT := [6, 10, 14]
const UNDERCROFT_REOPEN_DAYS := 5
const UNDERCROFT_RAID_LEVEL := 3    # from this level its vermin raid the nearest building at night
const UNDERCROFT_FIRST_DAY := 4      # the cellars stay quiet for the first few days

# Graves, chests and elite spawns: things worth finding out in the wilds.
## Every fallen hero gets a grave where they fell, with their weapon and part of their purse in it.
## Old barrows from before the company dot the wilds too. Only Thieves rob graves.
## Slain foes get a shallow grave with a few coins in it. Graves don't last: the weather and the
## wilds take a foe's in a day and a hero's in two. Barrows have lasted this long and will go on doing so.
const GRAVE_GOLD_SHARE := 0.5      # of a fallen hero's purse that goes in the ground with them
const GRAVE_DAYS := 2.0            # days a hero's grave lasts, robbed or not
const FOE_GRAVE_DAYS := 1.0        # days a foe's grave lasts
const FOE_GRAVE_GOLD := 0.25       # of a foe's bounty that is buried with them (on top of the spoils)
const FOE_GRAVE_DULL := 0.2        # how much less a Thief thinks of a foe's grave than a hero's
const FOE_GRAVE_SHARE := 2.5       # a foe that falls this close to a fresh foe's grave goes in the same hole
const START_BARROWS := 7
const BARROW_GOLD := [50, 140]     # before the distance bonus
const BARROW_ITEM_CHANCE := 0.45
const BARROW_LOOT := [["steel", 40], ["keen", 22], ["silver", 26], ["promo", 6], ["legendary", 6]]
const BARROW_RESTLESS := 0.35      # chance something old climbs out when a barrow is disturbed
## Mood: morale has a job. A high-spirited hero fights a little better and a gloomy one a little worse
## (hit and dodge both), and a company's spirits drift its loyalty by a point a day.
const MOOD_HIGH := 80.0            # at or above: elated (they cheer and hop about)
const MOOD_LOW := 30.0             # at or below: gloomy (they slump)
const MOOD_HIT := 4.0              # hit and dodge gained when elated
const MOOD_GLOOM_HIT := 5.0        # hit and dodge lost when gloomy
const MOOD_LOYALTY := 1.0          # loyalty a day when elated, and lost when gloomy
## Friends and foes. The dead are mourned, grudges are sworn, rivals scuffle and friends toast.
const GRUDGE_HIT := 6.0            # hit against the kind of monster that killed a friend
const GRUDGE_MAX := 2              # grudges a hero keeps at once; the oldest is forgiven first
const MOURN_RANGE := 45.0          # how far a friend will walk to a grave
const MOURN_TIME := 4.0            # seconds spent at the grave
const MOURN_MORALE := 12.0         # morale back after paying respects
const MOURN_BOND := 4.0            # relation gained by mourners at the same grave
const MOURN_EXTRA_DAYS := 1.0      # a mourned grave stands this much longer
const SCUFFLE_RIVAL := -30.0       # rivals this cool toward each other come to blows over a drink
const SCUFFLE_HP := 0.08           # of max hp each loses in a scuffle
const SCUFFLE_COOLDOWN := 120.0    # seconds before a hero scuffles again
const TOAST_BOND := 4.0            # relation friends gain when they raise a cup together
const TOAST_MORALE := 5.0
const GRAVE_FRIEND := 30.0         # a Thief won't rob the grave of someone they liked this much
const ROB_NIGHT := 1.5             # Thieves prefer to do it after dark
## Treasure chests: hidden in the wilds at the start, and a few more turn up as the act goes on.
## Any hero can open one. Some are trapped; a Thief spots the trap and finds the false bottom.
const START_CHESTS := 12
const CHEST_MAX := 14              # never more than this many waiting on the map
const CHEST_DAILY := 0.35          # chance each dawn that word comes of another
const CHEST_GOLD := [30, 90]       # times the chest's level (1 to 3, further out is richer)
const CHEST_ITEM_CHANCE := 0.25    # plus CHEST_ITEM_LEVEL per level
const CHEST_ITEM_LEVEL := 0.15
const CHEST_LOOT := [["steel", 36], ["keen", 18], ["gold", 14], ["potion", 14], ["silver", 12], ["promo", 3], ["legendary", 3]]
const CHEST_TRAP := 0.25           # chance a chest is trapped
const CHEST_TRAP_HURT := 0.3       # share of max HP a sprung trap takes (it never kills)
const THIEF_CHEST_BONUS := 0.5     # extra gold a Thief finds in a chest
const TREASURES := {
	"chest": {"name": "Treasure Chest", "desc": "Somebody hid this out here and never came back for it. Any hero can open it; some are trapped."},
	"barrow": {"name": "Old Barrow", "desc": "A grave from before the company came. Thieves will dig it up. Something may not like that."},
	"grave": {"name": "Grave", "desc": "A fallen hero, buried with their weapon and some of their gold. Only a Thief would dig it up. In a couple of days the wilds will have it back."},
	"foe_grave": {"name": "Shallow Grave", "desc": "A foe of the company, buried in a hurry with whatever was in their pockets. Only a Thief would dig it up. It will be gone by tomorrow."},
	"wreck": {"name": "Caravan Wreck", "desc": "A wagon on its side and half its goods still under the canvas. The first hero to reach it keeps what they can carry. By tomorrow there will be nothing left."},
}
## Elite spawns: now and then a lair sends out one of its best. Tougher, richer, and they always
## carry something worth having. One per lair at a time, and never more than ELITE_MAX on the map.
const ELITE_FIRST_DAY := 3
const ELITE_CHANCE := 0.03         # per spawn, plus ELITE_CHANCE_LEVEL per lair level above 1
const ELITE_CHANCE_LEVEL := 0.015
const ELITE_MAX := 2
const ELITE_HP := 2.6
const ELITE_ATK := 1.45
const ELITE_DEF := 2.0
const ELITE_ACC := 8.0
const ELITE_CRIT := 5.0
const ELITE_XP := 4.0
const ELITE_GOLD := 5.0
const ELITE_LOOT := [["steel", 30], ["keen", 20], ["silver", 34], ["promo", 6], ["legendary", 10]]
## What a lair's best is called, by monster type. Unlisted types become "<name> Champion".
const ELITES := {
	"goblin": "Goblin Big-Boss", "wolf": "Greymane Alpha", "skeleton": "Bone Captain", "poacher": "Master Poacher",
	"cutthroat": "Cutthroat Ringleader", "cinder_sworn": "Cinder-sworn Herald",
}

const TERRAIN_GRASS := 0
const TERRAIN_FOREST := 1
const TERRAIN_WATER := 2
const TERRAIN_MOUNTAIN := 3
const TERRAIN_ROAD := 4           # the Tithe Road and the cart tracks off it: quick going, fords and passes included
const TERRAIN_MARSH := 5          # soft ground: slow on foot, slower on a horse
const TERRAIN_SCORCH := 6         # cinder-black earth; walks like grass
const ROAD_SPEED := 1.3           # speed on a road (fliers don't care)
const MARSH_SLOW := 0.75
const MARSH_SLOW_MOUNTED := 0.55

## The map. Each act's map is laid out by MapGen: the Fort Commons in the middle, a ring of
## regions around it and a second ring beyond, each with its own ground, its own landmark and
## its own sort of trouble. The Tithe Road runs from the kingdom's edge through the fort to the
## act's stronghold, and cart tracks tie in every village and every region's landmark.
const MAP_W := 288
const MAP_H := 216
const HOME_RADIUS := 24.0         # roughly how far the Fort Commons reach
const FAR_LAIR_GROWTH := 0.5      # a lair with nothing of the company's within RAID_RANGE grows this much slower: nothing to feed on
const HAUNT_SHARE := 0.15         # how often an idle outlaw picks the road over the hideout's doorstep
const VILLAGE_SHELTER := 0.6      # a hurt or tired hero rests at a found village when it is this much nearer than home
const LAIR_LEVEL_DIST := [65.0, 105.0]   # a lair this far from the fort starts at level 2, then 3
const LAIR_SPACING := 10.0        # lairs keep this far from each other
const RAID_RANGE := 48.0          # a lair only raids when there's something of the company's this close
const LAIR_SPREAD_CHANCE := 0.2   # each dawn, a full-grown lair the company knows about may found another nearby
const LAIR_SPREAD_DIST := [9.0, 18.0]
const LAIR_LEVEL_ACT1 := 20.0      # in the first act those distances are this much further out: the company is green
const WILDS_BOLDER_DAYS := 15     # new lairs start a level higher for every this many days of the act (up to 3)
const QUIET_DAYS := 3             # a region with no lairs for this long is quiet: its villages grow faster
const QUIET_GROWTH := 1.5
const HAUNT_RANGE := 10.0         # how far a lair's monsters will go to lurk somewhere better (outlaws by a road)

## What each kind of country is made of. water/mountain/forest are noise thresholds (lower water =
## less of it, lower mountain or forest = more of it); ground is what the open land turns into.
## "lairs" is what settles there, by weight, and "landmark" is what the region's cart track leads to.
const BIOMES := {
	"commons": {"names": ["the Fort Commons"], "water": -0.5, "mountain": 0.54, "forest": 0.33, "ground": TERRAIN_GRASS,
		"lairs": [], "landmark": ""},
	"heath": {"names": ["Bramble Heath", "Dimsby Heath", "Gorse Common", "the Long Furlong"], "water": -0.4, "mountain": 0.47, "forest": 0.24, "ground": TERRAIN_GRASS,
		"lairs": [["goblin_camp", 4], ["outlaw_hideout", 2], ["poachers_lodge", 2], ["wolf_den", 1], ["old_crypt", 1]], "landmark": "stones"},
	"wood": {"names": ["the Hedgewood", "Thornholt", "Sallow Wood", "the Old Dark"], "water": -0.46, "mountain": 0.54, "forest": -0.2, "ground": TERRAIN_GRASS,
		"lairs": [["wolf_den", 5], ["poachers_lodge", 4], ["outlaw_hideout", 1]], "landmark": "grove"},
	"downs": {"names": ["the Barrowdowns", "Tithe Downs", "Lantern Downs", "Reeve's Downs"], "water": -0.5, "mountain": 0.43, "forest": 0.42, "ground": TERRAIN_GRASS,
		"lairs": [["old_crypt", 6], ["goblin_camp", 1], ["outlaw_hideout", 1]], "landmark": "graveyard"},
	"fen": {"names": ["the Reedmarsh", "Sallow Fen", "Muckle Mire", "the Soft Ground"], "water": -0.2, "mountain": 0.62, "forest": 0.3, "ground": TERRAIN_MARSH,
		"lairs": [["outlaw_hideout", 2], ["goblin_camp", 4], ["old_crypt", 2], ["wolf_den", 1]], "landmark": "wreck"},
	"crags": {"names": ["the Blackspire Crags", "the Kharrow Foothills", "Tinker's Teeth", "the Stony Reach"], "water": -0.47, "mountain": 0.14, "forest": 0.12, "ground": TERRAIN_GRASS,
		"lairs": [["goblin_camp", 5], ["wolf_den", 3], ["outlaw_hideout", 1]], "landmark": "mine"},
	"cinder": {"names": ["the Cinder Fields", "the Smoking Furlongs", "Ashfall", "the Brown Rings"], "water": -0.7, "mountain": 0.32, "forest": 0.44, "ground": TERRAIN_SCORCH,
		"lairs": [["old_crypt", 4], ["goblin_camp", 3], ["outlaw_hideout", 1]], "landmark": "vent"},
}

## Each act's country: the regions around the fort (shuffled per map; the first four form the near
## ring), what the stronghold's own region is, and how wide a river crosses it (0 for none).
const ACT_MAPS := [
	{"biomes": ["wood", "downs", "heath", "crags", "wood", "downs", "fen", "heath", "crags"], "hold": "crags", "river": 1.6},
	{"biomes": ["fen", "heath", "fen", "wood", "fen", "heath", "downs", "wood", "fen"], "hold": "fen", "river": 2.8},
	{"biomes": ["crags", "wood", "crags", "heath", "crags", "downs", "wood", "crags", "heath"], "hold": "crags", "river": 0.0},
	{"biomes": ["cinder", "downs", "cinder", "heath", "cinder", "downs", "crags", "cinder", "wood"], "hold": "cinder", "river": 0.0},
	{"biomes": ["cinder", "crags", "cinder", "crags", "downs", "cinder", "crags", "cinder", "crags"], "hold": "cinder", "river": 0.0},
]

## Landmarks: old places out in the wilds. Each is where a cart track ends or a ruin beside the
## Tithe Road, and each draws a certain sort of tenant: lairs of the kinds in "lairs" settle beside
## it first, and move back in after they're cleared out.
const LANDMARKS := {
	"ruin": {"name": "Ruin", "names": ["the Old Tithe Station", "Reeve's Rest", "the Broken Counting House", "the Last Waystation", "Sevenpenny Tower"],
		"lairs": ["old_crypt", "outlaw_hideout"], "desc": "A waystation of the Order of the Tithe, three hundred years unroofed. The dead of the Order lie close by, and the living who'd rather not be found like the walls."},
	"graveyard": {"name": "Graveyard", "names": ["Tithe-men's Rest", "the Quiet Acre", "Sexton's Field", "the Long Sleep"],
		"lairs": ["old_crypt"], "desc": "Knights of the Order, buried facing south. Their duty was never discharged, and some of them have noticed."},
	"stones": {"name": "Standing Stones", "names": ["the Nine Creditors", "the Counting Stones", "the Leaning Sisters", "Shepherd's Tally"],
		"lairs": ["old_crypt", "goblin_camp"], "desc": "Barrow-folk stones, older than the crown. Barrows gather round them the way sheep gather round a gate."},
	"mine": {"name": "Old Mine", "names": ["Old Tinwork", "the Deep Delve", "Pennyweight Mine", "the Short Shaft"],
		"lairs": ["goblin_camp"], "desc": "Mine-workings that run down further than anyone dug them. Goblins find these the way moths find lamps."},
	"grove": {"name": "Ancient Grove", "names": ["the Listening Oak", "Mother Thorn", "the Greenhall", "Old Mossback"],
		"lairs": ["wolf_den", "poachers_lodge"], "desc": "The oldest trees in the wood. Wolves den in the roots, and poachers know it."},
	"wreck": {"name": "Sunk Barge", "names": ["the Sunk Barge", "the Drowned Ferry", "Toll-chain Post", "the Mudlark"],
		"lairs": ["outlaw_hideout", "goblin_camp"], "desc": "A tax barge that never reached Greywater. Its cargo went ashore with whoever lives in the reeds now."},
	"vent": {"name": "Cinder Vent", "names": ["the Brown Ring", "Smoker's Crack", "the Warm Stair", "Kettle Hollow"],
		"lairs": ["old_crypt", "goblin_camp"], "desc": "A crack in the ground that breathes warm air. Things near it grow bold."},
	"ford": {"name": "Ford", "names": ["Wet Boots Crossing", "the Grey Ford", "Muckle Shallows", "Stepping Stones"],
		"lairs": ["outlaw_hideout"], "desc": "Where the road wades the river. Everyone has to cross here, which is exactly what outlaws like about it."},
}

## Weapon triangle: sword beats axe, axe beats lance, lance beats sword.
## Magic has its own triangle: light beats dark, dark beats anima, anima beats light.
## Bows, staves, "fang" and "bolt" (claws, tower crossbows) sit outside both.
const WEAPON_BEATS := {"sword": "axe", "axe": "lance", "lance": "sword",
	"light": "dark", "dark": "anima", "anima": "light"}
const MAGIC := ["anima", "light", "dark"]
const MAGIC_DEF_FACTOR := 0.15    # magic mostly ignores armour (physical uses 0.5)
const TRIANGLE_DAMAGE := 0.2      # +/-20% damage
const TRIANGLE_HIT := 15          # +/-15 hit chance
## How heroes weigh the triangle when sizing up a fight. A foe holding the edge looms larger than
## one they hold the edge over looks small: losing a fight costs more than winning one pays.
const TRIANGLE_EDGE := 0.3        # a foe the hero's weapon beats counts as this much less of a threat
const TRIANGLE_DREAD := 0.3       # and one whose weapon beats theirs as this much more
const TRIANGLE_WARY := 0.35       # score off a hunt or bounty against such a foe (times the hero's risk weight)
const TRIANGLE_SHY := 2.5         # how far down a hunter's list such a foe drops
const TRIANGLE_FLEE := 0.05        # added to the hp fraction at which they run from one
const CRIT_MULT := 3.0
## Axes swing wide: a hero's ordinary axe blow also hits every other foe this close to the target,
## for this share of the hero's attack. (Cleave is the bigger version, taught at the guild.)
const AXE_SPLASH_RADIUS := 1.3
const AXE_SPLASH_MULT := 0.4
## Lances pierce: armour stops only this share of a hero's lance blow (other physical blows use 0.5).
const LANCE_ARMOUR_FACTOR := 0.25
## Swords bleed: each cut a hero lands opens a wound, up to BLEED_MAX_STACKS. Every open wound
## costs the foe this share of the hero's attack each second, armour or no armour. A fresh cut
## keeps all the wounds open for BLEED_SECONDS more.
const BLEED_ATK_SHARE := 0.05
const BLEED_MAX_STACKS := 5
const BLEED_SECONDS := 4.0
const PROMOTION_LEVEL := 10       # level a hero must reach before a promotion item works
const GRADUATION_LEVEL := 10      # trainees become a full class at this level
const TRAINEE_XP_MULT := 5        # trainees (Recruit, Journeyman, Pupil) earn xp this many times as fast
const BOW_VS_FLYING := 2.5        # bows are deadly to anything with wings
const LIGHT_VS_UNDEAD := 2.0
const FOREST_SLOW := 0.65         # speed in forest on foot (fliers ignore it)
const FOREST_SLOW_MOUNTED := 0.45 # horses hate trees
## XP from fighting: a monster's xp is paid half hit by hit (by the share of its health each hero
## takes off) and half when it dies (split by damage dealt, as before). A solo kill earns the same.
const HIT_XP_SHARE := 0.5
const KILL_XP_SHARE := 0.5
## Battle cries: a hero squaring up to a new foe shouts a line (see VoiceLines) this often,
## and at most once in this many seconds.
const BATTLE_CRY_CHANCE := 0.5
const BATTLE_CRY_COOLDOWN := 10.0
## Healers earn xp for each point of health they restore, with a small floor for a top-up.
const HEAL_XP_PER_HP := 0.4
const HEAL_XP_MIN := 2
const DANCE_XP := 6

## Hero classes. "move": foot (default), fly (ignores terrain), wade (crosses water), climb (crosses mountains).
## "role": fighter (default), healer (staff, heals instead of fighting) or dancer (refreshes other heroes).
## "temperament" names an entry of TEMPERAMENTS: what the class wants out of life.
## "promotion" applies when the hero uses a matching promotion item at PROMOTION_LEVEL or higher.
const HERO_CLASSES := {
	"myrmidon": {
		"temperament": "duelist", "name": "Myrmidon", "weapons": ["sword"], "guild": "fencing_hall", "weapon": "sword",
		"hp": 52, "atk": 9, "def": 2, "speed": 2.8, "range": 1.3, "cooldown": 0.7, "sight": 5,
		"acc": 100, "dodge": 30, "crit": 15, "cost": 220,
		"prefs": {"attack": 1.3, "explore": 0.8, "defend": 0.8, "escort": 0.9},
		"trait_bias": ["glory_hound", "show_off", "brave"],
		"promotion": {"name": "Swordmaster", "hp": 10, "atk": 3, "def": 2, "acc": 5, "dodge": 5, "crit": 10, "speed": 0.2},
	},
	"cavalier": {
		"temperament": "errant", "name": "Cavalier", "weapons": ["lance"], "guild": "cavalry_stable", "weapon": "lance", "mounted": true,
		"hp": 68, "atk": 11, "def": 4, "speed": 3.5, "range": 1.6, "cooldown": 1.1, "sight": 7,
		"acc": 92, "dodge": 12, "crit": 5, "cost": 260,
		"prefs": {"attack": 1.0, "explore": 1.3, "defend": 1.0, "escort": 1.5},
		"trait_bias": ["loyal", "brave", "curious"],
		"promotion": {"name": "Paladin", "weapons": ["lance", "sword"], "hp": 15, "atk": 3, "def": 3, "acc": 5, "dodge": 3, "crit": 2, "speed": 0.3},
	},
	"fighter": {
		"temperament": "sellsword", "name": "Fighter", "weapons": ["axe"], "guild": "fighters_guild", "weapon": "axe",
		"hp": 88, "atk": 14, "def": 3, "speed": 2.2, "range": 1.3, "cooldown": 1.3, "sight": 5,
		"acc": 85, "dodge": 5, "crit": 6, "cost": 200,
		"prefs": {"attack": 1.3, "explore": 0.6, "defend": 1.2, "escort": 0.9},
		"trait_bias": ["greedy", "drunkard", "brave"],
		"promotion": {"name": "Warrior", "weapons": ["axe", "bow"], "hp": 20, "atk": 5, "def": 2, "acc": 10, "dodge": 0, "crit": 5, "speed": 0.0},
	},
	"knight": {
		"temperament": "warden", "name": "Knight", "weapons": ["lance"], "guild": "barracks", "weapon": "lance",
		"hp": 95, "atk": 11, "def": 9, "speed": 1.6, "range": 1.5, "cooldown": 1.3, "sight": 4,
		"acc": 85, "dodge": 0, "crit": 2, "cost": 240,
		"prefs": {"attack": 0.9, "explore": 0.3, "defend": 1.8, "escort": 1.1},
		"trait_bias": ["loyal", "brave", "lazy"],
		"promotion": {"name": "General", "weapons": ["lance", "axe"], "hp": 20, "atk": 3, "def": 5, "acc": 5, "dodge": 0, "crit": 2, "speed": 0.2},
	},
	"archer": {
		"temperament": "marksman", "name": "Archer", "weapons": ["bow"], "guild": "archery_range", "weapon": "bow",
		"hp": 48, "atk": 9, "def": 2, "speed": 2.5, "range": 4.5, "cooldown": 1.2, "sight": 7,
		"acc": 95, "dodge": 10, "crit": 4, "cost": 220,
		"prefs": {"attack": 1.2, "explore": 0.8, "defend": 1.3, "escort": 1.0},
		"trait_bias": ["coward", "curious", "show_off"],
		"promotion": {"name": "Sniper", "hp": 10, "atk": 3, "def": 2, "acc": 10, "dodge": 3, "crit": 10, "range": 1.0},
	},
	"mage": {
		"temperament": "scholar", "name": "Mage", "weapons": ["anima"], "guild": "kindlers_hearth", "weapon": "anima",
		"hp": 42, "atk": 12, "def": 1, "speed": 2.3, "range": 3.5, "cooldown": 1.4, "sight": 6,
		"acc": 90, "dodge": 8, "crit": 3, "cost": 260,
		"prefs": {"attack": 1.3, "explore": 0.7, "defend": 1.0, "escort": 0.8},
		"trait_bias": ["curious", "show_off", "coward"],
		"promotion": {"name": "Sage", "weapons": ["anima", "staff"], "hp": 10, "atk": 4, "def": 2, "acc": 5, "dodge": 3, "crit": 5},
	},
	"monk": {
		"temperament": "zealot", "name": "Monk", "weapons": ["light"], "guild": "lamp_chapel", "weapon": "light",
		"hp": 46, "atk": 10, "def": 2, "speed": 2.4, "range": 3.0, "cooldown": 1.2, "sight": 5,
		"acc": 95, "dodge": 10, "crit": 2, "cost": 240,
		"prefs": {"attack": 1.2, "explore": 0.6, "defend": 1.2, "escort": 0.9},
		"trait_bias": ["loyal", "brave", "lazy"],
		"promotion": {"name": "Lightbringer", "weapons": ["light", "staff"], "hp": 12, "atk": 3, "def": 2, "acc": 5, "dodge": 3, "crit": 3},
	},
	"shaman": {
		"temperament": "nightstalker", "name": "Shaman", "weapons": ["dark"], "guild": "hollow_grove", "weapon": "dark",
		"hp": 48, "atk": 15, "def": 2, "speed": 2.0, "range": 3.0, "cooldown": 1.8, "sight": 5,
		"acc": 80, "dodge": 3, "crit": 6, "cost": 250,
		"prefs": {"attack": 1.4, "explore": 0.5, "defend": 0.9, "escort": 0.7},
		"trait_bias": ["greedy", "glory_hound", "lazy"],
		"promotion": {"name": "Druid", "weapons": ["dark", "staff"], "hp": 12, "atk": 5, "def": 2, "acc": 8, "dodge": 2, "crit": 4},
	},
	"cleric": {
		"temperament": "mercy", "name": "Cleric", "weapons": ["staff"], "guild": "temple", "weapon": "staff", "role": "healer",
		"hp": 40, "atk": 0, "def": 1, "speed": 2.4, "range": 3.0, "cooldown": 2.0, "sight": 5, "heal": 22,
		"acc": 0, "dodge": 15, "crit": 0, "cost": 230,
		"prefs": {"attack": 0.9, "explore": 0.3, "defend": 1.3, "escort": 1.0},
		"trait_bias": ["loyal", "coward", "curious"],
		"promotion": {"name": "Bishop", "weapons": ["staff", "light"], "hp": 12, "atk": 8, "def": 2, "acc": 90, "dodge": 5, "heal": 12, "weapon": "light"},
	},
	"troubadour": {
		"temperament": "errant", "name": "Troubadour", "weapons": ["staff"], "guild": "temple", "weapon": "staff", "role": "healer", "mounted": true,
		"hp": 44, "atk": 0, "def": 2, "speed": 3.3, "range": 3.0, "cooldown": 2.2, "sight": 6, "heal": 18,
		"acc": 0, "dodge": 18, "crit": 0, "cost": 260,
		"prefs": {"attack": 0.9, "explore": 0.6, "defend": 1.1, "escort": 1.4},
		"trait_bias": ["curious", "loyal", "show_off"],
		"promotion": {"name": "Valkyrie", "weapons": ["staff", "anima"], "hp": 14, "atk": 9, "def": 3, "acc": 90, "dodge": 5, "heal": 10, "speed": 0.2, "weapon": "anima"},
	},
	"thief": {
		"temperament": "scoundrel", "name": "Thief", "weapons": ["sword"], "guild": "thieves_den", "weapon": "sword",
		"hp": 44, "atk": 7, "def": 1, "speed": 3.2, "range": 1.2, "cooldown": 0.6, "sight": 8,
		"acc": 95, "dodge": 35, "crit": 8, "cost": 180,
		"prefs": {"attack": 0.9, "explore": 1.6, "defend": 0.5, "escort": 0.7},
		"trait_bias": ["greedy", "curious", "coward"],
		"promotion": {"name": "Assassin", "hp": 10, "atk": 4, "def": 1, "acc": 5, "dodge": 5, "crit": 15},
	},
	"pegasus_knight": {
		"temperament": "errant", "name": "Pegasus Knight", "weapons": ["lance"], "guild": "aerie", "weapon": "lance", "move": "fly", "flying": true,
		"hp": 50, "atk": 9, "def": 2, "speed": 3.6, "range": 1.5, "cooldown": 1.0, "sight": 8,
		"acc": 92, "dodge": 28, "crit": 4, "cost": 300,
		"prefs": {"attack": 0.9, "explore": 1.6, "defend": 1.0, "escort": 1.3},
		"trait_bias": ["loyal", "curious", "show_off"],
		"promotion": {"name": "Sky Knight", "weapons": ["lance", "sword"], "hp": 12, "atk": 3, "def": 2, "acc": 5, "dodge": 5, "crit": 3, "speed": 0.3},
	},
	"wyvern_rider": {
		"temperament": "duelist", "name": "Wyvern Rider", "weapons": ["lance"], "guild": "wyvern_roost", "weapon": "lance", "move": "fly", "flying": true,
		"hp": 78, "atk": 13, "def": 7, "speed": 3.0, "range": 1.6, "cooldown": 1.3, "sight": 7,
		"acc": 85, "dodge": 5, "crit": 4, "cost": 340,
		"prefs": {"attack": 1.3, "explore": 1.0, "defend": 1.0, "escort": 1.0},
		"trait_bias": ["brave", "glory_hound", "greedy"],
		"promotion": {"name": "Dragoon", "weapons": ["lance", "axe"], "hp": 18, "atk": 4, "def": 4, "acc": 5, "dodge": 2, "crit": 4, "speed": 0.2},
	},
	"pirate": {
		"temperament": "buccaneer", "name": "Pirate", "weapons": ["axe"], "guild": "pirate_wreck", "weapon": "axe", "move": "wade",
		"hp": 84, "atk": 13, "def": 3, "speed": 2.4, "range": 1.3, "cooldown": 1.2, "sight": 5,
		"acc": 82, "dodge": 10, "crit": 8, "cost": 190,
		"prefs": {"attack": 1.2, "explore": 1.0, "defend": 0.7, "escort": 1.0},
		"trait_bias": ["greedy", "drunkard", "show_off"],
		"promotion": {"name": "Berserker", "hp": 16, "atk": 5, "def": 2, "acc": 5, "dodge": 3, "crit": 15},
	},
	"brigand": {
		"temperament": "brute", "name": "Brigand", "weapons": ["axe"], "guild": "mercenary_camp", "weapon": "axe", "move": "climb",
		"hp": 92, "atk": 15, "def": 2, "speed": 2.3, "range": 1.3, "cooldown": 1.4, "sight": 5,
		"acc": 78, "dodge": 4, "crit": 5, "cost": 180,
		"prefs": {"attack": 1.4, "explore": 0.8, "defend": 0.6, "escort": 0.6},
		"trait_bias": ["greedy", "drunkard", "glory_hound"],
		"promotion": {"name": "Marauder", "hp": 18, "atk": 6, "def": 3, "acc": 8, "dodge": 2, "crit": 6},
	},
	"dancer": {
		"temperament": "performer", "name": "Dancer", "weapons": [], "guild": "tavern", "weapon": "none", "role": "dancer",
		"hp": 38, "atk": 0, "def": 1, "speed": 2.8, "range": 2.0, "cooldown": 1.0, "sight": 6,
		"acc": 0, "dodge": 35, "crit": 0, "cost": 200,
		"prefs": {"attack": 0.6, "explore": 0.5, "defend": 1.0, "escort": 1.0},
		"trait_bias": ["show_off", "loyal", "drunkard"],
	},
	"recruit": {
		"temperament": "warden", "name": "Recruit", "weapons": ["lance"], "guild": "training_yard", "weapon": "lance", "trainee": "knight",
		"hp": 40, "atk": 6, "def": 3, "speed": 2.3, "range": 1.4, "cooldown": 1.1, "sight": 5,
		"acc": 85, "dodge": 10, "crit": 1, "cost": 90,
		"prefs": {"attack": 1.0, "explore": 0.9, "defend": 1.2, "escort": 1.0},
		"trait_bias": ["loyal", "brave", "curious"],
	},
	"journeyman": {
		"temperament": "sellsword", "name": "Journeyman", "weapons": ["axe"], "guild": "training_yard", "weapon": "axe", "trainee": "fighter",
		"hp": 48, "atk": 7, "def": 1, "speed": 2.2, "range": 1.3, "cooldown": 1.2, "sight": 5,
		"acc": 78, "dodge": 6, "crit": 3, "cost": 80,
		"prefs": {"attack": 1.1, "explore": 0.8, "defend": 1.0, "escort": 1.0},
		"trait_bias": ["greedy", "brave", "drunkard"],
	},
	"pupil": {
		"temperament": "scholar", "name": "Pupil", "weapons": ["anima"], "guild": "training_yard", "weapon": "anima", "trainee": "mage",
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
## 0 uses means the weapon never wears out: Iron is plain, and lasts for ever.
const WEAPON_TIERS := {
	"iron": ["Iron", 0, 0, 0, 50, 1, 0],
	"steel": ["Steel", 3, -5, 0, 160, 1, 30],
	"silver": ["Silver", 6, 0, 0, 450, 5, 20],
	"keen": ["Keen", 2, 5, 25, 380, 3, 20],
}
const LEGENDARY_USES := 40
const REPAIR_SHARE := 0.5     # mending a weapon from broken-down to new costs this share of its price
const REPAIR_BELOW := 0.5     # a hero goes to the Blacksmith once their weapon is under this share of its uses
const REPAIR_TIME := 4.0      # seconds a hero spends at the anvil
const WORN_USES := 8          # a weapon with fewer uses left than this is "nearly worn out"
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
## Gold to mend `missing` uses of a weapon: a share of its price, in proportion to the wear.
static func repair_cost(item: String, missing: int) -> int:
	var d: Dictionary = WEAPONS.get(item, {})
	var uses: int = d.get("uses", 0)
	if uses <= 0 or missing <= 0:
		return 0
	return maxi(1, int(ceil(float(d["value"]) * REPAIR_SHARE * float(missing) / float(uses))))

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
const MAX_BAG := 8                # items a hero can carry besides their equipped weapon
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
	"crown_seal": {"name": "Crown Seal", "desc": "A seal from the High Kingdom itself, the rarest in the march. Promotes anyone eligible.", "classes": []},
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
	"skeleton": {"name": "Bone Spearman", "weapon": "lance", "undead": true, "hp": 40, "atk": 8, "def": 3, "speed": 1.8, "range": 1.5, "cooldown": 1.2,
		"acc": 75, "dodge": 5, "crit": 0, "xp": 14, "gold": 10},
	"poacher": {"name": "Poacher", "weapon": "bow", "hp": 28, "atk": 7, "def": 1, "speed": 2.2, "range": 4.0, "cooldown": 1.4,
		"acc": 80, "dodge": 8, "crit": 3, "xp": 13, "gold": 16},
	"cutthroat": {"name": "Cutthroat", "weapon": "sword", "hp": 32, "atk": 8, "def": 1, "speed": 2.4, "range": 1.2, "cooldown": 0.8,
		"acc": 85, "dodge": 20, "crit": 8, "xp": 12, "gold": 18},
	"raider": {"name": "Blackspire Raider", "weapon": "axe", "hp": 36, "atk": 8, "def": 2, "speed": 2.2, "range": 1.2, "cooldown": 1.0,
		"acc": 80, "dodge": 10, "crit": 5, "xp": 18, "gold": 22},
	"warlord": {"name": "Varga Blackspire", "weapon": "lance", "hp": 520, "atk": 17, "def": 7, "speed": 2.1, "range": 1.6, "cooldown": 1.2,
		"acc": 92, "dodge": 12, "crit": 6, "xp": 500, "gold": 800, "boss": true},
	# The later acts of the campaign (see ACTS).
	"marsh_raider": {"name": "Reedmarsh Raider", "weapon": "axe", "hp": 36, "atk": 8, "def": 2, "speed": 2.3, "range": 1.2, "cooldown": 1.0,
		"acc": 80, "dodge": 12, "crit": 5, "xp": 20, "gold": 24},
	"raider_captain": {"name": "Sable Merrow", "weapon": "sword", "hp": 620, "atk": 18, "def": 7, "speed": 2.3, "range": 1.4, "cooldown": 1.0,
		"acc": 92, "dodge": 12, "crit": 5, "xp": 650, "gold": 900, "boss": true},
	"kharrow_pike": {"name": "Kharrow Pikeman", "weapon": "lance", "hp": 46, "atk": 10, "def": 4, "speed": 2.0, "range": 1.5, "cooldown": 1.1,
		"acc": 82, "dodge": 6, "crit": 3, "xp": 24, "gold": 26},
	"warmarshal": {"name": "Warmarshal Hrodna Kell", "weapon": "axe", "hp": 820, "atk": 22, "def": 9, "speed": 2.0, "range": 1.6, "cooldown": 1.2,
		"acc": 92, "dodge": 8, "crit": 6, "xp": 800, "gold": 1000, "boss": true},
	"cinder_sworn": {"name": "Cinder-sworn", "weapon": "dark", "hp": 50, "atk": 11, "def": 4, "speed": 2.0, "range": 2.6, "cooldown": 1.3,
		"acc": 85, "dodge": 8, "crit": 4, "xp": 28, "gold": 30},
	"steward": {"name": "Lord-Steward Corvane Dell", "weapon": "dark", "hp": 1100, "atk": 28, "def": 8, "speed": 2.0, "range": 3.0, "cooldown": 1.4,
		"acc": 95, "dodge": 10, "crit": 6, "xp": 900, "gold": 1200, "boss": true},
	# Undercroft vermin: they come up inside the town.
	"cellar_rat": {"name": "Cellar Rat", "weapon": "fang", "hp": 18, "atk": 5, "def": 0, "speed": 2.9, "range": 1.0, "cooldown": 0.8,
		"acc": 75, "dodge": 15, "crit": 3, "xp": 6, "gold": 4},
	"sump_lurker": {"name": "Sump Lurker", "weapon": "fang", "hp": 46, "atk": 9, "def": 2, "speed": 1.9, "range": 1.2, "cooldown": 1.2,
		"acc": 80, "dodge": 4, "crit": 4, "xp": 16, "gold": 12},
	"dragon": {"name": "Morvaunt, the Hoard-Mother", "weapon": "fang", "hp": 3500, "atk": 38, "def": 14, "speed": 1.8, "range": 2.2, "cooldown": 1.6,
		"acc": 92, "dodge": 4, "crit": 4, "xp": 2000, "gold": 0, "boss": true},
}

const LAIRS := {
	"goblin_camp": {"name": "Goblin Camp", "monster": "goblin", "hp": 220, "def": 2, "spawn_every": 14.0},
	"wolf_den": {"name": "Wolf Den", "monster": "wolf", "hp": 180, "def": 1, "spawn_every": 11.0},
	"old_crypt": {"name": "Old Crypt", "monster": "skeleton", "hp": 260, "def": 3, "spawn_every": 16.0},
	"outlaw_hideout": {"name": "Outlaw Hideout", "monster": "cutthroat", "hp": 200, "def": 2, "spawn_every": 13.0, "haunt": "road"},
	"poachers_lodge": {"name": "Poachers' Lodge", "monster": "poacher", "hp": 190, "def": 2, "spawn_every": 14.0},
	# Opens under the town as it grows (see UNDERCROFT_AT). "town" lairs never count toward MIN_LAIRS,
	# raid the nearest building rather than a village, and from level "big_from" sometimes send up a "big" one.
	"undercroft": {"name": "Undercroft", "monster": "cellar_rat", "big": "sump_lurker", "big_from": 3, "big_chance": 0.3,
		"hp": 240, "def": 2, "spawn_every": 16.0, "growth_days": 5.0, "town": true, "max_monsters": 2, "spoils": 50},
	# Side-mission lairs (see SIDE_MISSIONS): placed by Missions, never picked at random. "look" borrows a model.
	"supply_depot": {"name": "Raiders' Supply Depot", "monster": "raider", "hp": 300, "def": 3, "spawn_every": 18.0, "mission": true,
		"max_monsters": 3, "spoils": 80, "look": "outlaw_hideout"},
	"deserters_camp": {"name": "Kharrow Deserters' Camp", "monster": "kharrow_pike", "hp": 360, "def": 3, "spawn_every": 18.0, "mission": true,
		"max_monsters": 3, "spoils": 80, "look": "goblin_camp"},
	# Each act's goal. Never picked at random: World places them, far from the castle.
	"blackspire_hold": {"name": "Blackspire Hold", "monster": "raider", "hp": 700, "def": 6, "spawn_every": 12.0, "boss": true, "growth_days": 6.0},
	"reedmarsh_camp": {"name": "Reedmarsh Camp", "monster": "marsh_raider", "hp": 760, "def": 6, "spawn_every": 12.0, "boss": true, "growth_days": 6.0},
	"kharrow_camp": {"name": "Kharrow War Camp", "monster": "kharrow_pike", "hp": 860, "def": 7, "spawn_every": 11.0, "boss": true, "growth_days": 6.0},
	"cinder_vault": {"name": "Cinder Vault", "monster": "cinder_sworn", "hp": 620, "def": 6, "spawn_every": 13.0, "mark": true, "growth_days": 7.0},
	"hoard_gate": {"name": "Hoard Gate", "monster": "cinder_sworn", "hp": 950, "def": 8, "spawn_every": 11.0, "boss": true, "growth_days": 6.0},
}

## Lairs close to the castle at the start come from this gentler list: no outlaws on the doorstep
## while the first recruits are still learning which end of the axe to hold.
const STARTER_LAIRS := ["goblin_camp", "wolf_den", "old_crypt", "poachers_lodge"]

## Lair types that can appear anywhere (everything except the acts' strongholds and vaults, and side-mission lairs).
static func common_lairs() -> Array:
	return LAIRS.keys().filter(func(k): return not LAIRS[k].get("boss", false) and not LAIRS[k].get("mark", false) and not LAIRS[k].get("town", false) and not LAIRS[k].get("mission", false))

## The first level: a warlord holds a fortress at the far side of the map. Slay the warlord to win.
## From WARBAND_START_DAY the hold sends a warband against the nearest settlement every few nights.
const BOSS_LAIR := "blackspire_hold"
const BOSS := "warlord"
const BOSS_MIN_DIST := 78.0       # tiles from the castle
const VAULT_DIST := [45.0, 78.0]   # the vaults of the marks act stand this far from the fort: three treks, none of them the whole map
const BOSS_LEASH := 7.0           # the warlord never strays further than this from the hold
const BOSS_AGGRO := 6.0
const BOSS_MIN_LEVEL := 4         # heroes below this level won't take a bounty on the warlord or the hold
const BOSS_DREAD := 2.0           # heroes rate the warlord and the hold this many times more dangerous than their numbers
const BOSS_REGEN := 0.015         # share of max HP per second out of a fight, while the hold stands
const BOSS_LEVEL_UP := 0.12       # warlord stats per hold level
const BOSS_PARTY := 0.5           # each hero already on a warlord bounty makes the next one this much braver
const BOSS_MUSTER := 3            # heroes on a warlord bounty gather this many at a muster point before they charge
const BOSS_MUSTER_DIST := 6.0     # tiles beyond the warlord's reach where they gather
const WARBAND_START_DAY := 10
const WARBAND_EVERY := 4          # days between warbands
const WARBAND_BASE := 2           # raiders in the first warband
const WARBAND_GROWTH_DAYS := 6    # one more raider for every this many days after the first
const WARBAND_MAX := 6
const WARBAND_MIN_MARCH := 30.0  # a warband mustering at the hold passes over settlements closer than this, if there are others
const WARBAND_LEVEL_EVERY := 3    # warband raiders gain a level every this many warbands (up to 3)

## The campaign, "The Debt of the First Crown": five acts, one map each. Win an act and the
## company marches on to the next map with its best heroes, the Captain and the war chest.
##   goal "boss": slay the act's boss, who holds a stronghold far from the fort.
##   goal "marks": raze every Cinder Vault to recover the Sovereign Marks hidden in them.
##   rule "lances": the Gilded Lances poach Attack bounties nobody has taken for a few days.
##   outlawed: the High Kingdom pays nothing, so the fort earns no income; only villages pay.
##   interest: Morvaunt calls in her debt; part of the war chest turns to cinders every few days.
##   joins: story heroes who sign on for free when the act begins.
##   dragon: when the boss falls, Morvaunt wakes at the gate, and the campaign ends with her.
const ACTS := [
	{"title": "Blackspire Hold", "place": "the Bramble Marches", "goal": "boss", "boss": "warlord", "boss_lair": "blackspire_hold",
		"boss_role": "Warlord of Blackspire Hold", "bane": "the Warlord's Bane", "warbands": true,
		"intro": "The High Kingdom has hired the Broken Bell Company to hold the Bramble Marches. The pay is the march's taxes, the fort is borrowed, and a warlord called Varga Blackspire has made the far edge of the map his own. Old Hask Tinwright, who founded the company and now runs its stores, says the job is simple: grow the company, then put a price on Varga's head. He has said this about every job, including the ones that went badly.",
		"outro": "In the ruins of Blackspire Hold the heroes find a strongbox of brand-new High Kingdom coin and a pay letter for Varga, with no name on it. Someone broke the wax seal off before he could read it. Old Hask turns the coins over in his hands for a long time, then packs them up. \"Fresh from the mint,\" he says. \"Somebody at court is paying for our trouble. Let's go and find out who.\""},
	{"title": "The Paymaster's Ledger", "place": "Greywater", "goal": "boss", "boss": "raider_captain", "boss_lair": "reedmarsh_camp",
		"boss_role": "Captain of the Reedmarsh raiders", "bane": "the Ledger-Breaker", "warbands": true, "rule": "lances",
		"intro": "The coin leads to Greywater, a river town where the Gilded Lances have been hired to keep order. Their captain, Ysolde Marr, was Hask's squire long ago and the Captain's friend for years after. She greets the company warmly and then bids for every contract on the river. Meanwhile raiders from Reedmarsh Camp keep hitting the villages, always on the days the Lances are somewhere else.\n\nThe Gilded Lances poach any Attack bounty that no hero has taken within {poach_days} days. They clear the target and keep the reward.",
		"outro": "Sable Merrow dies laughing, which nobody enjoys. That night Hask works through Greywater's tax ledgers by candlelight and finds it: payments from the Lord-Steward's own office, to Varga, to Merrow, to every raider on the river. Before dawn a masked knife finds Hask. He lives long enough to press his battered tin crown into the Captain's hands. \"Don't sell it,\" he says. \"Whatever they offer.\" The Chronicler records that Old Hask Tinwright died owed eleven gold by half the company, and forgave all of it."},
	{"title": "The Crown Defaults", "place": "the Kharrow Road", "goal": "boss", "boss": "warmarshal", "boss_lair": "kharrow_camp",
		"boss_role": "Warmarshal of Kharrow", "bane": "the Thane's Bane", "warbands": true, "outlawed": true,
		"joins": [{"key": "elowen", "class": "cleric", "name": "Princess Elowen", "level": 5}],
		"intro": "The High King is dead. Lord-Steward Corvane Dell has made himself regent, declared the Broken Bell Company outlaws for Hask's \"embezzlement\", and stopped paying the contract. The same week, the mountain realm of Kharrow invades, its army led by Warmarshal Hrodna Kell. Then Princess Elowen, the late king's youngest daughter, reaches the fort with two guards and a cleric's staff, and asks for help.\n\nThe company is outlawed: the fort earns nothing, and only the villages you find and keep will fill the war chest. Ysolde Marr has been ordered to hunt the Captain. Keep every village standing and she may think twice about it.",
		"outro": "Hrodna Kell yields her axe and, with it, a prisoner: Thane Brask of Kharrow, barely twenty, who swears the High Kingdom murdered his father. He has letters to prove it, every one sealed by the Steward. \"He made you a war,\" Elowen tells him, \"and he made us one too.\" Brask goes very quiet. In the distance, for the first time, the ground begins to smoke."},
	{"title": "Interest Comes Due", "place": "the Cinder Fields", "goal": "marks", "vault": "cinder_vault", "vaults": 3, "outlawed": true,
		"interest": 0.15, "joins": [{"key": "ysolde", "class": "cavalier", "name": "Ysolde Marr", "level": 10, "promoted": true, "needs": "ysolde"}],
		"intro": "Brask's letters tell the rest. Corvane started both wars to spill enough blood on the Marches to wake Morvaunt, the dragon who lent the first king her gold. The kingdom has not paid her tithe in three hundred years, and Corvane means to be her steward when she collects. He has sunk three of the seven Sovereign Marks, the coins that seal her contract, in Cinder Vaults across these fields.\n\nThe debt is being called in: every few days part of the war chest turns to cinders. Raze each Cinder Vault to recover its Mark. Every Mark recovered slows the interest.",
		"outro": "With three Marks in hand, the Captain finally cuts open Hask's tin crown. Inside is the seventh Mark. Hask was never a deserter; he stole it to stop exactly this. And in the royal vault Elowen finds the original contract, signed by the first king. He was a mercenary captain with no royal blood at all. \"So the crown was always a job title,\" says the Captain. Elowen laughs for the first time in weeks. \"Then let's go and do the job.\""},
	{"title": "Settling Accounts", "place": "the Hoard beneath the Marches", "goal": "boss", "boss": "steward", "boss_lair": "hoard_gate",
		"boss_role": "Regent of the High Kingdom", "bane": "the Regent's Bane", "warbands": true, "outlawed": true, "interest": 0.06, "dragon": "dragon",
		"intro": "The road ends at the Hoard Gate, deep beneath the Marches. Corvane Dell holds it with the Cinder-sworn and the three Marks he has left, and he is already wearing the crown. Behind the gate something enormous is breathing in its sleep.\n\nSlay the Steward. Then the Hoard-Mother will wake, and the company will have to settle her account: slay her, pay her, or, if Princess Elowen still stands with you, hire her.",
		"outro": ""},
]
const VETERANS := 4               # heroes who march on with the Captain to the next act (story heroes come too)
## The Veterans' Roll: heroes left behind at the end of an act wait here, and can be rehired in a later act.
const ROLL_MAX := 12              # past this, the lowest-level hero on the Roll leaves for good
const ROLL_FEE_PER_LEVEL := 50    # rehiring costs this much gold per level
const ROLL_FEE_PROMOTED := 150    # and this much more for a promoted hero
const MARCH_LOYALTY := 10.0       # loyalty gained by heroes the Captain picks to march on
const REHIRE_LOYALTY := 50.0      # a rehired hero's loyalty: they noticed being left behind
const LEFT_BEHIND_COOL := 5.0     # a friend left behind cools this much toward each friend who marched
const LANCES_POACH_DAYS := 3      # an Attack bounty nobody has taken for this many days goes to the Gilded Lances
const LANCES_POACH_CHANCE := 0.5  # each morning, once it's that old
const INTEREST_EVERY := 2         # days between Morvaunt's interest payments
const INTEREST_FLOOR := 500       # the dragon leaves the company this much to live on
const INTEREST_PER_MARK := 0.04   # each recovered Mark lowers the rate by this much
const DEBT_PAY := 4000            # gold to pay Morvaunt's debt and let her sleep
const DEBT_HIRE := 7000           # gold to hire her into the company (needs Princess Elowen alive)
const ACT_START_GOLD := 1500      # the war chest never starts an act with less than this

## How the campaign ends, once the Steward has fallen and Morvaunt is awake.
const ENDINGS := {
	"slay": {"title": "The Dragon Slain",
		"text": "Morvaunt falls, and her hoard crumbles to cinders with her. The Marches are free, and poorer than anyone expected. The Chronicler calls it the greatest victory in history and starts writing the ballad before the smoke clears. Princess Elowen is crowned in a hall with a draught, and the Broken Bell Company is paid, in full, in promises."},
	"pay": {"title": "The Debt Paid",
		"text": "The Captain empties the war chest onto the hoard, coin by coin, and sets the seven Marks on top. Morvaunt counts every piece, twice. Then she signs a new contract in a hand like a furnace door, and goes back to sleep. The tithe will be paid every year from now on, and the Broken Bell Company stands guarantor. The heroes agree this is the first job that ever paid in the other direction."},
	"hire": {"title": "The Dragon Hired",
		"text": "\"You want to hire me,\" says Morvaunt, \"with my own gold.\" The Captain points out that it's been in circulation for three hundred years and is now technically the kingdom's. Elowen tears up the old contract and lays down the company's standard terms: board, a share of the spoils, and no eating the recruits. Morvaunt signs. Elowen gives up the crown, the realm is governed by charter, and the Broken Bell Company becomes the most expensive mercenary outfit in history. Nobody ever raids the Marches again."},
}
const CAMPAIGN_EPILOGUE := "Three hundred years later, the Company Chronicle sits on a library shelf. Its title has been changed to The Captain Who Slew the Dragon, whatever actually happened."

## Side missions: optional jobs that come up as an act goes on (see Missions). Each act has its own,
## in the order they are offered. The Captain does them the usual way, with bounties, or not at all.
##   kind "find": a spot in the fog; done when the company has explored it.
##   kind "slay": a named monster ("monster", "name", "hp" and "atk" multipliers) with "guards" beside it.
##   kind "raze": a lair, either a new one ("lair") or, with "existing", one already on the map.
##   kind "defend": a village; a raid ("raid") marches on it "after" days. Done when the raiders are dead.
##   kind "escort": an Escort caravan must reach a village.
##   kind "kills": "need" monsters slain by anyone.
##   kind "villages": "need" villages found and standing.   kind "town": "need" buildings in town.
##   from_day: the first day it can be offered.   days: how long the company has (0 for no limit).
##   needs: {"visited": villages found} and/or {"hero": a story hero who must be with the company}.
##   on_fail: "leaves" (the target goes), "lances" (the Gilded Lances clear it) or nothing (it stays).
##   reward / penalty: gold; loyalty, morale and potions for every hero; prosperity for the village;
##     delay_warband and delay_interest in days; story sets a campaign flag (World.story).
## Text may use {village}, {target}, {days} ("3 days"), {need}, {delay} and {discount}.
const MISSION_MAX_ACTIVE := 3     # side missions open at once; a new one waits for room
const MISSION_LEAD_SPOILS := 3.0  # a named mission monster is worth this many times its kind in gold and experience
const CHARTER_DISCOUNT := 500     # Elowen's charter takes this much off the price of hiring Morvaunt
const YSOLDE_LETTER_VILLAGES := 1 # with the letter delivered, Ysolde forgives this many lost villages
const SIDE_MISSIONS := [
	# Act I: Blackspire Hold
	[
		{"key": "hask_stores", "title": "The Missing Stores", "giver": "Old Hask Tinwright", "kind": "find", "from_day": 2, "days": 0, "dist": [18.0, 26.0],
			"goal": "Find the lost stores wagon", "how": "Post an Explore bounty on the marker, and a hero will go and look.",
			"offer": "Captain. We are one wagon short. I have counted three times. It is the one with the good boots in it, and the drovers say they left it by the road when a wheel went. I have marked the place as near as they could tell me. Nobody out here steals boots. Wolves don't wear them. Send someone to look before the rain gets in.\n\nHask",
			"win": "The stores wagon was in a ditch with a wheel off and its load untouched. Hask counted the boots and found them all there. He was seen to smile.",
			"reward": {"gold": 150, "potions": 1}},
		{"key": "toll_keeper", "title": "A Toll on the Bramble Road", "giver": "The elders of {village}", "kind": "slay", "from_day": 4, "days": 7, "needs": {"visited": 1},
			"monster": "cutthroat", "name": "Tolliver Pinch, Toll-Keeper", "level": 1, "hp": 4.0, "atk": 1.3, "guards": 2, "dist": [4.0, 7.0], "on_fail": "leaves",
			"goal": "Slay Tolliver Pinch near {village}", "how": "Post an Attack bounty on him. In {days} he packs up and leaves with the takings.",
			"offer": "To the Captain at the fort. A man named Tolliver Pinch has put a gate across our road and takes two coppers from every cart. He keeps a ledger and has two big fellows with him. He says the ledger makes it lawful. We are farmers and cannot shift him, and market day is close. We hear your company does this kind of work. We can pay a little.\n\nThe elders of {village}",
			"win": "Tolliver Pinch's gate has been broken up for firewood. By his own ledger he overcharged every cart on the road. {village} sent its thanks and a share of the money back.",
			"lose": "Tolliver Pinch has taken down his gate and gone, with a month of {village}'s takings in his saddlebags. The elders no longer wave at the company's tax collectors.",
			"reward": {"gold": 200, "prosperity": 0.2}, "penalty": {"prosperity": -0.2}},
		{"key": "vargas_larder", "title": "Varga's Larder", "giver": "Old Hask Tinwright", "kind": "raze", "from_day": 7, "days": 8, "lair": "supply_depot", "where": "road",
			"goal": "Raze the Raiders' Supply Depot", "how": "Post an Attack bounty on the depot. In {days} its stores go up the road to the hold.",
			"offer": "Captain. I have been watching the smoke over Blackspire and doing sums. That many raiders eat a wagonload a day, and nothing grows up there. The scouts found where it comes from: a depot on the hold road, with barrels stacked to the eaves. Burn it and his next warband marches late and hungry. Don't let the lads drink what's in the barrels.\n\nHask",
			"win": "The supply depot burned through a day and a night. Under the barrels the heroes found sacks of new-minted coin, and Hask turned one over for a long while. Varga's next warband will be {delay} days late.",
			"lose": "The depot's stores have gone up the road to Blackspire Hold. Varga's raiders will march fed. Hask has stopped doing his sums aloud.",
			"reward": {"gold": 250, "delay_warband": 4}},
	],
	# Act II: The Paymaster's Ledger
	[
		{"key": "ysolde_wager", "title": "Ysolde's Wager", "giver": "Ysolde Marr", "kind": "raze", "from_day": 2, "days": 5, "existing": true, "on_fail": "lances",
			"goal": "Clear the {target} before the Gilded Lances", "how": "Post an Attack bounty on it. The Lances ride for it in {days}.",
			"offer": "Captain. My scouts tell me you know about the {target}. So do I. Two hundred and fifty gold says the Gilded Lances clear it before your company gets its boots on. You were always slow off the mark. If you are too poor to bet, say so, and I will think of something kinder.\n\nYsolde Marr\n\n(Added underneath, in Hask's pencil: Take it. Do not tell her I said so.)",
			"win": "The {target} is cleared. Ysolde Marr rode over and counted 250 gold onto the Captain's table herself. \"Don't get used to it,\" she said, and stayed to supper.",
			"lose": "The Gilded Lances cleared the {target} first. Ysolde sent a boy for her winnings. He waited by the war chest, very politely, until he was paid.",
			"reward": {"gold": 250, "morale": 8}, "penalty": {"gold": -100}},
		{"key": "ferry_books", "title": "The Ferryman's Books", "giver": "Old Hask Tinwright", "kind": "escort", "from_day": 4, "days": 8, "needs": {"visited": 1}, "village": "far",
			"goal": "Get a caravan to {village}", "how": "Post an Escort bounty on {village}. The ferryman's offer stands for {days}.",
			"offer": "Captain. I want the toll books from {village}. Every barge on the river pays there, and the ferryman writes it all down: who paid, and in what coin. He won't lend them to soldiers. He will lend them to traders he knows. So send a caravan, buy his fish, and have the drover ask after the books.\n\nHask",
			"win": "The caravan came back from {village} with salt fish, rope, and the ferryman's toll books under a tarpaulin. Hask took the books to his tent with a candle and a bottle. He has been heard saying \"well, well\".",
			"lose": "The ferryman at {village} has lent his toll books elsewhere for the season. Hask says he will get at the tax ledgers the hard way.",
			"reward": {"gold": 200, "loyalty": 4}},
		{"key": "lances_elsewhere", "title": "The Day the Lances Were Elsewhere", "giver": "A rider from {village}", "kind": "defend", "from_day": 6, "days": 5, "needs": {"visited": 1},
			"raid": {"monster": "marsh_raider", "count": 4, "level": 2, "after": 2.0},
			"goal": "Keep {village} standing through the raid", "how": "Post a Defend bounty on {village} before the raiders arrive, or Attack bounties on the raiders when they show.",
			"offer": "Taken down from a rider out of {village}, who would not get off his horse. Reedmarsh men are gathering in the reeds upriver, a boatload of them. The Gilded Lances were ordered across to the far bank this morning, and nobody will say who gave the order. The raiders will reach {village} inside two days. He asks for help, and has ridden on to warn the mill.",
			"win": "The raid on {village} broke on the company's heroes, and the village still stood when the Lances rode back. Ysolde Marr read the order that sent her away twice over. She put it in her glove.",
			"lose": "{village} has burned. The Gilded Lances came back to smoke. Ysolde Marr would not look at the Captain.",
			"reward": {"gold": 300, "prosperity": 0.3}},
	],
	# Act III: The Crown Defaults
	[
		{"key": "outlaws_tithe", "title": "The Outlaw's Tithe", "giver": "Princess Elowen", "kind": "villages", "need": 4, "from_day": 2, "days": 10,
			"goal": "Have {need} villages found and standing", "how": "Explore bounties find villages. A village counts once a hero has visited it.",
			"offer": "Captain. The Steward's heralds are telling every village on the Kharrow Road that paying us is treason. I think the villages would sooner pay people who turn up. My father never visited a place he couldn't hunt in. Find me {need} villages and keep them standing, and I will go and speak to their elders myself. I am told I have an honest face.\n\nElowen",
			"win": "The villages of the Kharrow Road have met the company and found it will do. Their elders sent a gift to the fort, addressed to \"the Princess and her outlaws\". Elowen has pinned the note above her cot.",
			"lose": "The heralds reached the villages before the company did. The elders of the Kharrow Road are keeping their doors shut.",
			"reward": {"gold": 250, "loyalty": 4}},
		{"key": "thanes_outriders", "title": "The Thane's Outriders", "giver": "The watch at {village}", "kind": "slay", "from_day": 4, "days": 7, "needs": {"visited": 1},
			"monster": "kharrow_pike", "name": "Skarn Ironbrow, Kell's Outrider", "level": 2, "hp": 4.0, "atk": 1.3, "guards": 3, "dist": [5.0, 8.0], "on_fail": "leaves",
			"goal": "Slay Skarn Ironbrow near {village}", "how": "Post an Attack bounty on him. In {days} he rides back to the war camp with his list.",
			"offer": "From the watch at {village}, which is Odo. Kharrow riders are camped in sight of us. Their captain is one Skarn Ironbrow. He is counting our barns and writing it down for the Warmarshal. I have rung the bell. Nobody came. I am ringing it again and sending this.",
			"win": "Skarn Ironbrow's list never reached the Warmarshal. The watchman at {village} was given the outrider's helmet, and wears it on duty.",
			"lose": "Skarn Ironbrow rode back to the war camp with his list, and with most of what was on it. {village} faces a thin winter.",
			"reward": {"gold": 250, "prosperity": 0.2}, "penalty": {"prosperity": -0.3}},
		{"key": "letter_for_ysolde", "title": "A Letter for Ysolde", "giver": "The Captain", "kind": "escort", "from_day": 6, "days": 9, "needs": {"visited": 1},
			"goal": "Get a caravan to {village} with the letter", "how": "Post an Escort bounty on {village}. The Lances move camp in {days}.",
			"offer": "Order of the day. Ysolde Marr has been told to hunt this company and is taking her time about it. Her Lances buy their oats at {village}. I have written her a letter setting out what Hask found in the ledgers, with two pages in his own hand. It goes to the oat merchant by caravan. An outlaw riding in alone with a letter would be noticed.\n\nThe Captain",
			"win": "The letter reached {village}. The oat merchant says Ysolde read it standing, then sitting, then had it read aloud to her. She has sent no answer. Her camp has come no closer.",
			"lose": "The Gilded Lances have moved camp, and the letter is still in the Captain's coat.",
			"reward": {"gold": 100, "story": "ysolde_letter"}},
	],
	# Act IV: Interest Comes Due
	[
		{"key": "feral_season", "title": "The Feral Season", "giver": "The Chronicler", "kind": "kills", "need": 20, "from_day": 2, "days": 6,
			"goal": "Slay {need} monsters", "how": "Any monster counts, whoever strikes the blow. Attack bounties on lairs and the packs around them will speed it along.",
			"offer": "Entered by the Chronicler. The smoke has got into the lairs. Wolves and goblins are abroad at noon with cinders in their fur, and the villages will not open their shutters. I propose a cull of {need}, and have ruled a page to keep the tally. Heroes are asked to report their kills to me and not to round up. I will do that.",
			"win": "The cull is done: {need} monsters, counted and crossed off. The Chronicler has entered a larger figure, as several were of unusual size. The villages have opened their shutters and sent what they could spare.",
			"lose": "The cull fell short, and half the Chronicler's page is blank. The villages keep their shutters closed.",
			"reward": {"gold": 250, "loyalty": 3}},
		{"key": "cold_coin", "title": "Spend It While It's Cold", "giver": "The quartermaster", "kind": "town", "need": 7, "from_day": 3, "days": 8,
			"goal": "Grow the town to {need} buildings", "how": "The fort counts and villages don't. Only finished buildings count.",
			"offer": "Captain. I held a coin from the chest until it burned me, and I have a theory. Gold in the chest turns to cinders. Gold that has been spent on a wall or a roof stays a wall or a roof. She cannot call in a barracks. I have read the contract. Build the town up to {need} buildings, and I will have the masons pack the strongroom with wet clay while they are here.\n\nThe quartermaster",
			"win": "The town has {need} roofs, and the strongroom is packed a foot thick with wet clay. Morvaunt's next interest payment will come {delay} days late. The quartermaster has taken off one oven glove.",
			"lose": "The building came too late. The strongroom is as warm as ever, and the quartermaster keeps the petty cash in a bucket of water.",
			"reward": {"gold": 100, "delay_interest": 2}},
		{"key": "brasks_parole", "title": "Brask's Parole", "giver": "Thane Brask of Kharrow", "kind": "raze", "from_day": 5, "days": 10, "lair": "deserters_camp", "dist": [22.0, 32.0],
			"goal": "Raze the Kharrow Deserters' Camp", "how": "Post an Attack bounty on the camp. In {days} the deserters will have sold the banner and scattered.",
			"offer": "To the Captain, from Brask of Kharrow, prisoner. Some of my pikemen ran when the ground began to smoke. They took my father's banner and are camped on the fields, robbing the road. They are mine to answer for, and I cannot go. Bring back the banner and Kharrow will owe you. We pay what we owe. I am told that is rare in this kingdom.",
			"win": "The deserters' camp is broken, and the banner of Kharrow came home across a hero's saddle. Brask held it a while and said nothing. Then he wrote a note of hand on his own treasury. It was good.",
			"lose": "The deserters sold the banner of Kharrow to a pedlar and scattered. Brask took the news standing. He has asked the company for nothing since.",
			"reward": {"gold": 300, "morale": 8}},
	],
	# Act V: Settling Accounts
	[
		{"key": "elowens_charter", "title": "Elowen's Charter", "giver": "Princess Elowen", "kind": "villages", "need": 4, "from_day": 2, "days": 10, "needs": {"hero": "elowen"},
			"goal": "Have {need} villages found and standing", "how": "Explore bounties find villages. A village counts once a hero has visited it.",
			"offer": "Captain. I have been writing a charter and crossing most of it out. It says the realm is run by agreement of its towns, and that the crown is an office. If I am to tear up a contract in front of a dragon, I want something to put in its place. It needs the marks of {need} villages. Find them, keep them standing, and I will ride out for the signatures.\n\nElowen",
			"win": "The villages have put their marks to Elowen's charter. One signed with a thumb and one with a drawing of a pig. With the charter in hand, hiring the Hoard-Mother will cost {discount} gold less. She respects paperwork.",
			"lose": "The charter is short of its marks, and the road to the Hoard Gate will not wait. Elowen has folded it into her prayer book.",
			"reward": {"gold": 150, "story": "charter"}},
		{"key": "tithe_reeve", "title": "The Steward's Tithe", "giver": "The company's scouts", "kind": "slay", "from_day": 4, "days": 8,
			"monster": "cinder_sworn", "name": "Osric Vane, the Tithe-Reeve", "level": 2, "hp": 4.5, "atk": 1.3, "guards": 2, "dist": [20.0, 28.0], "on_fail": "leaves",
			"goal": "Slay Osric Vane, the Tithe-Reeve", "how": "Post an Attack bounty on him. In {days} he delivers the tithe to the Hoard Gate.",
			"offer": "Scouts' report. The Steward is collecting the dragon's tithe before she has asked for it. His Tithe-Reeve, Osric Vane, is going farm to farm with a strongbox and Cinder-sworn for escort. He takes a tenth and gives no receipt. We followed him to his camp and have marked it. He did not see us. Mostly.",
			"win": "Osric Vane's strongbox is taken, with the tithe inside and every coin entered in a neat hand. The company gave most of it back. The Chronicler has not been asked to define \"most\".",
			"lose": "The Tithe-Reeve delivered his strongbox to the Hoard Gate. The Steward's garrison has been paid.",
			"reward": {"gold": 350}},
		{"key": "hasks_account", "title": "Hask's Last Account", "giver": "The Chronicler", "kind": "find", "from_day": 6, "days": 0, "dist": [20.0, 30.0],
			"goal": "Find Hask's buried chest", "how": "Post an Explore bounty on the marker, and a hero will go and look.",
			"offer": "Entered by the Chronicler. Among Old Hask's things I found a page torn from a stores ledger. It lists one chest, buried \"for the day the company comes back this way\". The directions begin at a hill that only Hask would call a landmark. He was here thirty years ago with a stolen coin in his pocket. I have marked the place as best I can read his hand.",
			"win": "Hask's chest was under a flat stone, where he said. In it were old coin, a spare bootlace and a note: \"If you're reading this, I was right about something. Spend it on the company.\" The heroes drank to him. Nobody mentioned the eleven gold.",
			"reward": {"gold": 300, "morale": 15}},
	],
]

## The side missions of an act, in the order they come up.
static func side_missions(n: int) -> Array:
	return SIDE_MISSIONS[clampi(n, 1, SIDE_MISSIONS.size()) - 1]

## A side mission by key, from any act; {} if there is no such mission.
static func side_mission(key: String) -> Dictionary:
	for list: Array in SIDE_MISSIONS:
		for d: Dictionary in list:
			if d["key"] == key:
				return d
	return {}

## What a village of this prosperity is worth to the tax collector, as a multiple of VILLAGE_INCOME.
static func village_wealth(prosperity: float) -> float:
	return prosperity if prosperity <= 1.0 else 1.0 + (prosperity - 1.0) * PROSPERITY_TAX

static func act(n: int) -> Dictionary:
	return ACTS[clampi(n, 1, ACTS.size()) - 1]

## An act's intro or outro with its numbers filled in.
static func act_text(n: int, key: String) -> String:
	return String(act(n).get(key, "")).replace("{poach_days}", str(LANCES_POACH_DAYS))

## Buildings the player can place. "size" is the footprint in tiles.
const BUILDINGS := {
	"castle": {"name": "Fort", "desc": "The company's headquarters, lent by the High Kingdom along with the contract. If it falls, the company is finished. Shoots at nearby monsters.", "cost": 0, "hp": 800, "size": 3, "build_time": 0.0, "buildable": false,
		"atk": 6, "range": 4.0, "cooldown": 1.4, "sight": 10, "weapon": "bolt", "acc": 85},
	"village": {"name": "Village", "desc": "Pays tax every day. Grows richer when left in peace, poorer when raided.", "cost": 0, "hp": 250, "size": 2, "build_time": 0.0, "buildable": false, "sight": 4},
	"fencing_hall": {"name": "Fencing Hall", "desc": "Recruits Myrmidons: fast sword fighters with high dodge and critical hits. Their cuts leave foes bleeding. Swords beat axes.", "cost": 300, "hp": 260, "size": 2, "build_time": 8.0, "buildable": true,
		"recruits": ["myrmidon"], "sight": 4},
	"cavalry_stable": {"name": "Cavalry Stable", "desc": "Recruits Cavaliers: mounted lancers, the fastest scouts and escorts. Lances punch through armour and beat swords. Slow in forests.", "cost": 350, "hp": 280, "size": 2, "build_time": 9.0, "buildable": true,
		"recruits": ["cavalier"], "sight": 6},
	"fighters_guild": {"name": "Fighters' Guild", "desc": "Recruits Fighters: tough axe wielders who hit hard but miss more. Their swings also catch foes beside the target. Axes beat lances.", "cost": 280, "hp": 320, "size": 2, "build_time": 8.0, "buildable": true,
		"recruits": ["fighter"], "sight": 4},
	"barracks": {"name": "Barracks", "desc": "Recruits Knights: slow, heavily armoured lancers. Born for Defend bounties.", "cost": 320, "hp": 360, "size": 2, "build_time": 9.0, "buildable": true,
		"recruits": ["knight"], "sight": 4},
	"archery_range": {"name": "Archery Range", "desc": "Recruits Archers: they shoot from long range and are deadly to anything that flies. Weak up close.", "cost": 300, "hp": 240, "size": 2, "build_time": 8.0, "buildable": true,
		"recruits": ["archer"], "sight": 6},
	"temple": {"name": "Temple", "desc": "Recruits Clerics and Troubadours, who heal other heroes. Heroes rest and pray here. Rivals nobody.", "cost": 400, "hp": 300, "size": 2, "build_time": 10.0, "buildable": true,
		"recruits": ["cleric", "troubadour"], "sight": 4},
	"lamp_chapel": {"name": "Lamp Chapel", "desc": "A shrine to Saint Aubrel of the Lamp. Recruits Monks, whose light magic burns the undead. Light beats dark. Only two shrines may stand at once.", "cost": 400, "hp": 280, "size": 2, "build_time": 10.0, "buildable": true,
		"recruits": ["monk"], "sight": 5, "shrine": "light"},
	"kindlers_hearth": {"name": "Kindler's Hearth", "desc": "A shrine to Oriel the Kindler. Recruits Mages: anima magic from range that shrugs off armour. Anima beats light. Only two shrines may stand at once.", "cost": 380, "hp": 240, "size": 2, "build_time": 10.0, "buildable": true,
		"recruits": ["mage"], "sight": 6, "shrine": "anima"},
	"hollow_grove": {"name": "Hollow Grove", "desc": "A shrine to the Hollow Mother. Recruits Shamans: slow, accurate-ish dark magic that hits very hard. Dark beats anima. Only two shrines may stand at once.", "cost": 340, "hp": 240, "size": 2, "build_time": 9.0, "buildable": true,
		"recruits": ["shaman"], "sight": 4, "shrine": "dark"},
	"thieves_den": {"name": "Thieves' Den", "desc": "Recruits Thieves: fast, sharp-eyed scouts who pocket extra loot from lairs and find rare items more often.", "cost": 260, "hp": 200, "size": 2, "build_time": 7.0, "buildable": true,
		"recruits": ["thief"], "sight": 6},
	"aerie": {"name": "Aerie", "desc": "Recruits Pegasus Knights: fliers who cross water and mountains. Keep them away from bows.", "cost": 450, "hp": 260, "size": 2, "build_time": 11.0, "buildable": true,
		"recruits": ["pegasus_knight"], "sight": 7},
	"wyvern_roost": {"name": "Wyvern Roost", "desc": "Recruits Wyvern Riders: armoured fliers that hit hard. Bows still ruin their day.", "cost": 520, "hp": 320, "size": 2, "build_time": 12.0, "buildable": true,
		"recruits": ["wyvern_rider"], "sight": 7},
	"mercenary_camp": {"name": "Brigand Camp", "desc": "Recruits Brigands, who climb mountains. Cheap, greedy and hard-hitting.", "cost": 260, "hp": 260, "size": 2, "build_time": 7.0, "buildable": true,
		"recruits": ["brigand"], "sight": 4},
	"pirate_wreck": {"name": "Pirates' Wreck", "desc": "Recruits Pirates, who wade through water. A beached ship they refuse to leave: cheap, greedy and hard-hitting.", "cost": 260, "hp": 260, "size": 2, "build_time": 7.0, "buildable": true,
		"recruits": ["pirate"], "sight": 4},
	"training_yard": {"name": "Training Yard", "desc": "Recruits cheap, weak trainees who grow into a Knight, Fighter or Mage at level 10.", "cost": 220, "hp": 240, "size": 2, "build_time": 7.0, "buildable": true,
		"recruits": ["recruit", "journeyman", "pupil"], "sight": 4},
	"trading_wagon": {"name": "Trading Wagon", "desc": "Heroes sell loot they can't use and buy what suits them from each other. The company takes a 10% cut.", "cost": 280, "hp": 200, "size": 2, "build_time": 6.0, "buildable": true, "sight": 4},
	"market": {"name": "Market", "desc": "Heroes buy Steel weapons and gear, and potions, here. Most of what they spend comes back to the war chest; the rest pays for the stock. Add an Armoury to stock Silver gear.", "cost": 350, "hp": 250, "size": 2, "build_time": 8.0, "buildable": true, "sight": 4},
	"blacksmith": {"name": "Blacksmith", "desc": "Heroes pay to have their worn Steel, Silver, Keen and legendary weapons mended, so a good blade lasts a career instead of a fortnight. Iron never wears out and never needs it. Most of what they spend comes back to the war chest.", "cost": 300, "hp": 260, "size": 2, "build_time": 8.0, "buildable": true, "sight": 4},
	"tavern": {"name": "Tavern", "desc": "Heroes rest faster, drink, raise their morale and make friends, and friends who drink together may form a party. The Captain can also pay to charter one here. Takes their gold too. Dancers can be hired here.", "cost": 250, "hp": 220, "size": 2, "build_time": 7.0, "buildable": true, "sight": 4,
		"recruits": ["dancer"]},
	"guard_tower": {"name": "Guard Tower", "desc": "Shoots monsters in range without needing heroes. Good near villages.", "cost": 200, "hp": 300, "size": 1, "build_time": 6.0, "buildable": true,
		"atk": 9, "range": 5.0, "cooldown": 1.5, "sight": 7, "weapon": "bolt", "acc": 85},
	"trading_post": {"name": "Trading Post", "desc": "Sends a caravan to a village of your choosing every dawn. The longer the road, the better it pays, and the more there is along it that would like the goods. Needs a Stone Keep. The company can run two.", "cost": 400, "hp": 260, "size": 2, "build_time": 9.0, "buildable": true, "sight": 4},
	"waystation": {"name": "Waystation", "desc": "A roadside house out by the villages, far from the Fort. Heroes rest here as they would at a Tavern and buy potions at the Market's price. Caravans that pass close by are patched up and fetch a better price. Lairs raid it by night.", "cost": 220, "hp": 200, "size": 1, "build_time": 6.0, "buildable": true, "sight": 5},
}
const BUILD_ORDER := ["fencing_hall", "cavalry_stable", "fighters_guild", "market", "blacksmith", "tavern", "guard_tower",
	"barracks", "archery_range", "temple", "lamp_chapel", "kindlers_hearth", "hollow_grove", "thieves_den",
	"mercenary_camp", "pirate_wreck", "training_yard", "aerie", "wyvern_roost", "trading_wagon", "trading_post", "waystation"]

const FLAG_TYPES := {
	"attack": {"name": "Attack", "default_reward": 100, "desc": "Pay for a monster or lair to die. The reward is split by damage dealt."},
	"explore": {"name": "Explore", "default_reward": 80, "desc": "Pay the first hero to reach a spot in the fog. Cavaliers love these."},
	"defend": {"name": "Defend", "default_reward": 150, "days": 2.0, "desc": "Pay heroes to guard a building, hero or caravan for 2 days, split by time on guard."},
	"escort": {"name": "Escort", "default_reward": 120, "desc": "Send a trade caravan from the Fort to a village. Escorts share the reward, and the company gets %d gold of trade plus %d for every tile of road." % [CARAVAN_BASE, CARAVAN_PER_TILE]},
	"rescue": {"name": "Rescue", "default_reward": 120, "days": 1.5, "desc": "Pay heroes to reach a wounded hero, patch them up and see them safely home. Lasts a day and a half."},
	"keepout": {"name": "Keep Out", "default_reward": 25, "desc": "Not a bounty: a sign, 25 gold for the post and the paint. Heroes won't hunt, wander, visit or loiter within 5 tiles of it, and walk around that ground when they can. A bounty you post inside still counts. Stays until you take it down."},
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
# ---------------------------------------------------------------- the living wilds

## Deer, hares and crows share the map with the company. They are scenery with manners: they graze,
## scatter from anyone who comes near and settle again once things are quiet. They never matter to the
## rules, and draw on their own random numbers so the rest of the game comes out the same without them.
## "walk" and "run" are tiles per second, "scare" is how close someone can come before they bolt.
const WILD := {
	"deer": {"walk": 0.7, "run": 5.2, "scare": 6.5, "hop": 4.5, "mix": 0.4},
	"hare": {"walk": 0.9, "run": 5.8, "scare": 4.5, "hop": 3.0, "mix": 0.3},
	"crow": {"walk": 0.5, "run": 4.8, "scare": 4.0, "hop": 3.0, "mix": 0.3},
}
const WILD_PER_TILES := 560.0     # one creature for this many tiles of map
const WILD_THINK := 0.4           # seconds between looks round
const WILD_KEEP_OUT := 7.0        # new creatures settle this far from buildings and lairs
const CROW_GRAVE_PULL := 0.6      # how often an idle crow heads for a grave nearby
const CROW_GRAVE_RANGE := 22.0

## Monsters from different lairs that don't get on: when two of these meet away from any hero they
## brawl, and the survivor limps home. Keyed by monster type.
const RIVALS := {
	"goblin": ["wolf", "skeleton"],
	"wolf": ["goblin", "poacher", "cutthroat"],
	"skeleton": ["goblin", "cutthroat"],
	"poacher": ["wolf", "cutthroat"],
	"cutthroat": ["poacher", "wolf", "skeleton"],
}
const RIVAL_RANGE := 4.0          # tiles: how close before they square up
const RIVAL_CHANCE := 0.5         # per look, so some pairs just glare and pass
const ROAM_CHANCE := 0.06         # per idle look: a monster wanders off from its lair for a while...
const ROAM_RANGE := 9.0           # ...up to this far from it
const BRAWL_NEWS_GAP := 3         # days between Chronicle lines about brawls

## Weather, in half-day spells. Chances by season: Spring, Summer, Autumn, Winter. The first days are always fair.
const WEATHER_CHANCE := [
	{"rain": 0.28, "fog": 0.10, "snow": 0.0},
	{"rain": 0.12, "fog": 0.05, "snow": 0.0},
	{"rain": 0.26, "fog": 0.22, "snow": 0.0},
	{"rain": 0.06, "fog": 0.10, "snow": 0.36},
]
const WEATHER_FAIR_DAYS := 2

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
## Adventuring parties (see party.gd).
const PARTY_MAX := 4                 # heroes in one party
const PARTY_BOND := 40.0             # relation (support C) needed to team up or to be welcomed in
const PARTY_LEAVE := -20.0           # a member this sour on another walks out at dawn
const PARTY_TAVERN_CHANCE := 0.5    # friends sharing a drink team up
const PARTY_DAWN_CHANCE := 0.2       # friends idling in town at dawn team up
const PARTY_FOLLOW := 1.5            # how much a member wants to go where the leader goes
const PARTY_RANGE := 9.0             # members this close to a kill or a bounty share in it
const SPOILS_RANGE := 6.0            # heroes this close to a kill split its gold and xp equally
const PARTY_NERVE := 0.6             # share of nearby members' power that counts toward a hero's nerve
const PARTY_DAILY_BOND := 2.0        # relation gained each day travelling together
const PARTY_CHARTER_COST := 150      # the crown bankrolls a party at the Tavern
const PARTY_CHARTER_BOND := 15.0     # relation the chartered members gain with each other
const PARTY_CHARTER_LOYALTY := 8.0

static func train_xp(level: int) -> int:
	return 20 + 3 * level

static func support_rank(relation: float) -> int:
	var r := 0
	for need: float in SUPPORT_RANKS:
		if relation >= need:
			r += 1
	return r

# ---------------------------------------------------------------- gear (body, head and extra slots)
## Every hero wears a body piece and a head piece, and some classes an extra piece, beside the
## weapon. Each piece ranks Iron, Steel or Silver on its own; nine legendary pieces sit above Silver.
## Pieces come from shared families, so a Silver Hood a Fighter finds can be sold to a Mage.
## Stats: def, dodge, crit, speed; "focus" (hit for fighters, healing for healers, dodge for
## dancers); "dance" (how much more a dance refreshes). Gear never wears out.
const GEAR_SLOTS := ["body", "head", "extra"]
const GEAR_TIERS := ["iron", "steel", "silver"]
const GEAR_FAMILIES := {
	"armor": {"slot": "body", "noun": "Armor", "steel": {"def": 2}, "silver": {"def": 4}},
	"garb": {"slot": "body", "noun": "Garb", "steel": {"def": 1, "dodge": 2}, "silver": {"def": 2, "dodge": 4}},
	"robe": {"slot": "body", "noun": "Robe", "steel": {"def": 1, "dodge": 2}, "silver": {"def": 2, "dodge": 4}},
	"helm": {"slot": "head", "noun": "Helm", "steel": {"def": 1}, "silver": {"def": 2}},
	"hood": {"slot": "head", "noun": "Hood", "steel": {"focus": 1}, "silver": {"focus": 2}},
	"shield": {"slot": "extra", "noun": "Shield", "steel": {"def": 1}, "silver": {"def": 3}},
	"quiver": {"slot": "extra", "noun": "Quiver", "steel": {"crit": 2}, "silver": {"crit": 4}},
	"barding": {"slot": "extra", "noun": "Barding", "steel": {"speed": 0.1}, "silver": {"speed": 0.2}},
	"scarves": {"slot": "extra", "noun": "Scarves", "steel": {"dance": 0.15}, "silver": {"dance": 0.3}},
}
## Value (and Market price) by slot: [iron, steel, silver].
const GEAR_PRICES := {"body": [30, 120, 380], "head": [20, 70, 240], "extra": [25, 90, 300]}
const GEAR_MIN_LEVEL := {"iron": 1, "steel": 1, "silver": 5}
## Each class's families, and its own word for a piece where it has one ("Steel Furs").
## Trainees use the slots of the class they graduate into.
const CLASS_GEAR := {
	"knight": {"body": "armor", "head": "helm", "extra": "shield"},
	"myrmidon": {"body": "garb", "head": "hood", "nouns": {"head": "Headband"}},
	"fighter": {"body": "garb", "head": "helm", "nouns": {"body": "Vest"}},
	"brigand": {"body": "garb", "head": "helm", "nouns": {"body": "Furs", "head": "Horned Helm"}},
	"pirate": {"body": "garb", "head": "hood", "nouns": {"body": "Vest", "head": "Bandana"}},
	"archer": {"body": "garb", "head": "hood", "extra": "quiver", "nouns": {"body": "Jerkin"}},
	"thief": {"body": "garb", "head": "hood", "nouns": {"body": "Cloak"}},
	"dancer": {"body": "garb", "head": "hood", "extra": "scarves", "nouns": {"body": "Costume", "head": "Circlet"}},
	"mage": {"body": "robe", "head": "hood", "nouns": {"head": "Hat"}},
	"monk": {"body": "robe", "head": "hood", "nouns": {"head": "Cowl"}},
	"shaman": {"body": "robe", "head": "hood"},
	"cleric": {"body": "robe", "head": "hood", "nouns": {"body": "Vestment", "head": "Veil"}},
	"cavalier": {"body": "armor", "head": "helm", "extra": "barding"},
	"troubadour": {"body": "robe", "head": "hood", "extra": "barding", "nouns": {"head": "Circlet"}},
	"pegasus_knight": {"body": "armor", "head": "helm", "extra": "barding"},
	"wyvern_rider": {"body": "armor", "head": "helm", "extra": "barding"},
}
const FOCUS_HIT := 3.0          # per focus point, for heroes who fight
const FOCUS_HEAL := 0.06        # healing per focus point, for healers
const FOCUS_DODGE := 2.0        # per focus point, for dancers
## How a hero weighs stats when comparing pieces, in "defence points".
const GEAR_WEIGHTS := {"def": 1.0, "dodge": 0.5, "hit": 0.3, "crit": 0.4, "speed": 10.0, "heal": 25.0, "dance": 10.0,
	"hp_pct": 30.0, "sight": 0.5}
const GEAR_RESERVE := 60        # gold a hero keeps back before buying gear
const GEAR_LOOT_SHARE := 0.5    # share of Steel and Silver loot that is gear rather than a weapon
const GEAR_OWN_FAMILY := 0.35   # chance loot gear is one of the finder's own families
const ESTATE_GEAR_CHANCE := 0.5 # chance each Steel or Silver piece of a fallen hero reaches the Wagon
const ARMOURY_COST := 800       # a Market upgrade that stocks Silver pieces
const LEGENDARY_GEAR_SHARE := 0.5   # share of legendary loot that is gear rather than a weapon
const LEGENDARY_GEAR_LEVEL := 8
const LEGENDARY_GEAR_VALUE := 1500
## Nine legendary pieces, one per family. "power" is extra worth in defence points for
## powers that aren't plain stats. One of each per reign.
const LEGENDARY_GEAR := {
	"oathplate": {"name": "Oathplate", "family": "armor", "stats": {"def": 6, "hp_pct": 0.1}, "power": 0.0,
		"desc": "+10% max HP.", "color": "2f4fb8"},
	"windrunners_garb": {"name": "Windrunner's Garb", "family": "garb", "stats": {"def": 3, "dodge": 6, "speed": 0.2}, "power": 0.0,
		"desc": "+0.2 speed.", "color": "2e9e8a"},
	"starweave_robe": {"name": "Starweave Robe", "family": "robe", "stats": {"def": 3, "dodge": 6, "focus": 1}, "power": 0.0,
		"desc": "1 focus, as a Hood gives.", "color": "1c2350"},
	"lionmane_helm": {"name": "Lionmane Helm", "family": "helm", "stats": {"def": 3, "aura_hit": 5}, "power": 2.0,
		"desc": "Heroes within 3.5 tiles get +5 hit.", "color": "d9a531"},
	"owlsight_hood": {"name": "Owlsight Hood", "family": "hood", "stats": {"focus": 3, "sight": 2}, "power": 0.0,
		"desc": "+2 sight.", "color": "a5713c"},
	"hearthward_aegis": {"name": "Hearthward Aegis", "family": "shield", "stats": {"def": 5, "no_crit": 1}, "power": 3.0,
		"desc": "Can't be hit critically.", "color": "e0662a"},
	"everfull_quiver": {"name": "Everfull Quiver", "family": "quiver", "stats": {"crit": 6, "bow_wear": 1}, "power": 2.0,
		"desc": "The bow wears out half as fast.", "color": "2d6a32"},
	"thunderhoof_barding": {"name": "Thunderhoof Barding", "family": "barding", "stats": {"speed": 0.3, "dodge": 5}, "power": 0.0,
		"desc": "+5 dodge.", "color": "6b3fa8"},
	"midsummer_veils": {"name": "Midsummer Veils", "family": "scarves", "stats": {"dance": 0.5, "dance_targets": 1}, "power": 3.0,
		"desc": "Each dance also refreshes a second hero nearby.", "color": "e08aa0"},
}
const AURA_HIT_RANGE := 3.5
static var GEAR: Dictionary = _build_gear()

static func _build_gear() -> Dictionary:
	var out := {}
	for fam: String in GEAR_FAMILIES:
		var fd: Dictionary = GEAR_FAMILIES[fam]
		var slot: String = fd["slot"]
		for i in GEAR_TIERS.size():
			var tier: String = GEAR_TIERS[i]
			var stats: Dictionary = fd.get(tier, {})
			var prices: Array = GEAR_PRICES[slot]
			out["%s_%s" % [tier, fam]] = {"name": "%s %s" % [tier.capitalize(), fd["noun"]], "family": fam, "slot": slot,
				"tier": tier, "value": prices[i], "min_level": GEAR_MIN_LEVEL[tier], "stats": stats.duplicate()}
	for k: String in LEGENDARY_GEAR:
		var ld: Dictionary = LEGENDARY_GEAR[k]
		var fam: String = ld["family"]
		out[k] = {"name": ld["name"], "family": fam, "slot": GEAR_FAMILIES[fam]["slot"], "tier": "legendary",
			"value": LEGENDARY_GEAR_VALUE, "min_level": LEGENDARY_GEAR_LEVEL, "stats": ld["stats"].duplicate(),
			"power": ld["power"]}
	return out

## Gear families for a class (trainees use the class they graduate into). slot -> family.
static func class_gear(cls: String) -> Dictionary:
	var c: String = HERO_CLASSES[cls].get("trainee", cls)
	var d: Dictionary = CLASS_GEAR.get(c, {})
	var out := {}
	for slot: String in GEAR_SLOTS:
		if d.has(slot):
			out[slot] = d[slot]
	return out

## The class's own word for a slot's piece, e.g. "Furs" for a Brigand's body.
static func gear_noun(cls: String, slot: String) -> String:
	var c: String = HERO_CLASSES[cls].get("trainee", cls)
	var d: Dictionary = CLASS_GEAR.get(c, {})
	var nouns: Dictionary = d.get("nouns", {})
	if nouns.has(slot):
		return nouns[slot]
	var fam: String = d.get(slot, "")
	return GEAR_FAMILIES[fam]["noun"] if fam != "" else ""

## Each hero's growth is rolled at recruitment: for each stat a grade, A to E, whose factor
## multiplies the class leaning below. Most heroes are C (typical for their class); a few stand out.
## Hidden from the player until the Castle researches Muster Rolls (grades) or Royal Ledger (numbers).
const GROWTH_STATS := ["hp", "atk", "def", "dodge"]
const GROWTH_GRADES := [
	{"grade": "A", "chance": 0.10, "factor": 1.4},
	{"grade": "B", "chance": 0.20, "factor": 1.2},
	{"grade": "C", "chance": 0.40, "factor": 1.0},
	{"grade": "D", "chance": 0.20, "factor": 0.8},
	{"grade": "E", "chance": 0.10, "factor": 0.6},
]
const GROWTH_STAT_NAMES := {"hp": "HP", "atk": "Atk", "def": "Def", "dodge": "Dodge"}
## Chance a hero with an A grade mentions it on level-up, and the chronicle's word for it.
const GROWTH_HINT_CHANCE := 0.5
const GROWTH_HINT_WORDS := {"hp": "tougher", "atk": "stronger", "def": "harder to hurt", "dodge": "quicker"}

## Fort research. Paid up front, finishes after `days` in-game days, one at a time.
const RESEARCH := {
	"muster_rolls": {"name": "Muster Rolls", "cost": 300, "days": 2.0, "needs": "",
		"desc": "The company clerk starts keeping proper records. Shows every hero's growth grades, A to E."},
	"royal_ledger": {"name": "Paymaster's Ledger", "cost": 700, "days": 4.0, "needs": "muster_rolls",
		"desc": "Double-entry bookkeeping for heroes. Shows the exact growth numbers behind the grades."},
	"long_march": {"name": "Long March", "cost": 800, "days": 3.0, "needs": "",
		"desc": "More wagons, stouter boots and stores for one more sword. One more hero marches on at the end of each act."},
}

## Per-class growth: multipliers on the shared per-level gains (hp and atk LEVEL_GROWTH of base,
## def 1 per 2 levels, dodge 0.5 per level). Anything left out is 1.0.
const LEVEL_GROWTH := 0.10
const GROWTH := {
	"knight": {"hp": 1.1, "atk": 0.9, "def": 2.0, "dodge": 0.0},
	"myrmidon": {"hp": 0.9, "atk": 1.0, "def": 0.6, "dodge": 2.0},
	"fighter": {"hp": 1.3, "atk": 1.1, "def": 0.8, "dodge": 0.6},
	"brigand": {"hp": 1.3, "atk": 1.2, "def": 0.6, "dodge": 0.4},
	"pirate": {"hp": 1.2, "atk": 1.1, "def": 0.8, "dodge": 1.0},
	"archer": {"hp": 0.9, "atk": 1.0, "def": 0.8, "dodge": 1.0},
	"thief": {"hp": 0.8, "atk": 0.8, "def": 0.5, "dodge": 2.0},
	"dancer": {"hp": 0.8, "atk": 0.0, "def": 0.5, "dodge": 2.0},
	"mage": {"hp": 0.8, "atk": 1.2, "def": 0.5, "dodge": 1.0},
	"monk": {"hp": 0.9, "atk": 1.0, "def": 0.8, "dodge": 1.2},
	"shaman": {"hp": 1.0, "atk": 1.3, "def": 0.8, "dodge": 0.4},
	"cleric": {"hp": 0.8, "atk": 0.0, "def": 0.6, "dodge": 1.4},
	"cavalier": {"hp": 1.1, "atk": 1.0, "def": 1.0, "dodge": 1.0},
	"troubadour": {"hp": 0.9, "atk": 0.0, "def": 0.8, "dodge": 1.4},
	"pegasus_knight": {"hp": 0.9, "atk": 0.9, "def": 0.6, "dodge": 1.8},
	"wyvern_rider": {"hp": 1.2, "atk": 1.1, "def": 1.5, "dodge": 0.4},
}

const POTION_PRICE := 25
const MAX_POTIONS := 3
const TAVERN_PRICE := 10

const TRAITS := {
	"greedy": {"name": "Greedy", "desc": "Gold speaks louder than danger."},
	"brave": {"name": "Brave", "desc": "Underestimates danger, flees late."},
	"coward": {"name": "Coward", "desc": "Overestimates danger, flees early."},
	"glory_hound": {"name": "Glory-hound", "desc": "Hunts monsters for fame, bounty or not."},
	"lazy": {"name": "Lazy", "desc": "Rests early and often."},
	"loyal": {"name": "Loyal", "desc": "Forgives a stingy captain."},
	"drunkard": {"name": "Drunkard", "desc": "Never met a tavern they didn't like."},
	"show_off": {"name": "Show-off", "desc": "Spends on shiny gear, and likes it to show."},
	"curious": {"name": "Curious", "desc": "Can't resist the unexplored."},
}
## Temperaments: what each class wants out of life, and so how it spends a day off.
## "motive" and "desc" show on the hero panel and the hire tooltip.
## "acts": score multipliers on HeroAI options (hunt, rest, shop, drink, wander, visit, trade,
##   train, support, patrol). Anything not listed is 1.0.
## "greed": multiplies the money a bounty is worth to them. "risk": multiplies how much danger
##   puts them off. "flee": added to the hp fraction at which they run.
## "prey": how they choose what to hunt: nearest, strongest (a worthy foe), weakest (easy
##   pickings), effective (what their weapon is best against), holy (the undead and dark
##   casters), home (only what threatens the town, but they go far for it).
## "patrol": where they loiter: town (by the castle), works (walks a circuit of the buildings),
##   range (rides a wide ring outside town), crowd (wherever other heroes are), or a building
##   type to hang about outside (temple, market).
## "prowl": the pull of going out to look for a fight when there's nothing in sight (see PROWL_*).
##   Classes without it stay near town on a quiet hour. "prowl_ground": where they look: wilds
##   (the quiet country past the fields), lairs (the doorstep of a known lair), graves (the
##   same, but lairs of the undead first).
## "rest_at": temple or guild, if they'd rather rest there than at the tavern.
## "joys": events that feed their motive (see HeroAI.feel). A hero whose motive was fed that
## "restless": how fast town bores them (see RESTLESS_TIME). "fieldwork": goes on field trips.
##   day gains MOTIVE_LOYALTY at dawn. "thoughts": what they think when they pick an option
##   (a %s in it becomes the building's name). "idle_pain": multiplies the loyalty lost on days the
##   crown posts no bounties.
const TEMPERAMENTS := {
	"duelist": {"motive": "Glory", "desc": "Picks fights with the toughest thing in sight, and wants it seen.",
		"acts": {"hunt": 1.6, "train": 1.5, "shop": 1.2, "rest": 0.8, "drink": 0.7, "patrol": 0.5},
		"greed": 0.9, "risk": 0.95, "prey": "strongest", "prowl": 0.55, "prowl_ground": "lairs", "thoughts": {"train": "Sharpening their form. Somebody worth beating is out there.", "shop": "A duellist should look the part.", "prowl": "Walking toward trouble, and hoping it's taller than the last one."},
		"joys": ["worthy_kill", "boss"]},
	"errant": {"motive": "The open road", "desc": "Rides out to see what's past the map's edge, and drops in on every village.",
		"acts": {"wander": 1.7, "visit": 1.6, "open": 1.3, "rest": 0.8, "patrol": 0.6, "train": 0.7},
		"greed": 1.0, "risk": 1.0, "patrol": "range", "restless": 1.5, "thoughts": {"wander": "The road goes on past the last map, and so do they.", "visit": "Every village has a story. %s has one they haven't heard yet.", "patrol": "Riding a wide circle round the town."},
		"joys": ["discover"]},
	"sellsword": {"motive": "Coin", "desc": "Works for pay and drinks the pay. With nothing posted, goes out to see whether anything past the fields is worth something, and grumbles about it.",
		"acts": {"drink": 1.4, "trade": 1.3, "hunt": 0.75, "train": 0.7, "wander": 0.6},
		"greed": 1.25, "risk": 1.0, "prowl": 0.45, "prowl_ground": "wilds", "thoughts": {"prowl": "Nothing posted. Gone to see if anything out there is worth an afternoon.", "drink": "Drinking to the next payday.", "trade": "Turning loot into coin.", "patrol": "Waiting for someone to post a job worth taking."},
		"joys": ["paid"], "idle_pain": 2.0},
	"warden": {"motive": "Duty", "desc": "Walks the rounds of the town, and goes a long way for anything that threatens it.",
		"acts": {"patrol": 1.6, "drink": 0.6, "wander": 0.4, "visit": 0.6, "shop": 0.9},
		"greed": 0.9, "risk": 0.9, "flee": -0.05, "prey": "home", "patrol": "works", "restless": 0.0, "thoughts": {"patrol": "Walking the rounds of the town.", "rest": "Off duty. Boots off, sword in reach."},
		"joys": ["guard"], "idle_pain": 0.0},
	"marksman": {"motive": "The perfect shot", "desc": "Goes out past the fields looking for game, hunts what their bow is best against, and keeps their distance doing it.",
		"acts": {"hunt": 1.3, "train": 1.2, "drink": 0.8},
		"greed": 1.0, "risk": 1.1, "prey": "effective", "prowl": 0.6, "prowl_ground": "wilds", "thoughts": {"train": "Putting arrows in a straw man, one after another.", "prowl": "Out past the fields, looking for something worth an arrow."},
		"joys": ["clean_kill"]},
	"scholar": {"motive": "Knowledge", "desc": "Heads out to the woods, the water and the hills to run experiments, tries new spells on whatever is lurking there, and pokes at the unknown. Rests in the guild with a book.",
		"acts": {"train": 1.5, "study": 1.3, "wander": 1.3, "visit": 1.3, "hunt": 1.0, "drink": 0.6, "shop": 0.9, "patrol": 0.8},
		"greed": 1.0, "risk": 1.1, "rest_at": "guild", "restless": 1.4, "fieldwork": true, "prowl": 0.5, "prowl_ground": "wilds", "thoughts": {"prowl": "Has a new spell and nothing to try it on. Off to fix that.", "train": "Studying forms at the %s.", "wander": "There is a blank space on the map, and it offends them.", "rest": "Resting with a good book at the %s."},
		"joys": ["learn", "discover"]},
	"zealot": {"motive": "Faith", "desc": "Seeks out the restless dead and their dark masters. Prays at the temple, never the tavern.",
		"acts": {"hunt": 1.1, "drink": 0.3, "rest": 1.1, "patrol": 1.2},
		"greed": 0.9, "risk": 0.9, "prey": "holy", "patrol": "temple", "rest_at": "temple", "prowl": 0.45, "prowl_ground": "graves", "thoughts": {"rest": "Praying at the %s.", "patrol": "Keeping vigil by the temple.", "prowl": "Walking the dark places with a lamp, in case anything there needs laying to rest."},
		"joys": ["smite", "guard"]},
	"mercy": {"motive": "Mercy", "desc": "Goes wherever someone is hurt. Prays at the temple, never the tavern.",
		"acts": {"support": 1.5, "drink": 0.4, "shop": 0.8},
		"greed": 1.0, "risk": 1.0, "patrol": "temple", "rest_at": "temple", "thoughts": {"rest": "Praying at the %s.", "patrol": "Keeping vigil by the temple, in case anyone comes in hurt."},
		"joys": ["heal"]},
	"nightstalker": {"motive": "The old ways", "desc": "Sleeps through the day and hunts after dark, when the wild things are out.",
		"acts": {"drink": 0.5, "train": 0.5, "shop": 0.8},
		"night_acts": {"hunt": 1.9, "prowl": 1.5, "rest": 0.5}, "day_acts": {"hunt": 0.6, "prowl": 0.3, "rest": 1.4},
		"greed": 1.0, "risk": 0.9, "prowl": 0.5, "prowl_ground": "wilds", "thoughts": {"rest": "Sleeping off the daylight at the %s.", "prowl": "The moon is up. Going to see what else is."},
		"joys": ["night_kill"]},
	"scoundrel": {"motive": "Plunder", "desc": "After whatever isn't nailed down: villages, loot, the wagon. Only fights what's already losing.",
		"acts": {"visit": 1.8, "trade": 1.6, "wander": 1.4, "open": 1.8, "rob": 1.0, "hunt": 0.7, "train": 0.5, "patrol": 0.6},
		"greed": 1.3, "risk": 1.3, "flee": 0.1, "prey": "weakest", "patrol": "market", "thoughts": {"patrol": "Admiring the market stalls. Only admiring.", "visit": "Heard %s keeps a little something for the first hero through the gate.", "trade": "Off to the wagon. Some of this was nearly theirs to begin with.", "wander": "Unexplored means unlooted.", "open": "A chest nobody's opened. Not for long.", "rob": "The dead don't spend it. They do, though."},
		"joys": ["loot"]},
	"brute": {"motive": "A good brawl", "desc": "Looks for a fight, then a drink, then another fight. Starts scraps in the tavern, hunts what lairs near town, and when it's quiet climbs the crags to dig at small mineral seams for xp and a little coin.",
		"acts": {"hunt": 1.6, "drink": 1.5, "brawl": 1.3, "rest": 0.7, "train": 0.4, "shop": 0.7, "patrol": 0.5},
		"greed": 1.1, "risk": 0.7, "flee": -0.05, "prowl": 0.45, "prowl_ground": "lairs", "brawls": true, "toil": {"rock": "mine"},
		"thoughts": {"drink": "A drink. Then, with luck, a fight.", "patrol": "Looking for someone to arm-wrestle.", "prowl": "Town's too quiet. Gone to find a fight.", "brawl": "Somebody in the tavern has an opinion. Going to hear it."},
		"joys": ["kill", "brawl", "dig"]},
	"buccaneer": {"motive": "Salt and spoils", "desc": "Works for pay and drinks the pay. Picks fights in the tavern, hunts the open country, and when it's quiet goes down to the water to fish, which is the nearest thing to the sea they can reach.",
		"acts": {"drink": 1.4, "trade": 1.3, "brawl": 1.3, "hunt": 0.9, "train": 0.7, "wander": 0.6},
		"greed": 1.25, "risk": 1.0, "prowl": 0.4, "prowl_ground": "wilds", "brawls": true, "toil": {"water": "fish"}, "thoughts": {"drink": "Drinking to the next payday.", "trade": "Turning loot into coin.", "patrol": "Waiting for someone to post a job worth taking.", "prowl": "Nothing posted. Gone to see if anything out there is worth an afternoon.", "brawl": "A tavern full of landlubbers. It'd be rude not to."},
		"joys": ["paid", "brawl", "catch"], "idle_pain": 2.0},
	"performer": {"motive": "An audience", "desc": "Goes where the heroes are, and the tavern is where the heroes are.",
		"acts": {"support": 1.4, "drink": 1.5, "rest": 0.9},
		"greed": 1.0, "risk": 1.1, "patrol": "crowd", "restless": 0.7, "thoughts": {"drink": "The tavern needs a show, and they need an audience.", "patrol": "Going where the crowd is."},
		"joys": ["dance"]},
}
const MOTIVE_MORALE := 8.0       # morale when something feeds a hero's motive
const MOTIVE_LOYALTY := 1.5      # loyalty at dawn for a hero whose motive was fed the day before
const MOTIVE_BARK_CHANCE := 0.35
## Restlessness: a hero kicking about town with nothing to do slowly gets itchy feet, and
## sooner or later goes for a look around outside, wherever the frontier has got to.
## A temperament's "restless" multiplies how fast it builds (1.0 if not given).
const RESTLESS_TIME := 150.0     # seconds of loitering in town until fully restless
const RESTLESS_COOL := 25.0      # seconds out of town to work it off again
const RESTLESS_START := 0.6      # how restless before a hero who isn't the wandering sort sets out
const RESTLESS_PULL := 0.6       # score a fully restless hero puts on getting out of town
const RESTLESS_MAX := 1.5
const OUTING_NEAR := 3.0         # an outing goes this far past HOME_RANGE at least...
const OUTING_FAR := 10.0         # ...and this far at most
## Prowling: a temperament with "prowl" doesn't loiter when there's nothing to fight in sight. It
## walks out to likely ground and looks for something, one spot after another, until it finds a
## fight, gets tired or gets a better offer. Nobody prowls with monsters at the gates.
const PROWL_NEAR := 3.0          # hunting ground starts this far past HOME_RANGE...
const PROWL_FAR := 16.0          # ...and ends this far past it
const PROWL_STANDOFF := 9.0      # how close to a lair they'll stand to watch its doorstep
const PROWL_LAIR_REACH := 45.0   # a lair further off than this isn't worth the walk
const PROWL_MAX_DANGER := 0.5    # ground rated more dangerous than this (see estimate_danger) is left alone
const PROWL_MAX_FATIGUE := 65.0  # too tired to go looking for trouble
const PROWL_WATCH := 4.0         # seconds spent looking about at each spot
const PROWL_COMMIT := 0.4        # a hero out prowling came for a fight: added to hunting what turns up
## Fieldwork: temperaments with "fieldwork" walk out to a wood, a waterside or a rock face,
## spend FIELDWORK_TIME on an experiment and come back knowing more (xp, and their motive fed).
const FIELDWORK_TIME := 6.0
const FIELDWORK_COOLDOWN := 60.0  # seconds between field trips
const FIELDWORK_XP := 0.6         # of a paid training session's xp
const SEAM_ONE_IN := 5            # about one rock tile in this many holds a mineral seam
const SEAM_STOCK := [30, 70]      # gold in a seam, before it runs dry (a dig pays 8-18)
const FIELDWORK_REACH := 24.0     # how far from where they stand they'll look for a site
## Brawling and toil: "brawls" temperaments start a scrap in the tavern when it's quiet (xp, a few
## bruises, their motive fed); "toil" ({terrain: study key}) sends them to a rock face to dig or a
## waterside to fish, for xp and a little coin ("pay" in FIELD_STUDIES). Both stop at TRAIN_MAX_LEVEL.
const BRAWL_TIME := 6.0
const BRAWL_COOLDOWN := 50.0      # seconds between scraps
const BRAWL_XP := 0.5             # of a paid training session's xp
const BRAWL_HP := 0.10            # of max hp lost to a scrap, and nobody starts one below BRAWL_MIN_HP
const BRAWL_MIN_HP := 0.6
const BRAWL_MAX_FATIGUE := 60.0
const BRAWL_FATIGUE := 6.0
const BRAWLS := {
	"why": ["Somebody in the tavern gave them a look. They'd like to discuss the look.", "The tavern's gone quiet, which is an invitation.", "Heard the miners at the tavern say they can't be knocked off a stool. Going to test it.", "A quick brawl before supper. For the circulation."],
	"doing": ["Trading punches with a very large miner over a spilled drink.", "Standing on a table, inviting the room to try something.", "Wrestling a stranger over who gets the last stool.", "Ducking a flying tankard and throwing a better one."],
}
const FIELD_STUDIES := {
	"forest": {"why": ["Off to the woods to count the rings on a fallen oak.", "Wants to know why moss prefers one side of a tree. Going to ask the moss.", "Collecting leaves, bark and one very reluctant beetle."],
		"doing": ["Up to the elbows in leaf litter, taking notes.", "Measuring a tree. The tree is being patient about it."]},
	"water": {"why": ["Off to the water to see whether fire floats. For science.", "Wants to time the current with a stick and a lot of counting.", "Going to ask a frog some pointed questions."],
		"doing": ["Ankle deep, timing a stick as it goes by.", "Setting fire to small things over the water, carefully."]},
	"rock": {"why": ["Off to the hills to find out what the rocks are made of.", "Wants to see how loud an echo gets before it's rude.", "Going to chip a bit off the mountain and bring it home."],
		"doing": ["Tapping rocks and listening closely.", "Sorting pebbles into piles only they understand."]},
	"mine": {"why": ["Spotted a glint up in the crags. It's probably nothing. It's probably something.", "A little seam of something shiny, up the hill. Going to have a go at it.", "The mountain's hiding a few ounces of ore, and it can't hide them from a brigand."],
		"doing": ["Hacking at a mineral seam with the back of an axe.", "Prising ore out of a crack and swearing at it kindly.", "Sorting the good rocks from the very good rocks."],
		"pay": [8, 18], "joy": "dig", "first": "Dug a first little seam in the mountains.", "start": "mine", "done": "mine_done"},
	"fish": {"why": ["Off to the water with a line, a bent pin and a lot of confidence.", "Going to see what the water will give up. Fish, hopefully.", "Not the sea, but it's wet and it has fish in it. Good enough."],
		"doing": ["Sitting on the bank with a line in the water, humming a shanty.", "Wrestling something large and silver onto the bank.", "Waist-deep in the shallows, talking the fish round."],
		"pay": [5, 12], "joy": "catch", "first": "Landed a first catch from the waterside.", "start": "fish", "done": "fish_done"},
}
const HOME_RANGE := 16.0         # wardens hunt anything this close to the castle, however far they are
const WORTHY_FRACTION := 0.5     # a kill is worthy if the foe's level is at least this fraction of the hero's

const OPPOSED_TRAITS := [["brave", "coward"], ["lazy", "glory_hound"]]

## Returns +1 if weapon a beats b, -1 if b beats a, else 0.
## Monster types marked "undead" take LIGHT_VS_UNDEAD from light magic.
static func is_undead(monster_type: String) -> bool:
	var md: Dictionary = MONSTERS.get(monster_type, {})
	return md.get("undead", false)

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

## How big a foe's weapon makes it look to someone carrying `mine`: 1.0 with no edge either way.
static func triangle_threat(mine: String, theirs: String) -> float:
	var tri := triangle(mine, theirs)
	if tri > 0:
		return 1.0 - TRIANGLE_EDGE
	if tri < 0:
		return 1.0 + TRIANGLE_DREAD
	return 1.0

static func xp_for_level(level: int) -> int:
	return 60 * level

# ---------------------------------------------------------------- the Fort: Keep Out flags, ranks, guild upgrades, orders

## Keep Out: a sign, not a bounty. Heroes treat the ground inside like a place that nearly killed
## them: they won't hunt, wander, visit or loiter there, and their paths bend around it. A bounty the
## Captain posts inside one still counts; the Captain's word on a bounty wins over the sign.
const KEEP_OUT_RADIUS := 5.0
const KEEP_OUT_DANGER := 2.5     # heroes rate the ground inside this many even fights more dangerous
const KEEP_OUT_PATH := 6.0       # path cost of a tile inside, times its usual cost
const MAX_KEEP_OUT := 4
## Likely takers: a hero is interested in a bounty when they score it at least this well, the same
## line HeroAI uses to grumble that a bounty doesn't pay. Refreshed every TAKERS_EVERY seconds.
const FLAG_INTEREST := 0.3
const TAKERS_EVERY := 2.0

## The Fort's ranks. Each is paid up front and takes `days` to build, one rank at a time.
## "guilds": finished guilds the company needs first. Each rank toughens the Fort, lets guilds and
## Guard Towers upgrade to the same level, opens new buildings and teaches the Captain new orders.
const FORT_RANKS := [
	{"name": "Stockade", "desc": "Timber walls and a borrowed flag."},
	{"name": "Stone Keep", "cost": 1200, "days": 2.0, "guilds": 2, "hp": 300, "atk": 3, "range": 0.5,
		"desc": "Stone walls, a proper gatehouse and a clerk who insists on receipts. Guilds and towers can upgrade to level 2."},
	{"name": "Citadel", "cost": 2800, "days": 3.0, "guilds": 4, "hp": 450, "atk": 4, "range": 1.0,
		"desc": "Curtain walls, a bell tower and a war room with a very large table. Guilds and towers can upgrade to level 3."},
]
## Buildings that wait for a Fort rank. Anything not listed can be built from the start.
## Rival shrines: one per school of magic. Each recruits its caster class and blesses the whole
## company while it stands. No more than SHRINE_MAX may stand at once; one standing alone for a
## full day blesses twice as strongly.
const SHRINES := {
	"lamp_chapel": {"patron": "Saint Aubrel of the Lamp", "school": "light", "blessing": "Lamplight",
		"desc": "Every hero sees 1 tile further at night and deals 15% more damage to the undead."},
	"kindlers_hearth": {"patron": "Oriel the Kindler", "school": "anima", "blessing": "Kindled Hearths",
		"desc": "Fort research, Fort ranks and building upgrades finish 25% faster."},
	"hollow_grove": {"patron": "the Hollow Mother", "school": "dark", "blessing": "Hollow Bargain",
		"desc": "Lairs pay 15% more gold to the heroes who clear them."},
}
const SHRINE_MAX := 2
const SOLE_DEVOTION_DAYS := 1.0     # a shrine standing alone this long doubles its blessing
const LAMPLIGHT_SIGHT := 1.0
const LAMPLIGHT_UNDEAD := 0.15
const KINDLED_SPEED := 0.25
const HOLLOW_BARGAIN := 0.15
const SHRINE_SWITCH_LOYALTY := 15.0 # lost by a burned shrine's heroes when the company raises another
const SHRINE_RIVAL_COOL := 10.0     # heroes of two standing shrines start this much cooler toward each other
## Old saves: the caster guilds the shrines replaced.
const OLD_SHRINES := {"mage_tower": "kindlers_hearth", "hedge_lodge": "hollow_grove"}

## Guild powers: one per guild, bought from the guild's card once it reaches POWER_LEVEL. A power
## sends that guild's own heroes to do something; the Captain's orders stay the Fort's own.
## "target": none, point, building, monster, lair or friend (a hero or building). "heroes": the
## classes that answer ([] for powers that need nobody). Paid up front, never refunded.
const POWERS := {
	"barracks": {"key": "muster", "name": "Muster at the Gate", "cost": 160, "target": "building", "heroes": ["knight"],
		"desc": "Every Knight goes to guard the building you pick for one day."},
	"fencing_hall": {"key": "challenge", "name": "Open Challenge", "cost": 150, "target": "monster", "heroes": ["myrmidon"],
		"desc": "Every Myrmidon goes after the monster you name. Whoever kills it gets half as much xp again."},
	"cavalry_stable": {"key": "ride_out", "name": "Ride Out", "cost": 120, "target": "point", "anywhere": true, "heroes": ["cavalier"],
		"desc": "Every Cavalier rides to the spot you pick and uncovers the fog 10 tiles around it."},
	"fighters_guild": {"key": "hold_line", "name": "Hold the Line", "cost": 140, "target": "point", "radius": 8.0, "heroes": ["fighter"],
		"desc": "Fighters within 8 tiles of the spot won't flee for 30 seconds and gain +3 defence."},
	"archery_range": {"key": "volley", "name": "Volley Call", "cost": 140, "target": "point", "radius": 10.0, "heroes": ["archer"],
		"desc": "Archers within 10 tiles of the spot turn on it and each loose three arrows."},
	"temple": {"key": "vigil", "name": "Vigil", "cost": 150, "target": "friend", "heroes": ["cleric", "troubadour"],
		"desc": "The Temple's healers go to the hero or building you pick and heal everyone there for 30 seconds."},
	"lamp_chapel": {"key": "consecrate", "name": "Consecrate", "cost": 200, "target": "point", "radius": 4.0, "heroes": ["monk"],
		"desc": "Monks bless the spot for two days: the undead and dark casters there take 30% more damage, and a crypt or Undercroft there stops spawning."},
	"kindlers_hearth": {"key": "wildfire", "name": "Wildfire", "cost": 220, "target": "lair", "heroes": ["mage"],
		"desc": "Mages set a lair they can see alight, burning off 20% of its health."},
	"hollow_grove": {"key": "wither", "name": "Withering Curse", "cost": 200, "target": "lair", "heroes": ["shaman"],
		"desc": "Shamans curse a lair: it stops spawning and stops growing for two days."},
	"thieves_den": {"key": "word", "name": "Word on the Street", "cost": 120, "target": "none", "heroes": ["thief"],
		"desc": "Every lair within 25 tiles of the Den shows on the map with its level, for good."},
	"aerie": {"key": "sky_watch", "name": "Sky Watch", "cost": 180, "target": "point", "anywhere": true, "radius": 5.0, "heroes": ["pegasus_knight"],
		"desc": "Pegasus Knights circle the spot you pick for a day, uncovering it and attacking anything that comes near."},
	"wyvern_roost": {"key": "strafe", "name": "Strafing Run", "cost": 220, "target": "point", "radius": 3.0, "heroes": ["wyvern_rider"],
		"desc": "Wyvern Riders dive on the spot, each hitting for twice their damage."},
	"mercenary_camp": {"key": "press_gang", "name": "Press Gang", "cost": 100, "target": "none", "heroes": [],
		"desc": "Hire one Brigand at once for about half price, even one past the camp's limit."},
	"pirate_wreck": {"key": "press_gang", "name": "Press Gang", "cost": 100, "target": "none", "heroes": [],
		"desc": "Hire one Pirate at once for about half price, even one past the wreck's limit."},
	"training_yard": {"key": "open_drill", "name": "Open Drill", "cost": 150, "target": "none", "heroes": [],
		"desc": "Every idle hero in town gets a free training session."},
	"tavern": {"key": "free_round", "name": "Free Round", "cost": 100, "target": "none", "heroes": [],
		"desc": "Heroes in or near the Tavern gain 25 morale, and friends among them grow 5 points closer."},
}
const POWER_LEVEL := 2             # guild level that opens its power
const POWER_WAIT_DAYS := 1.0       # days before a guild can use its power again
const POWER_WAIT_L3 := 0.667       # a level 3 guild waits two thirds as long
const POWER_GUARD_DAYS := 1.0      # Muster at the Gate and Sky Watch last this long
const POWER_GUARD_RANGE := 5.0     # how far from their post called guards go after monsters
const POWER_CALL_MAX := 150.0      # seconds a hero keeps walking to a call before giving up
const CHALLENGE_XP := 0.5
const RIDE_OUT_REVEAL := 10.0
const HOLD_SECONDS := 30.0
const HOLD_DEF := 3.0
const VOLLEY_ARROWS := 3
const VIGIL_SECONDS := 30.0
const VIGIL_RANGE := 4.0
const VIGIL_HEAL := 0.02           # share of max health healed each second, per healer
const CONSECRATE_DAYS := 2.0
const CONSECRATE_DAMAGE := 0.3
const WILDFIRE_BURN := 0.2
const WITHER_DAYS := 2.0
const WORD_RANGE := 25.0
const STRAFE_MULT := 2.0
const FREE_ROUND_RANGE := 6.0
const FREE_ROUND_MORALE := 25.0
const FREE_ROUND_BOND := 5.0
## Bounties a called hero finishes first: someone is counting on them.
const POWER_KEEPS := ["defend", "rescue", "escort"]

const BUILDING_RANK := {"aerie": 2, "mercenary_camp": 2, "pirate_wreck": 2, "wyvern_roost": 3, "trading_post": 2}

## Guild and Guard Tower upgrades, by level. Cost is a share of the building's own price; the level
## needs the Fort at the same rank. A guild upgrade teaches its heroes that level's skill (GUILD_SKILLS).
const UPGRADE_LEVELS := {
	2: {"cost_mult": 1.5, "days": 1.0, "hp_pct": 0.25},
	3: {"cost_mult": 3.0, "days": 2.0, "hp_pct": 0.25},
}
const MAX_BUILDING_LEVEL := 3
## The Guard Tower's own upgrades: plain bolts get heavier, then it fires at two targets at once.
const TOWER_LEVELS := {
	2: {"name": "Iron-banded", "atk": 4, "range": 1.0, "desc": "Iron bands and a heavier crossbow: harder bolts, further out."},
	3: {"name": "Twin Crossbows", "atk": 3, "range": 0.5, "shots": 2, "desc": "A second crossbow on the platform: it shoots two monsters at once."},
}

## Skills. A guild's level 2 teaches a passive skill and level 3 an active one, to every hero of
## that guild's classes alive at the time and to everyone it recruits after. Skills stay with the
## hero for life, across acts, even if the guild burns.
## Passive fields: def, dodge, acc, crit, speed, sight, range (added); atk_pct, hp_pct, heal_pct,
##   dance_pct, gold_pct, xp_pct (fractions); riposte (chance to strike back at RIPOSTE_MULT when a
##   foe misses), ward (defence for heroes beside them), lifesteal (share of damage healed), smite
##   (extra damage to the undead and dark casters).
## Active "effect": strike (mult, hits, splash radius + splash_mult, extra targets), hex, taunt,
##   frenzy, mend, reel, vanish, second_wind. "cd" is seconds between uses.
const SKILLS := {
	"riposte": {"name": "Riposte", "desc": "When a foe misses, a 25% chance to strike straight back.", "riposte": 0.25},
	"flurry": {"name": "Flurry of Steel", "active": true, "cd": 10.0, "effect": "strike", "hits": 3, "mult": 0.7,
		"desc": "Every 10 seconds in a fight, three quick cuts in place of one."},
	"long_rein": {"name": "Long Rein", "desc": "Rides faster and sees further.", "speed": 0.4, "sight": 1.0},
	"lance_charge": {"name": "Lance Charge", "active": true, "cd": 14.0, "effect": "strike", "mult": 2.2,
		"desc": "Every 14 seconds, a full-tilt charge for more than twice the damage."},
	"thick_skin": {"name": "Thick Skin", "desc": "+3 defence and 10% more health.", "def": 3.0, "hp_pct": 0.1},
	"cleave": {"name": "Cleave", "active": true, "cd": 8.0, "effect": "strike", "mult": 1.0, "splash": 1.8, "splash_mult": 0.8,
		"desc": "Every 8 seconds, a great swing that hits every foe within 2 tiles of the target at nearly full strength."},
	"shield_wall": {"name": "Shield Wall", "desc": "Heroes within 3 tiles get +2 defence.", "ward": 2.0},
	"challenge": {"name": "Challenge", "active": true, "cd": 15.0, "effect": "taunt", "radius": 4.0,
		"desc": "Every 15 seconds, calls every foe within 4 tiles to fight them instead of a friend."},
	"steady_aim": {"name": "Steady Aim", "desc": "+10 hit and half a tile more range.", "acc": 10.0, "range": 0.5},
	"split_shot": {"name": "Split Shot", "active": true, "cd": 9.0, "effect": "strike", "mult": 1.0, "extra": 2, "extra_mult": 0.7,
		"desc": "Every 9 seconds, three arrows at once: the target and two more foes in range."},
	"kindling": {"name": "Kindling", "desc": "+10% attack and +5 crit.", "atk_pct": 0.1, "crit": 5.0},
	"ember_burst": {"name": "Ember Burst", "active": true, "cd": 12.0, "effect": "strike", "mult": 1.2, "splash": 2.2, "splash_mult": 0.9,
		"desc": "Every 12 seconds, a blast that burns everything within 2 tiles of the target."},
	"devotion": {"name": "Devotion", "desc": "Healers heal 25% more.", "heal_pct": 0.25},
	"lamp_oath": {"name": "Lamp-Oath", "desc": "Hits the undead and dark casters 30% harder.", "smite": 0.3},
	"dawn_litany": {"name": "Dawn Litany", "active": true, "cd": 14.0, "effect": "dim", "radius": 3.0, "seconds": 6.0,
		"desc": "Every 14 seconds in a fight, a chant like sunrise: foes within 3 tiles lose 20 hit for 6 seconds."},
	"sanctuary": {"name": "Sanctuary", "active": true, "cd": 18.0, "effect": "mend", "radius": 4.0, "amount": 0.15,
		"desc": "Every 18 seconds, when friends nearby are hurt, heals every hero within 4 tiles for 15% of their health."},
	"blood_price": {"name": "Blood Price", "desc": "Heals for a fifth of the damage they deal.", "lifesteal": 0.2},
	"hex": {"name": "Hex", "active": true, "cd": 10.0, "effect": "hex", "seconds": 6.0,
		"desc": "Every 10 seconds, curses the target: it takes 30% more damage from everyone for 6 seconds."},
	"light_fingers": {"name": "Light Fingers", "desc": "Half as much gold again from every kill.", "gold_pct": 0.5},
	"smoke_bomb": {"name": "Smoke Bomb", "active": true, "cd": 30.0, "effect": "vanish", "seconds": 5.0,
		"desc": "Once every 30 seconds, when badly hurt, vanishes in smoke: foes lose them and they are much harder to hit for 5 seconds."},
	"tailwind": {"name": "Tailwind", "desc": "Flies faster and dodges better.", "speed": 0.3, "dodge": 6.0},
	"diving_strike": {"name": "Diving Strike", "active": true, "cd": 12.0, "effect": "strike", "mult": 2.2,
		"desc": "Every 12 seconds, drops out of the sky for more than twice the damage."},
	"scaled_hide": {"name": "Scaled Hide", "desc": "+3 defence and 10% more health.", "def": 3.0, "hp_pct": 0.1},
	"tail_sweep": {"name": "Tail Sweep", "active": true, "cd": 9.0, "effect": "strike", "mult": 1.0, "splash": 1.8, "splash_mult": 0.8,
		"desc": "Every 9 seconds, the wyvern's tail catches every foe beside the target."},
	"plunder": {"name": "Plunder", "desc": "40% more gold from every kill.", "gold_pct": 0.4},
	"frenzy": {"name": "Frenzy", "active": true, "cd": 16.0, "effect": "frenzy", "seconds": 6.0,
		"desc": "Every 16 seconds in a fight, attacks twice as fast for 6 seconds."},
	"drilled": {"name": "Drilled", "desc": "A quarter more xp from everything.", "xp_pct": 0.25},
	"second_wind": {"name": "Second Wind", "active": true, "cd": 40.0, "effect": "second_wind", "amount": 0.35,
		"desc": "Once every 40 seconds, when badly hurt in a fight, gets back 35% of their health."},
	"encore": {"name": "Encore", "desc": "Dances refresh half as much again.", "dance_pct": 0.5},
	"rousing_reel": {"name": "Rousing Reel", "active": true, "cd": 20.0, "effect": "reel", "radius": 4.0,
		"desc": "Every 20 seconds, a dance that refreshes every hero within 4 tiles."},
}
## Which skill each guild teaches at level 2 and level 3.
const GUILD_SKILLS := {
	"fencing_hall": ["riposte", "flurry"],
	"cavalry_stable": ["long_rein", "lance_charge"],
	"fighters_guild": ["thick_skin", "cleave"],
	"barracks": ["shield_wall", "challenge"],
	"archery_range": ["steady_aim", "split_shot"],
	"temple": ["devotion", "sanctuary"],
	"lamp_chapel": ["lamp_oath", "dawn_litany"],
	"kindlers_hearth": ["kindling", "ember_burst"],
	"hollow_grove": ["blood_price", "hex"],
	"thieves_den": ["light_fingers", "smoke_bomb"],
	"aerie": ["tailwind", "diving_strike"],
	"wyvern_roost": ["scaled_hide", "tail_sweep"],
	"mercenary_camp": ["plunder", "frenzy"],
	"pirate_wreck": ["plunder", "frenzy"],
	"training_yard": ["drilled", "second_wind"],
	"tavern": ["encore", "rousing_reel"],
}
const DIM_HIT := 20.0            # hit lost by foes under Dawn Litany
const RIPOSTE_MULT := 0.6
const WARD_RANGE := 3.0
const HEX_DAMAGE := 0.3
const VANISH_DODGE := 40.0
const SKILL_LOW_HP := 0.4        # vanish and second wind wait until a hero is this hurt

## Captain's orders: cast from the Fort for gold, anywhere the company has explored.
## "rank": Fort rank that teaches it. "cd": seconds before it can be given again. "target": point or hero.
const ORDERS := {
	"field_mend": {"name": "Field Mend", "rank": 1, "cost": 150, "cd": 30.0, "target": "point", "radius": 4.0, "amount": 0.4,
		"desc": "The Fort's surgeons ride out with bandages and strong drink: heroes within 4 tiles get back 40% of their health."},
	"rallying_horn": {"name": "Rallying Horn", "rank": 1, "cost": 120, "cd": 45.0, "target": "point", "radius": 6.0, "seconds": 20.0,
		"desc": "The company horn sounds: heroes within 6 tiles take heart (+20 morale) and fight better (+10 hit, +8 dodge) for 20 seconds."},
	"forced_march": {"name": "Forced March", "rank": 2, "cost": 100, "cd": 40.0, "target": "point", "radius": 6.0, "seconds": 30.0,
		"desc": "Drums and a quartermaster who won't stop shouting: heroes within 6 tiles move half as fast again for 30 seconds."},
	"recall": {"name": "Sound the Recall", "rank": 2, "cost": 400, "cd": 60.0, "target": "hero",
		"desc": "A signal rocket and a fast horse: pulls one hero out of whatever they're in and back to the Fort to rest. Their bounty waits for someone else."},
	"bolt_volley": {"name": "Bolt Volley", "rank": 3, "cost": 250, "cd": 40.0, "target": "point", "radius": 3.0, "damage": 45.0,
		"desc": "The Citadel's great crossbows loose together: every monster within 3 tiles takes a heavy bolt."},
}
const RALLY_HIT := 10.0
const RALLY_DODGE := 8.0
const RALLY_MORALE := 20.0
const MARCH_SPEED := 1.5
