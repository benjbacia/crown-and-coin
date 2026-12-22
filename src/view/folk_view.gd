class_name FolkView
extends Node3D
## Draws the town's people (World.folk) and dresses the town for its mood: bunting and banners
## while the town celebrates, boarded windows when it is dire. No rules here: the sim says who is
## out, where they stand and what kind of day it is (TownLife); this only gives it a body.

const COATS := [Color("8a6a46"), Color("6e7a4a"), Color("7a4a3a"), Color("5e6f8a"), Color("a08a58"), Color("6a5a7a"), Color("8a7a6a")]
const HAIR := [Color("2a1c12"), Color("5a3a1e"), Color("c9a24a"), Color("8a4a24"), Color("d8d0c0"), Color("1a1a1e")]
const HATS := [Color("5a3a1e"), Color("8a2a24"), Color("3a5a3a"), Color("b8a070")]
const BUNTING := [Color("c0392b"), Color("e8b83a"), Color("2f5fb3"), Color("f2ead8")]
const SCALE := {"peasant": 1.3, "hauler": 1.3, "guard": 1.4, "child": 0.95}

var game   # main.gd
var nodes := {}       # Townsman id -> Node3D
var dressed := {}     # building id -> its TownDress node
var time := 0.0

func _init(p_game) -> void:
	game = p_game
	name = "FolkView"

func _process(delta: float) -> void:
	time += delta
	var w: World = game.world
	var live := {}
	for f: Townsman in w.folk:
		if f.inside:
			continue
		live[f.id] = true
		var n: Node3D = nodes.get(f.id)
		if n == null:
			n = make_figure(f)
			add_child(n)
			nodes[f.id] = n
			n.position = game.ground_pos(f.pos)
		_animate(n, f, w, delta)
	for id: int in nodes.keys():
		if not live.has(id):
			nodes[id].queue_free()
			nodes.erase(id)
	_dress(w)

# ---------------------------------------------------------------- the people

func _animate(n: Node3D, f: Townsman, w: World, delta: float) -> void:
	var target: Vector3 = game.ground_pos(f.pos)
	var moved := Vector2(target.x - n.position.x, target.z - n.position.z)
	var moving := moved.length() > 0.002
	var phase := time * (11.0 if f.role == "child" or f.state == "flee" else 8.0) + float(f.id) * 1.7
	var jump := 0.0
	var swing := 0.0
	var arms_up := 0.0
	if f.state == "cheer":
		var hop: float = absf(sin(time * 7.0 + float(f.id) * 2.3))
		jump = hop * 0.16
		arms_up = 1.0
		moving = false
		var toward := Vector2(f.facing.x, f.facing.y)
		n.rotation.y = lerp_angle(n.rotation.y, atan2(toward.x, toward.y), minf(1.0, delta * 6.0))
	elif moving:
		var face := atan2(moved.x, moved.y)
		n.rotation.y = lerp_angle(n.rotation.y, face, minf(1.0, delta * 10.0))
		swing = sin(phase)
		jump = absf(sin(phase)) * 0.03
	n.position = n.position.lerp(target, minf(1.0, delta * 12.0))
	n.position.y = target.y + jump
	var body: Node3D = n.get_meta("body")
	body.position.y = 0.0
	body.rotation.z = 0.0 if moving or arms_up > 0.0 else sin(time * 1.3 + float(f.id)) * 0.02
	var la: Node3D = n.get_meta("arm_l")
	var ra: Node3D = n.get_meta("arm_r")
	var ll: Node3D = n.get_meta("leg_l")
	var rl: Node3D = n.get_meta("leg_r")
	var carrying: bool = f.carrying
	if arms_up > 0.0:
		la.rotation.x = deg_to_rad(-155.0 + sin(time * 9.0 + float(f.id)) * 14.0)
		ra.rotation.x = deg_to_rad(-155.0 + cos(time * 9.0 + float(f.id)) * 14.0)
	elif f.role == "guard":
		la.rotation.x = swing * 0.3
		ra.rotation.x = deg_to_rad(-10.0)
	elif carrying:
		la.rotation.x = deg_to_rad(-55.0)
		ra.rotation.x = deg_to_rad(-55.0)
	else:
		la.rotation.x = swing * 0.6
		ra.rotation.x = -swing * 0.6
	ll.rotation.x = swing * 0.6
	rl.rotation.x = -swing * 0.6
	n.get_meta("load").visible = carrying
	n.get_meta("lantern").visible = f.lantern and f.role == "guard"
	n.visible = w.is_explored(Vector2i(f.pos))

## One townsperson: a little jointed figure with swinging arms and legs. `look` seeds the colours.
func make_figure(f: Townsman) -> Node3D:
	var root := Node3D.new()
	var look := f.look
	var s: float = SCALE[f.role] if SCALE.has(f.role) else 1.3
	root.scale = Vector3.ONE * s
	var body := Node3D.new()
	root.add_child(body)
	var coat: Color = COATS[look % COATS.size()]
	var skin := Models.SKIN.darkened(0.04 * float((look >> 3) % 4))
	var hair: Color = HAIR[(look >> 5) % HAIR.size()]
	var trouser := Models.LEATHER.darkened(0.15)
	if f.role == "guard":
		coat = Models.KINGDOM_DARK
	var kid := f.role == "child"
	var h := 0.8 if kid else 1.0
	# legs and feet hang from the hips
	var legs := []
	for sx in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(sx * 0.055, 0.23 * h, 0)
		body.add_child(hip)
		Models.part(hip, Models.box(0.07, 0.22 * h, 0.08), trouser, Vector3(0, -0.11 * h, 0))
		Models.part(hip, Models.box(0.075, 0.04, 0.11), Models.LEATHER, Vector3(0, -0.21 * h, 0.015))
		legs.append(hip)
	Models.part(body, Models.cyl(0.095, 0.125, 0.27 * h, 8), coat, Vector3(0, 0.36 * h, 0))
	if f.role == "guard":
		Models.part(body, Models.box(0.17, 0.2, 0.025), Models.GOLD, Vector3(0, 0.38, 0.115))   # tabard device
		Models.part(body, Models.cyl(0.13, 0.13, 0.035, 8), Models.LEATHER, Vector3(0, 0.25, 0))
	else:
		Models.part(body, Models.cyl(0.13, 0.13, 0.03, 8), coat.darkened(0.35), Vector3(0, 0.25 * h, 0))
	var arms := []
	for sx in [-1.0, 1.0]:
		var sh := Node3D.new()
		sh.position = Vector3(sx * 0.14, 0.46 * h, 0)
		body.add_child(sh)
		Models.part(sh, Models.box(0.055, 0.22 * h, 0.065), coat.darkened(0.08), Vector3(0, -0.1 * h, 0))
		Models.part(sh, Models.sphere(0.032, 6), skin, Vector3(0, -0.22 * h, 0))
		arms.append(sh)
	var hy := 0.6 * h
	Models.part(body, Models.sphere(0.082 if not kid else 0.095, 10), skin, Vector3(0, hy + (0.02 if kid else 0.0), 0))
	# hair and headgear
	if f.role == "guard":
		Models.part(body, Models.sphere(0.092, 8), Models.metal(Models.STEEL), Vector3(0, hy + 0.03, 0), Vector3.ZERO, Vector3(1, 0.7, 1))
		Models.part(body, Models.box(0.02, 0.07, 0.03), Models.metal(Models.STEEL), Vector3(0, hy - 0.01, 0.085))
	elif f.role == "child":
		Models.part(body, Models.sphere(0.088, 8), hair, Vector3(0, hy + 0.05, -0.015), Vector3.ZERO, Vector3(1, 0.65, 1))
	elif look % 3 == 0:
		var hat: Color = HATS[(look >> 8) % HATS.size()]
		Models.part(body, Models.cyl(0.14, 0.14, 0.012, 12), hat, Vector3(0, hy + 0.06, 0))
		Models.part(body, Models.cyl(0.07, 0.085, 0.07, 8), hat, Vector3(0, hy + 0.1, 0))
	else:
		Models.part(body, Models.sphere(0.088, 8), hair, Vector3(0, hy + 0.035, -0.012), Vector3.ZERO, Vector3(1, 0.7, 1))
	if f.role == "guard":
		# a spear carried in the right hand, point up
		var spear := Node3D.new()
		spear.position = Vector3(0, -0.22, 0.02)
		arms[1].add_child(spear)
		Models.part(spear, Models.cyl(0.012, 0.012, 0.9, 5), Models.TIMBER, Vector3(0, 0.3, 0))
		Models.part(spear, Models.prism(0.05, 0.12, 0.02), Models.metal(Models.STEEL), Vector3(0, 0.8, 0))
	# a sack on the back (haulers, when they carry)
	var load := Node3D.new()
	body.add_child(load)
	Models.part(load, Models.box(0.2, 0.22, 0.12), Color("b09a6a"), Vector3(0, 0.4, -0.16), Vector3(8, 0, 0))
	Models.part(load, Models.cyl(0.05, 0.08, 0.06, 6), Color("b09a6a"), Vector3(0, 0.53, -0.16))
	# a night guard's lantern, hung from the left hand
	var lantern := Node3D.new()
	lantern.position = Vector3(0, -0.28, 0.03)
	arms[0].add_child(lantern)
	Models.part(lantern, Models.box(0.07, 0.09, 0.07), Models.glow(Color("ffb347"), 2.2), Vector3.ZERO)
	Models.part(lantern, Models.box(0.085, 0.015, 0.085), Models.metal(Color("2a2a30")), Vector3(0, 0.05, 0))
	root.set_meta("body", body)
	root.set_meta("arm_l", arms[0])
	root.set_meta("arm_r", arms[1])
	root.set_meta("leg_l", legs[0])
	root.set_meta("leg_r", legs[1])
	root.set_meta("load", load)
	root.set_meta("lantern", lantern)
	root.rotation.y = randf() * TAU
	return root

# ---------------------------------------------------------------- the town's dress

## Bunting and banners while the town celebrates; planks across the windows while it is dire.
func _dress(w: World) -> void:
	var festive := TownLife.festive(w)
	var dire := TownLife.mood(w) == "dire"
	for id: int in dressed.keys():
		if not game.unit_nodes.has(id) or not is_instance_valid(dressed[id]):
			dressed.erase(id)
	for b: Building in w.buildings():
		if not DRESSED.has(b.type_id):
			continue
		var host: Node3D = game.unit_nodes.get(b.id)
		if host == null:
			continue
		var d: Node3D = dressed.get(b.id)
		if d == null:
			d = build_dress(b, extents(host))
			host.add_child(d)
			dressed[b.id] = d
		d.get_meta("festive").visible = festive and b.built
		d.get_meta("boards").visible = dire and b.built and b.type_id != "castle"
		if festive:
			var sway: float = sin(time * 2.2 + float(b.id)) * 4.0
			d.get_meta("festive").get_child(0).rotation_degrees.z = sway * 0.3

const DRESSED := ["castle", "village", "tavern", "market", "temple", "blacksmith", "trading_post", "lamp_chapel", "fighters_guild", "barracks"]

## The box a building's model fills, in its own space (the dress is hung on that).
static func extents(host: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var inv := host.global_transform.affine_inverse()
	var stack: Array[Node] = [host]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.name == "TownDress":
			continue
		stack.append_array(n.get_children())
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var bb: AABB = (inv * mi.global_transform) * mi.get_aabb()
			if bb.size.length() < 1.1:
				continue   # a barrel or a lamp post is not the building
			box = bb if first else box.merge(bb)
			first = false
	return box

## The dress for one building: both sets are built once and shown or hidden as the mood asks.
func build_dress(b: Building, ext: AABB) -> Node3D:
	var d := Node3D.new()
	d.name = "TownDress"
	var hx := maxf(ext.size.x * 0.5, 0.5)
	var front := ext.end.z + 0.04
	var tall := clampf(ext.size.y, 0.8, 3.0)
	var fest := Node3D.new()
	var line := Node3D.new()   # the bunting line, swaying a little
	fest.add_child(line)
	var span := hx * 0.95
	var pole := minf(tall * 0.8, 1.7)
	var z := front + 0.12
	for sx in [-1.0, 1.0]:
		Models.part(fest, Models.cyl(0.022, 0.028, pole, 5), Models.TIMBER, Vector3(sx * span, pole * 0.5, z))
		Models.part(fest, Models.prism(0.26, 0.36, 0.014), BUNTING[0], Vector3(sx * span, pole + 0.1, z), Vector3(0, 0, -90))
	var n := 9
	for i in n:
		var t := float(i) / float(n - 1)
		var x := lerpf(-span, span, t)
		var sag := sin(t * PI) * pole * 0.12
		Models.part(line, Models.prism(0.2, 0.26, 0.014), BUNTING[i % BUNTING.size()], Vector3(x, pole * 0.92 - sag, z), Vector3(0, 0, 180))
	Models.part(line, Models.cyl(0.007, 0.007, span * 2.0, 4), Color("3a2a1a"), Vector3(0, pole * 0.92 + 0.02, z), Vector3(0, 0, 90))
	var bx := hx * 0.35
	Models.part(fest, Models.box(0.26, pole * 0.5, 0.012), BUNTING[0], Vector3(bx, pole * 0.45, front + 0.03))
	Models.part(fest, Models.box(0.26, 0.05, 0.016), Models.GOLD, Vector3(bx, pole * 0.7, front + 0.03))
	Models.part(fest, Models.box(0.1, 0.1, 0.016), Models.GOLD, Vector3(bx, pole * 0.45, front + 0.04), Vector3(0, 0, 45))
	# Boards: crossed planks over the windows of the front and the right-hand wall.
	var boards := Node3D.new()
	var plank := Models.tex("planks", Color(0.5, 0.38, 0.25), 2.0)
	var rows: Array[float] = []
	if tall < 1.3:
		rows.append(tall * 0.3)
	else:
		rows.append_array([tall * 0.28, tall * 0.6])
	for face in 2:
		var holder := Node3D.new()
		var depth := ext.end.z if face == 0 else ext.end.x
		var halfw := hx if face == 0 else maxf(ext.size.z * 0.5, 0.5)
		holder.position = Vector3(0, 0, depth + 0.03) if face == 0 else Vector3(depth + 0.03, 0, 0)
		holder.rotation_degrees.y = 0.0 if face == 0 else 90.0
		boards.add_child(holder)
		for wx: float in [-0.55, -0.18, 0.18, 0.55]:
			for ry: float in rows:
				var px := wx * halfw
				Models.part(holder, Models.box(0.36, 0.06, 0.02), plank, Vector3(px, ry, 0.0), Vector3(0, 0, 28))
				Models.part(holder, Models.box(0.36, 0.06, 0.02), plank, Vector3(px, ry, 0.015), Vector3(0, 0, -28))
				Models.part(holder, Models.box(0.34, 0.05, 0.02), plank, Vector3(px, ry - 0.02, 0.03), Vector3(0, 0, 4))
	d.add_child(fest)
	d.add_child(boards)
	d.set_meta("festive", fest)
	d.set_meta("boards", boards)
	return d

# ---------------------------------------------------------------- news from the sim

## The bells and the crowd: a shower of colour over the fort, and gold where the heroes come home.
func on_event(e: Dictionary) -> void:
	var kind: String = e["kind"]
	if kind == "bells":
		var c: Building = game.world.castle()
		if c == null:
			return
		var at: Vector3 = game.ground_pos(c.pos) + Vector3(0, 1.6, 0)
		for col: Color in BUNTING:
			game.burst(at + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)), col, 26 if bool(e.get("big", false)) else 14)
	elif kind == "homecoming":
		game.burst(game.ground_pos(e["pos"]) + Vector3(0, 0.9, 0), Models.GOLD, 40)
