class_name GameMenu
extends Control
## The in-game menu (Esc, the Menu button, or Android's back button): pauses the campaign and
## offers to save it to a slot, load another, change the settings, start afresh, or leave.

var game   # main.gd
var _speed_before := 1.0
var home: VBoxContainer
var saver: VBoxContainer
var loader: VBoxContainer
var settings: SettingsPanel
var title: Label
var save_list: SlotList
var load_list: SlotList
var status: Label
var new_btn: Button
var _new_armed := false

func _init(p_game) -> void:
	game = p_game
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(460, 0)
	panel.add_theme_stylebox_override("panel", UITheme.parchment_panel(20))
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	title = Label.new()
	title.text = "The campaign waits"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UITheme.title_font())
	title.uppercase = true
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UITheme.RUBRIC)
	col.add_child(title)
	status = Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 15)
	status.add_theme_color_override("font_color", UITheme.INK_DIM)
	col.add_child(status)

	home = VBoxContainer.new()
	home.add_theme_constant_override("separation", 8)
	col.add_child(home)
	home.add_child(_button("Resume", close))
	home.add_child(_button("Save the campaign", _show.bind("save")))
	home.add_child(_button("Load a campaign", _show.bind("load")))
	new_btn = _button("New campaign", _on_new)
	home.add_child(new_btn)
	home.add_child(_button("Settings", _show.bind("settings")))
	home.add_child(_button("Title screen", func(): game.to_main_menu()))
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		home.add_child(_button("Save and quit", func(): game.quit_game()))

	saver = VBoxContainer.new()
	saver.add_theme_constant_override("separation", 8)
	col.add_child(saver)
	save_list = SlotList.new(true)
	save_list.chosen.connect(_on_save)
	saver.add_child(save_list)
	saver.add_child(_button("Back", _show.bind("home")))

	loader = VBoxContainer.new()
	loader.add_theme_constant_override("separation", 8)
	col.add_child(loader)
	var warn := Label.new()
	warn.text = "Anything since this campaign last saved stays behind."
	warn.add_theme_font_size_override("font_size", 15)
	warn.add_theme_color_override("font_color", UITheme.INK_DIM)
	loader.add_child(warn)
	load_list = SlotList.new(false)
	load_list.chosen.connect(func(s: String): game.load_from(s))
	loader.add_child(load_list)
	loader.add_child(_button("Back", _show.bind("home")))

	settings = SettingsPanel.new()
	settings.closed.connect(_show.bind("home"))
	col.add_child(settings)
	_show("home")

func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(cb)
	return b

func open() -> void:
	_speed_before = game.speed if game.speed > 0.0 else 1.0
	game.set_speed(0.0)
	game.set_mode("")
	visible = true
	_show("home")

func close() -> void:
	visible = false
	game.set_speed(_speed_before)

func _show(page: String) -> void:
	home.visible = page == "home"
	saver.visible = page == "save"
	loader.visible = page == "load"
	settings.visible = page == "settings"
	title.text = "Settings" if page == "settings" else "The campaign waits"
	status.visible = page != "settings"
	if page == "save":
		save_list.rebuild()
	elif page == "load":
		load_list.rebuild()
	else:
		_new_armed = false
		new_btn.text = "New campaign"
	var w: World = game.world
	if page == "save" and w.campaign_over():
		status.text = "This campaign is over, so there's nothing left to save."
	elif w.act_won():
		status.text = "Act %s is won. Saving here keeps the campaign; loading it marches on to the next act." % StoryPanel.roman(w.act)
	else:
		status.text = "Day %d, %s. %s" % [w.day_number(), w.season_data()["name"], autosave_note()]

func _on_save(slot: String) -> void:
	if game.world.campaign_over():
		return
	if game.save_to(slot):
		status.text = "Saved to %s." % SaveGame.slot_name(slot)
	else:
		status.text = "The campaign couldn't be saved."
	save_list.rebuild()

func _on_new() -> void:
	if _new_armed:
		game.new_reign()
		return
	_new_armed = true
	new_btn.text = "Abandon this campaign?"
	status.text = "Unsaved progress goes, and the new campaign takes over the autosave."

static func autosave_note() -> String:
	match Settings.get_int("gameplay/autosave_days"):
		0: return "Autosaved when you leave."
		1: return "Autosaved each morning."
		7: return "Autosaved once a week."
		var n: return "Autosaved every %s day." % ("second" if n == 2 else ("third" if n == 3 else "%dth" % n))

## Esc on the settings page goes back to the menu rather than closing it.
func back_or_close() -> void:
	if settings.visible and settings.capturing == "":
		_show("home")
	elif not settings.visible:
		close()
