class_name Icons
extends Node
## Renders the placeholder 3D models into small textures once, for build buttons,
## portraits and the bounty buttons. Each icon is its own tiny lit scene.

const SIZE := 128
var cache: Dictionary = {}

func get_icon(key: String) -> Texture2D:
	if cache.has(key):
		return cache[key]
	if key.begins_with("portrait:"):
		return _portrait(key)
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var model := _model(key)
	if not (HeroModels.gothic and (key.begins_with("hero:") or key.begins_with("monster:"))):
		Models.outline(model, 0.01 if key.begins_with("hero:") or key.begins_with("monster:") else 0.016)
	vp.add_child(model)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var is_person := key.begins_with("hero:") or key.begins_with("monster:")
	cam.size = 0.9 if is_person else (3.2 if key.begins_with("building:castle") else 2.6)
	cam.rotation_degrees = Vector3(-30, 45, 0)
	var look := Vector3(0, 0.45 if is_person else 0.6, 0)
	if key.begins_with("flag:"):
		cam.size = 1.6
		look = Vector3(0, 0.75, 0.1)
	cam.position = look + cam.transform.basis.z * 20.0
	vp.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -20, 0)
	sun.light_energy = 1.1
	vp.add_child(sun)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.9)
	env.ambient_light_energy = 0.6
	we.environment = env
	vp.add_child(we)
	var tex := vp.get_texture()
	cache[key] = tex
	return tex

## A portrait rendered from the unit's own model (mood board rule 14): head and shoulders,
## lit from the upper left against a house-coloured backdrop, so the face, colours and gear
## always match the sprite. Hero keys carry their gear: see hero_key().
const PORTRAIT_SIZE := Vector2i(120, 130)
## Portrait framing for oversized models: [camera size, camera height].
const BIG_PORTRAITS := {"monster:dragon": [3.2, 1.5]}

## The icon key for a hero as they look right now (class, promotion, gear, weapon, face).
static func hero_key(h: Hero) -> String:
	var g: Array[String] = []
	for slot: String in Defs.GEAR_SLOTS:
		g.append(String(h.gear_slots.get(slot, "")))
	return "hero:%s:%d:%s:%s:%d" % [h.type_id, 1 if h.promoted else 0, ",".join(g), h.weapon_item, h.id]

func _portrait(key: String) -> Texture2D:
	var sub := key.substr(9)            # e.g. "hero:myrmidon:0:..."
	var vp := SubViewport.new()
	vp.size = PORTRAIT_SIZE
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var model := _model(sub)
	var enemy := sub.begins_with("monster:")
	var gothic_hero := HeroModels.gothic and (sub.begins_with("hero:") or sub.begins_with("monster:"))
	if not gothic_hero:
		Models.outline(model, 0.008 if enemy else 0.004)
	model.rotation_degrees = Vector3(0, -28, 0)
	vp.add_child(model)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var top := _model_top(model)
	cam.size = 0.3 if not enemy else 0.6
	cam.rotation_degrees = Vector3(-8, 0, 0)
	cam.position = Vector3(0, top - (0.06 if not enemy else 0.1), 0) + cam.transform.basis.z * 20.0
	if BIG_PORTRAITS.has(sub):
		# Models far bigger than a person: frame the whole creature instead of a head.
		var fr: Array = BIG_PORTRAITS[sub]
		cam.size = float(fr[0])
		cam.position = Vector3(0, float(fr[1]), 0) + cam.transform.basis.z * 20.0
	vp.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -40, 0)
	sun.light_energy = 1.2 if not gothic_hero else 0.85   # textured faces wash out under the full sun
	vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, 140, 0)
	fill.light_energy = 0.3
	fill.light_color = Color(0.7, 0.8, 1.0)
	vp.add_child(fill)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("3a1014") if enemy else Color("1d2c4a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 0.95)
	env.ambient_light_energy = 0.55 if not gothic_hero else 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	vp.add_child(we)
	var tex := vp.get_texture()
	cache[key] = tex
	return tex

## Roughly where a model's head is, in the model's own space: the mesh marked "head" if
## there is one (heroes), else the top of the highest small part.
func _model_top(root: Node3D) -> float:
	if root.has_meta("head_y"):
		return float(root.get_meta("head_y"))   # a sculpted hero knows where its head is
	var top := 0.4
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.has_meta("no_outline"):
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != root and n is Node3D:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var box := xf * mi.get_aabb()
		if mi.has_meta("head"):
			return box.get_center().y
		if box.size.y > 0.3 or box.size.x > 0.45 or box.size.z > 0.45:
			continue
		top = maxf(top, box.end.y)
	return minf(top, 1.4) - 0.08

func _model(key: String) -> Node3D:
	var parts := key.split(":")
	match parts[0]:
		"hero":
			if parts.size() >= 6:
				var g := {}
				var pieces := parts[3].split(",")
				for i in mini(pieces.size(), Defs.GEAR_SLOTS.size()):
					if pieces[i] != "":
						g[Defs.GEAR_SLOTS[i]] = pieces[i]
				return Models.hero(parts[1], parts[2] == "1", g, parts[4], int(parts[5]))
			return Models.hero(parts[1])
		"monster": return Models.monster(parts[1])
		"building": return Models.building(parts[1], Defs.BUILDINGS[parts[1]]["size"])
		"lair": return Models.lair(parts[1])
		"flag": return Models.flag(Color(parts[1]))
		"caravan": return Models.caravan()
		"collector": return Models.collector()
		"treasure": return Models.treasure(parts[1], int(parts[2]) if parts.size() > 2 else 1, parts.size() > 3 and parts[3] == "1")
	return Node3D.new()

# ---------------------------------------------------------------- items, as worn
# A hero's pack shows each weapon and piece of gear as it looks on that hero: the weapon is
# the very mesh they carry, and gear is a close view of the part of their model that wears it.

const ITEM_SIZE := 152

## The picture of an item for a hero of this class, or null when the item isn't drawn on the
## model (a potion, coins, a seal), in which case the slot draws its own picture.
## `worn` is the rest of the hero's gear (as Hero.gear_slots), so a close view of the armour
## shows their own shield beside it and not a plain one.
func item_icon(cls: String, promoted: bool, item: String, worn: Dictionary = {}) -> Texture2D:
	if not (Defs.WEAPONS.has(item) or Defs.GEAR.has(item)) or not Defs.HERO_CLASSES.has(cls):
		return null
	var others: Array[String] = []
	if Defs.GEAR.has(item):
		for slot: String in Defs.GEAR_SLOTS:
			others.append(String(worn.get(slot, "")))
	var key := "item:%s:%d:%s:%s" % [cls, 1 if promoted else 0, item, ",".join(others)]
	if not cache.has(key):
		cache[key] = _weapon_icon(cls, item) if Defs.WEAPONS.has(item) else _gear_icon(cls, promoted, item, worn)
	return cache[key]

func _item_viewport() -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(ITEM_SIZE, ITEM_SIZE)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	# The same lamp as the interface: high, from the top left, with a dim cool fill.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.light_energy = 1.15
	vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, -140, 0)
	fill.light_energy = 0.25
	fill.light_color = Color(0.7, 0.8, 1.0)
	vp.add_child(fill)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 0.95)
	env.ambient_light_energy = 0.5
	we.environment = env
	vp.add_child(we)
	return vp

## The box around every mesh under a node, in that node's parent's space.
func _bounds(node: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for c in node.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != node.get_parent() and n is Node3D:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var box := xf * mi.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out

## The weapon this class would hold, built by the same code that puts it in their hand,
## laid across the cell from the bottom left to the top right.
func _weapon_icon(cls: String, item: String) -> Texture2D:
	var holder := Node3D.new()
	var wtype: String = Defs.WEAPONS[item].get("type", "")
	var j := {"s": 1.0, "w": 1.0, "hand_r": Vector3.ZERO, "hand_l": Vector3.ZERO, "up": Vector3.UP, "fwd": Vector3(0, 0, 1)}
	if HeroMeshes.has(cls):
		var info := HeroMeshes._info(cls)
		var joints: Dictionary = info["joints"]
		for k: String in joints:
			j[k] = HeroMeshes._v(joints[k])
		HeroMeshes._arm(holder, j, cls, item, wtype, info)
	else:
		HeroModels._weapon(holder, j, cls, item, {"cls": cls, "pose": ""})
	if holder.get_child_count() == 0:
		holder.free()
		return null
	var dir: Vector3 = j.get("w_dir", Vector3.UP)
	var edge: Vector3 = j.get("w_edge", Vector3.RIGHT)
	var upright := HeroRig._frame(dir, edge).inverse()
	var turned := Node3D.new()
	if wtype in HeroMeshes.TOMES:
		# A book: its cover toward us, tipped back a little.
		turned.transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(-12.0)) * Basis(Vector3.RIGHT, deg_to_rad(48.0)) * upright, Vector3.ZERO)
	else:
		var lean := -30.0 if wtype == "bow" else -45.0
		turned.transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(lean)) * Basis(Vector3.UP, deg_to_rad(20.0)) * upright, Vector3.ZERO)
	turned.add_child(holder)
	var cell := Node3D.new()
	cell.add_child(turned)
	var vp := _item_viewport()
	vp.add_child(cell)
	var box := _bounds(turned)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(maxf(box.size.x, box.size.y) * 1.12, 0.05)
	cam.position = box.get_center() + Vector3(0, 0, 5)
	vp.add_child(cam)
	return vp.get_texture()

## Where to look on a class's model for each kind of gear: [what to centre on, how much
## to show (in model units), how far to turn the model].
func _gear_icon(cls: String, promoted: bool, item: String, worn: Dictionary) -> Texture2D:
	var family: String = Defs.GEAR[item].get("family", "")
	var slot := ""
	var fams := Defs.class_gear(cls)
	for s: String in fams:
		if String(fams[s]) == family:
			slot = s
	if slot == "":
		return null   # not something this class wears: the slot draws the plain picture
	var gear := worn.duplicate()
	gear[slot] = item
	var model := HeroModels.hero(cls, promoted, gear, "", 1)
	var head := _model_top(model)
	var at := Vector3(0, head - 0.2, 0)
	var show := 0.42
	var turn := -24.0
	var info := HeroMeshes._info(cls) if HeroMeshes.has(cls) else {}
	var joints: Dictionary = info.get("joints", {})
	var mirrored := not bool((model.get_meta("rig", {}) as Dictionary).get("tome", false))
	match slot:
		"head":
			at = Vector3(0, head - 0.015, 0)
			show = 0.2
		"body":
			if joints.has("neck") and joints.has("pelvis"):
				var neck := HeroMeshes._v(joints["neck"])
				var pelvis := HeroMeshes._v(joints["pelvis"])
				at = Vector3(0, (neck.y + pelvis.y) * 0.5 - 0.005, 0)
				show = (neck.y - pelvis.y) * 1.22
		"extra":
			match family:
				"shield":
					if joints.has("hand_l") and joints.has("elbow_l"):
						var grip := (HeroMeshes._v(joints["hand_l"]) + HeroMeshes._v(joints["elbow_l"])) * 0.5
						at = Vector3(-grip.x if mirrored else grip.x, grip.y, 0)
						show = 0.34
						turn = -40.0
				"quiver":
					turn = 155.0   # it hangs on the back
					show = 0.46
				"barding":
					at = Vector3(0, 0.5, 0)
					show = 1.15
					turn = -50.0
				_:
					at = Vector3(0, head - 0.3, 0)
					show = 0.62
	var spun := Node3D.new()
	spun.rotation_degrees = Vector3(0, turn, 0)
	spun.add_child(model)
	var vp := _item_viewport()
	vp.add_child(spun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = show
	cam.rotation_degrees = Vector3(-8, 0, 0)
	cam.position = Basis(Vector3.UP, deg_to_rad(turn)) * at + cam.transform.basis.z * 20.0
	vp.add_child(cam)
	return vp.get_texture()
