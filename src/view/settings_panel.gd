class_name SettingsPanel
extends VBoxContainer
## The Settings tab, in the game menu and on the title screen: Audio, Display, Gameplay,
## Accessibility and Controls. Every change applies and saves at once (see settings.gd).

signal closed

const PAGES := [["audio", "Audio"], ["display", "Display"], ["gameplay", "Gameplay"], ["accessibility", "Access"], ["controls", "Controls"]]
const LABEL_W := 220.0

var tab_buttons := {}
var pages := {}
var page := "audio"
var status: Label
var scroll: ScrollContainer
var key_buttons := {}       # action -> Button
var capturing := ""         # action waiting for a key
var _building := false

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	add_child(tabs)
	for p: Array in PAGES:
		var b := Button.new()
		b.text = p[1]
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 38)
		b.pressed.connect(show_page.bind(p[0]))
		tabs.add_child(b)
		tab_buttons[p[0]] = b
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(620, 400)
	add_child(scroll)
	var holder := VBoxContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(holder)
	for p: Array in PAGES:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		holder.add_child(v)
		pages[p[0]] = v
	status = Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", 14)
	status.add_theme_color_override("font_color", UITheme.INK_DIM)
	add_child(status)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	add_child(foot)
	var reset := _button("Restore this page's defaults")
	reset.pressed.connect(_reset_page)
	foot.add_child(reset)
	var back := _button("Back")
	back.pressed.connect(close)
	foot.add_child(back)
	rebuild()
	show_page("audio")

func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 17)
	return b

func show_page(p: String) -> void:
	page = p
	capturing = ""
	for k in pages:
		pages[k].visible = k == p
		tab_buttons[k].button_pressed = k == p
	status.text = ""
	scroll.scroll_vertical = 0

func close() -> void:
	capturing = ""
	closed.emit()

func _reset_page() -> void:
	Settings.reset_section(page)
	rebuild()
	status.text = "%s settings are back as they came." % tab_buttons[page].text

## Builds every page from the current settings.
func rebuild() -> void:
	_building = true
	key_buttons.clear()
	for k in pages:
		for c in pages[k].get_children():
			pages[k].remove_child(c)
			c.queue_free()
	_build_audio(pages["audio"])
	_build_display(pages["display"])
	_build_gameplay(pages["gameplay"])
	_build_accessibility(pages["accessibility"])
	_build_controls(pages["controls"])
	_building = false

# ---------------------------------------------------------------- pages

func _build_audio(p: VBoxContainer) -> void:
	_heading(p, "Sound")
	_check(p, "Sound on", "audio/mute", true)
	_slider(p, "Master volume", "audio/master")
	_slider(p, "Music", "audio/music", "The company hasn't hired a minstrel yet. This is ready for when one signs on.")
	_slider(p, "Effects", "audio/effects")
	_slider(p, "Heroes' voices", "audio/voice")
	_heading(p, "Chatter")
	_choice(p, "Heroes speak", "audio/chatter", Settings.CHATTER, "How often heroes say a line, aloud and in a speech box. Last words are kept unless set to Never.")

func _build_display(p: VBoxContainer) -> void:
	if Settings.has_window_controls():
		_heading(p, "Window")
		_check(p, "Fullscreen", "display/fullscreen")
		var res := String(Settings.get_value("display/resolution"))
		if res == "":
			var ws := DisplayServer.window_get_size()
			res = "%dx%d" % [ws.x, ws.y]
		var opts: Array = []
		for r: String in Settings.resolutions():
			opts.append([r, r.replace("x", " × ")])
		if not Settings.RESOLUTIONS.has(res):
			opts.push_front([res, res.replace("x", " × ") + " (current)"])
		var ob := _choice(p, "Window size", "display/resolution", opts, "", res)
		ob.disabled = Settings.get_bool("display/fullscreen")
		if ob.disabled:
			ob.tooltip_text = "Fullscreen uses the whole screen. Switch it off to pick a window size."
	_heading(p, "Interface")
	_choice(p, "Interface size", "display/ui_scale", Settings.UI_SCALE, "Makes every panel and button bigger or smaller. Larger suits phones and small screens.")
	_heading(p, "Graphics")
	_choice(p, "Quality", "display/quality", Settings.QUALITY, "Low drops shadows and draws the map at three-quarter size, for older machines and phones. High smooths jagged edges.")
	_check(p, "Sprite filter", "display/sprite_filter", false, "Draws the world in chunky pixels and a limited, dithered palette, like the pre-rendered sprites of old isometric games. Panels and text stay sharp.")
	_check(p, "Weather and wildlife", "display/ambience", false, "Rain, snow and fog, deer and crows that scatter as heroes pass, chimney smoke, and the sounds of the wilds. Purely scenery: nothing in the rules reads it.")

func _build_gameplay(p: VBoxContainer) -> void:
	_heading(p, "Pace")
	_choice(p, "Game speed", "gameplay/pace", Settings.PACE, "Scales every speed, including 2x and 4x. Normal is a minute to a day.")
	if not OS.has_feature("mobile"):
		_choice(p, "Edge scrolling", "gameplay/edge_scroll", Settings.EDGE_SCROLL, "Rest the mouse at the edge of the window to move the map.")
	_choice(p, "Tooltip delay", "gameplay/tooltip_delay", Settings.TOOLTIP_DELAY)
	_choice(p, "Autosave", "gameplay/autosave_days", Settings.AUTOSAVE, "The campaign is always saved when you leave the game or go back to the title screen.")
	_heading(p, "Pause automatically when")
	_check(p, "A hero dies", "gameplay/pause_hero_died")
	_check(p, "A new lair turns up", "gameplay/pause_new_lair")
	_check(p, "A warband marches on the company", "gameplay/pause_warband")

func _build_accessibility(p: VBoxContainer) -> void:
	_heading(p, "Reading")
	_choice(p, "Text size", "accessibility/text_scale", Settings.TEXT_SCALE, "Letters only. Interface size (under Display) scales everything.")
	_heading(p, "Seeing")
	_check(p, "Colour-blind friendly markers", "accessibility/colorblind", false, "Flag colours chosen to stay apart for every kind of colour blindness, a shape on each flag, and blue-to-vermilion health bars.")
	_check(p, "Screen shake", "accessibility/screen_shake", false, "A small jolt of the view for heavy blows: a Captain's order landing, a hero falling, a warband setting out. Also the flash of lightning in a storm.")

func _build_controls(p: VBoxContainer) -> void:
	var touch := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	if touch:
		_heading(p, "Touch")
		_slider(p, "Drag to pan", "controls/touch_pan", "How far the map moves for a drag of your finger.", 0.5, 2.0)
		_slider(p, "Pinch to zoom", "controls/touch_zoom", "How strongly a pinch zooms.", 0.5, 2.0)
	if OS.has_feature("mobile"):
		return
	_heading(p, "Keys")
	_hint(p, "Click a key, then press the one you want. A key already in use swaps places. Esc cancels.")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 4)
	p.add_child(grid)
	for a: String in Hotkeys.DEFAULTS:
		var l := Label.new()
		l.text = Hotkeys.describe(a)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(l)
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 32)
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(_start_capture.bind(a))
		grid.add_child(b)
		key_buttons[a] = b
	_refresh_keys()

# ---------------------------------------------------------------- rows

func _heading(p: VBoxContainer, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UITheme.title_font())
	l.uppercase = true
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", UITheme.RUBRIC)
	if p.get_child_count() > 0:
		p.add_child(HSeparator.new())
	p.add_child(l)

func _hint(p: VBoxContainer, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", UITheme.INK_DIM)
	p.add_child(l)

func _row(p: VBoxContainer, label: String, tip: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(LABEL_W, 0)
	l.tooltip_text = tip
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(l)
	if tip != "":
		_hint(p, tip)
	return row

## A volume or sensitivity slider, shown as a percentage.
func _slider(p: VBoxContainer, label: String, key: String, tip := "", lo := 0.0, hi := 1.0) -> HSlider:
	var row := _row(p, label, tip)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = Settings.get_float(key)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size = Vector2(0, 24)
	s.name = key.replace("/", "_")
	row.add_child(s)
	var v := Label.new()
	v.custom_minimum_size = Vector2(56, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.text = "%d%%" % roundi(s.value * 100.0)
	row.add_child(v)
	s.value_changed.connect(func(x: float) -> void:
		v.text = "%d%%" % roundi(x * 100.0)
		if not _building:
			Settings.set_value(key, x))
	return s

## An on/off tick box. `invert` shows the opposite of the stored value (Sound on = not mute).
func _check(p: VBoxContainer, label: String, key: String, invert := false, tip := "") -> CheckBox:
	var c := CheckBox.new()
	c.text = label
	c.button_pressed = Settings.get_bool(key) != invert
	c.tooltip_text = tip
	c.name = key.replace("/", "_")
	p.add_child(c)
	if tip != "":
		_hint(p, tip)
	c.toggled.connect(func(on: bool) -> void:
		if _building:
			return
		Settings.set_value(key, on != invert)
		if key == "display/fullscreen":
			rebuild.call_deferred())
	return c

## A drop-down of [value, label] options.
func _choice(p: VBoxContainer, label: String, key: String, options: Array, tip := "", current: Variant = null) -> OptionButton:
	var row := _row(p, label, tip)
	var ob := OptionButton.new()
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.custom_minimum_size = Vector2(0, 36)
	ob.add_theme_font_size_override("font_size", 16)
	ob.name = key.replace("/", "_")
	var now: Variant = Settings.get_value(key) if current == null else current
	var pick := 0
	for i in options.size():
		var opt: Array = options[i]
		ob.add_item(String(opt[1]), i)
		if _same(opt[0], now):
			pick = i
	ob.select(pick)
	ob.item_selected.connect(func(i: int) -> void:
		if not _building:
			var opt: Array = options[i]
			Settings.set_value(key, opt[0]))
	row.add_child(ob)
	return ob

static func _same(a: Variant, b: Variant) -> bool:
	if typeof(a) == TYPE_STRING or typeof(b) == TYPE_STRING:
		return String(a) == String(b)
	return is_equal_approx(float(a), float(b))

# ---------------------------------------------------------------- key capture

func _start_capture(action: String) -> void:
	capturing = action
	_refresh_keys()
	status.text = "Press a key for \"%s\", or Esc to keep %s." % [Hotkeys.describe(action), Hotkeys.name_of(Hotkeys.key(action))]

func _refresh_keys() -> void:
	for a: String in key_buttons:
		var b: Button = key_buttons[a]
		b.text = "Press a key..." if a == capturing else Hotkeys.name_of(Hotkeys.key(a))

## Takes the next key press while waiting for one. Runs before the game's own shortcuts.
func _input(event: InputEvent) -> void:
	if capturing == "" or not is_visible_in_tree():
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	get_viewport().set_input_as_handled()
	var k: int = (event as InputEventKey).keycode
	var action := capturing
	capturing = ""
	if k == KEY_ESCAPE:
		status.text = "Kept %s." % Hotkeys.name_of(Hotkeys.key(action))
	elif k in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]:
		capturing = action   # modifiers aren't keys of their own here
		return
	else:
		var swapped := Hotkeys.rebind(action, k)
		Settings.save()
		Settings.apply("keys")
		if swapped != "":
			status.text = "%s now does \"%s\". \"%s\" moved to %s." % [Hotkeys.name_of(k), Hotkeys.describe(action), Hotkeys.describe(swapped), Hotkeys.name_of(Hotkeys.key(swapped))]
		else:
			status.text = "%s now does \"%s\"." % [Hotkeys.name_of(k), Hotkeys.describe(action)]
	_refresh_keys()
