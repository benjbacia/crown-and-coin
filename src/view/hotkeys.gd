class_name Hotkeys
## Every keyboard shortcut in one place, so the buttons, tooltips and help panel
## always agree with what the keys actually do. The player can rebind them in
## Settings > Controls; Settings saves the ones that differ from the defaults.

## Action -> default key. Builds are "build:<type>", flags "flag:<type>".
const DEFAULTS := {
	"build:fencing_hall": KEY_Z, "build:cavalry_stable": KEY_X, "build:fighters_guild": KEY_C,
	"build:market": KEY_V, "build:tavern": KEY_B, "build:guard_tower": KEY_N,
	"flag:attack": KEY_1, "flag:explore": KEY_2, "flag:defend": KEY_3, "flag:escort": KEY_4, "flag:rescue": KEY_5, "flag:keepout": KEY_6,
	"recruit": KEY_R,
	"raise": KEY_G,          # +50 gold, Shift for +200
	"withdraw": KEY_DELETE,
	"next_hero": KEY_TAB,    # Shift+Tab goes back
	"castle": KEY_H,
	"monarch": KEY_M,        # ride out / select the Captain / ride home
	"pause": KEY_SPACE,
	"slower": KEY_BRACKETLEFT,
	"faster": KEY_BRACKETRIGHT,
	"rotate_left": KEY_Q,
	"rotate_right": KEY_E,
	"pan_up": KEY_W, "pan_left": KEY_A, "pan_down": KEY_S, "pan_right": KEY_D,
	"codex": KEY_K,          # the field book: every class and monster
	"inventory": KEY_I,      # the selected hero's pack
	"map": KEY_F,            # the large map, with regions and landmarks named
	"help": KEY_F1,
}
## Keys that can't be bound: Esc always cancels and opens the menu.
const RESERVED := [KEY_ESCAPE]
const SPEEDS := [0.0, 1.0, 2.0, 4.0]

static var _keys: Dictionary = DEFAULTS.duplicate()

static func key(action: String) -> int:
	return int(_keys.get(action, DEFAULTS.get(action, KEY_NONE)))

static func build_key(t: String) -> int:
	return key("build:" + t)

static func flag_key(t: String) -> int:
	return key("flag:" + t)

## The action bound to this key, or "".
static func action_for(k: int) -> String:
	if k == KEY_NONE:
		return ""
	for a: String in _keys:
		if int(_keys[a]) == k:
			return a
	return ""

## Binds a key to an action. If another action had that key, it takes this action's old key,
## so nothing is ever left unbound. Returns the action that was swapped, or "".
static func rebind(action: String, k: int) -> String:
	if not DEFAULTS.has(action) or RESERVED.has(k) or k == KEY_NONE:
		return ""
	var other := action_for(k)
	if other == action:
		return ""
	if other != "":
		_keys[other] = key(action)
	_keys[action] = k
	return other

static func reset_all() -> void:
	_keys = DEFAULTS.duplicate()

## Takes saved bindings, ignoring unknown actions and any that would clash.
static func load_bindings(saved: Dictionary) -> void:
	reset_all()
	for a: String in saved:
		if DEFAULTS.has(a):
			rebind(a, int(saved[a]))

## Actions whose key differs from the default.
static func changed_bindings() -> Array:
	return _keys.keys().filter(func(a: String) -> bool: return key(a) != int(DEFAULTS[a]))

## The key label for a building's hotkey, or "" if it has none.
static func build_key_name(t: String) -> String:
	return name_of(build_key(t)) if DEFAULTS.has("build:" + t) else ""

static func name_of(k: int) -> String:
	return OS.get_keycode_string(k)

## What an action does, for the help panel and the Controls list.
static func describe(action: String) -> String:
	if action.begins_with("build:"):
		var t := action.substr(6)
		return "Build %s (%dg)" % [Defs.BUILDINGS[t]["name"], Defs.BUILDINGS[t]["cost"]]
	if action.begins_with("flag:"):
		return "Place %s flag" % Defs.FLAG_TYPES[action.substr(5)]["name"]
	match action:
		"recruit": return "Recruit a hero at the selected guild"
		"raise": return "Raise the selected bounty by 50 (Shift: 200) gold"
		"withdraw": return "Withdraw the selected bounty (no refund)"
		"next_hero": return "Select the next hero (Shift: previous)"
		"castle": return "Jump to the fort"
		"monarch": return "Ride out in person, select the Captain, or ride home"
		"pause": return "Pause or resume"
		"slower": return "Slower"
		"faster": return "Faster"
		"rotate_left": return "Rotate the camera left"
		"rotate_right": return "Rotate the camera right"
		"pan_up": return "Pan the camera up"
		"pan_left": return "Pan the camera left"
		"pan_down": return "Pan the camera down"
		"pan_right": return "Pan the camera right"
		"codex": return "Open the field book: every hero class and monster, with lore and typing"
		"inventory": return "Open or close the selected hero's pack: what they wield, wear and carry"
		"map": return "Open or close the large map, with regions and landmarks named"
		"help": return "Show or hide the hotkey list"
	return action

## Rows for the help panel: [keys, what they do]
static func help_rows() -> Array:
	var rows: Array = []
	for a: String in DEFAULTS:
		if a.begins_with("build:") or a.begins_with("flag:"):
			rows.append([name_of(key(a)), describe(a)])
	rows.append_array([
		[name_of(key("recruit")), describe("recruit")],
		[name_of(key("raise")) + " / Shift+" + name_of(key("raise")), "Raise the selected bounty by 50 / 200 gold"],
		[name_of(key("withdraw")), describe("withdraw")],
		[name_of(key("next_hero")) + " / Shift+" + name_of(key("next_hero")), "Select the next / previous hero"],
		[name_of(key("castle")), describe("castle")],
		[name_of(key("monarch")), describe("monarch")],
		["Right-click (the Captain selected)", "Walk there, or attack the monster or lair"],
		[name_of(key("pause")), "Pause or resume"],
		["%s  /  %s" % [name_of(key("slower")), name_of(key("faster"))], "Slower / faster"],
		["%s %s %s %s, arrows, right-drag" % [name_of(key("pan_up")), name_of(key("pan_left")), name_of(key("pan_down")), name_of(key("pan_right"))], "Pan the camera"],
		["%s / %s" % [name_of(key("rotate_left")), name_of(key("rotate_right"))], "Rotate the camera"],
		["Mouse wheel", "Zoom"],
		["Esc / right-click", "Cancel placement, or deselect"],
		["Shift + click", "Place several buildings of the same kind"],
		[name_of(key("map")), describe("map")],
		[name_of(key("codex")), describe("codex")],
		[name_of(key("inventory")), describe("inventory")],
		[name_of(key("help")), "Show or hide this list"],
		["", "Change any of these in Menu > Settings > Controls."],
	])
	return rows
