class_name Terrain3D
extends Node3D
## Builds the 3D landscape from the World's tile map: a vertex-coloured height mesh,
## a water plane and instanced trees. Unexplored land is drawn dark (fog of war),
## and the mesh is rebuilt when exploration changes.

const HEIGHTS := {
	Defs.TERRAIN_GRASS: 0.0,
	Defs.TERRAIN_FOREST: 0.05,
	Defs.TERRAIN_WATER: -0.45,
	Defs.TERRAIN_MOUNTAIN: 1.4,
}
const FOG := Color(0.05, 0.06, 0.1)

var world: World
var ground := MeshInstance3D.new()
var trunks := MultiMeshInstance3D.new()
var crowns := MultiMeshInstance3D.new()
var water := MeshInstance3D.new()
var tile_colors := PackedColorArray()
var corner_h := PackedFloat32Array()
var trees: Array = []   # [Vector3 pos, float scale, Vector2i tile]
var explored_count := -1

func setup(w: World) -> void:
	world = w
	var r := RandomNumberGenerator.new()
	r.seed = w.seed_value
	# Per-tile colour with a little variation.
	tile_colors.resize(World.W * World.H)
	for y in World.H:
		for x in World.W:
			var t := w.terrain_at(Vector2i(x, y))
			var c := Color("588a33")
			match t:
				Defs.TERRAIN_FOREST: c = Color("4a7f2a")
				Defs.TERRAIN_WATER: c = Color("4a6b3a")
				Defs.TERRAIN_MOUNTAIN: c = Color("8f877a")
			c = c.lightened(r.randf_range(0.0, 0.03)) if r.randf() < 0.5 else c.darkened(r.randf_range(0.0, 0.03))
			tile_colors[y * World.W + x] = c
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
				var k := w.terrain_at(t)
				sum += HEIGHTS[k]
				n += 1
				if k != Defs.TERRAIN_MOUNTAIN:
					all_mountain = false
			var h := sum / maxf(n, 1)
			if all_mountain:
				h += r.randf_range(0.0, 1.0)
			corner_h[y * (World.W + 1) + x] = h
	for y in World.H:
		for x in World.W:
			if w.terrain_at(Vector2i(x, y)) == Defs.TERRAIN_FOREST:
				for i in 2:
					var p := Vector3(x + r.randf_range(0.2, 0.8), 0.0, y + r.randf_range(0.2, 0.8))
					p.y = height_at(Vector2(p.x, p.z))
					trees.append([p, r.randf_range(0.8, 1.25), Vector2i(x, y)])

	add_child(ground)
	var wm := PlaneMesh.new()
	wm.size = Vector2(World.W, World.H)
	water.mesh = wm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.2, 0.45, 0.75, 0.85)
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.roughness = 0.15
	wmat.metallic_specular = 0.8
	water.material_override = wmat
	water.position = Vector3(World.W / 2.0, -0.18, World.H / 2.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	add_child(trunks)
	add_child(crowns)
	refresh()

func height_at(p: Vector2) -> float:
	var x := clampf(p.x, 0.0, World.W - 0.001)
	var y := clampf(p.y, 0.0, World.H - 0.001)
	var x0 := int(x)
	var y0 := int(y)
	var fx := x - x0
	var fy := y - y0
	var a := corner_h[y0 * (World.W + 1) + x0]
	var b := corner_h[y0 * (World.W + 1) + x0 + 1]
	var c := corner_h[(y0 + 1) * (World.W + 1) + x0]
	var d := corner_h[(y0 + 1) * (World.W + 1) + x0 + 1]
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)

## Rebuilds the meshes if more land has been explored since last time.
func refresh() -> void:
	var count := 0
	for v in world.explored:
		count += v
	if count == explored_count:
		return
	explored_count = count
	_build_ground()
	_build_trees()

func _build_ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in World.H:
		for x in World.W:
			var t := Vector2i(x, y)
			var c := tile_colors[y * World.W + x]
			if not world.is_explored(t):
				c = FOG
			var h00 := corner_h[y * (World.W + 1) + x]
			var h10 := corner_h[y * (World.W + 1) + x + 1]
			var h01 := corner_h[(y + 1) * (World.W + 1) + x]
			var h11 := corner_h[(y + 1) * (World.W + 1) + x + 1]
			var p00 := Vector3(x, h00, y)
			var p10 := Vector3(x + 1, h10, y)
			var p01 := Vector3(x, h01, y + 1)
			var p11 := Vector3(x + 1, h11, y + 1)
			# Snow caps on high mountain corners.
			for tri in [[p00, p10, p11], [p00, p11, p01]]:
				for v in tri:
					var vc := c
					if c != FOG and v.y > 2.0:
						vc = Color("f2f2f2")
					st.set_color(vc)
					st.add_vertex(v)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	st.set_material(m)
	ground.mesh = st.commit()

func _build_trees() -> void:
	var trunk_mm := MultiMesh.new()
	trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
	trunk_mm.use_colors = true
	trunk_mm.mesh = Models.cyl(0.04, 0.06, 0.3, 6)
	var crown_mm := MultiMesh.new()
	crown_mm.transform_format = MultiMesh.TRANSFORM_3D
	crown_mm.use_colors = true
	crown_mm.mesh = Models.cyl(0.0, 0.28, 0.75, 7)
	trunk_mm.instance_count = trees.size()
	crown_mm.instance_count = trees.size()
	for i in trees.size():
		var p: Vector3 = trees[i][0]
		var s: float = trees[i][1]
		var seen := world.is_explored(trees[i][2])
		var basis := Basis().scaled(Vector3(s, s, s))
		trunk_mm.set_instance_transform(i, Transform3D(basis, p + Vector3(0, 0.15 * s, 0)))
		crown_mm.set_instance_transform(i, Transform3D(basis, p + Vector3(0, 0.6 * s, 0)))
		trunk_mm.set_instance_color(i, Color("5b3a1b") if seen else FOG)
		crown_mm.set_instance_color(i, Color("2f6b1f").lightened(fmod(p.x * 7.3, 0.15)) if seen else FOG)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	trunks.multimesh = trunk_mm
	trunks.material_override = mat
	crowns.multimesh = crown_mm
	crowns.material_override = mat
