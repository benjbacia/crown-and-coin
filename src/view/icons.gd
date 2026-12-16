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

## A half-body pixel-art portrait, GBA style: the model rendered tiny and crisp
## (no smoothing), framed from the waist up against a faction-coloured backdrop.
## Draw it with nearest-neighbour filtering so the pixels stay sharp.
const PORTRAIT_SIZE := Vector2i(48, 52)

func _portrait(key: String) -> Texture2D:
	var sub := key.substr(9)            # e.g. "hero:myrmidon"
	var vp := SubViewport.new()
	vp.size = PORTRAIT_SIZE
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var model := _model(sub)
	Models.outline(model, 0.008)
	model.rotation_degrees = Vector3(0, -25, 0)
	vp.add_child(model)
	var enemy := sub.begins_with("monster:")
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.6
	cam.rotation_degrees = Vector3(-12, 0, 0)
	var top := _model_top(model)
	cam.position = Vector3(0, top - 0.1, 0) + cam.transform.basis.z * 20.0
	vp.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -35, 0)
	sun.light_energy = 1.25
	vp.add_child(sun)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("8a1a24") if enemy else Color("1f4fae")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 0.95)
	env.ambient_light_energy = 0.7
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.25
	env.adjustment_contrast = 1.15
	we.environment = env
	vp.add_child(we)
	var tex := vp.get_texture()
	cache[key] = tex
	return tex

## Roughly where a model's head is, in the model's own space. A head is a small
## sphere; take the highest one, so mounted riders frame on the rider, not the
## horse. Long things (lances, staffs, banners) never count. Falls back to the
## top of the highest small part for models with no round head.
func _model_top(root: Node3D) -> float:
	var head := -1.0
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
		if box.size.y > 0.3 or box.size.x > 0.45 or box.size.z > 0.45:
			continue
		top = maxf(top, box.end.y)
		var sm := mi.mesh as SphereMesh
		if sm != null and sm.radius >= 0.05 and sm.radius <= 0.14:
			head = maxf(head, box.get_center().y)
	if head > 0.0:
		return head
	return minf(top, 1.4) - 0.08

func _model(key: String) -> Node3D:
	var parts := key.split(":")
	match parts[0]:
		"hero": return Models.hero(parts[1])
		"monster": return Models.monster(parts[1])
		"building": return Models.building(parts[1], Defs.BUILDINGS[parts[1]]["size"])
		"lair": return Models.lair(parts[1])
		"flag": return Models.flag(Color(parts[1]))
		"caravan": return Models.caravan()
	return Node3D.new()
