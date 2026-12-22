class_name Chronicle
## The Company Chronicler's voice, and the heroes' barks.
## Each event key has several variants; {placeholders} are filled from a dictionary.

const ENTRIES := {
	"reign_begins": [
		"The Captain takes command of the Broken Bell Company: a fort, a contract and a war chest best described as 'aspirational'.",
		"A new campaign begins. The war chest has been counted twice, in the hope it would grow.",
	],
	"built": [
		"The {building} is complete. The builders have asked to be paid, which seems presumptuous.",
		"A {building} now stands. The Captain is credited with its construction, as is customary.",
	],
	"recruit": [
		"{hero}, a {class}, has signed on. References were not checked.",
		"{hero} the {class} arrives, ready to do great deeds for reasonable rates.",
		"{hero}, {class}, reports for duty and asks where the tavern is.",
	],
	"lair_cleared": [
		"The {lair} has been destroyed by {heroes}. The Captain accepts the credit graciously.",
		"{heroes} cleared the {lair}. The bards are already exaggerating.",
	],
	"monsters_brawl": [
		"{a} and {b} met on the road and disagreed about whose road it was. The heroes were not consulted, and rather enjoyed that.",
		"Scouts report {a} and {b} brawling in the wilds over some point of etiquette. The Captain declines to pick a side.",
		"{a} and {b} are fighting each other again. The company has offered to take notes.",
	],
	"lair_grew": [
		"The {lair} has grown bolder. Ignoring it has not worked, against all expectation.",
		"Scouts report the {lair} is expanding. Its residents seem to like the neighbourhood.",
	],
	"lair_settled": [
		"Scouts report a new {lair} in {region}. It's the sort of country for it, they say, as if that helped.",
		"Word arrives of a {lair} setting up in {region}. Somebody should probably do something.",
	],
	"lair_moved_in": [
		"Somebody has moved into {landmark}: scouts count one {lair}, freshly furnished.",
		"{landmark} has tenants again. A {lair}, by the look of the washing.",
	],
	"lair_spread": [
		"The {lair} has grown too big for itself and founded another in {region}. The Chronicler did mention this might happen.",
		"There are now two where there was one: the {lair} has sent settlers into {region}.",
	],
	"landmark_found": [
		"Scouts have found {landmark} in {region}. Nobody is home, for the moment.",
		"{landmark}, in {region}, is on the company's map at last. It was on older maps too.",
	],
	"landmark_found_held": [
		"Scouts have found {landmark} in {region}, and the {lair} beside it. The two are presumably connected.",
		"{landmark} turns up in {region}, with a {lair} for a neighbour.",
	],
	"region_entered": [
		"{hero} is the first of the company to set foot in {region}, and reports that it is mostly made of ground.",
		"{hero} has crossed into {region}. The map-maker has asked them to walk slower.",
		"The company's map now reaches {region}, thanks to {hero}'s boots.",
	],
	"region_quiet": [
		"{region} is quiet for the first time in living memory. Its villages are planting things on purpose.",
		"No lair stands in {region}. The farmers there have started sleeping with both eyes shut.",
	],
	"region_stirs": [
		"The peace in {region} is over: a {lair} has turned up. It was nice while it lasted.",
		"{region} was quiet. Then came a {lair}.",
	],
	"lair_appeared": [
		"Scouts report a new lair, the {lair}. Nature abhors a vacuum, and so do monsters.",
		"Word arrives of a new {lair}. Somebody should probably do something.",
	],
	"rescued": [
		"{heroes} found {hero} in a bad way and walked them home, one heavy step at a time. {reward} gold paid, and {hero} insists on buying the first round.",
		"{hero} has been rescued by {heroes}. {hero} says they had it under control. Nobody believes this.",
		"{heroes} carried {hero} back to town. The {reward} gold was welcome; the hug from {hero} was not, but they took it anyway.",
	],
	"support_b": [
		"{a} and {b} now watch each other's backs without being asked. They fight better side by side.",
		"{a} and {b} have started finishing each other's battle cries. It's sweet, and a little loud.",
	],
	"support_a": [
		"{a} and {b} are inseparable. Monsters have learned to dread the pair of them.",
		"The bards now sing of {a} and {b} as a single verse. Neither will fight without the other close by.",
	],
	"monarch_rides": [
		"The Captain rode out of the fort gate in person. The heroes straightened up and tried to look busy.",
		"The Captain has taken up a sword and gone outside. The quartermaster is breathing into a paper bag.",
		"The Captain rides! The company surgeon has been told to stay near the gate, just in case.",
	],
	"monarch_fell": [
		"The Captain has fallen to {killer}. The company's story ends here, a little sooner than the Chronicler had planned.",
		"The Captain was struck down by {killer}. The heroes stand at the fort gate, caps in hand, wondering who pays them now.",
	],
	"season_spring": ["Spring comes to the march in year {year}. Things are growing, monsters included.", "Spring, year {year}. The roads are mud and the lairs are breeding. Lovely time of year."],
	"season_summer": ["Summer, year {year}. Long days, short tempers, and excellent travelling weather.", "High summer in year {year}. The heroes have started complaining about the heat instead of the cold."],
	"season_autumn": ["Autumn, year {year}: harvest time. The villages are flush and the tax collectors are cheerful.", "The harvest is in, year {year}. For a few weeks everyone can afford a second helping."],
	"season_winter": ["Winter, year {year}. The roads freeze, the villages tighten their belts, and even the goblins stay in.", "Snow falls on the march in year {year}. Travel is slow and the war chest is slower."],
	"became_town": ["{village} has grown into a proper town, with a market, a bell and opinions about everything.", "{village} is a town now. It has started calling the fort 'the old place up the hill'."],
	"village_ruined": ["{village} has been destroyed. Outlaws are already moving into the ruins.", "{village} is no more. Its ruins have attracted the sort of tenant nobody wants."],
	"hero_died": [
		"{hero} has fallen to a {killer}. Their tab at the tavern remains unpaid.",
		"{hero} died bravely, or at least died. The {killer} was not available for comment.",
		"The company mourns {hero}, slain by a {killer}. Their bunk is empty tonight.",
	],
	"level_up": [
		"{hero} has reached level {level} and will now be insufferable about it.",
	],
	"research_muster_rolls": [
		"The Muster Rolls are finished. The clerks now know which heroes are going places, and have started placing small bets.",
		"Muster Rolls complete: every hero has a page, and every page has a grade. Several heroes have asked to see their own. The clerks said no.",
	],
	"research_royal_ledger": [
		"The Paymaster's Ledger is balanced to the last decimal. The paymaster wept a little, which is how you know it's good work.",
		"The Paymaster's Ledger is done. The Captain can now say exactly how fast a hero is growing, and has already said it at supper twice.",
	],
	"growth_hint": [
		"{hero} is getting {quality} by the week. The trainers have started taking notes.",
		"Word from the barracks: {hero} keeps getting {quality}, and has started mentioning it at meals.",
	],
	"title": [
		"{hero} is now known as {title}. They chose it themselves.",
		"The people have begun calling {name} {title}. It was not entirely their idea.",
	],
	"promoted": [
		"{hero} has been promoted from {old} to {new}. The new title came with a cape and no pay rise.",
		"{hero} is now a {new}. They have started referring to their old self as 'that {old}'.",
		"{hero} used a {item} and rose from {old} to {new}. They have been standing a little taller ever since.",
	],
	"deserted": [
		"{hero} has left the company, citing 'management'.",
		"{hero} packed up and left. The note mentioned taxes, twice.",
	],
	"building_lost": [
		"The {building} has been razed. The Captain is advised to look surprised.",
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
	"town_festival": [
		"The bells are ringing for {what}. Bunting has appeared on every building that will hold a nail, and nobody will say where it was kept.",
		"Word of {what} has gone round the town faster than the heroes could. There are banners out, and a surprising number of pies.",
		"{what}, and the town has decided that calls for flags. Mostly clean ones.",
	],
	"town_homecoming": [
		"{heroes} came home to a crowd at the gate. The children got there first and were already giving advice.",
		"The town turned out to cheer {heroes} back through the gate. A baker threw a loaf, as a gesture, and it was caught.",
		"{heroes} are home, and the whole street has stopped what it was doing to say so.",
	],
	"town_shutters": [
		"The town has gone quiet. Shutters are closed, windows are boarded, and the only people about are the guards, who would rather not be.",
		"Doors are barred and the market square is empty. The guards have doubled, and so has their opinion of the situation.",
	],
	"town_reopens": [
		"The shutters are coming down and the market is open again. Someone has put the kettle on, which is how you know it's over.",
		"Folk are venturing out. A boy has been sent to check that the worst is over, and has reported that it looks over.",
	],
	"collector_hired": [
		"{collector} has joined the company as a tax collector, with a ledger, a strongbox and a nervous smile.",
		"The company has a new tax collector, {collector}, who has been told the job is mostly walking.",
	],
	"collector_killed": [
		"Tax collector {collector} was cut down by {monster} on the rounds. The ledger was found, neatly closed.",
		"{collector}, tax collector, fell to {monster}. The strongboxes will have to wait for someone braver.",
	],
	"collector_robbed": [
		"Tax collector {collector} was killed by {monster}, which made off with {gold} gold of the company's taxes.",
		"Tax collector {collector} fell to {monster}, and so did the purse: {gold} gold, now somewhere in the brush.",
	],
	"purse_recovered": [
		"{heroes} brought down the {monster} that robbed the tax collector, and split the {gold} gold it carried. The crown took its cut, as is traditional.",
		"The {monster} with the stolen purse is dead. {heroes} kept the {gold} gold, minus the crown's share, and called it a reward.",
	],
	"undercroft_opened": [
		"The town has grown big enough to have a cellar problem: the {lair} has opened, and something with a lot of teeth lives in it.",
		"Townsfolk report scratching under the floors. Then the floor gave way. The {lair} is open, and it is not empty.",
	],
	"undercroft_reopened": [
		"Townsfolk report scratching under the floors again. The {lair} is open, and the rats seem to have brought friends.",
		"The cellars have broken through once more: the {lair}. The townsfolk have started keeping a broom by the door.",
		"Something has dug its way up into the {lair}. The Chronicler is starting to suspect the cellars are connected.",
	],
	"escort_done": [
		"The caravan reached {village}, escorted by {heroes}. Trade brings {trade} gold to the company.",
	],
	"escort_failed": [
		"The caravan to {village} was lost on the road. Some {gold} gold of goods lie in the wreck for whoever gets there first.",
		"The caravan bound for {village} will not be arriving. What the monsters could not carry, about {gold} gold of it, is still under the canvas.",
	],
	"trade_done": [
		"The morning caravan came into {village} with no guard but the driver's temper. {trade} gold to the company.",
		"The caravan for {village} arrived unescorted and unrobbed, which the drivers call a good day. {trade} gold in trade.",
	],
	"trade_escorted": [
		"The caravan reached {village} under the eye of {heroes}. {trade} gold in trade for the company.",
		"{heroes} saw the day's caravan safe to {village}. The post counts {trade} gold for it.",
	],
	"wreck_salvaged": [
		"{hero} reached the wrecked caravan first and came away {gold} gold the richer. The post's clerk has entered it as 'recovered'.",
		"{hero} went through what was left of the caravan and kept {gold} gold of it. The drivers' guild has a word for that, and it is not 'salvage'.",
	],
	"defend_done": [
		"The watch on the {building} is over. {heroes} split {reward} gold for standing about heroically.",
	],
	"rivalry": [
		"{a} and {b} are no longer on speaking terms. Something about a stolen kill.",
	],
	"remembrance": [
		"{hero} stood a while at the grave of {dead} and left a handful of wildflowers. It was the nearest thing to a funeral the road allows.",
		"{hero} found {dead}'s grave and sat by it until the light changed. Some of the company will do the same, in their own time.",
	],
	"remembrance_veteran": [
		"{hero} paid respects at the grave of {dead}, a veteran of many marches. The company went quiet and took their hats off, those who had them.",
		"They buried {dead} where they fell, and {hero} has come to say so out loud. The old hands remember a good deal about {dead}, and most of it is flattering.",
	],
	"grudge": [
		"{hero} has sworn a grudge against every {foe} in the kingdom, for the sake of {dead}. The {foe}s have not been told.",
	],
	"tavern_scuffle": [
		"{a} and {b} came to blows in the tavern over something that began as a look. The tavern keeper has added it to the bill.",
		"A cup was thrown, then a stool, then {a} and {b}. By the end of it nobody could say who started it, and both of them said it was the other.",
	],
	"tavern_toast": [
		"{a} and {b} raised a cup to absent friends at the tavern, and then to present ones, and then to the tavern.",
	],
	"friendship": [
		"{a} and {b} have become fast friends, having nearly died together.",
	],
	"new_year": [
		"A new year dawns over the march. Most of the company is still standing.",
	],
	"village_gift": [
		"{hero} reached {village} first. The villagers pressed {item} into their hands and a pie into their pack.",
		"The people of {village} welcomed {hero} with cheers and {item}. They had been saving it for someone heroic, and {hero} was available.",
		"{hero} found {village}. The elders handed over {item}, along with a long story about where it came from.",
	],
	"rare_find": [
		"{hero} came home with the {item}, {source}. Everyone in the tavern wants to hold it.",
		"Remarkable news: {hero} has the {item}, {source}. {hero} has mentioned this to everyone twice.",
	],
	"trade": [
		"{buyer} bought the {item} from {seller} for {price} gold. Both are sure they got the better deal.",
		"At the wagon, {seller} sold {buyer} the {item} for {price} gold, and threw in some advice nobody asked for.",
	],
	"party_formed": [
		"Over a shared jug at the tavern, {leader} and {heroes} have sworn to go adventuring together as {party}. The oath was sincere; the spelling on the banner less so.",
		"{party} is born: {leader} leads, {heroes} follow, and all of them insist it was their idea.",
		"{leader} and {heroes} now call themselves {party}. They have a name, a leader and one cooking pot between them.",
	],
	"party_formed_town": [
		"{leader} and {heroes} have spent so many mornings leaning on the same fence that they've made it official: they are {party}.",
		"Somewhere between breakfast and the town gate, {leader} and {heroes} became {party}. Nobody remembers who suggested it, and everyone claims it.",
	],
	"party_charter": [
		"The Captain bought the round and the banner: {leader} and {heroes} ride out as {party}, on the company's coin.",
		"With a purse from the war chest and a toast at the tavern, {party} is chartered. {leader} leads {heroes}, and has already started a speech.",
	],
	"party_joined": [
		"{hero} has joined {party}. The others made room by the fire and pretended they'd been saving the seat.",
		"{party} welcomes {hero}, who brought their own bedroll and, more importantly, biscuits.",
	],
	"party_quarrel": [
		"{hero} has walked out of {party} after one too many words with {other}. Both are telling the story, differently.",
		"{party} is one fewer: {hero} and {other} can no longer share a campfire, so {hero} took their own.",
	],
	"party_new_leader": [
		"{hero} now leads {party}. Nobody voted; everyone simply looked at them.",
		"{party} carries on under {hero}, who has promised to try to remember everyone's name.",
	],
	"party_disbanded": [
		"{party} is no more. The banner has been folded and put away somewhere safe, just in case.",
		"{party} has broken up. Whoever is left has gone back to adventuring on their own account.",
	],
	"gift": [
		"{giver} gave the {item} to {hero}. 'It suits you better,' they said, and meant it.",
		"{giver} handed {hero} the {item} without being asked. Friendship in this company is real, and occasionally useful.",
	],
	"thief_pilfer": [
		"While everyone else fought at the {lair}, {hero} found a further {gold} gold behind a loose stone. Remarkable timing.",
	],
	"graduated": [
		"{hero} has finished training. The {old} is now a {new}, and has stopped asking where the practice dummies are.",
		"{hero} graduated from {old} to {new}. The instructors are relieved, and so is the dummy.",
	],
	"legend_broke": [
		"The {item} has broken in the hands of {hero}. Legends, it turns out, need sharpening too.",
	],
	"silver_kit": [
		"{hero} now wears Silver from head to toe. The {class} insists the shine is for morale, and stands in the sun a lot.",
		"For the first time, {hero} is dressed entirely in Silver. Children follow the {class} through the market, squinting.",
	],
	"armoury": [
		"The {market} has opened an Armoury. Silver now sits on the shelves, and heroes have started counting their coins out loud.",
	],
	"fort_rank": [
		"The masons are done: the Fort is now a {rank}. The Captain walked every wall twice and tried very hard not to look pleased.",
		"The Fort is a {rank} at last. The company toasted the masons, then the walls, then each stone in turn, until the quartermaster hid the barrel.",
	],
	"guild_upgraded": [
		"The {building} has finished its level {level} works, and its instructors now teach {skill}. {heroes} picked it up before lunch and haven't stopped showing it off.",
		"New drill yards and a new instructor at the {building}: level {level}, and a trick called {skill}. {heroes} learned it the first afternoon. The instructor claims full credit.",
	],
	"tower_upgraded": [
		"The {building} is now {upgrade}. The guards have given the new crossbow a name, and refuse to say what it is.",
	],
	"recalled": [
		"The Fort's signal rocket went up and {hero} came home at a gallop, insisting the whole way that they'd had it under control.",
		"{hero} answered the Captain's recall just in time. They call it a strategic withdrawal, and have bought the horse an apple.",
	],
	"hold_sighted": [
		"Smoke rises over {lair}, at the far edge of the map. {boss} has made it their home, and is already eyeing the neighbours. Bring {boss} down and the land is safe.",
		"Travellers whisper about {lair} and who waits inside it: {boss}. Every road out there ends at its gate. End {boss}, and the troubles end with them.",
	],
	"hold_grew": [
		"{lair} has thrown up a new wall. {boss} is said to be very pleased with it, and stronger for the extra drilling.",
		"More banners fly over {lair}. {boss} grows bolder by the week, and so does their garrison.",
	],
	"warband": [
		"War drums from {lair}: {count} raiders are marching on {target}.",
		"A warband of {count} has left {lair}, heading for {target}. They did not bring gifts.",
		"{lair} has sent {count} raiders toward {target}. Somebody should meet them on the road.",
	],
	"hold_razed": [
		"{lair} has been torn down. No more warbands will march from its gate, and {boss} stands alone in the rubble, furious.",
		"The walls of {lair} are rubble. {boss} has lost their garrison and their patience, but not yet their life.",
	],
	"boss_slain": [
		"{boss} has fallen to {killer}, with {heroes} at their side. The war drums are silent, and for the first time in years, the roads are safe.",
		"{killer} struck the final blow against {boss}. {heroes} will be telling this story in taverns for the rest of their lives, and improving it every time.",
	],
	"castle_lost": [
		"The fort has fallen. The contract is void, history will be unkind, and so will the monsters.",
	],
	# The campaign's later acts.
	"act_begins": [
		"Act {act}: {title}. The Broken Bell Company makes camp in {place}. The quartermaster counts the tents twice and gets a different answer each time.",
		"Act {act}: {title}. The company arrives in {place}, sets up its fort, and hangs the cracked bell over the gate for luck.",
	],
	"veterans": [
		"{heroes} marched with the Captain from the last campaign. They have opinions about how things were done there.",
		"The veterans of the last campaign, {heroes}, have arrived. They are already telling the new recruits how much worse it used to be.",
	],
	"roll_left": [
		"Not every blade could follow the company's banner. {heroes} remain behind, their names entered upon the Veterans' Roll, to wait for word that they are needed again.",
		"The quartermaster has written {heroes} into the Veterans' Roll. They keep their arms and their oaths, and they will answer if the company sends for them.",
	],
	"roll_rejoins": [
		"At first light {hero} rides through the gate, called back from the Veterans' Roll. Old comrades rise from their fires to greet them.",
		"{hero} has answered the summons and returned to the company's service. The road was long, and they say little of it.",
	],
	"roll_released": [
		"The Captain has struck {hero} from the Veterans' Roll and released them from their oath, with thanks. Their tale goes on elsewhere.",
		"{hero} is released from the company's service. The clerk closes their page in the Roll, and the ink is left to dry.",
	],
	"roll_full": [
		"The Veterans' Roll can hold no more names. {hero} has grown tired of waiting and gone to seek service under another banner.",
		"{hero} would wait no longer for the company's call, and their name has been struck from the Veterans' Roll.",
	],
	"research_long_march": [
		"The Long March is planned and provisioned: more wagons, stouter boots, and stores for one more sword. Five heroes may now follow the Captain to each new field.",
	],
	"shrine_devoted": [
		"For a full day the {shrine} has stood alone, and {patron} turns a fuller gaze upon the company. {blessing} burns doubly bright for as long as no rival shrine is raised.",
		"No other patron shares the company's devotion, and {patron} rewards the faithful. The blessing of {blessing} is doubled.",
	],
	"shrine_switched": [
		"The {shrine} rises where the {old} once stood. {heroes} do not forget that the company turned from {patron} so quickly.",
		"{heroes} watched the {shrine} raised in place of the fallen {old}, and their prayers to {patron} go unanswered. Their faith in the Captain has cooled.",
	],
	"power_muster": ["The horn sounds at the {guild}, and {heroes} take up their shields to stand watch over the {target} until tomorrow's dawn."],
	"power_challenge": ["The {guild} has posted an open challenge: {target} is to die. {heroes} have taken up the wager."],
	"power_ride_out": ["{heroes} ride out from the {guild} at the Captain's word, to see what lies beyond the edge of the map."],
	"power_hold_line": ["Word comes down from the {guild}: hold the line. {heroes} plant their feet and will not be moved."],
	"power_volley": ["The {guild} calls a volley, and {heroes} loose as one. The sky goes dark for a moment."],
	"power_vigil": ["The Temple bells ring for a vigil. {heroes} go out to keep watch over {target}, with bandages and prayers."],
	"power_consecrate": ["{heroes} set out from the {guild} with oil and lamp, to consecrate ground the dead have walked too freely."],
	"power_wildfire": ["The fire-bowl of the {guild} flares. {heroes} go to carry Oriel's flame to {target}."],
	"power_wither": ["A bargain is struck in the {guild}. {heroes} go to lay the Hollow Mother's curse upon {target}."],
	"power_word": ["Coin changes hands at the {guild}, and the thieves come back with word of {count} lairs the company had not found. The map is marked."],
	"power_sky_watch": ["{heroes} take wing from the {guild}, to circle on watch until tomorrow."],
	"power_strafe": ["The wyverns of the {guild} are loosed. {heroes} climb high, and then come down."],
	"power_press_gang": ["The {guild} sent a press gang round the docks tonight. One more sword has joined the company, not entirely by choice."],
	"power_open_drill": ["The {guild} opens its lists to all comers at the Captain's expense. {count} heroes put in a morning's hard practice."],
	"power_free_round": ["The Captain stands a round at the {guild}. {count} heroes raise their cups, and old friends grow closer."],
	"challenge_won": ["{hero} has answered the Open Challenge: {monster} lies dead, and the Fencing Hall will hear of little else for a week."],
	"lances_poach": [
		"The Gilded Lances got to {target} first and kept the {reward} gold. Ysolde Marr sends her compliments, and no refund.",
		"While the company's bounty on {target} sat untaken, the Gilded Lances cleared it and pocketed {reward} gold. Ysolde has left a polite note. It's worse than a rude one.",
	],
	"joins_elowen": [
		"Princess Elowen, the late king's youngest, has joined the company as a cleric. She asked to be paid the same as everyone else, then asked what everyone else is paid, then went quiet.",
	],
	"joins_ysolde_letter": [
		"Ysolde Marr rides up to the fort gate alone, with a letter in Hask's hand folded in her glove. \"You lost a village,\" she tells the Captain. \"The Steward sold a kingdom. I can count.\" The Gilded Lances follow her in.",
	],
	"mission_offered": [
		"A job on the side, from {from}: \"{title}\". Nobody is obliged to take it, which is how the Captain knows it will be trouble.",
		"From {from}, this morning: \"{title}\". There is a reward in it for a company with time on its hands.",
		"Pinned up by the fort gate this morning: \"{title}\", by way of {from}. The heroes have read it and are waiting to hear what it pays.",
	],
	"mission_raid": [
		"{count} raiders have come out of the reeds and are marching on {village}. The village bell has not stopped ringing.",
		"The raid on {village} has begun: {count} raiders, in no hurry and in very good spirits.",
	],
	"joins_ysolde": [
		"Ysolde Marr rides up to the fort gate alone and asks to sign on. \"You kept every village standing,\" she tells the Captain. \"The Steward never kept anything.\" The Gilded Lances follow her in.",
	],
	"vaults_sighted": [
		"Scouts find {count} Cinder Vaults smoking on the far fields. Somewhere inside each, a Sovereign Mark is slowly sinking into the ground.",
	],
	"mark_recovered": [
		"{lair} has been broken open, and a Sovereign Mark recovered: {found} of {total}. The war chest feels a little less warm.",
		"A Sovereign Mark comes out of the {lair}, still hot. That's {found} of {total}. The quartermaster has started wearing oven gloves.",
	],
	"interest": [
		"{gold} gold in the war chest has turned to cinders. The Hoard-Mother is collecting, and she does not round down.",
		"The war chest is {gold} gold lighter this morning, and warmer. Morvaunt's interest is due again.",
	],
	"dragon_wakes": [
		"The Steward is dead, and the ground behind the Hoard Gate splits open. {boss} lifts her head, looks at the company and asks, very politely, who is paying.",
	],
	"dragon_slain": [
		"{killer} struck the final blow against {boss}, with {heroes} at their side. The hoard goes dark with her, and the Chronicler runs out of ink.",
	],
	"debt_pay": [
		"The Captain has paid the first crown's debt in full. {boss} counts it twice, signs a new contract and goes back to sleep.",
	],
	"chest_rumour": [
		"A shepherd swears there's a {chest} out in the wilds. He's sworn about dragons too, but this time he drew a map.",
		"Word reaches the fort of a {chest} hidden somewhere past the last milestone. Every Thief in town has suddenly found a reason to go for a walk.",
	],
	"chest_opened": [
		"{hero} prised open a {chest} in the wilds and found {loot}. They've been humming ever since.",
		"{hero} came back from the wilds with {loot} out of a {chest}, and won't say exactly where it was.",
	],
	"chest_trapped": [
		"{hero} opened a {chest} and got a face full of needle-trap for their trouble, plus {loot}. They're calling it even.",
		"The {chest} {hero} found was trapped. They limped home with {loot} and a new respect for Thieves.",
	],
	"grave_robbed": [
		"{hero} dug up the grave of {dead} and came away with {loot}. 'They'd have wanted it used,' says {hero}. Nobody asked {dead}.",
		"The grave of {dead} has been disturbed. {hero} has {loot} and an alibi that changes every time they tell it.",
	],
	"barrow_robbed": [
		"{hero} opened an old barrow in the wilds and found {loot}. Whoever was buried there had excellent taste and no further use for it.",
		"{hero} spent a night digging at an old barrow and came back with {loot} and a great deal of mud.",
	],
	"barrow_woke": [
		"The barrow {hero} robbed had a guardian, and the guardian has woken up. It would like its things back.",
		"Something in the barrow didn't care for {hero}'s digging. It is up and about, and it is cross.",
	],
	"elite_sighted": [
		"Scouts report {elite} has come out of the {lair}. Bigger than the rest, meaner than the rest, and wearing somebody's good boots.",
		"{elite} leads the creatures of the {lair} now. Anyone who brings them down will eat well for a month.",
	],
	"elite_slain": [
		"{elite} is dead, brought down by {hero}, who took {loot} off the body and the best seat at the tavern.",
		"{hero} has seen off {elite}. The {loot} it was carrying now belongs to someone with better manners.",
	],
	"debt_hire": [
		"{boss} has signed on with the Broken Bell Company. Her first request is a larger door at the fort.",
	],
}

const BARKS := {
	"take_bounty": ["{gold} gold? I'm in.", "Point me at it.", "Coin is coin.", "On my way, Captain!"],
	"take_bounty_greedy": ["Finally, real money.", "Mine. All mine.", "I'd have done it for less. Don't tell them."],
	"reject_cheap": ["For THAT much?", "The Captain is cheap.", "I've seen bigger tips."],
	"hunt": ["Something needs killing.", "Glory awaits!", "I'll find my own fun."],
	"rest": ["My feet hurt.", "Nap time.", "Five more minutes."],
	"repair": ["Mind the edge.", "Go gently, she's got a few good years left.", "A little hammering and she's good as new."],
	"shop": ["Ooh, shiny.", "Shopping!", "Time for an upgrade."],
	"drink": ["First round's on me. Second's on you.", "Tavern!", "Just the one."],
	"recalled": ["Coming, Captain!", "Saved by the horn!", "I had them right where I wanted them!"],
	"flee": ["Nope!", "Tactical retreat!", "Not today!", "MUMMY!"],
	"party_formed": ["To us, then!", "Same road, same fire, same share.", "We'll need a better name. Later."],
	"party_joined": ["Room for one more?", "I'll carry the pot.", "Count me in."],
	"party_follow": ["Right behind you!", "Wait for me!", "Lead on.", "Where you go, I go. Within reason."],
	"charge": ["Together, then!", "For the gold, and the glory!", "Now! While they're looking!", "Stay close. I mean it."],
	"kill": ["Next!", "Too easy.", "Ha!", "Stay down."],
	"level_up": ["I feel stronger!", "Level up!", "Ding!"],
	"growth_hint_hp": ["I've stopped feeling the bruises.", "Hit me again. Go on, I barely noticed.", "I could carry two packs now. Don't make me."],
	"growth_hint_atk": ["My grip is getting stronger.", "That swing had something extra in it.", "I hit that one clean through!"],
	"growth_hint_def": ["Barely felt that one.", "They're going to need a bigger club.", "I'm getting hard to dent."],
	"growth_hint_dodge": ["I'm getting quicker on my feet.", "Saw that one coming a mile off.", "Can't hit what isn't there!"],
	"prowl": ["Something's out there. I mean to meet it.", "Back by supper. Probably.", "Too quiet in here.", "Let's see what's about."],
	"explore": ["What's over there?", "Adventure!", "Let's see the map."],
	"near_death": ["That was too close.", "I saw a light...", "Never again."],
	"crit": ["Critical!", "Right in the gap!", "Feel that?", "Clean hit!"],
	"dodge": ["Missed me!", "Too slow!", "Hah!"],
	"promoted": ["I've come into my own!", "A new title, finally.", "Kneel. No, wait, I kneel. You know what I mean."],
	"heal": ["Hold still.", "There, good as new.", "Try not to need me again.", "Deep breath."],
	"dance": ["Up you get!", "On your feet, hero!", "One more round in you yet!", "Watch this!"],
	"graduated": ["I'm a real one now!", "Training's over!", "No more practice dummies!"],
	"new_weapon": ["Look at this {item}!", "Finally, a proper weapon.", "Oh, I like this one."],
	"weapon_broke": ["My {item}!", "Oh, come ON.", "That was my favourite {item}.", "Anyone got a spare?"],
	"rescued": ["{hero}! Never been so glad to see anyone.", "Took your time, {hero}.", "I owe you one, {hero}. Maybe two."],
	"train": ["Again!", "Footwork, footwork.", "One more round."],
	"restless": ["I need some air.", "These walls are closing in.", "Anyone seen the outside lately?", "My boots are getting bored."],
	"fieldwork": ["Hold still, this is for science.", "Now, what happens if I...", "Interesting. Do that again.", "Nobody touch anything."],
	"brawl": ["Who wants some?", "Mind my drink!", "Tavern rules: no biting.", "Ten gold says I win."],
	"brawl_done": ["Good scrap. Who's buying?", "Bit of a bruise. Worth it.", "He'll be fine. Probably.", "Same time tomorrow, lads?"],
	"mine": ["Something shiny in them hills.", "Got my pick. Got my patience. Mostly the pick.", "Rocks don't fight back. Mostly."],
	"mine_dry": ["That's the last of it. Just rock now.", "Well. She's bare.", "Seam's played out. Time to find another."],
	"mine_done": ["A few ounces. Every ounce counts.", "Not bad for a morning's hacking.", "That'll buy a round, if I share. I won't."],
	"fish": ["Line's in. Nobody tell the fish.", "Not the sea, but it'll do.", "Missing the sea. Settling for the pond."],
	"fish_done": ["Dinner! Or a sale. Either way.", "Biggest one yet. You should've seen the one that got away.", "A few fish, a few coins. Honest work, almost."],
	"joy_buccaneer": ["Yo ho. And a bottle of, well, whatever's here.", "Salt and spoils, lads.", "That's a catch worth singing about.", "Pour me one, I earned it."],
	"fieldwork_done": ["Just as I suspected! Mostly.", "That's going in the book.", "Inconclusive. Wonderful!", "Nature has explained itself."],
	"silver_gear": ["Look at the shine on this {item}!", "Silver. I've arrived.", "Tell me this {item} doesn't suit me.", "Someone fetch a mirror."],
	"legend_gear": ["The {item}. They wrote songs about this.", "I'll take good care of it. Promise.", "The {item} fits like it was waiting for me."],
	"trap_spotted": ["Needle in the lock. Cute.", "Nice try, chest.", "Who traps a chest? Amateurs.", "And a false bottom, too!"],
	"trap_sprung": ["OW!", "It BIT me!", "Who traps a chest?!", "Note to self: bring a Thief."],
	"foe_grave_rob": ["They owed the company anyway.", "Call it back taxes.", "Hardly worth the shovel.", "Finders, keepers."],
	"grave_rob": ["Sorry, old friend.", "You won't miss it.", "Waste not.", "Quietly, quietly..."],
	"open_chest": ["Treasure!", "Ooh, a chest!", "Finders keepers!"],
	"mourn": ["Should have been me.", "I'll not forget you.", "Say a word for them, someone.", "Wasn't long enough."],
	"grudge": ["Your kind owes me one.", "Not another one.", "I remember what you did."],
	"scuffle": ["Say that again!", "Step outside!", "You started it!"],
	"toast": ["To absent friends!", "To us, and may it last.", "Another round. For the road."],
	"elated": ["Nothing can touch us today!", "Best day I've had.", "Who's next?"],
	"gloomy": ["Whatever.", "Why do we bother.", "Don't talk to me."],
	"grieve": ["Not them...", "Rest easy, friend.", "This march eats heroes."],
	# A temperament's motive, fed (see HeroAI.feel).
	"joy_duelist": ["Now THAT was a fight.", "Somebody tell the bards.", "Worthy. Barely, but worthy.", "Did everyone see that?"],
	"joy_errant": ["Never been this way before!", "Look at that view.", "Another road ridden.", "I'll be back here someday."],
	"joy_sellsword": ["Pleasure doing business.", "That's the rent sorted.", "Paid in full. My favourite words.", "Coin in hand, song in heart."],
	"joy_warden": ["Not past me, you don't.", "Town's safe. For now.", "All quiet on my watch.", "That's what the walls are for. Me."],
	"joy_marksman": ["Right where I aimed.", "One shot. One.", "Wind was a touch left. Still got it.", "Clean."],
	"joy_scholar": ["Fascinating!", "I must write this down.", "So THAT'S how it works.", "Another page for the notes."],
	"joy_zealot": ["Rest now, poor thing.", "Back to the earth with you.", "The light keeps its promises.", "Go in peace. Quickly."],
	"joy_mercy": ["There. Better?", "No one falls today.", "Hold still, nearly done.", "You'll live. You're welcome."],
	"joy_nightstalker": ["The night is kind to hunters.", "Moon's up. So am I.", "The dark and I get on.", "Owls know my name."],
	"joy_scoundrel": ["Finders keepers.", "That'll fetch a price.", "Nobody was using it.", "Into the pocket it goes."],
	"joy_brute": ["Ha! Who's next?", "That's warmed me up.", "Best fun all week.", "Buy me a drink, someone. I earned it."],
	"joy_performer": ["And they're up!", "Thank you, thank you.", "Encore? Go on then.", "Every hero's a fan eventually."],
}

static func entry(key: String, data: Dictionary, rng: RandomNumberGenerator) -> String:
	var options: Array = ENTRIES.get(key, ["{key}"])
	return (options[rng.randi() % options.size()] as String).format(data)

static func bark(key: String, data: Dictionary, rng: RandomNumberGenerator) -> String:
	var options: Array = BARKS.get(key, ["..."])
	return (options[rng.randi() % options.size()] as String).format(data)
