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
	env.ambient_light_energy = 0.855 if not gothic_hero else 0.4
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

# ---------------------------------------------------------------- items, from the model
# A hero's pack shows each weapon and piece of gear as that hero's model has it: the weapon is
# the very mesh they carry, and gear is the piece itself, lifted off their sculpt and shown alone.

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
	sun.light_energy = 1.5
	vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, -140, 0)
	fill.light_energy = 0.45
	fill.light_color = Color(0.7, 0.8, 1.0)
	vp.add_child(fill)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 0.95)
	env.ambient_light_energy = 0.85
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

# Gear is cut out of the hero's own sculpt: only the triangles that belong to the piece (the
# helm's steel, the robe's cloth, the board of the shield) are kept, with the pieces HeroKit
# adds for its tier, and the piece is shown alone, as it would lie in a chest.

const _FLESH := ["skin", "eye", "hair", "iris", "pupil", "lash", "lip", "browhair", "gripwrap", "socket"]
## Things a class carries that are no part of its clothes.
const _CARRIED := {"archer": ["shaft", "plain-#d8d0c0", "leather-#3a2418"], "mage": ["book", "plain-#d8ccaa", "plain-#ff8a3a"]}
const _RIBBONS := {"dancer": ["silk"]}
const _MOUNT_BONES := ["mount", "mleg0", "mleg1", "mleg2", "mleg3", "wing_l", "wing_r"]
const _COATS := ["bay", "black", "whitecoat", "whitemane", "greycoat", "greymane", "wyvern", "feather", "membrane", "plain-"]

static func _named(mat: String, list: Array) -> bool:
	for k: String in list:
		if mat.begins_with(k):
			return true
	return false

## Whether a material of the sculpt is headwear that hangs past the head (a hood's cowl,
## a hat's band, a halo).
static func _headwear(cls: String, mat: String) -> bool:
	return mat.contains("hood") or mat in (HeroKit.HEAD_CLOTH.get(cls, []) as Array) or mat in (HeroKit.HEAD_TRIM.get(cls, []) as Array)

## Whether a triangle of the sculpt (by the bone it rides, its material and where it is)
## belongs to this slot's piece.
static func _belongs(cls: String, slot: String, family: String, bone: String, mat: String, at: Vector3, shield: Array, seated := false) -> bool:
	if _named(mat, _FLESH) or bone.begins_with("weapon"):
		return false
	var on_mount := bone in _MOUNT_BONES
	var on_shield := not shield.is_empty() and bone == "farm_l" and (mat == "shieldface" or (mat.begins_with("metal-") and absf((at - (shield[0] as Vector3)).dot(shield[1] as Vector3)) < float(shield[2])))
	match slot:
		"head":
			return bone == "head" or (bone == "torso" and (mat.contains("hood") or mat in (HeroKit.HEAD_CLOTH.get(cls, []) as Array)))
		"body":
			if on_mount or on_shield or bone == "head" or bone.begins_with("shin") or _headwear(cls, mat):
				return false
			if seated and (bone.begins_with("thigh") or (bone.begins_with("farm") and mat.begins_with("leather")) or (bone == "hips" and mat.begins_with("metal-#a8823a"))):
				return false   # a rider's bent legs, and the reins in their hand
			if family == "armor" and mat == "cloth-#5a120f":
				return false   # the cape is the knight's own
			if _named(mat, _RIBBONS.get(cls, []) as Array) and bone.ends_with("arm_r"):
				return false
			return not _named(mat, _CARRIED.get(cls, []) as Array)
		"extra":
			match family:
				"shield":
					return on_shield
				"scarves":
					return bone.ends_with("arm_r") and _named(mat, _RIBBONS.get(cls, []) as Array)
				"quiver":
					return bone == "torso" and _named(mat, _CARRIED.get(cls, []) as Array)
				"barding":
					return on_mount and not _named(mat, _COATS)
	return false

## The plane of a class's shield: [a point on it, its facing, how thick the board is].
static func _shield_plane(cls: String) -> Array:
	var ctx := {"fit": HeroKit._data(cls)}
	var face := HeroKit._part(ctx, "farm_l", "shieldface")
	if face.is_empty():
		return []
	var run := HeroKit._v(face["front"]) - HeroKit._v(face["back"])
	var n := Vector3(-run.z, 0.0, run.x).normalized()
	return [HeroKit._v(face["c"]), n, 0.03]

## A copy of the sculpt's mesh with only this slot's triangles, in the rest pose, wearing the
## dyes HeroKit gave the model.
func _cut(mi: MeshInstance3D, skel: Skeleton3D, cls: String, slot: String, family: String) -> MeshInstance3D:
	var out := ArrayMesh.new()
	var looks: Array[Material] = []
	var shield := _shield_plane(cls)
	var seated := bool(HeroMeshes._info(cls).get("seated", false))
	# A sculpted skullcap is a whole ball, half of it sunk in the head. Off the head it is a
	# cap, cut level under its brow band (the nasal bar stays).
	var rim := -1.0
	var cap := {}
	if slot == "head" and cls in HeroKit.CAP_HELMS:
		cap = HeroKit._cap({"j": {"head": HeroMeshes._v((HeroMeshes._info(cls)["joints"] as Dictionary)["head"])}, "fit": HeroKit._data(cls)})
		rim = float(cap["brow"]) - 0.006
	for si in mi.mesh.get_surface_count():
		var mat := mi.mesh.surface_get_material(si)
		var arr := mi.mesh.surface_get_arrays(si)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		if verts.is_empty() or idx.is_empty() or bones.is_empty():
			continue
		var per := bones.size() / verts.size()
		var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var kept := PackedInt32Array()
		var cuts := rim > 0.0 and mat.resource_name.begins_with("metal-") and not mat.resource_name.begins_with("metal-#a8823a")
		for t in range(0, idx.size(), 3):
			if cuts:
				var tri := [idx[t], idx[t + 1], idx[t + 2]]
				var mid := (verts[tri[0]] + verts[tri[1]] + verts[tri[2]]) / 3.0
				var nasal := absf(mid.x - float(cap["x"])) < 0.014 and mid.z > float(cap["zc"]) + float(cap["rz"]) * 0.75
				var under := 0
				for v: int in tri:
					if verts[v].y < rim:
						under += 1
				if under == 3 and not nasal:
					continue
				if under > 0 and not nasal:
					# Cut the triangle at the rim: the part above it stays.
					var poly: Array[int] = []
					for k in 3:
						var a: int = tri[k]
						var b: int = tri[(k + 1) % 3]
						if verts[a].y >= rim:
							poly.append(a)
						if (verts[a].y >= rim) != (verts[b].y >= rim):
							var f := (rim - verts[a].y) / (verts[b].y - verts[a].y)
							verts.append(verts[a].lerp(verts[b], f))
							normals.append(normals[a].lerp(normals[b], f).normalized())
							for w in per:
								bones.append(bones[a * per + w])
								weights.append(weights[a * per + w])
							poly.append(verts.size() - 1)
					for k in range(1, poly.size() - 1):
						if _belongs(cls, slot, family, "head", mat.resource_name, mid, shield, seated):
							kept.append(poly[0])
							kept.append(poly[k])
							kept.append(poly[k + 1])
					continue
			var v := idx[t]
			var best := 0
			for k in per:
				if weights[v * per + k] > weights[v * per + best]:
					best = k
			var bind := bones[v * per + best]
			var bone := String(mi.skin.get_bind_name(bind)) if mi.skin != null else skel.get_bone_name(bind)
			var at := (verts[v] + verts[idx[t + 1]] + verts[idx[t + 2]]) / 3.0
			if _belongs(cls, slot, family, bone, mat.resource_name, at, shield, seated):
				kept.append(v)
				kept.append(idx[t + 1])
				kept.append(idx[t + 2])
		if kept.is_empty():
			continue
		# Only the corners the piece uses, so its size is its own and not the whole figure's.
		var remap := {}
		var order := PackedInt32Array()
		for k in kept.size():
			var v: int = kept[k]
			if not remap.has(v):
				remap[v] = order.size()
				order.append(v)
			kept[k] = int(remap[v])
		var pv := PackedVector3Array()
		var pn := PackedVector3Array()
		for v in order:
			pv.append(verts[v])
			pn.append(normals[v])
		var cut := []
		cut.resize(Mesh.ARRAY_MAX)
		cut[Mesh.ARRAY_VERTEX] = pv
		cut[Mesh.ARRAY_NORMAL] = pn
		cut[Mesh.ARRAY_INDEX] = kept
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cut)
		var worn := mi.get_surface_override_material(si)
		looks.append(worn if worn != null else mat)
	if out.get_surface_count() == 0:
		return null
	var piece := MeshInstance3D.new()
	piece.mesh = out
	for i in looks.size():
		piece.set_surface_override_material(i, looks[i])
	return piece

## Which of HeroKit's added pieces (by the bone they ride) belong to a slot.
static func _kit_bone(slot: String, family: String, bone: String) -> bool:
	match slot:
		"head": return bone == "head"
		"body": return bone in ["torso", "hips", "uarm_l", "uarm_r", "thigh_l", "thigh_r"]
	match family:
		"shield": return bone == "farm_l"
		"quiver": return bone == "torso"
		"scarves": return bone == "farm_r"
		"barding": return bone == "mount"
	return false

## A piece of gear on its own: cut from the class's sculpt, with the tier's own fittings.
func _gear_icon(cls: String, promoted: bool, item: String, worn: Dictionary) -> Texture2D:
	var family: String = Defs.GEAR[item].get("family", "")
	var slot := ""
	var fams := Defs.class_gear(cls)
	for s: String in fams:
		if String(fams[s]) == family:
			slot = s
	if slot == "" or not HeroMeshes.has(cls):
		return null   # not something this class wears: the slot draws the plain picture
	var gear := worn.duplicate()
	gear[slot] = item
	# The whole hero, for the dyes of this gear; then only the piece is lifted out of it.
	var hero := HeroMeshes.build(cls, "", "", gear, promoted)
	var piece := Node3D.new()
	var found := hero.find_children("*", "Skeleton3D", true, false)
	if not found.is_empty():
		var skel: Skeleton3D = found[0]
		for n in skel.find_children("*", "MeshInstance3D", true, false):
			var part := _cut(n as MeshInstance3D, skel, cls, slot, family)
			if part != null:
				piece.add_child(part)
	hero.free()
	# The fittings of its tier, where HeroKit puts them on the resting figure.
	var info := HeroMeshes._info(cls)
	var joints: Dictionary = info["joints"]
	var j := {"s": 1.0, "w": 1.0, "up": Vector3.UP, "fwd": Vector3(0, 0, 1), "seated": bool(info.get("seated", false))}
	for k: String in joints:
		j[k] = HeroMeshes._v(joints[k])
	var only := {slot: item}
	var kit := HeroKit.build(cls, only, false, j)
	for bone: String in kit:
		var holder := kit[bone] as Node3D
		if _kit_bone(slot, family, bone) and holder.get_child_count() > 0:
			piece.add_child(holder)
		else:
			holder.free()
	if piece.get_child_count() == 0:
		piece.free()
		return null
	var turn := 28.0
	var tip := -14.0
	match family:
		"shield": turn = 62.0
		"quiver": turn = 150.0
		"barding": turn = 50.0
	if family == "shield":
		var plane := _shield_plane(cls)
		if not plane.is_empty():
			var n: Vector3 = plane[1]
			if n.x * (plane[0] as Vector3).x < 0.0:
				n = -n
			turn = rad_to_deg(-atan2(n.x, n.z)) + 22.0   # its face toward us, a little aslant
	var spun := Node3D.new()
	spun.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-tip)) * Basis(Vector3.UP, deg_to_rad(turn)), Vector3.ZERO)
	spun.add_child(piece)
	var vp := _item_viewport()
	vp.add_child(spun)
	var box := _bounds(spun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(maxf(box.size.x, box.size.y) * 1.04, 0.05)
	cam.position = box.get_center() + Vector3(0, 0, 5)
	vp.add_child(cam)
	return vp.get_texture()

# ---------------------------------------------------------------- statues
## A hero of this class cast in bronze, for the figures that stand by the globes of the
## selection card. `turn` is how far the figure is turned from facing us, in degrees.
func statue(cls: String, turn: float) -> Texture2D:
	var key := "statue:%s:%d" % [cls, int(turn)]
	if cache.has(key):
		return cache[key]
	var model := HeroModels.hero(cls, false, {}, "", 1)
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color("96753a")
	bronze.metallic = 0.25
	bronze.roughness = 0.38
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.has_meta("no_outline") or mi.mesh == null:
			mi.visible = false   # the base ring and shadow blob are no part of a statue
			continue
		mi.material_override = bronze
	Models.outline(model, 0.008)   # a dark edge, so the bronze stands clear of the map behind it
	var spun := Node3D.new()
	spun.rotation_degrees = Vector3(0, turn, 0)
	spun.add_child(model)
	var vp := _item_viewport()
	vp.size = Vector2i(132, 220)
	vp.add_child(spun)
	var box := _bounds(spun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = maxf(box.size.y * 1.04, 0.2)
	cam.position = box.get_center() + Vector3(0, 0, 5)
	vp.add_child(cam)
	cache[key] = vp.get_texture()
	return cache[key]
