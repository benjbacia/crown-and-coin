class_name CritterModels
## Little low-poly deer, hares and crows for the wilds. Models face +z, like everything else.
## Parts that move are kept in meta so Ambience can animate them: "wings" (crows), "legs".

static func make(c: Critter) -> Node3D:
	var n: Node3D
	match c.kind:
		"hare":
			n = _hare()
		"crow":
			n = _crow()
		_:
			n = _deer(c.id % 3 == 0)
	return n

static func _deer(stag: bool) -> Node3D:
	var root := Node3D.new()
	var hide := Color("7a5636")
	var belly := Color("d8c4a0")
	var dark := Color("3b281a")
	Models.part(root, Models.box(0.2, 0.2, 0.5), hide, Vector3(0, 0.36, 0))
	Models.part(root, Models.box(0.16, 0.08, 0.4), belly, Vector3(0, 0.27, 0.0))
	Models.part(root, Models.box(0.07, 0.11, 0.05), belly, Vector3(0, 0.38, -0.27))   # the pale rump
	var legs: Array = []
	for x: float in [-0.065, 0.065]:
		for z: float in [-0.19, 0.19]:
			var leg := Node3D.new()
			leg.position = Vector3(x, 0.27, z)
			root.add_child(leg)
			Models.part(leg, Models.box(0.04, 0.27, 0.04), hide.darkened(0.15), Vector3(0, -0.135, 0))
			legs.append(leg)
	var neck := Node3D.new()
	neck.position = Vector3(0, 0.4, 0.22)
	neck.rotation_degrees = Vector3(-35, 0, 0)
	root.add_child(neck)
	Models.part(neck, Models.box(0.08, 0.24, 0.08), hide, Vector3(0, 0.12, 0))
	var head := Node3D.new()
	head.position = Vector3(0, 0.25, 0.02)
	neck.add_child(head)
	head.rotation_degrees = Vector3(35, 0, 0)
	Models.part(head, Models.box(0.09, 0.09, 0.15), hide, Vector3(0, 0.0, 0.05))
	Models.part(head, Models.box(0.04, 0.04, 0.03), dark, Vector3(0, -0.01, 0.13))   # the nose
	for x: float in [-0.06, 0.06]:
		Models.part(head, Models.box(0.02, 0.07, 0.04), hide, Vector3(x, 0.07, -0.01), Vector3(0, 0, -x * 500.0))   # ears
		if stag:
			Models.part(head, Models.box(0.015, 0.2, 0.015), Color("c8b58f"), Vector3(x * 0.8, 0.14, -0.02), Vector3(0, 0, -x * 260.0))
			Models.part(head, Models.box(0.012, 0.08, 0.012), Color("c8b58f"), Vector3(x * 1.7, 0.2, 0.0), Vector3(30, 0, -x * 300.0))
	root.set_meta("legs", legs)
	root.set_meta("head", neck)
	root.scale = Vector3.ONE * 1.1
	Models.outline(root, 0.008)
	return root

static func _hare() -> Node3D:
	var root := Node3D.new()
	var fur := Color("a58a66")
	Models.part(root, Models.sphere(0.1, 8), fur, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(0.85, 0.85, 1.35))
	Models.part(root, Models.sphere(0.065, 8), fur, Vector3(0, 0.17, 0.13))
	for x: float in [-0.03, 0.03]:
		Models.part(root, Models.box(0.025, 0.14, 0.03), fur, Vector3(x, 0.29, 0.12), Vector3(-12, 0, -x * 300.0))
		Models.part(root, Models.box(0.02, 0.1, 0.02), Color("e8c8c0"), Vector3(x, 0.29, 0.125), Vector3(-12, 0, -x * 300.0))
	Models.part(root, Models.sphere(0.035, 6), Color("f4efe6"), Vector3(0, 0.12, -0.14))   # the white scut
	Models.part(root, Models.box(0.012, 0.012, 0.012), Color("1a1210"), Vector3(0.05, 0.2, 0.17))
	root.scale = Vector3.ONE * 1.1
	Models.outline(root, 0.008)
	return root

static func _crow() -> Node3D:
	var root := Node3D.new()
	var ink := Color("1b1a22")
	Models.part(root, Models.sphere(0.07, 8), ink, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(0.9, 0.8, 1.5))
	Models.part(root, Models.sphere(0.045, 8), ink, Vector3(0, 0.15, 0.1))
	Models.part(root, Models.box(0.02, 0.02, 0.06), Color("4a4a52"), Vector3(0, 0.145, 0.16))   # the beak
	Models.part(root, Models.box(0.05, 0.015, 0.1), ink, Vector3(0, 0.09, -0.13), Vector3(-10, 0, 0))   # the tail
	var wings: Array = []
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(side * 0.05, 0.13, 0.0)
		root.add_child(wing)
		Models.part(wing, Models.box(0.2, 0.012, 0.1), ink.lightened(0.06), Vector3(side * 0.1, 0, 0))
		wings.append(wing)
	root.set_meta("wings", wings)
	root.scale = Vector3.ONE * 1.2
	Models.outline(root, 0.006)
	return root

## Poses a model: `moving` gallops, `lift` is how far off the ground it is, `t` is the clock.
static func animate(n: Node3D, c: Critter, moving: bool, t: float) -> float:
	var phase := float(c.id) * 1.7
	var bob := 0.0
	match c.kind:
		"deer":
			var legs: Array = n.get_meta("legs", [])
			var head: Node3D = n.get_meta("head", null)
			for i in legs.size():
				var l: Node3D = legs[i]
				var sw := 0.0
				if moving:
					sw = sin(t * (14.0 if c.mode == "flee" else 5.0) + (0.0 if i % 3 == 0 else PI)) * (0.7 if c.mode == "flee" else 0.35)
				l.rotation.x = lerpf(l.rotation.x, sw, 0.4)
			if head != null:
				# Grazing: the head goes down to the grass now and then; running: it comes up.
				var graze := 0.0 if moving else maxf(0.0, sin(t * 0.6 + phase)) * 70.0
				head.rotation_degrees.x = lerpf(head.rotation_degrees.x, -35.0 + graze, 0.1)
			if moving and c.mode == "flee":
				bob = absf(sin(t * 14.0 + phase)) * 0.07
		"hare":
			if moving:
				var f := 11.0 if c.mode == "flee" else 6.0
				bob = absf(sin(t * f + phase)) * (0.16 if c.mode == "flee" else 0.07)
				n.rotation.x = lerpf(n.rotation.x, -0.25 * sin(t * f + phase), 0.3)
			else:
				n.rotation.x = lerpf(n.rotation.x, 0.0, 0.2)
		"crow":
			var wings: Array = n.get_meta("wings", [])
			var side := -1.0
			for w: Node3D in wings:
				if c.is_flying():
					w.rotation.z = side * sin(t * 22.0 + phase) * 0.9
				else:
					w.rotation.z = side * -0.35   # folded
				side = 1.0
			if c.is_flying():
				bob = 1.2 + sin(t * 3.0 + phase) * 0.1
			elif moving:
				bob = absf(sin(t * 9.0 + phase)) * 0.04
			else:
				n.rotation.x = lerpf(n.rotation.x, sin(t * 1.4 + phase) * 0.1 - 0.05, 0.1)   # pecking
	return bob
