class_name Icons
extends Node
## Renders the placeholder 3D models into small textures once, for build buttons,
## portraits and the bounty buttons. Each icon is its own tiny lit scene.

const SIZE := 128
var cache: Dictionary = {}

func get_icon(key: String) -> Texture2D:
	if cache.has(key):
		return cache[key]
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var model := _model(key)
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
