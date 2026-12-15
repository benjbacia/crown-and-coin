extends SceneTree
## Checks the 3D view's click maths: run with a display (or xvfb):
## godot --path . -s tests/test_view.gd

var main
var frames := 0
var failures := 0

func _init() -> void:
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		var w: World = main.world
		var c := w.castle()
		# Recruit a hero next to the castle and click on it.
		var hall := w.add_building("fighters_guild", Vector2i(c.pos) + Vector2i(3, 2), true)
		w.gold += 1000
		var h := w.recruit(hall)
		main._sync_units(0.1)
		var sp: Vector2 = main.camera.unproject_position(main.ground_pos(h.pos) + Vector3(0, 0.4, 0))
		var hit: Array = main._pick(sp)
		_check(hit.size() == 2 and hit[1] == h.id, "clicking a hero selects it (%s)" % [hit])
		var gp: Vector2 = main._mouse_ground(main.camera.unproject_position(main.ground_pos(c.pos + Vector2(4, -3))))
		_check(gp.distance_to(c.pos + Vector2(4, -3)) < 0.3, "screen-to-ground round trip (%s)" % gp)
		var csp: Vector2 = main.camera.unproject_position(main.ground_pos(c.pos) + Vector3(0, 0.5, 0))
		var chit: Array = main._pick(csp)
		_check(chit.size() == 2 and chit[1] == c.id, "clicking the castle selects it (%s)" % [chit])
		main.set_mode("flag:defend")
		main._click(csp)
		_check(w.active_flags().size() == 1 and w.active_flags()[0].target_id == c.id, "placing a defend flag on the castle")
		# Double-click shortcuts.
		var lair: Lair = w.lairs()[0]
		w.reveal(lair.pos, 3)
		main.focus(lair.pos)
		main._update_camera(0.0)
		var n_before := w.active_flags().size()
		main._double_click(main.camera.unproject_position(main.ground_pos(lair.pos) + Vector3(0, 0.5, 0)))
		_check(w.active_flags().size() == n_before + 1 and w.active_flags()[-1].type == "attack" and w.active_flags()[-1].target_id == lair.id, "double-clicking a lair posts an Attack bounty")
		var fog := w.random_frontier(lair.pos, 12.0)
		main.focus(fog)
		main._update_camera(0.0)
		main._double_click(main.camera.unproject_position(main.ground_pos(fog)))
		_check(w.active_flags()[-1].type == "explore", "double-clicking the fog posts an Explore bounty")
		main.focus(h.pos)
		main._update_camera(0.0)
		main._double_click(main.camera.unproject_position(main.ground_pos(h.pos) + Vector3(0, 0.4, 0)))
		_check(w.active_flags()[-1].type == "defend" and w.active_flags()[-1].target_id == h.id, "double-clicking a hero posts a Defend bounty")
		# Hotkeys.
		var key := InputEventKey.new()
		key.pressed = true
		key.keycode = Hotkeys.BUILD["market"]
		main._input(key)
		_check(main.mode == "build:market", "%s starts placing a Market" % Hotkeys.name_of(key.keycode))
		key.keycode = KEY_ESCAPE
		main._input(key)
		_check(main.mode == "", "Esc cancels placement")
		key.keycode = Hotkeys.PAUSE
		main._input(key)
		_check(main.speed == 0.0, "Space pauses")
		main.select_unit(hall.id)
		main.hud.refresh()
		var heroes_before := w.heroes().size()
		w.gold += 1000
		main.hud.refresh()
		key.keycode = Hotkeys.RECRUIT
		main._input(key)
		_check(w.heroes().size() == heroes_before + 1, "R recruits at the selected guild")
		print("view checks: %d failures" % failures)
		quit(1 if failures > 0 else 0)
	return false

func _check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		print("  FAIL: ", msg)
	else:
		print("  ok: ", msg)
