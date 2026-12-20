extends SceneTree
## Each class's item pictures beside the model they come from: the hero, then their weapon in
## Iron, Steel and Silver, then helm, body and extra. Needs a display (or xvfb):
## godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/gear_shot.gd -- --out=/tmp/gear.png [--classes=knight,archer]

var classes := ["knight", "myrmidon", "fighter", "archer", "mage", "cleric", "cavalier", "thief"]
var out_path := "/tmp/gear.png"
var frames := 0
var icons: Icons

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--classes="):
			classes = Array(a.substr(10).split(","))
	var bg := ColorRect.new()
	bg.color = Color("15120f")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	icons = Icons.new()
	root.add_child(icons)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.position = Vector2(20, 10)
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	root.add_child(grid)
	for cls: String in classes:
		var fams := Defs.class_gear(cls)
		var ws: Array = Defs.HERO_CLASSES[cls]["weapons"]
		var gear := {}
		for slot: String in fams:
			gear[slot] = "steel_%s" % fams[slot]
		var wkey := "steel_%s" % ws[0] if not ws.is_empty() else ""
		var full := TextureRect.new()
		full.texture = icons.get_icon("hero:%s:0:%s:%s:1" % [cls, ",".join(Defs.GEAR_SLOTS.map(func(s): return String(gear.get(s, "")))), wkey])
		full.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		full.custom_minimum_size = Vector2(104, 104)
		grid.add_child(full)
		var items: Array = []
		for tier in ["iron", "steel", "silver"]:
			items.append("%s_%s" % [tier, ws[0]] if not ws.is_empty() else "")
		for slot in ["head", "body", "extra"]:
			items.append(String(gear.get(slot, "")))
		items.append("silver_%s" % fams["body"] if fams.has("body") else "")
		for it: String in items:
			var s := ItemSlot.new(104)
			if it != "" and (Defs.WEAPONS.has(it) or Defs.GEAR.has(it)):
				s.fill(it, -1.0, 0, icons.item_icon(cls, false, it))
			grid.add_child(s)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 8:
		root.get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit(0)
	return false
