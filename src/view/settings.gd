class_name Settings
## The player's preferences: sound, display, pace, accessibility and controls. Kept in
## user://settings.cfg so they carry over between sessions, and applied the moment they
## change. Presentation only: nothing here touches the rules of the game.
##
## Everything is read through get_*() by key ("audio/master", "gameplay/pace", ...). Scenes
## that need to react to a change join the "settings_listeners" group and get
## settings_changed(key) called on them.

static var path := "user://settings.cfg"

const DEFAULTS := {
	"audio/mute": false,
	"audio/master": 1.0,
	"audio/music": 0.8,
	"audio/effects": 1.0,
	"audio/voice": 1.0,
	"audio/chatter": 3,            # how often heroes speak: 0 never .. 3 often
	"display/fullscreen": false,
	"display/resolution": "",      # "" leaves the window as the game opened it
	"display/ui_scale": 1.0,
	"display/quality": 1,          # 0 low, 1 medium, 2 high
	"display/ambience": true,      # weather, wildlife, chimney smoke and the sounds of the wilds
	"display/sprite_filter": true, # chunky pixels and a dithered palette over the 3D world
	"gameplay/pace": 1.0,          # multiplies every game speed
	"gameplay/edge_scroll": 2,     # 0 off, 1 slow, 2 normal, 3 fast
	"gameplay/tooltip_delay": 1,   # 0 quick, 1 normal, 2 slow
	"gameplay/autosave_days": 1,   # 0 only when leaving the game
	"gameplay/pause_hero_died": false,
	"gameplay/pause_new_lair": false,
	"gameplay/pause_warband": false,
	"accessibility/text_scale": 1.0,
	"accessibility/colorblind": false,
	"accessibility/screen_shake": true,
	"controls/touch_pan": 1.0,
	"controls/touch_zoom": 1.0,
}

## Option lists the panel offers, as [value, label].
const CHATTER := [[3, "Often"], [2, "Sometimes"], [1, "Rarely"], [0, "Never"]]
const CHATTER_CHANCE := {0: 0.0, 1: 0.2, 2: 0.5, 3: 1.0}
const QUALITY := [[0, "Low"], [1, "Medium"], [2, "High"]]
const PACE := [[0.75, "Leisurely (0.75x)"], [1.0, "Normal"], [1.25, "Brisk (1.25x)"], [1.5, "Hurried (1.5x)"]]
const EDGE_SCROLL := [[0, "Off"], [1, "Slow"], [2, "Normal"], [3, "Fast"]]
const EDGE_SPEED := {0: 0.0, 1: 0.6, 2: 1.1, 3: 1.8}
const TOOLTIP_DELAY := [[0, "Quick"], [1, "Normal"], [2, "Slow"]]
const TOOLTIP_SECONDS := {0: 0.15, 1: 0.5, 2: 1.1}
const AUTOSAVE := [[1, "Every morning"], [2, "Every second day"], [3, "Every third day"], [7, "Once a week"], [0, "Only when leaving"]]
## Past 115% the HUD no longer fits a 16:9 screen, so it stops there.
const UI_SCALE := [[0.85, "85%"], [1.0, "100%"], [1.15, "115%"]]
const TEXT_SCALE := [[0.9, "Small"], [1.0, "Normal"], [1.15, "Large"], [1.3, "Largest"]]
const RESOLUTIONS := ["1280x720", "1366x768", "1600x900", "1920x1080", "2560x1440", "3840x2160"]
const BUSES := {"audio/music": "Music", "audio/effects": "Effects", "audio/voice": "Voice"}

static var values := {}
static var _loaded := false
static var _applied := false

## Reads the file once. Older builds kept only "sound on/off" in [audio] sound.
static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	values = DEFAULTS.duplicate()
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	if cfg.has_section_key("audio", "sound"):
		values["audio/mute"] = not bool(cfg.get_value("audio", "sound", true))
	for k: String in DEFAULTS:
		var sec := k.get_slice("/", 0)
		var key := k.get_slice("/", 1)
		if cfg.has_section_key(sec, key):
			var v: Variant = cfg.get_value(sec, key)
			if typeof(v) == typeof(DEFAULTS[k]) or (typeof(DEFAULTS[k]) == TYPE_FLOAT and typeof(v) == TYPE_INT):
				values[k] = v
	if cfg.has_section("keys"):
		var keys := {}
		for a: String in cfg.get_section_keys("keys"):
			keys[a] = int(cfg.get_value("keys", a, 0))
		Hotkeys.load_bindings(keys)

static func save() -> void:
	load_settings()
	var cfg := ConfigFile.new()
	for k: String in values:
		cfg.set_value(k.get_slice("/", 0), k.get_slice("/", 1), values[k])
	for a: String in Hotkeys.changed_bindings():
		cfg.set_value("keys", a, Hotkeys.key(a))
	cfg.save(path)

## Forgets what was read, so the next call reads the file again (tests).
static func reset_for_tests(p_path: String) -> void:
	path = p_path
	_loaded = false
	_applied = false
	Hotkeys.reset_all()
	load_settings()

static func get_value(k: String) -> Variant:
	load_settings()
	return values.get(k, DEFAULTS.get(k))

static func get_float(k: String) -> float:
	return float(get_value(k))

static func get_int(k: String) -> int:
	return int(get_value(k))

static func get_bool(k: String) -> bool:
	return bool(get_value(k))

## Changes one setting, saves, applies it and tells any listening scene.
static func set_value(k: String, v: Variant) -> void:
	load_settings()
	values[k] = v
	save()
	apply(k)

## Puts every setting back as it came, keys included.
static func reset_section(section: String) -> void:
	load_settings()
	for k: String in DEFAULTS:
		if k.begins_with(section + "/"):
			values[k] = DEFAULTS[k]
	if section == "controls":
		Hotkeys.reset_all()
	save()
	for k: String in DEFAULTS:
		if k.begins_with(section + "/"):
			apply(k)
	apply("keys")

static func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

## Called by each scene as it starts; applies everything the first time only.
static func apply_all() -> void:
	load_settings()
	var tree := _tree()
	if tree != null and not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)
	if _applied:
		return
	_applied = true
	_apply_audio()
	_apply_tooltips()
	_apply_window()
	_apply_ui_scale()

static func apply(k: String) -> void:
	if k.begins_with("audio/"):
		_apply_audio()
	elif k == "display/fullscreen" or k == "display/resolution":
		_apply_window()
	elif k == "display/ui_scale":
		_apply_ui_scale()
	elif k == "gameplay/tooltip_delay":
		_apply_tooltips()
	elif k == "accessibility/text_scale":
		_rescale_all_text()
	var tree := _tree()
	if tree != null:
		tree.call_group("settings_listeners", "settings_changed", k)

# ---------------------------------------------------------------- audio

## The Effects, Voice and Music buses, made once and sent to Master.
static func bus(name: String) -> StringName:
	if AudioServer.get_bus_index(name) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, name)
		AudioServer.set_bus_send(i, "Master")
	return StringName(name)

static func _db(linear: float) -> float:
	return linear_to_db(maxf(linear, 0.0001))

static func _apply_audio() -> void:
	var master := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(master, get_bool("audio/mute") or get_float("audio/master") <= 0.001)
	AudioServer.set_bus_volume_db(master, _db(get_float("audio/master")))
	for k: String in BUSES:
		var i := AudioServer.get_bus_index(bus(BUSES[k]))
		AudioServer.set_bus_mute(i, get_float(k) <= 0.001)
		AudioServer.set_bus_volume_db(i, _db(get_float(k)))

static func sound_on() -> bool:
	return not get_bool("audio/mute") and get_float("audio/master") > 0.001

## How likely a hero is to say a line out loud (and show its speech box), 0..1.
static func chatter_chance() -> float:
	return float(CHATTER_CHANCE.get(get_int("audio/chatter"), 1.0))

# ---------------------------------------------------------------- display

## Window controls make sense on a desktop only; phones and the web own their screen.
static func has_window_controls() -> bool:
	return not OS.has_feature("mobile") and not OS.has_feature("web") and DisplayServer.get_name() != "headless"

static func _apply_window() -> void:
	if not has_window_controls():
		return
	if get_bool("display/fullscreen"):
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var res := String(get_value("display/resolution"))
	if res == "":
		return
	var size := parse_resolution(res)
	if size.x <= 0 or DisplayServer.window_get_size() == size:
		return
	DisplayServer.window_set_size(size)
	var screen := DisplayServer.window_get_current_screen()
	var origin := DisplayServer.screen_get_position(screen)
	var area := DisplayServer.screen_get_size(screen)
	DisplayServer.window_set_position(origin + (area - size) / 2)

static func parse_resolution(res: String) -> Vector2i:
	var parts := res.split("x")
	if parts.size() != 2:
		return Vector2i.ZERO
	return Vector2i(int(parts[0]), int(parts[1]))

## Resolutions that fit on this screen, plus the current one.
static func resolutions() -> Array:
	var out: Array = []
	var screen := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen()) if has_window_controls() else Vector2i(99999, 99999)
	for r: String in RESOLUTIONS:
		var s := parse_resolution(r)
		if s.x <= screen.x and s.y <= screen.y:
			out.append(r)
	if out.is_empty():
		out.append(RESOLUTIONS[0])
	return out

static func _apply_ui_scale() -> void:
	var tree := _tree()
	if tree != null and tree.root != null:
		tree.root.content_scale_factor = get_float("display/ui_scale")

# ---------------------------------------------------------------- gameplay

static func _apply_tooltips() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", float(TOOLTIP_SECONDS.get(get_int("gameplay/tooltip_delay"), 0.5)))

static func edge_scroll_speed() -> float:
	return float(EDGE_SPEED.get(get_int("gameplay/edge_scroll"), 0.0))

# ---------------------------------------------------------------- accessibility

## Bright, distinct flag colours that stay apart for red-green and blue-yellow colour blindness
## (the Okabe-Ito set), plus a shape on each flag so colour never has to carry it alone.
const FLAG_COLORS := {"attack": "#e53e3e", "explore": "#3182ce", "defend": "#38a169", "escort": "#d69e2e", "rescue": "#9f7aea", "keepout": "#5a5f6b"}
const FLAG_COLORS_CB := {"attack": "#d55e00", "explore": "#56b4e9", "defend": "#009e73", "escort": "#f0e442", "rescue": "#cc79a7", "keepout": "#5a5f6b"}

static func flag_hex(type: String) -> String:
	var table: Dictionary = FLAG_COLORS_CB if get_bool("accessibility/colorblind") else FLAG_COLORS
	return String(table.get(type, "#ffffff"))

static func flag_color(type: String) -> Color:
	return Color(flag_hex(type))

## Health bar colour: green / amber / red normally; blue / amber / vermilion for colour blindness.
static func health_color(ratio: float) -> Color:
	if get_bool("accessibility/colorblind"):
		return Color("3a8fd9") if ratio > 0.5 else (Color("e69f00") if ratio > 0.25 else Color("d55e00"))
	return Color("48bb78") if ratio > 0.5 else (Color("ecc94b") if ratio > 0.25 else Color("f56565"))

static func text_scale() -> float:
	return get_float("accessibility/text_scale")

## Every Control that enters the tree gets its own font size override scaled, once it has
## settled (most set their size just before or after being added).
static func _on_node_added(n: Node) -> void:
	if n is Control:
		_scale_text.call_deferred(n)

const _SIZE_NAMES := ["font_size", "normal_font_size"]

static func _scale_text(n: Node) -> void:
	if not is_instance_valid(n) or not n is Control:
		return
	var c := n as Control
	var s := text_scale()
	for sn: String in _SIZE_NAMES:
		if not c.has_theme_font_size_override(sn):
			continue
		var meta := "base_" + sn
		var now := c.get_theme_font_size(sn)
		if not c.has_meta(meta) or int(c.get_meta("scaled_" + sn, -1)) != now:
			c.set_meta(meta, now)   # a fresh size from the code that built it
		var want := maxi(8, roundi(float(c.get_meta(meta)) * s))
		c.set_meta("scaled_" + sn, want)
		if want != now:
			c.add_theme_font_size_override(sn, want)
	if c.theme != null:
		_scale_theme(c.theme)

static func _scale_theme(t: Theme) -> void:
	var s := text_scale()
	t.default_font_size = roundi(UITheme.BASE_FONT_SIZE * s)
	t.set_font_size("font_size", "TooltipLabel", roundi(UITheme.TOOLTIP_FONT_SIZE * s))

static func _rescale_all_text() -> void:
	var tree := _tree()
	if tree == null or tree.root == null:
		return
	var stack: Array[Node] = [tree.root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Control:
			_scale_text(n)
		stack.append_array(n.get_children())
