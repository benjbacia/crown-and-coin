extends SceneTree
## The Heroes tab with a staged company, optionally sorted. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/roster_shot.gd -- --out=/tmp/roster.png [--alert] [--sort=level|class|gold|health|kills]

const LINEUP := [
	["knight", "silver", "silver", "silver"], ["myrmidon", "silver", "silver", ""], ["mage", "silver", "steel", ""],
	["brigand", "steel", "silver", ""], ["cleric", "silver", "silver", ""], ["archer", "steel", "steel", "silver"],
	["cavalier", "steel", "steel", "steel"], ["fighter", "iron", "steel", ""], ["thief", "silver", "silver", ""],
	["dancer", "steel", "iron", "silver"], ["knight", "iron", "iron", "silver"], ["monk", "iron", "steel", ""],
]

var main
var frames := 0
var alert := false
var sort_by := "default"
var out_path := "/tmp/roster.png"

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		if a == "--alert":
			alert = true
		if a.begins_with("--sort="):
			sort_by = a.substr(7)
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		var w: World = main.world
		main.set_speed(0.0)
		w.time = Defs.DAY_LENGTH * 0.42   # early afternoon
		w.gold += 100000
		var c := w.castle()
		var guilds := {}
		var spot := Vector2i(c.pos) + Vector2i(-30, 30)
		var at := c.pos + Vector2(-1.5, 4.5)
		for i in LINEUP.size():
			var row: Array = LINEUP[i]
			var cls: String = row[0]
			var gname: String = Defs.HERO_CLASSES[cls]["guild"]
			if not guilds.has(gname):
				guilds[gname] = w.add_building(gname, spot + Vector2i(guilds.size() * 5, 0), true)
			var h: Hero = w.recruit(guilds[gname], cls)
			if h == null:
				continue
			var fams := Defs.class_gear(cls)
			for k in 3:
				var slot: String = ["body", "head", "extra"][k]
				if fams.has(slot) and row[k + 1] != "":
					h.gear_slots[slot] = "%s_%s" % [row[k + 1], fams[slot]]
			var ws: Array = Defs.HERO_CLASSES[cls]["weapons"]
			if not ws.is_empty():
				h.weapon_item = "%s_%s" % [row[1], ws[0]]
			h.recompute_stats()
			h.pos = at + Vector2((i % 6) * 1.15 + (i / 6) * 0.6, (i / 6) * 1.5)
			h.last_pos = h.pos
			h.level = 1 + (i * 5) % 9
			h.gold = (i * 37) % 120
			h.kills = (i * 7) % 20
			h.hp = h.max_hp * (0.35 + 0.65 * float((i * 5) % 12) / 11.0)
		main.focus(c.pos + Vector2(1.5, 3.5))
		main.cam_size = 8.0
		main._update_camera(0.0)
		main._sync_units(0.1)
	if frames == 4:
		main.hud.show_tab("heroes")
		main.hud.roster_sort = sort_by
		if alert:
			var hero: Hero = main.world.heroes()[0]
			main.show_hero_alert(hero.id, "%s is in trouble!" % hero.display_name)
	if frames == 12:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
