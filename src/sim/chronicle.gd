class_name Chronicle
## The Royal Chronicler's voice, and the heroes' barks.
## Each event key has several variants; {placeholders} are filled from a dictionary.

const ENTRIES := {
	"reign_begins": [
		"Your Majesty ascends to the throne of a kingdom best described as 'available'.",
		"A new reign begins. The treasury has been counted twice, in the hope it would grow.",
	],
	"built": [
		"The {building} is complete. The builders have asked to be paid, which seems presumptuous.",
		"A {building} now stands. Your Majesty is credited with its construction, as is customary.",
	],
	"recruit": [
		"{hero}, a {class}, has signed on. References were not checked.",
		"{hero} the {class} arrives, ready to do great deeds for reasonable rates.",
		"{hero}, {class}, reports for duty and asks where the tavern is.",
	],
	"lair_cleared": [
		"The {lair} has been destroyed by {heroes}. The crown accepts the credit graciously.",
		"{heroes} cleared the {lair}. The bards are already exaggerating.",
	],
	"lair_grew": [
		"The {lair} has grown bolder. Ignoring it has not worked, against all expectation.",
		"Scouts report the {lair} is expanding. Its residents seem to like the neighbourhood.",
	],
	"lair_appeared": [
		"Scouts report a new lair, the {lair}. Nature abhors a vacuum, and so do monsters.",
		"Word arrives of a new {lair}. Somebody should probably do something.",
	],
	"hero_died": [
		"{hero} has fallen to a {killer}. Their tab at the tavern remains unpaid.",
		"{hero} died bravely, or at least died. The {killer} was not available for comment.",
		"The kingdom mourns {hero}, slain by a {killer}. Briefly.",
	],
	"level_up": [
		"{hero} has reached level {level} and will now be insufferable about it.",
	],
	"title": [
		"{hero} is now known as {title}. They chose it themselves.",
		"The people have begun calling {name} {title}. It was not entirely their idea.",
	],
	"promoted": [
		"{hero} has been promoted from {old} to {new}. The new title came with a cape and no pay rise.",
		"{hero} is now a {new}. They have started referring to their old self as 'that {old}'.",
	],
	"deserted": [
		"{hero} has left the kingdom, citing 'management'.",
		"{hero} packed up and left. The note mentioned taxes, twice.",
	],
	"building_lost": [
		"The {building} has been razed. Your Majesty is advised to look surprised.",
	],
	"village_raided": [
		"{village} was raided by a {monster}. The villagers would like to know what the taxes are for.",
	],
	"bounty_paid": [
		"{heroes} collected {reward} gold for '{flag}'.",
	],
	"explored": [
		"{hero} explored a stretch of wilderness and found it full of wilderness. {reward} gold paid.",
	],
	"escort_done": [
		"The caravan reached {village}, escorted by {heroes}. Trade brings {trade} gold to the crown.",
	],
	"escort_failed": [
		"The caravan to {village} was lost. The goods are now enjoyed by monsters.",
	],
	"defend_done": [
		"The watch on the {building} is over. {heroes} split {reward} gold for standing about heroically.",
	],
	"rivalry": [
		"{a} and {b} are no longer on speaking terms. Something about a stolen kill.",
	],
	"friendship": [
		"{a} and {b} have become fast friends, having nearly died together.",
	],
	"new_year": [
		"A new year dawns over the kingdom. Most of it is still standing.",
	],
	"castle_lost": [
		"The castle has fallen. History will be unkind, and so will the monsters.",
	],
}

const BARKS := {
	"take_bounty": ["{gold} gold? I'm in.", "Point me at it.", "Coin is coin.", "On my way, Your Majesty!"],
	"take_bounty_greedy": ["Finally, real money.", "Mine. All mine.", "I'd have done it for less. Don't tell them."],
	"reject_cheap": ["For THAT much?", "The crown is cheap.", "I've seen bigger tips."],
	"hunt": ["Something needs killing.", "Glory awaits!", "I'll find my own fun."],
	"rest": ["My feet hurt.", "Nap time.", "Five more minutes."],
	"shop": ["Ooh, shiny.", "Shopping!", "Time for an upgrade."],
	"drink": ["First round's on me. Second's on you.", "Tavern!", "Just the one."],
	"flee": ["Nope!", "Tactical retreat!", "Not today!", "MUMMY!"],
	"kill": ["Next!", "Too easy.", "Ha!", "Stay down."],
	"level_up": ["I feel stronger!", "Level up!", "Ding!"],
	"explore": ["What's over there?", "Adventure!", "Let's see the map."],
	"near_death": ["That was too close.", "I saw a light...", "Never again."],
	"crit": ["Critical!", "Right in the gap!", "Feel that?", "Clean hit!"],
	"dodge": ["Missed me!", "Too slow!", "Hah!"],
	"promoted": ["I've come into my own!", "A new title, finally.", "Kneel. No, wait, I kneel. You know what I mean."],
	"grieve": ["Not them...", "Rest easy, friend.", "This kingdom eats heroes."],
}

static func entry(key: String, data: Dictionary, rng: RandomNumberGenerator) -> String:
	var options: Array = ENTRIES.get(key, ["{key}"])
	return (options[rng.randi() % options.size()] as String).format(data)

static func bark(key: String, data: Dictionary, rng: RandomNumberGenerator) -> String:
	var options: Array = BARKS.get(key, ["..."])
	return (options[rng.randi() % options.size()] as String).format(data)
