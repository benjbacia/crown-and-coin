extends SceneTree
## Staged screenshots of the campaign's acts. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/act_shot.gd -- --act=4 --out=/tmp/act4.png
## --mode=goal (default) frames the act's stronghold or a Cinder Vault; --mode=briefing shows the
## act's briefing; --mode=victory wins the act; --mode=dragon wakes Morvaunt (act V); --mode=ending
## shows an ending (--ending=slay|pay|hire).

var main
var frames := 0
var out_path := "/tmp/act.png"
var act := 1
var mode := "goal"
var ending := "slay"

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--act="):
			act = int(a.substr(6))
		elif a.begins_with("--mode="):
			mode = a.substr(7)
		elif a.begins_with("--ending="):
			ending = a.substr(9)
	var w := World.new()
	w.story = {"ysolde": true}
	w.setup(3, act)
	GameLaunch._pending = {"mode": "world", "world": w}
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		var w: World = main.world
		main.set_speed(0.0)
		w.time = Defs.DAY_LENGTH * 10.42
		w.last_day = w.day_number()
		w.gold += 100000
		var target: Unit = w.hold() if w.hold() != null else w.get_unit(w.vault_ids[0])
		w.reveal(target.pos, 14.0)
		var guild := w.add_building("fighters_guild", Vector2i(w.castle().pos) + Vector2i(-30, 30), true)
		var party: Array[Hero] = []
		for i in 3:
			var h: Hero = w.recruit(guild)
			h.level = 8
			h.recompute_stats()
			h.pos = target.pos + Vector2(i * 0.9 - 4.0, 5.5 + 0.6 * (i % 2))
			h.last_pos = h.pos
			party.append(h)
		if mode == "dragon" or mode == "ending":
			var s := w.boss()
			s.damage_by[party[0].id] = 100.0
			s.hp = 1.0
			party[0].acc = 1000
			while s.alive:
				w.strike(party[0], s, 999.0)
			if mode == "ending":
				if ending == "slay":
					var d := w.boss()
					d.damage_by[party[1].id] = 100.0
					d.hp = 1.0
					party[1].acc = 1000
					while d.alive:
						w.strike(party[1], d, 999.0)
				else:
					w.add_story_hero(Defs.ACTS[2]["joins"][0])
					w.settle(ending)
		elif mode == "victory":
			if w.boss() != null:
				var b := w.boss()
				b.damage_by[party[0].id] = 100.0
				b.hp = 1.0
				party[0].acc = 1000
				while b.alive:
					w.strike(party[0], b, 999.0)
			else:
				while not w.vault_ids.is_empty():
					var v := w.get_unit(w.vault_ids[0])
					v.damage_by[party[0].id] = 100.0
					v.hp = 1.0
					party[0].acc = 1000
					while v.alive:
						w.strike(party[0], v, 999.0)
		main.focus(target.pos + Vector2(0.5, 1.5))
		main.cam_size = 9.0
		main._update_camera(0.0)
		main._sync_units(0.1)
		if mode == "goal" or mode == "dragon":
			if w.boss() != null:
				main.select_unit(w.boss().id)
			else:
				main.select_unit(target.id)
		if mode == "briefing":
			main.hud.story_panel.open()
	if frames == 14:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
