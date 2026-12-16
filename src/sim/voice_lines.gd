class_name VoiceLines
## What heroes say out loud when they sign on, pick a fight, run for it and fall, by class and by
## how far they've come: "green" (levels 1 to 4, and every trainee), "seasoned" (level 5 and up)
## and "promoted". The speech bubble shows the line and the view plays its recording.
##
## tools/gen_voices.py reads LINES straight from this file (keep it JSON-shaped: double quotes,
## no trailing commas, no comments inside) and records each line with the class's voices into
## assets/audio/voices/<class>/<m|f>/<key>.ogg, where key is "hired_1" or "<tier>_<event>_<n>".

const EVENTS := ["fight", "flee", "die"]

const LINES := {
"myrmidon": {
	"hired": ["Steel's sharp, boots are laced. Let's dance.", "I'm quick, I'm cheap, and I'm mostly modest."],
	"green": {"fight": ["En garde! I think. Yes, en garde!", "Hold still, I'm still learning the fancy bit."], "flee": ["Footwork! Backwards footwork!", "I'll finish this duel later!"], "die": ["My form was perfect...", "Tell them I was fast."]},
	"seasoned": {"fight": ["Draw, if you have anything to draw.", "Too slow, friend. Much too slow."], "flee": ["Strategic withdrawal. Very elegant.", "Not my duel. Not today."], "die": ["Finally... someone faster.", "A good fight. Not a good end."]},
	"promoted": {"fight": ["The Swordmaster greets you. Briefly.", "One cut. You won't see it."], "flee": ["Even masters pick their moment.", "I yield the field. Only the field."], "die": ["The blade... goes on without me.", "Remember the cut, not the fall."]}
},
"cavalier": {
	"hired": ["My horse and I are at your service, Captain.", "Point the lance, I'll do the galloping."],
	"green": {"fight": ["Charge! Steady, girl, steady!", "Lance down! Oh, the other end!"], "flee": ["Turn about! Turn about!", "Hyah! Away, away!"], "die": ["Look after my horse...", "Fell off... at last..."]},
	"seasoned": {"fight": ["Ride them down!", "Make way for the lance!"], "flee": ["Wheel away! We'll come round again!", "Fall back to the lines!"], "die": ["Ride on without me...", "The road ends here, old friend."]},
	"promoted": {"fight": ["By oath and by lance! Charge!", "A Paladin does not miss a charge."], "flee": ["Even the faithful must regroup.", "We withdraw with honour!"], "die": ["My oath... is kept.", "Carry my banner home..."]}
},
"fighter": {
	"hired": ["Pay me on time and I'll hit whatever you like.", "Fighter. Big axe. Small bill."],
	"green": {"fight": ["Oi! You! Come here!", "Swing first, ask later!"], "flee": ["Nope! Too many!", "I'm not paid enough for this!"], "die": ["Should've... asked for more...", "Ow. Right. That's it, then."]},
	"seasoned": {"fight": ["Right. Who wants the axe?", "Come and earn your scars."], "flee": ["Time to get gone!", "Running costs extra, by the way!"], "die": ["Spend my wages... on a good round...", "Not bad... for a hired arm..."]},
	"promoted": {"fight": ["A Warrior's here! Line up!", "I've chopped bigger than you before breakfast."], "flee": ["Even I know when to scarper!", "Back off! I'll be back, angrier!"], "die": ["Finally... a fair price.", "Tell the tavern... drinks on me."]}
},
"knight": {
	"hired": ["Shield up. Wall up. I'm yours, Captain.", "Nothing gets past me. Slowly, but nothing."],
	"green": {"fight": ["Halt! In the name of the Crown!", "Behind me! Everyone, behind me!"], "flee": ["Retreat! In good order! Mostly!", "This armour is very heavy to run in!"], "die": ["Held... as long as I could...", "Tell them... the line held."]},
	"seasoned": {"fight": ["You'll go through me first.", "Stand fast. I've got this one."], "flee": ["Fall back to the walls!", "Give ground, but keep your shields up!"], "die": ["The wall... has a gap now.", "Close the line... without me."]},
	"promoted": {"fight": ["The General holds this ground!", "Form up on me! Advance!"], "flee": ["Sound the withdrawal! We hold elsewhere!", "Every General knows when to fall back."], "die": ["Hold... the line...", "My post... is yours now."]}
},
"archer": {
	"hired": ["Name a target. I'll name the knot it's tied with.", "Bow's strung. Where's the trouble?"],
	"green": {"fight": ["Loose! Wait, aim, then loose!", "Got one in my sights!"], "flee": ["Too close! Way too close!", "Out of arrows, out of here!"], "die": ["Should've... stayed further back...", "Missed... the last one..."]},
	"seasoned": {"fight": ["Hold still. There.", "Wind's right. You're done."], "flee": ["Need distance! Lots of distance!", "Can't shoot what's on top of me!"], "die": ["One last... shot...", "Never saw... that coming..."]},
	"promoted": {"fight": ["The Sniper never shoots twice.", "Between the eyes. As promised."], "flee": ["Repositioning. Far away.", "Range is my friend. Running gets me range."], "die": ["Clean shot... I'll give you that...", "The wind... has gone still..."]}
},
"mage": {
	"hired": ["Excellent. A field study, and paid!", "I bring fire, footnotes, and very little armour."],
	"green": {"fight": ["Fire! Er, fire, please!", "I've read about you! Hold still!"], "flee": ["This wasn't in the book!", "Theory says run!"], "die": ["Should have... studied armour...", "Interesting... very... interesting..."]},
	"seasoned": {"fight": ["Let's test a hypothesis. You, burning.", "Stand back. This one's volatile."], "flee": ["Research suggests I leave!", "Retreat is a valid experiment!"], "die": ["Finish my notes... someone...", "So that's... what it's like..."]},
	"promoted": {"fight": ["The Sage has an answer for you. It's fire.", "Kneel before applied scholarship!"], "flee": ["Even wisdom recommends distance.", "I've seen how this ends. Not here."], "die": ["The last lesson... is mine...", "Burn the notes... no, keep them..."]}
},
"monk": {
	"hired": ["The light sent me. Also your coin did.", "I will walk with you, Captain, and pray loudly."],
	"green": {"fight": ["Light, guide my hand!", "Back, shadow!"], "flee": ["Patience... from far away!", "The light says go!"], "die": ["Into the light... I hope...", "Forgive me... I tried..."]},
	"seasoned": {"fight": ["Be still, and be gone.", "The light burns clean."], "flee": ["A wise monk lives to pray again.", "I withdraw, with serenity!"], "die": ["Peace... at last...", "The light... is warm..."]},
	"promoted": {"fight": ["The Lightbringer has come for you.", "Stand in the light, and fall."], "flee": ["The dawn will come again. I will return with it.", "Even the sun sets, friends!"], "die": ["Dawn... without me...", "I go... where the light goes..."]}
},
"shaman": {
	"hired": ["The moon said you'd ask. Very well.", "I'll walk your roads. At night, mostly."],
	"green": {"fight": ["Spirits, bite!", "Darkness, help me out here!"], "flee": ["The shadows say run!", "Too bright! Too many!"], "die": ["The dark... takes me home...", "Spirits... I'm coming..."]},
	"seasoned": {"fight": ["The night has teeth. Meet them.", "Your shadow belongs to me now."], "flee": ["Into the dark! Quickly!", "The moon will hide me."], "die": ["Quiet now... quiet...", "The owls... will remember..."]},
	"promoted": {"fight": ["The Druid wakes the old dark!", "Root and shadow, bind them!"], "flee": ["The forest will take me in.", "The wood remembers the way out."], "die": ["Back to the roots...", "The old dark... is kind..."]}
},
"cleric": {
	"hired": ["I'll keep them standing, Captain. Mostly.", "Bandages, blessings, and a stern word for idiots."],
	"green": {"fight": ["Stay back, you brute!", "I'm a healer, but I will hit you!"], "flee": ["Help! Healer down! Nearly!", "I can't heal anyone from in there!"], "die": ["Who's going to... heal me...", "Look after... each other..."]},
	"seasoned": {"fight": ["Nobody hurts my people.", "Mend first, then mallet."], "flee": ["Fall back! Wounded with me!", "I'm no use dead. Running!"], "die": ["Everyone's... still breathing?", "Good... no one else fell..."]},
	"promoted": {"fight": ["The Bishop will not allow it!", "By the gods' good grace, begone!"], "flee": ["To the chapel! All of you!", "Retreat, and pray as you go!"], "die": ["Blessings... on you all...", "My flock... will be fine..."]}
},
"troubadour": {
	"hired": ["Pay me in coin and I'll pay you in ballads.", "A song for every hero! Even the short ones."],
	"green": {"fight": ["This verse is called: Get Away From Me!", "Back! I'm armed with a lute!"], "flee": ["Exit, pursued by everything!", "Not a heroic ballad! Run!"], "die": ["Finish... my song...", "A sad verse... for me..."]},
	"seasoned": {"fight": ["Ride on, and sing!", "This is the bit with the drums!"], "flee": ["Every ballad has a chase scene!", "Ride, ride, ride away!"], "die": ["The last note... is always quiet...", "Sing it... slowly..."]},
	"promoted": {"fight": ["The Valkyrie rides! Sing it loud!", "To battle, with a chorus!"], "flee": ["Even legends need an interlude!", "Away! The final verse can wait!"], "die": ["Carry me... into the song...", "Ride on... and remember the tune..."]}
},
"thief": {
	"hired": ["Hired? Me? Lovely. I'll keep my hands to myself.", "You won't regret this. Check your purse, though."],
	"green": {"fight": ["Stab first, run second!", "I'm small, but I'm pointy!"], "flee": ["Not worth it! Not worth it!", "I was never here!"], "die": ["Bury me... with my loot...", "Should've... picked another pocket..."]},
	"seasoned": {"fight": ["Your purse or your life. I'll take both.", "Never saw me, did you?"], "flee": ["Smoke and mirrors! Bye!", "Gone, like your wallet."], "die": ["Caught... at last...", "Don't... check my pockets..."]},
	"promoted": {"fight": ["The Assassin sends regards.", "Shh. It's already done."], "flee": ["Vanishing now. Don't follow.", "Into the shadows. Bye-bye."], "die": ["One last... trick...", "No more... shadows..."]}
},
"pegasus_knight": {
	"hired": ["Wings saddled! Where do we fly, Captain?", "From up there, I can see your whole march!"],
	"green": {"fight": ["Dive! Dive! Oh, not that steep!", "From the sky! Here we come!"], "flee": ["Up, up and away!", "Climb! Climb!"], "die": ["Fly home... without me...", "The sky... so far..."]},
	"seasoned": {"fight": ["Strike from above!", "Wings out, lance down!"], "flee": ["Take to the clouds!", "Higher! They can't follow!"], "die": ["Falling... finally...", "Keep flying, my love..."]},
	"promoted": {"fight": ["The Sky Knight descends!", "From the heavens, for the Crown!"], "flee": ["Into the clouds! Regroup above!", "The sky is mine. I'll be back."], "die": ["Wings... folded...", "Carry me... to the clouds..."]}
},
"wyvern_rider": {
	"hired": ["My wyvern bites. So do I. When do we start?", "Feed the beast, pay the rider. Simple."],
	"green": {"fight": ["Bite them, not me! Them!", "Wyvern, attack! Please!"], "flee": ["Up! Get us up!", "Wrong way, you lizard! Fly!"], "die": ["Fly free... you ugly thing...", "Not even... a good meal..."]},
	"seasoned": {"fight": ["Teeth and steel! Go!", "Down they go!"], "flee": ["Wings! Now!", "Pull up, pull up!"], "die": ["Off you go... wild again...", "Good beast... good beast..."]},
	"promoted": {"fight": ["The Dragoon strikes!", "From the sky, like a hammer!"], "flee": ["Climb, and wait for them to blink!", "We'll dive again soon enough!"], "die": ["Feed him... well...", "Last dive..."]}
},
"pirate": {
	"hired": ["Signed on! Where's the grog and who's the enemy?", "Avast! A land job! How novel!"],
	"green": {"fight": ["Have at ye, landlubber!", "I'll split ye like a barrel!"], "flee": ["Abandon ship! Er, land!", "Every pirate for themselves!"], "die": ["Davy Jones... wait for me...", "Bury me... at sea... or near some..."]},
	"seasoned": {"fight": ["Board 'em, lads! Er, me!", "Taste my axe, bilge rat!"], "flee": ["Hoist sail! Run for it!", "We'll come about later!"], "die": ["Down... to the locker...", "Drink one... for me..."]},
	"promoted": {"fight": ["Berserker! Out of my way!", "Blood and grog! Charge!"], "flee": ["Even the mad know when to swim!", "Retreat! For now, ye dogs!"], "die": ["The tide... takes me...", "Mark my grave... with a bottle..."]}
},
"brigand": {
	"hired": ["Coin's coin. I'll smash what you point at.", "Big fella for hire. Very big. Cheap."],
	"green": {"fight": ["Smash!", "Oi! I'm gonna flatten you!"], "flee": ["Nope! Too pointy!", "Leg it! Leg it!"], "die": ["Didn't... even get dinner...", "Ow... big ow..."]},
	"seasoned": {"fight": ["Who's next for a bonk?", "Hah! Come here, little one!"], "flee": ["Back later! With mates!", "Not today, sunshine!"], "die": ["Good brawl... good brawl...", "Buy me... a drink... later..."]},
	"promoted": {"fight": ["The Marauder's here! Run!", "I'll crush you flat, then flatter!"], "flee": ["Even I'm not that stupid! Run!", "Back off! Back off!"], "die": ["Best fight... of my life...", "Tell 'em... I was the biggest..."]}
},
"dancer": {
	"hired": ["A stage is a stage, Captain. Even a battlefield.", "I dance, they fight better. Everyone wins."],
	"green": {"fight": ["Ooh! Step, step, dodge!", "Not the face! Not the face!"], "flee": ["Exit stage left!", "This number's over!"], "die": ["Curtain... call...", "Did they... clap?"]},
	"seasoned": {"fight": ["Watch my feet, not my knives!", "Shall we dance, you brute?"], "flee": ["Pirouette, and away!", "Every show needs an exit!"], "die": ["Final bow...", "The music... stopped..."]}
},
"recruit": {
	"hired": ["Recruit reporting for duty, sir! Captain! Sir!", "I've been practising! On a sack! A big sack!"],
	"green": {"fight": ["For the Crown! I think!", "Pointy end forward! Pointy end forward!"], "flee": ["Sergeant! Sergeant! Help!", "They didn't train us for this!"], "die": ["Tell my mum... I was brave...", "First day... last day..."]}
},
"journeyman": {
	"hired": ["Journeyman, at your service! Learning on the job!", "I'll work for food and experience. Mostly food."],
	"green": {"fight": ["Like they showed me! Chop!", "Here goes nothing!"], "flee": ["Not ready! Not ready!", "This is above my pay!"], "die": ["Never... finished training...", "Should've... stayed an apprentice..."]}
},
"pupil": {
	"hired": ["A real expedition! I've packed spare quills!", "Pupil, first year. I'm very eager. Too eager?"],
	"green": {"fight": ["Fire spell! Page twelve! Go!", "I've got this! I haven't got this!"], "flee": ["Teacher! Teacher, help!", "Not in the syllabus!"], "die": ["I didn't... graduate...", "Tell the masters... I tried..."]}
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
