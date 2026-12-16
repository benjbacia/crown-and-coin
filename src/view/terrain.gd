class_name Terrain3D
extends Node3D
## Builds the 3D landscape from the World's tile map: a smooth, textured height mesh
## (grass, forest floor, sand, dirt roads, rock and snow blended in a shader), an
## animated water plane, and instanced trees, bushes and boulders.
## Unexplored land fades into black shroud with soft edges, like a classic RTS.

const HEIGHTS := {
	Defs.TERRAIN_GRASS: 0.0,
	Defs.TERRAIN_FOREST: 0.05,
	Defs.TERRAIN_WATER: -0.55,
	Defs.TERRAIN_MOUNTAIN: 1.4,
}
const SUB := 3            # mesh vertices per tile edge
const FOG := Color(0.0, 0.0, 0.0)
const WATER_Y := -0.2

const GROUND_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_dark_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scale = 0.45;
uniform float winter = 0.0;   // 0..1, a dusting of snow over the low ground
uniform sampler2D shroud : filter_linear;
uniform vec2 map_size;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 tri(sampler2D t, vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return texture(t, p.zy * scale).rgb * w.x + texture(t, p.xz * scale).rgb * w.y + texture(t, p.xy * scale).rgb * w.z;
}

void fragment() {
	vec2 uv = wpos.xz * scale;
	// Large-scale variation so the grass doesn't look like wallpaper.
	float var_a = texture(grass_dark_tex, uv * 0.11).g;
	vec3 grass = mix(texture(grass_tex, uv).rgb, texture(grass_tex, uv * 0.37 + 0.5).rgb, 0.4);
	grass *= mix(0.85, 1.12, var_a);
	vec3 col = grass;
	col = mix(col, texture(grass_dark_tex, uv).rgb, COLOR.r);
	col = mix(col, texture(dirt_tex, uv).rgb, COLOR.g);
	float shore = 1.0 - smoothstep(-0.16, -0.04, wpos.y);
	col = mix(col, texture(sand_tex, uv).rgb, shore);
	float slope = 1.0 - wnorm.y;
	float rock = max(smoothstep(0.25, 0.45, slope), smoothstep(0.55, 0.9, wpos.y));
	col = mix(col, tri(rock_tex, wpos, wnorm), rock);
	float snow = smoothstep(1.95, 2.15, wpos.y) * (1.0 - smoothstep(0.55, 0.75, slope));
	col = mix(col, texture(snow_tex, uv).rgb, snow);
	float frost = winter * (1.0 - smoothstep(0.35, 0.7, slope)) * (0.55 + 0.25 * texture(grass_dark_tex, uv * 0.37).r);
	col = mix(col, texture(snow_tex, uv).rgb, clamp(frost, 0.0, 0.8));
	// Shroud: sampled from a one-pixel-per-tile texture, so its edges come out soft.
	col *= smoothstep(0.05, 0.95, texture(shroud, wpos.xz / map_size).r);
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
"""

const WATER_SHADER := """
shader_type spatial;
render_mode blend_mix, specular_schlick_ggx, cull_disabled;

uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform sampler2D shroud : filter_linear;
uniform vec2 map_size;
uniform vec3 deep : source_color = vec3(0.02, 0.33, 0.52);
uniform vec3 shallow : source_color = vec3(0.1, 0.74, 0.78);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wpos.xz * 0.09;
	float a = texture(ripples, uv + vec2(TIME * 0.02, TIME * 0.013)).r;
	float b = texture(ripples, uv * 1.7 - vec2(TIME * 0.017, -TIME * 0.021)).r;
	float r = (a + b) * 0.5;
	vec3 col = mix(deep, shallow, smoothstep(0.25, 0.8, r));
	// Glints: thin bright ridges where both ripple layers peak.
	float glint = smoothstep(0.7, 0.76, r);
	col += vec3(0.25, 0.3, 0.3) * glint;
	float seen = texture(shroud, wpos.xz / map_size).r;
	ALBEDO = col * seen;
	ROUGHNESS = 0.18;
	METALLIC = 0.0;
	SPECULAR = 0.8 * seen;
	NORMAL_MAP = vec3(0.5 + (a - b) * 0.35, 0.5 + (b - a) * 0.35, 1.0);
	ALPHA = mix(0.88, 0.96, seen);
}
"""

var world: World
var ground := MeshInstance3D.new()
var water := MeshInstance3D.new()
var flora: Array[MultiMeshInstance3D] = []
var corner_h := PackedFloat32Array()
var forest_w := PackedFloat32Array()   # per mesh vertex
var road_w := PackedFloat32Array()     # per mesh vertex
var verts := PackedVector3Array()
var normals := PackedVector3Array()
var indices := PackedInt32Array()
var props: Array = []   # [kind:int, Vector3 pos, float scale, float yaw, Vector2i tile]
var explored_count := -1
var shroud_img: Image
var shroud_tex: ImageTexture
var ground_mat := ShaderMaterial.new()
var flora_std := StandardMaterial3D.new()
var mana_nodes: Array = []   # [Node3D, Vector2i tile]
var winter_amount := -1.0   # -1 until the first refresh, which snaps straight to the season

func setup(w: World) -> void:
	world = w
	var r := RandomNumberGenerator.new()
	r.seed = w.seed_value
	_build_heights(r)
	_build_geometry()
	_build_roads()
	_scatter_props(r)
	_place_mana_nodes(r)

	shroud_img = Image.create(World.W, World.H, false, Image.FORMAT_L8)
	shroud_tex = ImageTexture.create_from_image(shroud_img)
	var gsh := Shader.new()
	gsh.code = GROUND_SHADER
	ground_mat.shader = gsh
	for n: String in ["grass", "grass_dark", "dirt", "sand", "rock", "snow"]:
		ground_mat.set_shader_parameter(n + "_tex", Tex.get_tex(n))
	ground_mat.set_shader_parameter("shroud", shroud_tex)
	ground_mat.set_shader_parameter("map_size", Vector2(World.W, World.H))
	flora_std.vertex_color_use_as_albedo = true
	flora_std.roughness = 0.95
	flora_std.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	add_child(ground)
	var wm := PlaneMesh.new()
	wm.size = Vector2(World.W + 40, World.H + 40)
	water.mesh = wm
	var wsh := Shader.new()
	wsh.code = WATER_SHADER
	var wmat := ShaderMaterial.new()
	wmat.shader = wsh
	wmat.set_shader_parameter("ripples", Tex.get_tex("water"))
	wmat.set_shader_parameter("shroud", shroud_tex)
	wmat.set_shader_parameter("map_size", Vector2(World.W, World.H))
	water.material_override = wmat
	water.position = Vector3(World.W / 2.0, WATER_Y, World.H / 2.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	for i in 4:
		var mmi := MultiMeshInstance3D.new()
		flora.append(mmi)
		add_child(mmi)
	_build_ground()
	_build_props()
	refresh()

func _build_heights(r: RandomNumberGenerator) -> void:
	# Heights at tile corners: average of the surrounding tiles, plus jitter on peaks.
	corner_h.resize((World.W + 1) * (World.H + 1))
	for y in World.H + 1:
		for x in World.W + 1:
			var sum := 0.0
			var n := 0
			var all_mountain := true
			for d: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
				var t := Vector2i(x, y) + d
				if t.x < 0 or t.y < 0 or t.x >= World.W or t.y >= World.H:
					continue
				var k := world.terrain_at(t)
				var kh: float = HEIGHTS[k]
				sum += kh
				n += 1
				if k != Defs.TERRAIN_MOUNTAIN:
					all_mountain = false
			var h := sum / maxf(n, 1)
			if all_mountain:
				h += r.randf_range(0.2, 1.1)
			corner_h[y * (World.W + 1) + x] = h

## Smoothly interpolated height of the coarse corner grid (gameplay surface).
func height_at(p: Vector2) -> float:
	var x := clampf(p.x, 0.0, World.W - 0.001)
	var y := clampf(p.y, 0.0, World.H - 0.001)
	var x0 := int(x)
	var y0 := int(y)
	var fx := smoothstep(0.0, 1.0, x - x0)
	var fy := smoothstep(0.0, 1.0, y - y0)
	var a := corner_h[y0 * (World.W + 1) + x0]
	var b := corner_h[y0 * (World.W + 1) + x0 + 1]
	var c := corner_h[(y0 + 1) * (World.W + 1) + x0]
	var d := corner_h[(y0 + 1) * (World.W + 1) + x0 + 1]
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)

func _vw() -> int:
	return World.W * SUB + 1

func _vh() -> int:
	return World.H * SUB + 1

func _build_geometry() -> void:
	var vw := _vw()
	var vh := _vh()
	var bumps := FastNoiseLite.new()
	bumps.seed = world.seed_value
	bumps.frequency = 0.35
	verts.resize(vw * vh)
	forest_w.resize(vw * vh)
	road_w.resize(vw * vh)
	for j in vh:
		for i in vw:
			var p := Vector2(float(i) / SUB, float(j) / SUB)
			var h := height_at(p)
			# Small bumps so flat land isn't perfectly flat; more on high ground.
			h += bumps.get_noise_2d(p.x, p.y) * (0.03 + maxf(h, 0.0) * 0.12)
			var t := Vector2i(clampi(int(p.x - 0.01), 0, World.W - 1), clampi(int(p.y - 0.01), 0, World.H - 1))
			# Scoop out the middle of water tiles so even one-tile ponds hold water.
			if world.terrain_at(Vector2i(clampi(int(p.x), 0, World.W - 1), clampi(int(p.y), 0, World.H - 1))) == Defs.TERRAIN_WATER:
				var ft := p - Vector2(clampi(int(p.x), 0, World.W - 1), clampi(int(p.y), 0, World.H - 1))
				var edge := 1.0 - 2.0 * maxf(absf(ft.x - 0.5), absf(ft.y - 0.5))
				h -= 0.4 * edge
			verts[j * vw + i] = Vector3(p.x, h, p.y)
			forest_w[j * vw + i] = 0.85 if world.terrain_at(t) == Defs.TERRAIN_FOREST else 0.0
	# Soften forest edges.
	forest_w = _blur(forest_w, vw, vh)
	normals.resize(vw * vh)
	for j in vh:
		for i in vw:
			var l := verts[j * vw + maxi(i - 1, 0)].y
			var rr := verts[j * vw + mini(i + 1, vw - 1)].y
			var u := verts[maxi(j - 1, 0) * vw + i].y
			var dn := verts[mini(j + 1, vh - 1) * vw + i].y
			normals[j * vw + i] = Vector3(l - rr, 2.0 / SUB, u - dn).normalized()
	indices.clear()
	for j in vh - 1:
		for i in vw - 1:
			var a := j * vw + i
			indices.append_array([a, a + 1, a + vw + 1, a, a + vw + 1, a + vw])

func _blur(src: PackedFloat32Array, vw: int, vh: int) -> PackedFloat32Array:
	var out := src.duplicate()
	for j in range(1, vh - 1):
		for i in range(1, vw - 1):
			var s := 0.0
			for dj in [-1, 0, 1]:
				for di in [-1, 0, 1]:
					s += src[(j + dj) * vw + i + di]
			out[j * vw + i] = s / 9.0
	return out

## Dirt roads from the castle to each village, drawn into the ground blend.
func _build_roads() -> void:
	var castle := world.get_unit(world.castle_id) as Building
	if castle == null:
		return
	var vw := _vw()
	var r := RandomNumberGenerator.new()
	r.seed = world.seed_value + 5
	for v: Building in world.buildings_of("village"):
		var a := castle.pos
		var b := v.pos
		var steps := int(a.distance_to(b) * SUB * 2)
		var wob := r.randf_range(-1.0, 1.0)
		for s in steps + 1:
			var f := float(s) / maxi(steps, 1)
			var p := a.lerp(b, f)
			# Gentle curve so roads don't look ruled.
			p += (b - a).orthogonal().normalized() * sin(f * PI) * wob * 1.5
			var ci := int(p.x * SUB)
			var cj := int(p.y * SUB)
			for dj in range(-2, 3):
				for di in range(-2, 3):
					var i := ci + di
					var j := cj + dj
					if i < 0 or j < 0 or i >= vw or j >= _vh():
						continue
					var d := Vector2(i, j).distance_to(p * SUB)
					var wgt := clampf(1.4 - d / 1.4, 0.0, 1.0)
					road_w[j * vw + i] = maxf(road_w[j * vw + i], wgt)

func _scatter_props(r: RandomNumberGenerator) -> void:
	for y in World.H:
		for x in World.W:
			var t := Vector2i(x, y)
			var k := world.terrain_at(t)
			var count := 0
			if k == Defs.TERRAIN_FOREST:
				count = 3
			elif k == Defs.TERRAIN_GRASS:
				count = 1 if r.randf() < 0.18 else 0
			elif k == Defs.TERRAIN_MOUNTAIN:
				count = 1 if r.randf() < 0.3 else 0
			for i in count:
				var p := Vector3(x + r.randf_range(0.15, 0.85), 0.0, y + r.randf_range(0.15, 0.85))
				p.y = height_at(Vector2(p.x, p.z)) - 0.02
				var kind := 0
				if k == Defs.TERRAIN_FOREST:
					kind = 0 if r.randf() < 0.55 else 1      # pine / broadleaf
				elif k == Defs.TERRAIN_GRASS:
					kind = 2 if r.randf() < 0.7 else 3       # bush / boulder
				else:
					kind = 3
				var scl := r.randf_range(0.8, 1.25)
				var yaw := r.randf() * TAU
				if _near_footprint(t):
					continue   # nothing grows through a stronghold or a village
				props.append([kind, p, scl, yaw, t])

## True if t is on, or next to, the footprint of a building or lair that stood when the map was made.
func _near_footprint(t: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if world.building_tiles.has(t + Vector2i(dx, dy)):
				return true
	return false

## Glowing mana nodes scattered over open grass, away from town.
func _place_mana_nodes(r: RandomNumberGenerator) -> void:
	var colors := [Color("3fe0ff"), Color("ff4fd8"), Color("8a6bff"), Color("4dff9a")]
	var c := world.castle().pos
	var tries := 0
	while mana_nodes.size() < 24 and tries < 4000:
		tries += 1
		var t := Vector2i(r.randi_range(2, World.W - 3), r.randi_range(2, World.H - 3))
		if world.terrain_at(t) != Defs.TERRAIN_GRASS or world.building_tiles.has(t) or Vector2(t).distance_to(c) < 12.0:
			continue
		var near := false
		for m: Array in mana_nodes:
			if Vector2(m[1]).distance_to(Vector2(t)) < 12.0:
				near = true
		if near:
			continue
		var n := Models.mana_node(colors[mana_nodes.size() % colors.size()])
		Models.outline(n, 0.012)
		n.position = Vector3(t.x + 0.5, height_at(Vector2(t) + Vector2(0.5, 0.5)), t.y + 0.5)
		n.rotation.y = r.randf() * TAU
		n.visible = false
		add_child(n)
		mana_nodes.append([n, t])

## Rebuilds the shroud if more land has been explored since last time.
func refresh() -> void:
	# Ease the snow in and out with the seasons.
	var target := 1.0 if world.season() == 3 else 0.0
	winter_amount = target if winter_amount < 0.0 else move_toward(winter_amount, target, 0.04)
	ground_mat.set_shader_parameter("winter", winter_amount)
	var count := 0
	for v in world.explored:
		count += v
	if count == explored_count:
		return
	explored_count = count
	for m: Array in mana_nodes:
		(m[0] as Node3D).visible = world.is_explored(m[1])
	for y in World.H:
		for x in World.W:
			shroud_img.set_pixel(x, y, Color.WHITE if world.is_explored(Vector2i(x, y)) else Color.BLACK)
	shroud_tex.update(shroud_img)
	_shade_props()

func _build_ground() -> void:
	var vw := _vw()
	var colors := PackedColorArray()
	colors.resize(verts.size())
	for idx in verts.size():
		colors[idx] = Color(forest_w[idx], road_w[idx], 1.0, 1.0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.surface_set_material(0, ground_mat)
	ground.mesh = m
	assert(vw > 0)

func _build_props() -> void:
	var meshes: Array[Mesh] = [Models.pine_mesh(), Models.broadleaf_mesh(), Models.bush_mesh(), Models.boulder_mesh()]
	var groups: Array = [[], [], [], []]
	for pr: Array in props:
		var kind: int = pr[0]
		groups[kind].append(pr)
	for k in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[k]
		var g: Array = groups[k]
		mm.instance_count = g.size()
		for i in g.size():
			var pr: Array = g[i]
			var p: Vector3 = pr[1]
			var s: float = pr[2]
			var yaw: float = pr[3]
			var basis := Basis(Vector3.UP, yaw).scaled(Vector3(s, s, s))
			mm.set_instance_transform(i, Transform3D(basis, p))
			mm.set_instance_color(i, Color(0, 0, 0))
		flora[k].multimesh = mm
		flora[k].material_override = flora_std

## Darkens trees, bushes and rocks under the shroud (instance colours).
func _shade_props() -> void:
	var idx := [0, 0, 0, 0]
	for pr: Array in props:
		var kind: int = pr[0]
		var p: Vector3 = pr[1]
		var t: Vector2i = pr[4]
		var i: int = idx[kind]
		idx[kind] = i + 1
		var tint := 0.88 + fmod(p.x * 7.3 + p.z * 3.1, 0.24)
		var seen := 1.0 if world.is_explored(t) else 0.0
		flora[kind].multimesh.set_instance_color(i, Color(tint * seen, tint * seen, tint * seen))
