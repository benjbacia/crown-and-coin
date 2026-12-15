class_name SaveGame
## Saves and loads a whole reign. Everything the simulation holds is plain data plus a few
## object graphs (units, flags), so we walk each object's script variables and store them with
## store_var, which keeps Vector2s, int-keyed dictionaries and packed arrays intact.
## Terrain is saved too; only the pathfinding grids are rebuilt on load.

const PATH := "user://reign.save"
const VERSION := 1

## World variables that are rebuilt rather than saved.
const SKIP := ["rng", "astar", "units", "flags", "graveyard", "move_grids", "fx_events"]


static func exists(path := PATH) -> bool:
	return FileAccess.file_exists(path)

static func delete(path := PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path) if path.begins_with("user://") else path)

static func save(w: World, path := PATH) -> bool:
	var data := {
		"version": VERSION,
		"world": _props(w, SKIP),
		"rng_seed": w.rng.seed,
		"rng_state": w.rng.state,
		"units": w.units.values().map(func(u): return _unit_data(u)),
		"graveyard": w.graveyard.map(func(u): return _unit_data(u)),
		"flags": w.flags.values().map(func(f): return _props(f, [])),
	}
	# Write to a temp file first, so a crash mid-save never eats the reign.
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(data)
	f.close()
	var dir := DirAccess.open(tmp.get_base_dir())
	if dir == null:
		return false
	return dir.rename(tmp.get_file(), path.get_file()) == OK

static func load_world(path := PATH) -> World:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var raw = f.get_var()
	f.close()
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var data: Dictionary = raw
	if int(data.get("version", 0)) != VERSION:
		return null
	var w := World.new()
	_apply(w, data["world"])
	w.rng.seed = data["rng_seed"]
	w.rng.state = data["rng_state"]
	w._build_astar()
	for ud: Dictionary in data["units"]:
		var u := _make_unit(ud)
		if u != null:
			w.units[u.id] = u
	for ud: Dictionary in data["graveyard"]:
		var u := _make_unit(ud)
		if u != null:
			w.graveyard.append(u)
	for fd: Dictionary in data["flags"]:
		var fl := RewardFlag.new()
		_apply(fl, fd)
		w.flags[fl.id] = fl
	return w

# ---------------------------------------------------------------- helpers

static func _unit_data(u: Unit) -> Dictionary:
	var cls := ""
	if u is Hero: cls = "Hero"
	elif u is Monster: cls = "Monster"
	elif u is Building: cls = "Building"
	elif u is Lair: cls = "Lair"
	elif u is Caravan: cls = "Caravan"
	elif u is Monarch: cls = "Monarch"
	var metas := {}
	for m in u.get_meta_list():
		metas[m] = u.get_meta(m)
	return {"class": cls, "props": _props(u, []), "meta": metas}

static func _make_unit(ud: Dictionary) -> Unit:
	var u: Unit = null
	match String(ud.get("class", "")):
		"Hero": u = Hero.new()
		"Monster": u = Monster.new()
		"Building": u = Building.new()
		"Lair": u = Lair.new()
		"Caravan": u = Caravan.new()
		"Monarch": u = Monarch.new()
		_: return null
	_apply(u, ud["props"])
	var metas: Dictionary = ud.get("meta", {})
	for m in metas:
		u.set_meta(m, metas[m])
	return u

static func _props(o: Object, skip: Array) -> Dictionary:
	var out := {}
	for p in o.get_property_list():
		if not (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var n: String = p["name"]
		if skip.has(n):
			continue
		var v = o.get(n)
		if v is Object:
			continue
		out[n] = v
	return out

static func _apply(o: Object, props: Dictionary) -> void:
	for n in props:
		if not (n in o):
			continue   # a variable that no longer exists
		var cur = o.get(n)
		var v = props[n]
		if cur is Array and v is Array:
			(cur as Array).assign(v)
		else:
			o.set(n, v)
