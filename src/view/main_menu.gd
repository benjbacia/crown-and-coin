extends Control
## The title screen. The company's march plays itself in the background while you choose
## to carry on a campaign, start a new one, load one from a slot, or change the settings.

var backdrop: Node3D           # main.tscn in attract mode
var home: VBoxContainer        # the main buttons
var loader: VBoxContainer      # the slot list
var slots: SlotList
var settings: SettingsPanel
var continue_btn: Button
var continue_detail: Label
var new_btn: Button
var new_warning: Label
var _new_armed := false

func _ready() -> void:
	# Started with command-line options (demos, screenshots, --seed): go straight to the game.
	if get_tree().current_scene == self and not GameLaunch.args_used and not OS.get_cmdline_user_args().is_empty():
		get_tree().change_scene_to_file.call_deferred(GameLaunch.GAME_SCENE)
		return   # the game scene uses the options up
	GameLaunch.args_used = true
	Settings.apply_all()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.make()
	backdrop = load(GameLaunch.GAME_SCENE).instantiate()
	backdrop.attract = true
	add_child(backdrop)
	_build()
	_refresh()

func _build() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = theme
	layer.add_child(root)
	# A soft shade down the left so the panel reads over a busy map.
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.025, 0.015, 0.6)
	shade.anchor_bottom = 1.0
	shade.offset_right = 560
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)

	var panel := PanelContainer.new()
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = 48
	panel.offset_right = 520
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.add_theme_stylebox_override("panel", UITheme.parchment_panel(22))
	root.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)

	var title := Label.new()
	title.text = "Crown & Coin"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UITheme.logo_font())
	title.uppercase = true
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", UITheme.RUBRIC)
	col.add_child(title)
	var sub := Label.new()
	sub.text = "The Broken Bell Company holds the Bramble Marches.\nSomebody has to pay the heroes."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", UITheme.INK_DIM)
	col.add_child(sub)
	col.add_child(HSeparator.new())

	home = VBoxContainer.new()
	home.add_theme_constant_override("separation", 8)
	col.add_child(home)
	continue_btn = _big_button("Continue the campaign")
	continue_btn.pressed.connect(_on_continue)
	home.add_child(continue_btn)
	continue_detail = Label.new()
	continue_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	continue_detail.add_theme_font_size_override("font_size", 14)
	continue_detail.add_theme_color_override("font_color", UITheme.INK_DIM)
	home.add_child(continue_detail)
	new_btn = _big_button("New campaign")
	new_btn.pressed.connect(_on_new)
	home.add_child(new_btn)
	new_warning = Label.new()
	new_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	new_warning.add_theme_font_size_override("font_size", 14)
	new_warning.add_theme_color_override("font_color", UITheme.BAD)
	new_warning.visible = false
	home.add_child(new_warning)
	var load_btn := _big_button("Load a campaign")
	load_btn.pressed.connect(_show_loader.bind(true))
	home.add_child(load_btn)
	var settings_btn := _big_button("Settings")
	settings_btn.pressed.connect(_show_settings.bind(true))
	home.add_child(settings_btn)
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		var quit := _big_button("Quit")
		quit.pressed.connect(func(): get_tree().quit())
		home.add_child(quit)

	loader = VBoxContainer.new()
	loader.add_theme_constant_override("separation", 8)
	loader.visible = false
	col.add_child(loader)
	var lt := Label.new()
	lt.text = "Load a campaign"
	lt.add_theme_font_override("font", UITheme.title_font())
	lt.uppercase = true
	lt.add_theme_font_size_override("font_size", 26)
	lt.add_theme_color_override("font_color", UITheme.RUBRIC)
	loader.add_child(lt)
	slots = SlotList.new(false)
	slots.chosen.connect(func(s: String): GameLaunch.load_campaign(get_tree(), s))
	loader.add_child(slots)
	var back := _big_button("Back")
	back.pressed.connect(_show_loader.bind(false))
	loader.add_child(back)

	settings = SettingsPanel.new()
	settings.visible = false
	settings.closed.connect(_show_settings.bind(false))
	col.add_child(settings)

func _big_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 19)
	return b

func _refresh() -> void:
	var slot := SaveGame.latest_slot()
	continue_btn.disabled = slot == ""
	if slot == "":
		continue_detail.text = "No campaign under way yet."
	else:
		continue_detail.text = "%s: %s" % [SaveGame.slot_name(slot), SlotList.describe(SaveGame.read_header(SaveGame.slot_path(slot)))]
	_new_armed = false
	new_btn.text = "New campaign"
	new_warning.visible = false

func _show_loader(on: bool) -> void:
	home.visible = not on
	loader.visible = on
	if on:
		slots.rebuild()
	else:
		_refresh()

func _show_settings(on: bool) -> void:
	home.visible = not on
	loader.visible = false
	settings.visible = on
	if not on:
		_refresh()

func _on_continue() -> void:
	var slot := SaveGame.latest_slot()
	if slot != "":
		GameLaunch.load_campaign(get_tree(), slot)

## A new campaign takes over the autosave once it saves, so warn first if that holds one.
func _on_new() -> void:
	var h := SaveGame.read_header(SaveGame.slot_path(SaveGame.AUTO))
	if _new_armed or h.is_empty() or bool(h.get("campaign_over", h.get("game_over", false))):
		GameLaunch.new_campaign(get_tree())
		return
	_new_armed = true
	new_btn.text = "Start anyway"
	new_warning.text = "The new campaign will replace your autosave (Day %d). To keep that one, load it and save it to a slot from the game menu first." % int(h.get("day", 1))
	new_warning.visible = true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and loader != null and loader.visible:
		_show_loader(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and settings != null and settings.visible:
		_show_settings(false)
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if loader != null and loader.visible:
			_show_loader(false)
		elif settings != null and settings.visible:
			_show_settings(false)
		else:
			get_tree().quit()
