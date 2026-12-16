class_name Hotkeys
## Every keyboard shortcut in one place, so the buttons, tooltips and help panel
## always agree with what the keys actually do.

const BUILD := {
	"fencing_hall": KEY_Z, "cavalry_stable": KEY_X, "fighters_guild": KEY_C,
	"market": KEY_V, "tavern": KEY_B, "guard_tower": KEY_N,
}
const FLAG := {"attack": KEY_1, "explore": KEY_2, "defend": KEY_3, "escort": KEY_4, "rescue": KEY_5, "keepout": KEY_6}
const RECRUIT := KEY_R
const RAISE := KEY_G          # +50 gold, Shift+G for +200
const WITHDRAW := KEY_DELETE
const NEXT_HERO := KEY_TAB    # Shift+Tab goes back
const CASTLE := KEY_H
const MONARCH := KEY_M        # ride out / select the monarch / ride home
const PAUSE := KEY_SPACE
const SLOWER := KEY_BRACKETLEFT
const FASTER := KEY_BRACKETRIGHT
const ROTATE_LEFT := KEY_Q
const ROTATE_RIGHT := KEY_E
const HELP := KEY_F1
const CODEX := KEY_K           # the field book: every class and monster
const SPEEDS := [0.0, 1.0, 2.0, 4.0]

## The key label for a building's hotkey, or "" if it has none.
static func build_key_name(t: String) -> String:
	return name_of(BUILD[t]) if BUILD.has(t) else ""

static func name_of(k: int) -> String:
	return OS.get_keycode_string(k)

## Rows for the help panel: [keys, what they do]
static func help_rows() -> Array:
	var rows: Array = []
	for t in BUILD:
		rows.append([name_of(BUILD[t]), "Build %s (%dg)" % [Defs.BUILDINGS[t]["name"], Defs.BUILDINGS[t]["cost"]]])
	for t in FLAG:
		rows.append([name_of(FLAG[t]), "Place %s flag" % Defs.FLAG_TYPES[t]["name"]])
	rows.append_array([
		[name_of(RECRUIT), "Recruit a hero at the selected guild"],
		[name_of(RAISE) + " / Shift+" + name_of(RAISE), "Raise the selected bounty by 50 / 200 gold"],
		[name_of(WITHDRAW), "Withdraw the selected bounty (no refund)"],
		["Tab / Shift+Tab", "Select the next / previous hero"],
		[name_of(CASTLE), "Jump to the fort"],
		[name_of(MONARCH), "Ride out in person, select the Captain, or ride home"],
		["Right-click (the Captain selected)", "Walk there, or attack the monster or lair"],
		["Space", "Pause or resume"],
		["[  /  ]", "Slower / faster"],
		["W A S D, arrows, right-drag", "Pan the camera"],
		["Q / E", "Rotate the camera"],
		["Mouse wheel", "Zoom"],
		["Esc / right-click", "Cancel placement, or deselect"],
		["Shift + click", "Place several buildings of the same kind"],
		[name_of(CODEX), "Open the field book: every hero class and monster, with lore and typing"],
		[name_of(HELP), "Show or hide this list"],
	])
	return rows
