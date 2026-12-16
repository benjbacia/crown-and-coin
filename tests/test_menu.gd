extends SceneTree
## Walks the title screen and the in-game menu with a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tests/test_menu.gd -- --shots=/tmp
## Uses its own save folder, so real campaigns are never touched. --shots saves a picture of each screen.

var frames := 0
var failures := 0
var shots := ""
var menu
var game

func _init() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_settings.cfg"))
	Settings.reset_for_tests("user://test_settings.cfg")   # never the player's own settings
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.substr(8)
	SaveGame.dir = "user://test_menu_saves/"
	SaveGame.legacy_path = "user://test_menu_legacy.save"
	for s: String in SaveGame.SLOTS:
		SaveGame.delete(SaveGame.slot_path(s))
	# One campaign in slot 2 to continue.
	var w := World.new()
	w.setup(5)
	w.run_for(Defs.DAY_LENGTH * 3.2)
	SaveGame.save_slot(w, "2")
	menu = load(GameLaunch.MENU_SCENE).instantiate()
	root.add_child(menu)

func _shot(name: String) -> void:
	if shots != "":
		root.get_texture().get_image().save_png(shots.path_join(name))

func _process(_d: float) -> bool:
	frames += 1
	if frames == 1:
		current_scene = menu   # after its _ready, so it doesn't take our --shots for game options
		print("  title screen up after %d ms" % Time.get_ticks_msec())
	elif frames == 30:
		_check(not menu.continue_btn.disabled, "Continue is offered with a campaign in a slot")
		_check(menu.continue_detail.text.begins_with("Slot 2: Act I  ·  Day 4"), "Continue says which campaign (%s)" % menu.continue_detail.text)
		_check(menu.backdrop.attract and not menu.backdrop.persist and menu.backdrop.bot != null, "the backdrop plays itself and never saves")
		_shot("menu-title.png")
		menu._show_loader(true)
	elif frames == 40:
		_check(menu.slots.get_child_count() == SaveGame.SLOTS.size(), "the load list shows every slot")
		_shot("menu-load.png")
		menu._on_continue()
	elif frames == 70:
		game = current_scene
		_check(game != null and game.get("world") != null and game.persist, "Continue opens the game as a real campaign")
		_check(game.world.day_number() == 4, "the slot 2 campaign is the one loaded (day %d)" % game.world.day_number())
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		Input.parse_input_event(ev)
	elif frames == 75:
		_check(game.hud.menu_open() and game.speed == 0.0, "Esc with nothing selected opens the menu and pauses")
		game.hud.game_menu._show("save")
	elif frames == 80:
		_shot("game-menu-save.png")
		game.hud.game_menu._on_save("1")
		_check(not SaveGame.read_header(SaveGame.slot_path("1")).is_empty(), "saving from the game menu fills slot 1")
		game.hud.game_menu._show("home")
	elif frames == 85:
		_shot("game-menu.png")
		game.hud.game_menu._show("settings")
	elif frames == 88:
		var sp: SettingsPanel = game.hud.game_menu.settings
		_check(sp.is_visible_in_tree() and not game.hud.game_menu.home.visible, "Settings opens from the game menu")
		_check(sp.pages["audio"].find_child("audio_master", true, false) != null, "the Audio page has a master volume")
		_shot("settings-audio.png")
		sp.show_page("display")
	elif frames == 90:
		_shot("settings-display.png")
		game.hud.game_menu.settings.show_page("gameplay")
	elif frames == 92:
		_shot("settings-gameplay.png")
		var sp: SettingsPanel = game.hud.game_menu.settings
		sp.show_page("accessibility")
		var cb: CheckBox = sp.pages["accessibility"].find_child("accessibility_colorblind", true, false)
		cb.button_pressed = true
		_check(Settings.get_bool("accessibility/colorblind"), "ticking colour-blind markers turns them on")
		var ts: OptionButton = sp.pages["accessibility"].find_child("accessibility_text_scale", true, false)
		ts.select(2)
		ts.item_selected.emit(2)
		_check(is_equal_approx(Settings.text_scale(), 1.15), "text size can be made larger")
	elif frames == 95:
		var sp: SettingsPanel = game.hud.game_menu.settings
		_check(sp.status.get_theme_font_size("font_size") == roundi(14 * 1.15), "larger text reaches labels already on screen (%d)" % sp.status.get_theme_font_size("font_size"))
		_shot("settings-accessibility.png")
		sp.show_page("controls")
		sp._start_capture("pause")
		var ev := InputEventKey.new()
		ev.keycode = KEY_P
		ev.pressed = true
		Input.parse_input_event(ev)
	elif frames == 98:
		var sp: SettingsPanel = game.hud.game_menu.settings
		_check(Hotkeys.key("pause") == KEY_P and sp.capturing == "", "pressing a key while waiting rebinds Pause to P")
		_check(game.hud.game_menu.visible, "the key press didn't reach the game")
		_shot("settings-controls.png")
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		Input.parse_input_event(ev)
	elif frames == 100:
		_check(game.hud.game_menu.visible and game.hud.game_menu.home.visible, "Esc on Settings goes back to the menu, not the game")
		Settings.reset_section("controls")
		Settings.reset_section("accessibility")
		_check(Hotkeys.key("pause") == KEY_SPACE and not Settings.get_bool("accessibility/colorblind"), "Restore defaults puts things back")
		game.hud.game_menu._show("home")
		game.hud.toggle_menu()
		_check(not game.hud.menu_open() and game.speed == 1.0, "closing the menu resumes at the old speed")
		game.to_main_menu()
	elif frames == 125:
		_check(current_scene != null and current_scene.name == "MainMenu", "the title screen comes back (%s)" % current_scene)
		_check(not SaveGame.read_header(SaveGame.slot_path(SaveGame.AUTO)).is_empty(), "leaving for the title screen autosaves")
		# A campaign saved on Act I's victory screen: Continue marches on to Act II.
		for s: String in SaveGame.SLOTS:
			SaveGame.delete(SaveGame.slot_path(s))
		var won := World.new()
		won.setup(8)
		won._win_act("test")
		SaveGame.save_slot(won, SaveGame.AUTO)
		_check(SaveGame.latest_slot() == SaveGame.AUTO, "a won act is offered to Continue")
		current_scene._on_continue()
	elif frames == 155:
		game = current_scene
		_check(game.world != null and game.world.act == 2 and not game.world.game_over, "Continue on a won act opens the next act (act %d)" % game.world.act)
		_check(game.hud.story_panel.visible and game.speed == 0.0 and game.hud.menu_open(), "the act's briefing is up and the game waits")
		_check(game.hud.story_panel.title.text.contains("The Paymaster's Ledger"), "the briefing names the act (%s)" % game.hud.story_panel.title.text)
		_check(int(SaveGame.read_header(SaveGame.slot_path(SaveGame.AUTO)).get("act", 0)) == 2, "the autosave holds act II")
		_shot("act-briefing.png")
		game.hud.toggle_menu()
		_check(not game.hud.story_panel.visible and game.speed == 1.0 and game.world.briefed, "Esc closes the briefing and the act begins")
		game.world._win_act("Victory on day 1! test.")
		game.hud.refresh()
		_check(game.hud.game_over_panel.visible and game.hud.march_btn.visible and game.hud.march_btn.text.contains("Act III"), "the victory screen offers to march on")
	elif frames == 160:
		_shot("act-victory.png")
		game._autosave()
		_check(SaveGame.read_header(SaveGame.slot_path(SaveGame.AUTO)).get("victory", false) == true, "the won act is autosaved")
		game.hud.march_btn.pressed.emit()
	elif frames == 190:
		game = current_scene
		_check(game.world != null and game.world.act == 3 and game.world.story_hero("elowen") != null, "marching on opens act III, with Elowen")
		_check(game.hud.story_panel.visible, "act III has its briefing")
		for s: String in SaveGame.SLOTS:
			SaveGame.delete(SaveGame.slot_path(s))
		print("menu checks: %d failures" % failures)
		quit(1 if failures > 0 else 0)
	return false

func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures += 1
