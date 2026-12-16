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
		_check(menu.continue_detail.text.begins_with("Slot 2: Day 4"), "Continue says which campaign (%s)" % menu.continue_detail.text)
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
		game.hud.toggle_menu()
		_check(not game.hud.menu_open() and game.speed == 1.0, "closing the menu resumes at the old speed")
		game.to_main_menu()
	elif frames == 110:
		_check(current_scene != null and current_scene.name == "MainMenu", "the title screen comes back (%s)" % current_scene)
		_check(not SaveGame.read_header(SaveGame.slot_path(SaveGame.AUTO)).is_empty(), "leaving for the title screen autosaves")
		for s: String in SaveGame.SLOTS:
			SaveGame.delete(SaveGame.slot_path(s))
		print("menu checks: %d failures" % failures)
		quit(1 if failures > 0 else 0)
	return false

func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures += 1
