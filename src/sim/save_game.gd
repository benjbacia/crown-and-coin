class_name SaveGame
## Saves and loads a whole reign. Everything the simulation holds is plain data plus a few
## object graphs (units, flags), so we walk each object's script variables and store them with
## store_var, which keeps Vector2s, int-keyed dictionaries and packed arrays intact.
## Terrain is saved too; only the pathfinding grids are rebuilt on load.

const PATH := "user://reign.save"
const VERSION := 2
## Version 1 saves stored a single gear number (0 to 3) per hero; they load with real pieces.
const OLDEST := 1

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
	var version := int(data.get("version", 0))
	if version < OLDEST or version > VERSION:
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
			_upgrade(w, u, ud, version)
	for ud: Dictionary in data["graveyard"]:
		var u := _make_unit(ud)
		if u != null:
			w.graveyard.append(u)
			_upgrade(w, u, ud, version)
	for fd: Dictionary in data["flags"]:
		var fl := RewardFlag.new()
		_apply(fl, fd)
		w.flags[fl.id] = fl
	return w

# ---------------------------------------------------------------- helpers

## Brings a unit from an older save up to date.
static func _upgrade(w: World, u: Unit, ud: Dictionary, version: int) -> void:
	if not (u is Hero):
		return
	var h: Hero = u
	if version < 2:
		var props: Dictionary = ud.get("props", {})
		convert_gear(h, int(props.get("gear", 0)))
	h.give_iron_kit()
	h.ensure_growth(w.rng)
	h.recompute_stats()

## The old gear number becomes pieces: 1 a Steel body, 2 adds a Steel head, 3 adds a Steel
## extra. A class with no extra slot gets a Silver body for its third step, so nobody loses defence.
static func convert_gear(h: Hero, gear: int) -> void:
	var fams := h.gear_families()
	h.gear_slots.clear()
	if gear >= 1 and fams.has("body"):
		h.gear_slots["body"] = "steel_" + String(fams["body"])
	if gear >= 2 and fams.has("head"):
		h.gear_slots["head"] = "steel_" + String(fams["head"])
	if gear >= 3:
		if fams.has("extra"):
			h.gear_slots["extra"] = "steel_" + String(fams["extra"])
		elif fams.has("body"):
			h.gear_slots["body"] = "silver_" + String(fams["body"])
	h.give_iron_kit()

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
