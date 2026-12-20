extends SceneTree
## Writes the bone transforms of every sculpted hero through idle, a walk cycle and an
## attack, for tools/check_clipping.py (and check_heroes.py) to test for collisions. Runs headless:
## godot --headless --path . -s tools/hero_poses.gd -- --out=/tmp/poses.json [--classes=a,b]

func _init() -> void:
	var out_path := "/tmp/poses.json"
	var classes: Array = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--classes="):
			classes = Array(a.substr(10).split(","))
	HeroModels.gothic = true
	if classes.is_empty():
		for f: String in DirAccess.get_files_at(HeroMeshes.DIR):
			if f.ends_with(".glb"):
				classes.append(f.get_basename())
	var all := {}
	for cls: String in classes:
		var shown := HeroModels.hero(cls)
		root.add_child(shown)
		# The game shows the figure mirrored; measure the figure itself, as the sculpt lies.
		var m: Node3D = shown.get_meta("inner") if shown.has_meta("inner") else shown
		var rig: Dictionary = m.get_meta("rig")
		if not rig.has("skin"):
			continue
		var skel: Skeleton3D = rig["skin"]["skel"]
		# The weapons the game put in the hands, as triangles at rest, for the checker.
		var arms := {}
		var pv: Dictionary = rig["pivots"]
		for bone: String in ["weapon", "weapon_l"]:
			if not pv.has(bone):
				continue
			var flat: Array = []
			for n in (pv[bone] as Node3D).find_children("*", "MeshInstance3D", true, false):
				var mi := n as MeshInstance3D
				if mi.mesh == null or not mi.visible:
					continue
				var x := HeroMeshes._rel(mi, m)
				for v: Vector3 in mi.mesh.get_faces():
					var q := x * v
					flat.append_array([snappedf(q.x, 0.0001), snappedf(q.y, 0.0001), snappedf(q.z, 0.0001)])
			if not flat.is_empty():
				arms[bone] = flat
		var poses := {}
		poses["idle"] = _grab(m, skel, false, -1.0, 0.0)
		for i in 4:
			poses["idle%d" % i] = _grab(m, skel, false, -1.0, 20.0 + i * 1.7)   # breathing, looking about, shifting weight
		for i in 8:
			poses["walk%d" % i] = _grab(m, skel, true, -1.0, i * TAU / 80.0)
		for i in range(1, 20):
			poses["attack%02d" % (i * 5)] = _grab(m, skel, false, i * 0.05, 10.0)   # long after the walk: settled in the stance
		all[cls] = {"bones": range(skel.get_bone_count()).map(func(b: int) -> String: return skel.get_bone_name(b)), "poses": poses, "arms": arms}
		shown.queue_free()
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(all))
	f.close()
	print("wrote ", out_path, " for ", all.size(), " classes")
	quit(0)

func _grab(m: Node3D, skel: Skeleton3D, moving: bool, attack: float, t: float) -> Array:
	var lift := HeroRig.animate(m, moving, attack, t, 0.0)
	var out: Array = []
	var skin: Dictionary = (m.get_meta("rig") as Dictionary)["skin"]
	var nodes: Dictionary = skin["follow"]
	var rest: Dictionary = skin["rest"]
	for b in skel.get_bone_count():
		var x := Transform3D.IDENTITY
		if nodes.has(b):
			var rest_inv: Transform3D = rest[b]
			x = HeroMeshes._rel(nodes[b], m) * rest_inv
		for v: Vector3 in [x.basis.x, x.basis.y, x.basis.z, x.origin + Vector3(0, lift, 0)]:
			out.append_array([snappedf(v.x, 0.00001), snappedf(v.y, 0.00001), snappedf(v.z, 0.00001)])
	return out
