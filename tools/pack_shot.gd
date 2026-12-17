extends SceneTree
## A staged screenshot of a hero's pack. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/pack_shot.gd -- --out=/tmp/pack.png [--class=knight]

var main
var frames := 0
var out_path := "/tmp/pack.png"
var cls := "knight"

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--class="):
			cls = a.substr(8)
	main = load("res://src/view/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		var w: World = main.world
		main.set_speed(0.0)
		w.time = Defs.DAY_LENGTH * 0.42
		w.gold += 100000
		w.briefed = true
		var c := w.castle()
		var guild := ""
		for b: String in Defs.BUILDINGS:
			if (Defs.BUILDINGS[b].get("recruits", []) as Array).has(cls):
				guild = b
		var hall := w.add_building(guild, Vector2i(c.pos) + Vector2i(4, 4), true)
		var h := w.recruit(hall, cls)
		h.level = 6
		h.gold = 412
		h.potions = 2
		var fams := h.gear_families()
		var tiers := {"body": "silver", "head": "steel", "extra": "silver"}
		for slot: String in fams:
			h.gear_slots[slot] = "%s_%s" % [tiers[slot], fams[slot]]
		h.weapon_item = "silver_" + String(h.weapons_allowed()[0])
		h.weapon_uses = 13
		var pack: Array[String] = ["iron_" + String(h.weapons_allowed()[0]), "dawnsplitter", "steel_" + String(h.weapons_allowed()[0]), "owlsight_hood", "knight_seal"]
		h.bag = pack
		h.bag_uses["steel_" + String(h.weapons_allowed()[0])] = 9
		h.recompute_stats()
		main.select_unit(h.id, true)
		main._sync_units(0.1)
		main.hud.refresh()
		main.hud.inventory.open(h)
	if frames == 8:
		main.hud.inventory.pick(main.hud.inventory.pack_slots[0])
	if frames == 14:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
