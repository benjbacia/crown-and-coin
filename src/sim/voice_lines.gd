class_name VoiceLines
## What heroes say out loud when they sign on, pick a fight, run for it and fall, by class and by
## how far they've come: "green" (levels 1 to 4, and every trainee), "seasoned" (level 5 and up)
## and "promoted". The speech bubble shows the line and the view plays its recording.
##
## tools/gen_voices.py reads LINES straight from this file (keep it JSON-shaped: double quotes,
## no trailing commas, no comments inside) and records each line with the class's voices into
## assets/audio/voices/<class>/<m|f>/<key>.ogg, where key is "hired_1" or "<tier>_<event>_<n>".

const EVENTS := ["fight", "flee", "die"]

## What each class sounds like. The lines are written to these, and tools/act_voices.py acts to them.
const PERSONAS := {
	"myrmidon": "Vain and precise: a duelist who thinks every fight is an audience.",
	"cavalier": "Gallant and cocky: a dashing rider who is sure the ballads are about them.",
	"fighter": "Gruff and tough: a hired axe of few words, none of them kind.",
	"knight": "Stern and dutiful: a slow, solid wall who speaks in orders.",
	"archer": "Laconic and dry: a quiet woodsman who would rather shoot than talk.",
	"mage": "Sophisticated and condescending: a scholar who finds everyone else slow.",
	"monk": "Serene and fervent: calm as a bell, until the light needs somebody struck.",
	"shaman": "Menacing: a low, slow voice from the dark that enjoys being feared.",
	"cleric": "Kindly but firm: the company's scolding parent, patient until someone gets hurt.",
	"troubadour": "Theatrical and flirtatious: a show-off who narrates their own legend.",
	"thief": "Underhanded and cruel: a soft-spoken knife who smiles at the wrong moments.",
	"pegasus_knight": "Bright and earnest: a spirited flier, brave and a little breathless.",
	"wyvern_rider": "Harsh and proud: a hard rider on a harder beast, with contempt for anything on foot.",
	"pirate": "Boisterous and roaring: loud, salty and delighted to be anywhere there's plunder.",
	"brigand": "Brutish and dim: a huge, cheerful bully who likes hitting and thinks slowly.",
	"dancer": "Poised and teasing: a performer who treats the battlefield as a stage.",
	"recruit": "Eager and nervous: fresh from the yard, saluting everything.",
	"journeyman": "Plain and grumbling: a working lad learning a trade he didn't pick.",
	"pupil": "Bookish and anxious: a first-year who has read about everything and done none of it.",
}

const LINES := {
"myrmidon": {
	"hired": ["My blade is for hire. My flattery is free.", "You have bought the best sword on the march. Do try to look pleased."],
	"green": {"fight": ["Have at you! Was that right? Have at you!", "Watch closely. I only learned this yesterday."], "flee": ["A fencer knows when to give ground!", "That one doesn't count!"], "die": ["I never... got my flourish in...", "Tell them I looked good."]},
	"seasoned": {"fight": ["Draw. I'll wait.", "Three passes, and you're done."], "flee": ["I decline this duel.", "You are beneath my steel. And much too many."], "die": ["Faster than me. Imagine that.", "A clean cut. I can respect it."]},
	"promoted": {"fight": ["You face a Swordmaster. Savour it.", "One stroke. You will not see it."], "flee": ["I choose my ground. It is not this ground.", "The master bows out. For now."], "die": ["So this is the stroke I never learned.", "Bury the sword. Leave the man."]}
},
"cavalier": {
	"hired": ["Rejoice, Captain! Your cavalry has arrived, and it is me.", "A fine horse, a finer rider. You may thank me later."],
	"green": {"fight": ["Charge! Gallantly! Whoa, girl, whoa!", "Behold, villain, my very first charge!"], "flee": ["A dashing retreat is still dashing!", "We are not fleeing! We are galloping elsewhere!"], "die": ["Do tell them I fell handsomely.", "Not the face... ah. Too late."]},
	"seasoned": {"fight": ["Stand aside, or be ridden over. Your choice!", "Ha! Have you met my lance?"], "flee": ["I shall return, and better dressed!", "Wheel about! Glory can wait an hour!"], "die": ["Unhorsed, at last. How vulgar.", "See my horse is fed. She did the work."]},
	"promoted": {"fight": ["A Paladin rides! Do try to keep up.", "For honour, for glory, and for the look on your face!"], "flee": ["Even I cannot be everywhere. Away!", "Hold my place in the songs. I shall be back."], "die": ["Make the statue taller than I was.", "Gallant to the last. Write that down."]}
},
"fighter": {
	"hired": ["You pay. I hit. That's the deal.", "Axe is sharp. Talk's cheap. Where's the fight?"],
	"green": {"fight": ["Come on, then!", "I'll hit you till one of us stops!"], "flee": ["Too many. I can count that high.", "I ain't dying for this pay!"], "die": ["Hurts more than they said.", "Should've... stuck to farming."]},
	"seasoned": {"fight": ["You. Here. Now.", "I've buried better than you."], "flee": ["Bad odds. I'm off.", "I get paid to fight, not to die."], "die": ["Huh. That one stuck.", "Give my pay... to the widow's fund."]},
	"promoted": {"fight": ["A Warrior's come for you. Stand still.", "I don't ask twice."], "flee": ["Not worth the blood. Mine, I mean.", "I'll be back with a bigger axe."], "die": ["Took enough of you to do it.", "Good scrap. Bury me with the axe."]}
},
"knight": {
	"hired": ["My shield is yours, Captain. It does not move.", "I hold what I am told to hold. Tell me."],
	"green": {"fight": ["Halt! Halt, I say!", "You shall not pass! Sir said so!"], "flee": ["Falling back! In good order! Mostly!", "This armour was not made for running!"], "die": ["I held... as long as I could.", "The line held. Say that it held."]},
	"seasoned": {"fight": ["Through me first.", "Stand fast. This one is mine."], "flee": ["Give ground. Shields up.", "Back to the walls. Slowly."], "die": ["The wall has a gap now.", "Close the line. Without me."]},
	"promoted": {"fight": ["The General holds this ground.", "Form on me. Forward."], "flee": ["Sound the withdrawal. We hold elsewhere.", "A General spends ground, not soldiers."], "die": ["Hold... the line.", "My post is yours now."]}
},
"archer": {
	"hired": ["Name the target.", "I don't miss. I don't chat, either."],
	"green": {"fight": ["Got it. No, wait. Got it.", "Hold still, would you?"], "flee": ["Too close! Much too close!", "Can't shoot what's standing on me!"], "die": ["Should've stayed in the trees.", "Never did find the range."]},
	"seasoned": {"fight": ["There.", "Wind's right. You're not."], "flee": ["Need more ground between us.", "Back to the tree line."], "die": ["Hm. Didn't see that one.", "One arrow left. Keep it."]},
	"promoted": {"fight": ["You won't hear it.", "A Sniper shoots once."], "flee": ["Moving. Far off. Then you die.", "Distance first. Then the arrow."], "die": ["Clean shot. I'd have taken it too.", "The wind's gone still."]}
},
"mage": {
	"hired": ["I accept your commission. Do try not to waste my talents.", "Fire, on request. Conversation costs extra."],
	"green": {"fight": ["Observe. Combustion, I believe.", "Stand still. This is my first field trial."], "flee": ["An unforeseen variable! Retiring!", "The treatise never mentioned this many teeth!"], "die": ["How very... unscholarly.", "I had not finished my thesis."]},
	"seasoned": {"fight": ["Allow me to educate you. Briefly.", "How tiresome. Burn."], "flee": ["I shall continue this lecture from a distance.", "One does not argue with a mob."], "die": ["Fascinating. And rather inconvenient.", "See that my papers are published."]},
	"promoted": {"fight": ["You are about to be a footnote.", "A Sage does not repeat an experiment. Burn."], "flee": ["Wisdom is knowing when to be elsewhere.", "I withdraw. You may keep the smoke."], "die": ["So that is the answer. How dull.", "Burn my notes. No. Publish them."]}
},
"monk": {
	"hired": ["The light walks with you, Captain. So shall I.", "I ask little. Bread, and the wicked to be shown the dawn."],
	"green": {"fight": ["Light, steady my hand!", "Back, shadow! Back, I say!"], "flee": ["The light bids me live!", "I will pray for you. From over there!"], "die": ["Is that the dawn?", "Forgive me. I was new at this."]},
	"seasoned": {"fight": ["Be still. Be gone.", "The light burns clean."], "flee": ["The patient live to pray again.", "I withdraw, in good conscience."], "die": ["Peace, at last.", "The light is warm."]},
	"promoted": {"fight": ["Dawn has come for you.", "Stand in the light, and be unmade."], "flee": ["Even the sun sets. It also rises.", "I go. The morning returns with me."], "die": ["I go where the light goes.", "Morning, without me. So be it."]}
},
"shaman": {
	"hired": ["The dark told me you would come. It tells me many things.", "I will serve. The spirits wish to see how you end."],
	"green": {"fight": ["The spirits are hungry. So am I.", "Come closer. They want a look at you."], "flee": ["The shadows say not tonight.", "They will remember your face. So will I."], "die": ["So cold... they lied about the cold.", "The dark has me. It is not gentle."]},
	"seasoned": {"fight": ["Your shadow belongs to me now.", "Scream. The night enjoys it."], "flee": ["The dark keeps what is its own.", "Follow me in, if you dare."], "die": ["I will wait for you. Below.", "Hush. The owls are listening."]},
	"promoted": {"fight": ["The old dark wakes, and it knows your name.", "Root and bone. Take them."], "flee": ["The forest opens for me. It will close on you.", "Walk into my wood. Please."], "die": ["Plant me deep. I will grow back.", "The roots have me. Mind where you tread."]}
},
"cleric": {
	"hired": ["I mend what your heroes break, Captain. They break a great deal.", "Bandages, blessings, and a stern word. In that order."],
	"green": {"fight": ["Shoo! Away with you!", "I am a healer, but I have a staff!"], "flee": ["I can't mend anyone from inside a wolf!", "Somebody mind the healer!"], "die": ["Who mends the mender?", "Look after one another. Promise me."]},
	"seasoned": {"fight": ["Not my patients, you don't.", "I'll mend you after. Maybe."], "flee": ["Wounded, with me! Come along!", "No use to anyone dead. Off we go!"], "die": ["Is everyone else on their feet? Good.", "Keep your bandages dry, all of you."]},
	"promoted": {"fight": ["The Bishop forbids it.", "Begone, and repent on the way."], "flee": ["To the chapel, children. Quickly now.", "Fall back, and pray as you run."], "die": ["Blessings on you all. Even the fools.", "My flock will manage. They must."]}
},
"troubadour": {
	"hired": ["Your company lacked a song, Captain. You're welcome.", "I ride, I heal, I sing. Applause is optional, but noticed."],
	"green": {"fight": ["This verse is called Get Back!", "Careful! I'm armed, and rather charming!"], "flee": ["Exit, pursued by everything!", "The ballad will leave this part out!"], "die": ["Somebody... finish my song.", "A sad verse. Shorter than I hoped."]},
	"seasoned": {"fight": ["And now, the part with the drums!", "Ride on, and mind the chorus!"], "flee": ["Every good ballad has a chase!", "Away! I'll make it sound braver later!"], "die": ["The last note is always quiet.", "Sing it slowly. I was rather good."]},
	"promoted": {"fight": ["The Valkyrie rides! Sing, you dogs, sing!", "To battle, in full chorus!"], "flee": ["Even a legend takes an interval!", "Hold the final verse. I shall return."], "die": ["Carry me into the song.", "Ride on. Remember the tune."]}
},
"thief": {
	"hired": ["Everyone has a price, Captain. Yours was low.", "I'll do your dirty work. I do enjoy it."],
	"green": {"fight": ["Turn around. It's easier in the back.", "Hold still. I'm new at the quiet part."], "flee": ["I was never here. Neither was your purse.", "Let the others bleed for it."], "die": ["Cheated. Me, of all people.", "Don't touch my pockets..."]},
	"seasoned": {"fight": ["Shh. This only hurts a great deal.", "Your purse, then your life. I'm thorough."], "flee": ["Not for what you're paying.", "Let the brave ones die. I'm off."], "die": ["Caught. How embarrassing.", "I hope it costs you to bury me."]},
	"promoted": {"fight": ["Nothing personal. Well. A little.", "You were dead when I walked in."], "flee": ["A corpse collects no fee.", "I'll finish you some other night. Sleep well."], "die": ["Out-knifed. There's a thing.", "Check the wine. I always leave something."]}
},
"pegasus_knight": {
	"hired": ["Wings saddled, lance ready! Where do we fly?", "From up there I can see your whole march, Captain. It's lovely!"],
	"green": {"fight": ["Dive! Dive! Not so steep!", "Here we come! Mind the hooves!"], "flee": ["Up! Up, up, up!", "Higher! They can't fly! Can they fly?"], "die": ["Fly home, sweet girl. Go on.", "The sky's so far up."]},
	"seasoned": {"fight": ["From above! Now!", "Wings out, lance down!"], "flee": ["Into the clouds!", "Climb! They can't follow!"], "die": ["Falling. Just this once.", "Keep flying, my love."]},
	"promoted": {"fight": ["The Sky Knight descends!", "From the heavens, with my compliments!"], "flee": ["Regroup above the clouds!", "The sky is mine. I'll be back through it."], "die": ["Wings folded.", "Take me up, one last time."]}
},
"wyvern_rider": {
	"hired": ["My wyvern eats what I kill. Keep us both busy.", "I don't salute. The beast doesn't either."],
	"green": {"fight": ["Bite them! Them, you brute, them!", "Down! Teeth first!"], "flee": ["Up, curse you, up!", "Fly, you ugly lizard, fly!"], "die": ["Go wild again, old brute.", "Dropped. By my own mount."]},
	"seasoned": {"fight": ["Teeth and steel. Go.", "Crawl, ground-walker."], "flee": ["Pull up. Now.", "We'll dive again when they blink."], "die": ["Good beast. Go.", "Eat well tonight. Not me."]},
	"promoted": {"fight": ["A Dragoon falls on you like a hammer.", "Look up. Last thing you'll see."], "flee": ["Climb. Let them tire.", "The sky keeps us. For the moment."], "die": ["Last dive.", "Feed him well. He earned it."]}
},
"pirate": {
	"hired": ["Ha! A land job! Where's the rum, and who gets robbed?", "Signed and sworn, Captain! I'll take my share in gold. And rum."],
	"green": {"fight": ["Come here, ye soggy lubber!", "I'll split ye like a rum barrel!"], "flee": ["Abandon ship! There's no ship! Abandon it anyway!", "Every hand for themselves!"], "die": ["Save my place below, Davy.", "Pour one on the sand for me."]},
	"seasoned": {"fight": ["Yarr! No quarter!", "Taste my axe, ye barnacle!"], "flee": ["Hoist sail! We're leaving!", "We'll come about with the tide!"], "die": ["Down to the locker.", "Drink the rum. Don't waste it on my grave."]},
	"promoted": {"fight": ["Berserker aboard! Run, ye dogs!", "Blood and rum! Ha ha!"], "flee": ["Even the mad can swim for it!", "I'll be back, ye scurvy lot!"], "die": ["The tide's got me.", "Mark my grave with a bottle. A full one."]}
},
"brigand": {
	"hired": ["You got coin. I got a club. Good.", "Me big. You pay. Easy."],
	"green": {"fight": ["Smash!", "Me flatten you!"], "flee": ["Too pointy! Go!", "Run now! Think later!"], "die": ["Ow. That one hurt big.", "Didn't get dinner."]},
	"seasoned": {"fight": ["Who wants a bonk? You? You.", "Come here, little one."], "flee": ["Back later. With friends.", "Not today. Head hurts."], "die": ["Good brawl. Good brawl.", "Tired now. Sleep here."]},
	"promoted": {"fight": ["Marauder here! Start running!", "I crush you flat. Then flatter."], "flee": ["Even I ain't that thick! Run!", "Back off! I mean me! I back off!"], "die": ["Best fight I ever had.", "Tell them I was the biggest."]}
},
"dancer": {
	"hired": ["A stage is a stage, Captain. Even this one.", "I dance, they fight better. Do keep up."],
	"green": {"fight": ["Step, step, and turn! Oh, dodge!", "Not the face! I work with the face!"], "flee": ["Exit, stage left!", "This number is over!"], "die": ["Did they clap?", "The curtain. So soon."]},
	"seasoned": {"fight": ["Watch my feet, not my knives.", "Shall we dance, you great brute?"], "flee": ["A turn, a bow, and away!", "Every show needs an exit."], "die": ["A final bow.", "The music's stopped."]}
},
"recruit": {
	"hired": ["Recruit reporting, sir! Captain! Sir!", "I've been practising! On a sack! A big one!"],
	"green": {"fight": ["For the Crown! I think!", "Pointy end forward! Pointy end forward!"], "flee": ["Sergeant! Sergeant!", "They never drilled us for this!"], "die": ["Tell my mum I was brave.", "First day. Oh."]}
},
"journeyman": {
	"hired": ["Journeyman. I work for food and the experience. Mostly food.", "Still learning. Don't stand too close."],
	"green": {"fight": ["Like they showed me. Chop!", "Here goes nothing."], "flee": ["This is above my wage!", "Not ready! Not ready!"], "die": ["Never did finish my training.", "Oh, bother."]}
},
"pupil": {
	"hired": ["A real expedition! I've packed spare quills!", "First year, top marks. I'm very eager. Is that too eager?"],
	"green": {"fight": ["Page twelve! Fire! Go!", "I know this one! I think I know this one!"], "flee": ["Master! Master, help!", "That was not in the lesson!"], "die": ["I never graduated.", "Tell the masters I tried."]}
}
}

## How far a hero has come, for which lines they speak.
static func tier(h: Hero) -> String:
	if h.promoted:
		return "promoted"
	if h.level >= 5 and not h.class_data().has("trainee"):
		return "seasoned"
	return "green"

## Picks a line for this hero: {"key": "green_fight_2", "text": "..."}, or {} if their class has none.
static func pick(h: Hero, event: String, rng: RandomNumberGenerator) -> Dictionary:
	var cls: Dictionary = LINES.get(h.type_id, {})
	if cls.is_empty():
		return {}
	var options: Array
	var prefix: String
	if event == "hired":
		options = cls["hired"]
		prefix = "hired"
	else:
		var t := tier(h)
		options = cls[t][event]
		prefix = "%s_%s" % [t, event]
	var i := rng.randi() % options.size()
	return {"key": "%s_%d" % [prefix, i + 1], "text": options[i]}
