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
