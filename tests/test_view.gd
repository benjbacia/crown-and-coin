extends SceneTree
## Checks the 3D view's click maths: run with a display (or xvfb):
## godot --path . -s tests/test_view.gd

var main
var frames := 0
var failures := 0

func _init() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_settings.cfg"))
	Settings.reset_for_tests("user://test_settings.cfg")   # never the player's own settings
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
		# Sounds: the hire plays, and a hero who is gone still gets a death cry.
		Settings.set_value("audio/mute", false)
		main.focus(h.pos)
		main._update_camera(0.0)
		main.sfx.on_event({"kind": "recruited", "id": h.id, "pos": h.pos, "time": w.time})
		_check(main.sfx.players.any(func(p: AudioStreamPlayer) -> bool: return p.playing and p.stream != null), "hiring a hero plays a sound")
		for p: AudioStreamPlayer in main.sfx.players:
			p.stop()
		main.sfx.on_event({"kind": "died", "id": 99999, "pos": h.pos, "time": w.time, "name": "Nobody", "type": "fighter"})
		_check(main.sfx.players.any(func(p: AudioStreamPlayer) -> bool: return p.playing and p.stream.resource_path.ends_with("death.wav")), "a death plays a sound")
		main.sfx._chirp(99999, "Nobody", "fighter", {"kind": "died", "line": "green_die_1"}, h.pos)
		_check(main.sfx.players.any(func(p: AudioStreamPlayer) -> bool: return p.playing and p.has_meta("chirp")), "a hero who is gone still gets last words")
		_check(Sfx.voice_of("Hilde Ironjaw") == "f" and Sfx.voice_of("Brog Ironjaw") == "m", "heroes take the voice that fits their name")
		var missing := 0
		for cls: String in VoiceLines.LINES:
			var d: Dictionary = VoiceLines.LINES[cls]
			var keys: Array[String] = []
			for i in (d["hired"] as Array).size():
				keys.append("hired_%d" % (i + 1))
			for tier: String in d:
				if tier != "hired":
					for ev: String in d[tier]:
						for i in (d[tier][ev] as Array).size():
							keys.append("%s_%s_%d" % [tier, ev, i + 1])
			for k in keys:
				for v in ["m", "f"]:
					var path := "%s%s/%s/%s.ogg" % [Sfx.VOICE_DIR, cls, v, k]
					if not ResourceLoader.exists(path):
						missing += 1
						if missing < 5:
							print("  missing ", path)
		_check(missing == 0, "every spoken line has a recording in both voices (%d missing)" % missing)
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
		key.keycode = Hotkeys.build_key("market")
		main._input(key)
		_check(main.mode == "build:market", "%s starts placing a Market" % Hotkeys.name_of(key.keycode))
		key.keycode = KEY_ESCAPE
		main._input(key)
		_check(main.mode == "", "Esc cancels placement")
		key.keycode = Hotkeys.key("pause")
		main._input(key)
		_check(main.speed == 0.0, "Space pauses")
		main.select_unit(hall.id)
		main.hud.refresh()
		var heroes_before := w.heroes().size()
		w.gold += 1000
		main.hud.refresh()
		key.keycode = Hotkeys.key("recruit")
		main._input(key)
		_check(w.heroes().size() == heroes_before + 1, "R recruits at the selected guild")
		_fort_checks(w, c, h)
		_touch_checks(w, c, lair)
		_monarch_checks(w, c)
		_treasure_checks(w, c)
		_kit_checks()
		_codex_checks(w, h)
		_inventory_checks(w, h)
		_power_checks(w, c)
		_map_checks(w, c)
		_trade_checks(w, c)
		_roll_checks(w, c)
		print("view checks: %d failures" % failures)
		quit(1 if failures > 0 else 0)
	return false

## The map in the corner turns with the camera: W, A, S and D move the view box straight up,
## left, down and right on it, at any yaw. Clicking it still lands where it points.
func _map_checks(w: World, c: Building) -> void:
	var mm: Minimap = null
	for n in main.hud.find_children("*", "Control", true, false):
		if n is Minimap:
			mm = n
	_check(mm != null, "the HUD has a map")
	if mm == null:
		return
	_check(mm.size.x <= 260.0 and is_equal_approx(mm.size.x, mm.size.y), "the map stays a fixed size however big the world is (%s)" % mm.size)
	for yaw: float in [45.0, 135.0, 0.0, 270.0]:
		main.cam_yaw = yaw
		main.cam_yaw_goal = yaw
		main.focus(c.pos)
		var ax: Array = main._cam_axes()
		var here := Vector2(main.cam_target.x, main.cam_target.z)
		var fwd := Vector2((ax[1] as Vector3).x, (ax[1] as Vector3).z)
		var right := Vector2((ax[0] as Vector3).x, (ax[0] as Vector3).z)
		var xf := mm.xform()
		var up: Vector2 = xf * (here + fwd * 10.0) - xf * here
		var side: Vector2 = xf * (here + right * 10.0) - xf * here
		_check(absf(up.x) < 0.01 and up.y < -1.0, "W moves the view straight up the map at yaw %d (%s)" % [int(yaw), up])
		_check(absf(side.y) < 0.01 and side.x > 1.0, "D moves the view straight right on the map at yaw %d (%s)" % [int(yaw), side])
		for corner: Vector2 in [Vector2(0, 0), Vector2(World.W, 0), Vector2(World.W, World.H), Vector2(0, World.H)]:
			var px: Vector2 = xf * corner
			_check(px.x >= -0.5 and px.y >= -0.5 and px.x <= mm.size.x + 0.5 and px.y <= mm.size.y + 0.5, "the whole world fits on the map at yaw %d" % int(yaw))
	main.cam_yaw = 45.0
	main.cam_yaw_goal = 45.0
	var target := c.pos + Vector2(40, -25)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = mm.xform() * target
	mm._gui_input(click)
	_check(Vector2(main.cam_target.x, main.cam_target.z).distance_to(target) < 0.5, "clicking the map moves the camera to that spot")
	# The large map opens and closes on its key, and names the country under the camera.
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = Hotkeys.key("map")
	main._input(key)
	_check(main.hud.big_map != null and main.hud.big_map.visible, "%s opens the large map" % Hotkeys.name_of(Hotkeys.key("map")))
	key.keycode = KEY_ESCAPE
	main._input(key)
	_check(not main.hud.big_map.visible, "Esc closes the large map")
	main.focus(c.pos)
	main.hud._update_region_label()
	_check(main.hud.region_label.text == "The Fort Commons", "the HUD names the region under the camera (%s)" % main.hud.region_label.text)
	_check(main.terrain.grounds.size() > 60 and main.terrain.landmark_nodes.size() == w.landmarks.size(), "the ground is built in chunks and every landmark has a model (%d chunks)" % main.terrain.grounds.size())
## Trading Posts, Waystations, caravans and wrecks: models, cards and the post's two buttons.
func _trade_checks(w: World, c: Building) -> void:
	w.fort_rank = 2
	w.gold += 3000
	for v in w.buildings_of("village"):
		v.visited = true
	var post := w.add_building("trading_post", w.find_spot(c.pos, 4.0, 8.0, 2), true)
	var far: Building = Trade.routes(w, post).back()
	w.reveal(far.pos, 8.0)
	var ws := w.add_building("waystation", w.find_spot(far.pos, 2.0, 4.0, 1), true)
	Trade.dawn(w)
	var cv: Caravan = w.units.values().filter(func(u): return u is Caravan and u.alive and u.post_id == post.id)[0]
	var wreck := w._add_treasure("wreck", Vector2(w.nearest_passable(Vector2i(c.pos + Vector2(-4, 5)))) + Vector2(0.5, 0.5))
	wreck.gold = 55
	wreck.until = w.day() + 1.0
	w.reveal(wreck.pos, 3.0)
	main._sync_units(0.1)
	_check(main.unit_nodes.has(post.id) and main.unit_nodes.has(ws.id) and main.unit_nodes.has(cv.id) and main.unit_nodes.has(wreck.id), "the post, the waystation, its caravan and a wreck get models")
	main.select_unit(post.id)
	main.hud.refresh()
	var near: Building = Trade.route(w, post)
	_check(main.hud._selection_text().contains(near.display_name) and main.hud._selection_text().contains("Standing escort off"), "the post's card names its village and its escort")
	var btns: Array = main.hud.action_box.get_children().filter(func(b): return not b.is_queued_for_deletion())
	var route_btn: Button = btns.filter(func(b): return b.get_meta("action", "") == "route")[0]
	var stand_btn: Button = btns.filter(func(b): return b.get_meta("action", "") == "standing")[0]
	_check(not route_btn.disabled and stand_btn.text.ends_with("off"), "it offers Change route and the standing escort")
	route_btn.emit_signal("pressed")
	stand_btn.emit_signal("pressed")
	_check(Trade.route(w, post) != near and post.standing, "the buttons change the route and switch the escort on")
	main.hud.refresh()
	_check(main.hud._selection_text().contains(Trade.route(w, post).display_name) and main.hud._selection_text().contains("Standing escort on"), "and the card follows")
	main.select_unit(cv.id)
	_check(main.hud._selection_text().contains("Bound for %s" % near.display_name) and main.hud._selection_text().contains("%d gold" % cv.carrying), "a caravan's card says where it is going and what it carries")
	main.select_unit(wreck.id)
	_check(main.hud._selection_text().contains("55 gold"), "a wreck says what is left in it")
	main.select_unit(ws.id)
	_check(main.hud._selection_text().contains("Strongbox") and main.hud._selection_text().contains("potions"), "a Waystation's card explains itself")
	cv.alive = false
	wreck.alive = false
	post.standing = false
	main.select_unit(0)

## Chests, graves and elites: they get models, can be clicked, and explain themselves.
func _treasure_checks(w: World, c: Building) -> void:
	var at := c.pos + Vector2(-5, 4)
	var chest := w._add_treasure("chest", Vector2(w.nearest_passable(Vector2i(at))) + Vector2(0.5, 0.5))
	chest.level = 3
	var grave := w._add_treasure("grave", Vector2(w.nearest_passable(Vector2i(at + Vector2(2, 0)))) + Vector2(0.5, 0.5))
	grave.buried_name = "Test Hero"
	grave.display_name = "Grave of Test"
	var barrow := w._add_treasure("barrow", Vector2(w.nearest_passable(Vector2i(at + Vector2(-2, 1)))) + Vector2(0.5, 0.5))
	var l: Lair = w.lairs().filter(func(x): return not x.def_data().get("boss", false))[0]
	var elite := w.spawn_monster(l)
	if not elite.elite:
		w.make_elite(elite)
	elite.pos = at + Vector2(0, -2)
	w.reveal(at, 6.0)
	main.focus(at)
	main._update_camera(0.0)
	main._sync_units(0.1)
	_check(main.unit_nodes.has(chest.id) and main.unit_nodes.has(grave.id) and main.unit_nodes.has(barrow.id), "chests, graves and barrows get models")
	_check(main.unit_nodes.has(elite.id) and main.unit_nodes[elite.id].scale.x > 1.5, "an elite stands taller than its kin")
	var sp: Vector2 = main.camera.unproject_position(main.ground_pos(chest.pos) + Vector3(0, 0.4, 0))
	var hit: Array = main._pick(sp)
	_check(hit.size() == 2 and hit[1] == chest.id, "clicking a chest selects it (%s)" % [hit])
	main.select_unit(grave.id)
	_check(main.hud._selection_text().contains("Test Hero"), "a grave says who lies in it")
	main.select_unit(elite.id)
	_check(main.hud._selection_text().contains("Elite"), "an elite's card says so")
	grave.opened = true
	grave.opened_by = "Sly"
	main._sync_units(0.1)
	_check(main.unit_nodes.has(grave.id) and main.unit_nodes[grave.id].get_meta("look", "") == "opened", "a robbed grave changes its look")

## Keep Out signs, the Fort tab and Captain's orders, through the same clicks and keys a player uses.
func _fort_checks(w: World, c: Building, h: Hero) -> void:
	main.set_mode("")
	main.focus(c.pos)
	main._update_camera(0.0)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = Hotkeys.flag_key("keepout")
	main._input(key)
	_check(main.mode == "flag:keepout", "%s starts placing a Keep Out sign" % Hotkeys.name_of(key.keycode))
	var spot := c.pos + Vector2(-6, 5)
	main._click(main.camera.unproject_position(main.ground_pos(spot)))
	var signs := w.active_flags().filter(func(f): return f.type == "keepout")
	_check(signs.size() == 1 and signs[0].tile.distance_to(spot) < 0.6, "clicking the ground puts up a Keep Out sign")
	main.hud.show_tab("bounties")
	main.hud.refresh()
	_check(main.hud.bounty_list.get_children().any(func(b): return b is Button and b.text.begins_with("Keep Out")), "the sign shows in the Bounties list")
	main.hud.show_tab("fort")
	w.gold += 5000
	main.hud.refresh()
	_check(main.hud.fort_panel.order_buttons["field_mend"].disabled == false and main.hud.fort_panel.order_buttons["bolt_volley"].disabled, "the Fort tab offers the orders the Fort knows")
	main.hud.fort_panel.order_buttons["field_mend"].emit_signal("pressed")
	_check(main.mode == "order:field_mend", "picking an order waits for a click on the map")
	h.pos = c.pos + Vector2(3, 3)
	h.hp = h.max_hp * 0.3
	var g0 := w.gold
	main._click(main.camera.unproject_position(main.ground_pos(h.pos)))
	_check(w.gold == g0 - int(Defs.ORDERS["field_mend"]["cost"]) and h.hp > h.max_hp * 0.3 and main.mode == "", "clicking the map gives the order")
	main.hud.fort_panel.refresh()
	var rb: Button = main.hud.fort_panel.rank_btn
	_check(rb.visible and rb.text.begins_with("Raise to") and rb.disabled == (Fort.can_rank_up(w) != ""), "the Fort tab offers the next rank (%s)" % rb.text)
	main.hud.show_tab("build")

## Touch gestures, fed straight into the view as a phone would send them.
func _touch_checks(w: World, c: Building, lair: Lair) -> void:
	main.set_mode("")
	main.selected_id = 0
	main.focus(c.pos)
	main._update_camera(0.0)
	var csp: Vector2 = main.camera.unproject_position(main.ground_pos(c.pos) + Vector3(0, 0.5, 0))
	_finger(0, csp, true)
	_finger(0, csp, false)
	_check(main.selected_id == c.id and main.touch_used, "tapping the castle selects it")
	# Long-press shows a tooltip for what's under the finger.
	_finger(0, csp, true)
	main._touch_hold(0.6)
	_check(main.tip_pos == csp, "long-press pins a tooltip")
	main._update_hover()
	_check(main.hover_id == c.id, "the tooltip is about the castle")
	_finger(0, csp, false)
	_check(main.selected_id == c.id, "letting go after a long-press doesn't click")
	# Long-press cancels placing a building.
	main.set_mode("build:market")
	_finger(0, csp, true)
	main._touch_hold(0.6)
	_finger(0, csp, false)
	_check(main.mode == "", "long-press cancels placement")
	# Double-tap a lair: Attack bounty.
	main.focus(lair.pos)
	main._update_camera(0.0)
	var lsp: Vector2 = main.camera.unproject_position(main.ground_pos(lair.pos) + Vector3(0, 0.5, 0))
	var n := w.active_flags().size()
	main.anim_time += 1.0
	_finger(0, lsp, true)
	_finger(0, lsp, false)
	main.anim_time += 0.1
	_finger(0, lsp + Vector2(4, 2), true)
	_finger(0, lsp + Vector2(4, 2), false)
	_check(w.active_flags().size() == n + 1 and w.active_flags()[-1].type == "attack", "double-tapping a lair posts an Attack bounty")
	# Drag pans without clicking.
	var t0: Vector3 = main.cam_target
	main.selected_id = 0
	_finger(0, Vector2(600, 400), true)
	_drag(0, Vector2(700, 400), Vector2(100, 0))
	_finger(0, Vector2(700, 400), false)
	_check(main.cam_target.distance_to(t0) > 0.5 and main.selected_id == 0, "one-finger drag pans")
	# Pinch out zooms in.
	var size0: float = main.cam_size
	_finger(0, Vector2(600, 400), true)
	_finger(1, Vector2(700, 400), true)
	_drag(1, Vector2(800, 400), Vector2(100, 0))
	_finger(1, Vector2(800, 400), false)
	_finger(0, Vector2(600, 400), false)
	_check(main.cam_size < size0 * 0.75, "pinching out zooms in (%.1f -> %.1f)" % [size0, main.cam_size])
	_check(main.selected_id == 0, "a pinch doesn't click")

func _monarch_checks(w: World, c: Building) -> void:
	var m := w.monarch()
	main.touch_used = false
	main.set_mode("")
	main.selected_id = 0
	main.monarch_key()
	_check(not m.inside and main.selected_id == m.id, "M rides out and selects the Captain")
	main._sync_units(0.1)
	main.focus(m.pos)
	main._update_camera(0.0)
	var dest: Vector2 = m.pos + Vector2(3, 2)
	var sp: Vector2 = main.camera.unproject_position(main.ground_pos(dest))
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	press.position = sp
	main._unhandled_input(press)
	var release := press.duplicate()
	release.pressed = false
	main._unhandled_input(release)
	_check(m.order_pos.distance_to(dest) < 0.5, "right-click orders the Captain to walk (%s)" % m.order_pos)
	# Touch: tap the ground to walk.
	var dest2: Vector2 = m.pos + Vector2(-2, 3)
	var sp2: Vector2 = main.camera.unproject_position(main.ground_pos(dest2))
	main.anim_time += 2.0
	_finger(0, sp2, true)
	_finger(0, sp2, false)
	_check(m.order_pos.distance_to(dest2) < 0.5 and main.selected_id == m.id, "a tap orders the Captain to walk")
	main.monarch_key()
	_check(m.returning, "M again sends the Captain home")
	_side_missions()

## Side missions: the tracker lists an open job, a notice post marks it, and its letter opens and pauses.
func _side_missions() -> void:
	var sw: World = main.world
	_check(not main.hud.mission_panel.visible, "no side mission tracker while there are no jobs")
	var job := Missions.offer(sw, Defs.side_mission("vargas_larder"))
	main.hud.refresh()
	main._sync_missions()
	main._sync_units(0.1)
	_check(not job.is_empty() and main.hud.mission_panel.visible and main.hud.mission_list.get_child_count() == 1, "the tracker lists an open side mission")
	var row: Button = main.hud.mission_list.get_child(0)
	_check(row.text.contains("Varga's Larder") and row.text.contains("8 days") and row.tooltip_text.contains("250 gold"), "its row has the title, the time left and the reward (%s)" % row.text.replace("\n", " / "))
	_check(main.mission_nodes.has("vargas_larder"), "a notice post marks the job on the map")
	_check(Models.lair("supply_depot").get_child_count() > 0 and main.unit_nodes.has(int(job["target_id"])), "the supply depot has a model")
	main.set_speed(1.0)
	main.open_mission("vargas_larder")
	var sp: StoryPanel = main.hud.story_panel
	_check(sp.visible and sp.title.text == "Varga's Larder" and sp.body.text.contains("Reward: 250 gold") and main.speed == 0.0, "its letter opens and pauses the game")
	sp.close()
	_check(not sp.visible and main.speed == 1.0, "closing the letter carries on")
	var depot: Unit = sw.get_unit(int(job["target_id"]))
	depot.alive = false
	Missions.update(sw)
	main.hud.refresh()
	main._sync_missions()
	_check(not main.hud.mission_panel.visible and main.mission_nodes.is_empty(), "a finished job leaves the tracker and the map")

## The muster screen at the end of an act, and the Veterans' Roll on the Fort tab.
func _roll_checks(w: World, c: Building) -> void:
	w.gold += 20000
	for t in ["fencing_hall", "archery_range"]:
		var g := w.add_building(t, Vector2i(c.pos) + (Vector2i(-5, 3) if t == "fencing_hall" else Vector2i(4, -5)), true)
		for i in 2:
			w.recruit(g)
	var n := w.muster_candidates().size()
	w._win_act("test")
	main.hud.refresh()
	var boxes: Array = main.hud.muster_box.get_children().filter(func(x): return x is CheckBox)
	_check(main.hud.game_over_panel.visible and main.hud.muster_scroll.visible and boxes.size() == n, "the muster lists every hero who could march (%d of %d)" % [boxes.size(), n])
	var ticked: Array = boxes.filter(func(b): return b.button_pressed)
	_check(ticked.size() == mini(n, Defs.VETERANS), "the default four are ticked")
	var spare: Array = boxes.filter(func(b): return not b.button_pressed)
	_check(not spare.is_empty() and spare[0].disabled, "a fifth can't be ticked")
	(ticked[0] as CheckBox).button_pressed = false
	_check(w.march_pick_ids().size() == Defs.VETERANS - 1 and not w.march_pick_ids().has(int(ticked[0].get_meta("hero_id"))), "unticking a hero leaves them off the march")
	w.toggle_march(int(spare[0].get_meta("hero_id")))
	var keep: int = int(spare[0].get_meta("hero_id"))
	var left_name: String = w.get_unit(int(ticked[0].get_meta("hero_id"))).display_name
	var n2 := World.next_act(w)
	_check(n2.heroes().any(func(x): return x.display_name == w.get_unit(keep).display_name) and n2.roll.any(func(e): return e["name"] == left_name), "the muster decides who marches and who waits")
	var panel := FortPanel.new({"world": n2, "mode": ""})
	root.add_child(panel)
	n2.gold = 5000
	panel.refresh()
	var hire: Array = panel.roll_box.find_children("*", "Button", true, false).filter(func(b): return String(b.get_meta("action", "")).begins_with("rehire:"))
	_check(hire.size() == n2.roll.size() and not hire[0].disabled, "the Fort tab lists the Roll with Rehire buttons (%d)" % hire.size())
	hire[0].emit_signal("pressed")
	_check(n2.roll.any(func(e): return bool(e["coming"])), "pressing Rehire sends for the veteran")
	panel.queue_free()

## The field book: a page per class and monster, opened from a hero's card, the K key or the top bar.
func _codex_checks(w: World, h: Hero) -> void:
	var book: CodexPanel = main.hud.codex
	main.set_speed(1.0)
	main.select_unit(h.id)
	main.hud._actions_sig = ""
	main.hud.refresh()
	_check(main.hud.action_box.get_children().any(func(b): return b.get_meta("action", "") == "codex"), "a hero's card has an About button")
	_check(main.hud.press_action("codex") and book.visible and book.current == "class:" + h.type_id, "the About button opens the book at the hero's class (%s)" % book.current)
	_check(main.speed == 0.0 and main.hud.menu_open(), "the book pauses the campaign and takes the keyboard")
	_check(book.buttons.size() == Defs.HERO_CLASSES.size() + Defs.MONSTERS.size(), "one button per class and monster type")
	_check((book.buttons["monster:dragon"] as Button).disabled and (book.buttons["monster:dragon"] as Button).text == CodexPanel.LOCKED, "foes the company hasn't met are locked")
	var wolf: Button = book.buttons["monster:wolf"]
	_check(wolf.size.y >= CodexPanel.ROW_H, "book buttons are finger-sized (%.0f px)" % wolf.size.y)
	wolf.pressed.emit()
	_check(book.current == "monster:wolf" and book.title.text == "Wolf" and book.body.text.contains("Typing") and book.body.text.contains("Fangs"), "pressing a monster's button shows its lore and typing")
	_check(book.portrait.texture != null, "the page has a portrait")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_ESCAPE
	main._input(key)
	_check(not book.visible and main.speed == 1.0, "Esc closes the book and the campaign carries on")
	main.selected_id = 0
	key.keycode = Hotkeys.key("codex")
	main._input(key)
	_check(book.visible, "%s opens the book" % Hotkeys.name_of(Hotkeys.key("codex")))
	main._input(key)
	_check(not book.visible, "and closes it again")
	book.open("monster:goblin")
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	tap.position = Vector2(8, 8)
	(book.get_child(0) as Control).gui_input.emit(tap)
	_check(not book.visible, "tapping outside the book closes it")

## A hero's pack: opened from their card or the I key, one square per thing they carry.
func _inventory_checks(w: World, h: Hero) -> void:
	var pack: InventoryPanel = main.hud.inventory
	main.set_speed(1.0)
	h.bag.clear()
	h.bag_uses.clear()
	h.level = 3
	h.potions = 2
	var silver := "silver_" + String(h.weapons_allowed()[0])   # needs level 5
	h.bag.append(silver)
	h.bag.append("iron_hood")
	h.bag.append("crown_seal")
	h.recompute_stats()
	main.select_unit(h.id)
	main.hud._actions_sig = ""
	main.hud.refresh()
	_check(main.hud.press_action("inventory") and pack.visible and pack.hero_id == h.id, "a hero's card has a Pack button that opens their pack")
	_check(main.speed == 0.0 and main.hud.menu_open(), "the pack pauses the campaign and takes the keyboard")
	_check(pack.title.text.contains(h.display_name) and pack.figure.texture != null, "the pack names the hero and shows them")
	var ws: ItemSlot = pack.equip["weapon"]
	_check(ws.item == h.weapon_item and ws.wear < 0.0, "the weapon slot holds their Iron weapon, with no wear bar (%s)" % ws.item)
	var steel := "steel_" + String(h.weapons_allowed()[0])
	var iron := h.weapon_item
	h.weapon_item = steel
	h.weapon_uses = 6
	h.bag.append(iron)
	pack.show_hero(h)
	pack.pick(pack.pack_slots[3])
	_check(ws.wear > 0.0 and pack.detail.text.contains("Never wears out") and pack.detail.text.contains("breaks"), "a Steel weapon shows its wear, and the Iron spare is kept for when it breaks")
	var worn := true
	for slot: String in Defs.GEAR_SLOTS:
		var s: ItemSlot = pack.equip[slot]
		worn = worn and s.visible == h.gear_families().has(slot) and s.item == String(h.gear_slots.get(slot, ""))
	_check(worn, "each gear slot the class has shows what's worn there")
	_check(pack.pack_slots.size() == Defs.MAX_BAG and pack.pack_slots[0].item == silver and pack.pack_slots[2].item == "crown_seal" and pack.pack_slots[3].item == iron and pack.pack_slots[Defs.MAX_BAG - 1].item == "", "the pack has a square per item and empty squares for the room left")
	var belt := pack.belt_slots.filter(func(s: ItemSlot): return s.item == "potion").size()
	_check(pack.belt_slots.size() == Defs.MAX_POTIONS and belt == 2, "the belt shows their potions (%d of %d loops)" % [belt, pack.belt_slots.size()])
	_check(pack.purse_label.text == "%d gold" % h.gold, "the purse shows their gold")
	pack.pick(pack.pack_slots[0])
	_check(pack.detail.text.contains(Hero.item_name(silver)) and pack.detail.text.contains("Kept for level 5") and pack.pack_slots[0].selected and not ws.selected, "pointing at a pack square describes the item and the hero's plan for it")
	pack.pick(pack.pack_slots[1])
	_check(pack.detail.text.contains("Trading Wagon"), "a piece they can't better themselves with is marked for the wagon")
	pack.pick(pack.pack_slots[2])
	_check(pack.detail.text.contains("promote"), "a seal is kept for promotion")
	_check(pack.pack_slots[0].size.x >= 44.0 and pack.get_child(1).get_global_rect().size.x <= main.get_viewport().get_visible_rect().size.x, "squares are finger-sized and the pack fits the screen")
	var other := w.heroes().filter(func(o: Hero): return o.id != h.id)
	var key := InputEventKey.new()
	key.pressed = true
	if not other.is_empty():
		key.keycode = Hotkeys.key("next_hero")
		main._input(key)
		_check(pack.visible and pack.hero_id != h.id and main.selected_id == pack.hero_id, "Tab flips to the next hero's pack")
	key.keycode = KEY_ESCAPE
	main._input(key)
	_check(not pack.visible and main.speed == 1.0, "Esc closes the pack and the campaign carries on")
	main.select_unit(h.id)
	key.keycode = Hotkeys.key("inventory")
	main._input(key)
	_check(pack.visible and pack.hero_id == h.id, "%s opens the selected hero's pack" % Hotkeys.name_of(Hotkeys.key("inventory")))
	main._input(key)
	_check(not pack.visible, "and closes it again")
	h.bag.clear()
	h.recompute_stats()

## Guild powers from the guild's card: one that needs no aim, and one aimed with a click on the map.
func _power_checks(w: World, c: Building) -> void:
	main.set_mode("")
	w.gold += 5000
	var yard := w.add_building("training_yard", Vector2i(c.pos) + Vector2i(-6, -6), true)
	yard.level = 2
	main.select_unit(yard.id)
	main.hud._actions_sig = ""
	main.hud.refresh()
	var btn: Array = main.hud.action_box.get_children().filter(func(b): return b is Button and not b.is_queued_for_deletion() and b.get_meta("action", "") == "power")
	_check(btn.size() == 1 and String(btn[0].text).begins_with("Open Drill"), "a level 2 guild's card offers its power")
	var stable := w.add_building("cavalry_stable", Vector2i(c.pos) + Vector2i(6, -6), true)
	stable.level = 2
	var rider := w.recruit(stable)
	main.start_power(stable)
	_check(main.mode == "power:%d" % stable.id, "a power that needs a spot waits for a click on the map")
	main.focus(c.pos)
	main._update_camera(0.0)
	var spot := c.pos + Vector2(5, 6)
	var g0 := w.gold
	# The map is a different one each run, and on some a rise in front of the spot takes the
	# click (the nearest ground under the cursor wins), so the riders are held to where the
	# click landed, which must still be about there.
	var mp: Vector2 = main.camera.unproject_position(main.ground_pos(spot))
	var landed: Vector2 = main._mouse_ground(mp)
	main._click(mp)
	_check(main.mode == "" and w.gold == g0 - 120 and rider.call_key == "ride_out" and rider.call_pos.distance_to(landed) < 0.6 and landed.distance_to(spot) < 4.0, "clicking the map sends the guild's heroes there")

func _finger(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	main._unhandled_input(e)

func _drag(i: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	e.relative = rel
	main._unhandled_input(e)

func _check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		print("  FAIL: ", msg)
	else:
		print("  ok: ", msg)

## Gear and rank show on every sculpted hero: better kit adds pieces, and so does a promotion.
func _kit_checks() -> void:
	var legends := {}
	for k: String in Defs.LEGENDARY_GEAR:
		legends[String(Defs.LEGENDARY_GEAR[k]["family"])] = k
	var thin: Array = []
	var plain: Array = []
	for cls: String in Defs.HERO_CLASSES:
		var fams := Defs.class_gear(cls)
		var counts: Array = []
		for tier: String in ["iron", "steel", "silver", "legendary"]:
			var gear := {}
			for slot: String in fams:
				gear[slot] = legends.get(fams[slot], "silver_%s" % fams[slot]) if tier == "legendary" else "%s_%s" % [tier, fams[slot]]
			var m: Node3D = Models.hero(cls, false, gear, "", 7)
			counts.append(_mesh_count(m))
			if tier == "silver" and (Defs.HERO_CLASSES[cls] as Dictionary).has("promotion"):
				var p: Node3D = Models.hero(cls, true, gear, "", 7)
				if _mesh_count(p) <= int(counts[-1]):
					plain.append(cls)
				p.free()
			m.free()
		if not (int(counts[0]) < int(counts[1]) and int(counts[1]) < int(counts[2]) and int(counts[3]) >= int(counts[2])):
			thin.append("%s %s" % [cls, counts])
	_check(thin.is_empty(), "every class wears more pieces in Steel than Iron, and more again in Silver (%s)" % [thin])
	_check(plain.is_empty(), "a promoted hero of every class wears the pieces of its new rank (%s)" % [plain])

func _mesh_count(n: Node) -> int:
	var c := 1 if n is MeshInstance3D else 0
	for k in n.get_children():
		c += _mesh_count(k)
	return c
