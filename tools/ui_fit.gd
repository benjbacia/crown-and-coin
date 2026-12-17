extends SceneTree
## Walks the game through its busiest screens and reports anything on the interface that hangs
## off the edge of the window or sits on top of a neighbouring panel. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tools/ui_fit.gd -- --out=/tmp/fit --scale=1.15
## Writes <out>-<screen>.png for each screen and exits 1 if anything did not fit.

var main
var frames := 0
var out_path := ""
var scale := 1.0
var text_scale := 1.0
var step := -1
var steps: Array = []
var problems := 0
var hero: Hero

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--scale="):
			scale = float(a.substr(8))
		elif a.begins_with("--text="):
			text_scale = float(a.substr(7))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_settings.cfg"))
	Settings.reset_for_tests("user://test_settings.cfg")   # never the player's own settings
	var w := World.new()
	w.setup(3, 3)
	w.briefed = true
	GameLaunch._pending = {"mode": "world", "world": w}
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)
	steps = [
		["town", func(): main.select_unit(hero.id); main.hud.show_tab("build")],
		["bounties", func(): main.select_unit(main.world.castle_id); main.hud.show_tab("bounties")],
		["heroes", func(): main.select_unit(hero.id); main.hud.show_tab("heroes")],
		["fort", func(): main.select_unit(_first("marketplace")); main.hud.show_tab("fort")],
		["guild", func(): main.select_unit(_first("fighters_guild")); main.hud.show_tab("build")],
		["map", func(): main.hud.toggle_big_map()],
		["help", func(): main.hud.toggle_big_map(); main.hud.toggle_help()],
		["book", func(): main.hud.toggle_help(); main.hud.codex.open()],
		["pack", func(): main.hud.codex.close(); main.hud.inventory.open(hero)],
		["letter", func(): main.hud.inventory.close(); main.open_mission(String(Missions.active(main.world)[0]["key"]))],
		["menu", func(): main.hud.story_panel.close(); main.hud.toggle_menu()],
		["save", func(): main.hud.game_menu._show("save")],
		["settings", func(): main.hud.game_menu._show("settings")],
		["controls", func(): _settings_page("controls")],
		["display", func(): _settings_page("display")],
		["muster", func(): main.hud.game_menu.close(); main.world._win_act("Staged for the fit check.")],
	]

func _first(type: String) -> int:
	var bs: Array = main.world.buildings_of(type)
	return (bs[0] as Building).id if not bs.is_empty() else main.world.castle_id

func _settings_page(p: String) -> void:
	for n: Node in main.hud.game_menu.find_children("*", "Control", true, false):
		if n.has_method("show_page"):
			n.call("show_page", p)

func _stage() -> void:
	var w: World = main.world
	main.set_speed(0.0)
	Settings.set_value("display/ui_scale", scale)
	if text_scale != 1.0:
		Settings.set_value("accessibility/text_scale", text_scale)
	w.time = Defs.DAY_LENGTH * 6.42
	w.last_day = w.day_number()
	w.gold += 1234567
	var c := w.castle()
	w.reveal(c.pos, 16)
	Fort._finish_rank(w)
	var kinds := ["fighters_guild", "archery_range", "temple", "marketplace", "guard_tower"]
	var guilds: Array[Building] = []
	for i in kinds.size():
		if not Defs.BUILDINGS.has(kinds[i]):
			continue
		var b := w.add_building(kinds[i], Vector2i(c.pos) + Vector2i(-8 + i * 4, 5), true)
		if i < 3:
			guilds.append(b)
	for i in 14:
		var h := w.recruit(guilds[i % guilds.size()])
		if h == null:
			continue
		h.level = 3 + i % 7
		h.recompute_stats()
		if hero == null:
			hero = h
	Fort.teach_all(w)
	hero.level = 12
	hero.recompute_stats()
	for d: Dictionary in Defs.side_missions(3):
		Missions.offer(w, d)
	Missions.update(w)
	for i in 7:
		w.place_flag("explore", null, w.random_frontier(c.pos, 20.0 + i), 100 + i * 50)
	w.place_flag("defend", c, Vector2.ZERO, 300)
	Fort.update(w, Defs.TAKERS_EVERY + 0.1)
	main.focus(c.pos + Vector2(0, 3))
	main._update_camera(0.0)
	main._sync_units(0.1)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		_stage()
	if frames < 6 or (frames - 6) % 8 != 0:
		return false
	if step >= 0:
		var label: String = steps[step][0]
		_audit(label)
		if out_path != "":
			root.get_texture().get_image().save_png("%s-%s.png" % [out_path, label])
	step += 1
	if step >= steps.size():
		print("ui_fit %s at %d%%%s: %s" % [root.size, int(scale * 100), " text x%.2f" % text_scale if text_scale != 1.0 else "", "everything fits" if problems == 0 else "%d problem(s)" % problems])
		quit(1 if problems > 0 else 0)
		return true
	(steps[step][1] as Callable).call()
	main.hud.refresh()
	return false

# ---------------------------------------------------------------- the check

func _audit(label: String) -> void:
	var view := root.get_visible_rect()
	_walk(main, view, label)
	# The panels around the edge must not sit on one another.
	var panels: Array[Control] = []
	for n: Node in main.hud.hud_root.get_children():
		var p := n as PanelContainer
		if p != null and p.is_visible_in_tree() and p.get_global_rect().get_area() < view.get_area() * 0.5 and p.anchor_left != 0.5:
			panels.append(p)
	for i in panels.size():
		for j in range(i + 1, panels.size()):
			var cut := panels[i].get_global_rect().intersection(panels[j].get_global_rect())
			if cut.size.x > 1.0 and cut.size.y > 1.0:
				problems += 1
				print("  [%s] panels overlap by %s: %s and %s" % [label, cut.size, _describe(panels[i]), _describe(panels[j])])

func _walk(n: Node, view: Rect2, label: String) -> void:
	var c := n as Control
	if c != null:
		if not c.is_visible_in_tree():
			return
		var r := c.get_global_rect()
		if r.size.x > 0.0 and r.size.y > 0.0 and not view.grow(1.0).encloses(r):
			problems += 1
			print("  [%s] off screen: %s rect %s in a %s view" % [label, _describe(c), r, view.size])
			return   # its children hang off with it
		# Nothing may poke out through the frame of the panel it sits in.
		var frame := c.get_parent()
		while frame != null and not (frame is PanelContainer):
			frame = frame.get_parent()
		if frame != null and r.size.x > 0.0 and r.size.y > 0.0 and not (frame as Control).get_global_rect().grow(1.0).encloses(r):
			problems += 1
			print("  [%s] pokes out of its panel: %s rect %s, panel %s" % [label, _describe(c), r, (frame as Control).get_global_rect()])
			return
		# Inside these, anything past the edge is clipped or scrolled, which is fine.
		var sc := c as ScrollContainer
		if sc != null:
			for k in sc.get_children():
				var inner := k as Control
				if inner != null and not (k is ScrollBar) and inner.size.x > sc.size.x + 1.0:
					problems += 1
					print("  [%s] cut off sideways: %s is %d wide in a %d wide list" % [label, _describe(inner), int(inner.size.x), int(sc.size.x)])
		if sc != null or c is RichTextLabel or c.clip_contents:
			return
	for k in n.get_children():
		_walk(k, view, label)

func _describe(c: Control) -> String:
	var text := ""
	if c is Label or c is Button:
		text = String(c.get("text")).substr(0, 30).replace("\n", " ")
	else:
		var labels := c.find_children("*", "Label", true, false)
		if not labels.is_empty():
			text = String((labels[0] as Label).text).substr(0, 30).replace("\n", " ")
	return "%s \"%s\"" % [c.get_class(), text]
