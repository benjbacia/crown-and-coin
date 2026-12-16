class_name Scenes
## Spoken scenes: short exchanges with portraits, shown before an act's briefing.
## "who" names a speaker in SPEAKERS. The Captain never speaks; the others talk to them.

const SPEAKERS := {
	"hask": {"name": "Hask Tinwright", "role": "Quartermaster of the Broken Bell", "class": "fighter", "tier": "iron", "seed": 57},
	"vell": {"name": "Orrin Vell", "role": "Envoy of the High Kingdom", "class": "knight", "tier": "silver", "seed": 23},
}

## Act number -> the scene played before that act's briefing.
const OPENING := {
	1: [
		{"who": "vell", "text": "Captain. By order of the Exchequer, the Broken Bell Company is granted the holding of the Bramble Marches, for one year or until the Crown says otherwise. The fort is lent, not given. The Crown will want it back as it was."},
		{"who": "vell", "text": "Your wage is the march's taxes. Whatever the villages pay, you may keep. They have paid nothing in four years, so I would not spend it yet."},
		{"who": "hask", "text": "He's right about the villages. Half of them don't know there's a Crown. Send someone round to say hello and they'll start paying."},
		{"who": "vell", "text": "There is also Varga Blackspire. He has taken the old hold at the far end of the march, and he collects the taxes there himself. The Crown would count his removal as a kindness."},
		{"who": "hask", "text": "Same as every job, Captain. You don't order anyone about. Build a hall and swords come looking for work. Pin gold to a job and whoever wants the gold goes and does it."},
		{"who": "hask", "text": "Pay too little and they laugh at you. Pay too much and we're eating boot leather by spring. I've done both. The boot leather is worse."},
		{"who": "vell", "text": "I shall report that the contract is accepted. The Exchequer thanks you for your service, which it has not yet received. Good day."},
		{"who": "hask", "text": "Charming man. Right, Captain. Let's see if this one pays."},
	],
}

static func opening(act: int) -> Array:
	return OPENING.get(act, [])
