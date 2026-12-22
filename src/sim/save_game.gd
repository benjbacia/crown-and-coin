class_name SaveGame
## Saves and loads a whole campaign. Everything the simulation holds is plain data plus a few
## object graphs (units, flags), so we walk each object's script variables and store them with
## store_var, which keeps Vector2s, int-keyed dictionaries and packed arrays intact.
## Terrain is saved too; only the pathfinding grids are rebuilt on load.
##
## Campaigns live in slots: one autosave, written every day and on close, and a few slots the
## player saves to by hand. Each file starts with a small header (day, war chest, heroes, when
## it was saved) so menus can list the slots without loading every world.

const DIR := "user://saves/"
## Where slots live. Tests point this somewhere else so they never touch real campaigns.
static var dir := DIR
## The legacy save to migrate; tests point this elsewhere too.
static var legacy_path := "user://reign.save"
const AUTO := "auto"
const SLOTS := [AUTO, "1", "2", "3"]
## Kept so old callers and tests that pass no path still write somewhere sensible.
const PATH := "user://saves/auto.save"
## Version 3 adds the header. Version 1 saves stored a single gear number (0 to 3) per hero;
## they load with real pieces.
const VERSION := 3
const OLDEST := 1

## World variables that are rebuilt rather than saved.
const SKIP := ["rng", "astar", "units", "flags", "graveyard", "move_grids", "fx_events", "road_pts", "_laying", "_prey", "_purses", "_prey_time", "critters", "wild_rng", "critter_rng", "_wild_acc",
	"folk", "folk_rng", "folk_ready", "folk_clock", "folk_next_id", "folk_away", "folk_frightened", "folk_cheer_ready", "folk_chronicle_ready", "town_life_on"]


static func slot_path(slot: String) -> String:
	return dir + slot + ".save"

static func slot_name(slot: String) -> String:
	return "Autosave" if slot == AUTO else "Slot " + slot

static func exists(path := PATH) -> bool:
	return FileAccess.file_exists(path)

static func delete(path := PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path) if path.begins_with("user://") else path)

static func save_slot(w: World, slot: String) -> bool:
	migrate_legacy()
	return save(w, slot_path(slot))

static func load_slot(slot: String) -> World:
	migrate_legacy()
	return load_world(slot_path(slot))

## Moves the one save that builds before slots kept into the autosave, once.
static func migrate_legacy() -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	if FileAccess.file_exists(legacy_path) and not FileAccess.file_exists(slot_path(AUTO)):
		DirAccess.rename_absolute(legacy_path, slot_path(AUTO))

## What a menu shows for a campaign: its day, war chest, heroes and when it was saved.
static func header_for(w: World) -> Dictionary:
	return {
		"version": VERSION,
		"day": w.day_number(),
		"season": String(w.season_data().get("name", "")),
		"gold": w.gold,
		"heroes": w.heroes().size(),
		"has_hold": w.hold_id != 0,
		"game_over": w.game_over,
		"victory": w.victory,
		"act": w.act,
		"act_title": String(w.act_data()["title"]),
		"campaign_over": w.campaign_over(),
		"saved_at": int(Time.get_unix_time_from_system()),
	}

## The header of the save at path, or {} if there is none or it can't be read.
## Saves from before headers get one worked out from their world data.
static func read_header(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var first = f.get_var()
	f.close()
	if typeof(first) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = first
	if d.has("world"):
		var wd: Dictionary = d["world"]
		var time: float = wd.get("time", 0.0)
		return {
			"version": int(d.get("version", 0)), "day": int(time / Defs.DAY_LENGTH) + 1, "season": "",
			"gold": int(wd.get("gold", 0)), "heroes": -1, "has_hold": int(wd.get("hold_id", 0)) != 0,
			"game_over": bool(wd.get("game_over", false)), "victory": bool(wd.get("victory", false)),
			"saved_at": FileAccess.get_modified_time(path),
		}
	return d

## Every slot, in order: {slot, name, path, header}. An empty slot has an empty header.
static func list_slots() -> Array:
	migrate_legacy()
	var out: Array = []
	for s: String in SLOTS:
		var p := slot_path(s)
		out.append({"slot": s, "name": slot_name(s), "path": p, "header": read_header(p)})
	return out

## The slot of the most recently saved campaign that's still being fought, or "" if none.
static func latest_slot() -> String:
	var best := ""
	var best_time := -1
	for e: Dictionary in list_slots():
		var h: Dictionary = e["header"]
		# A won act that isn't the last is still a campaign in progress: the next act awaits.
		if h.is_empty() or bool(h.get("campaign_over", h.get("game_over", false))):
			continue
		var t := int(h.get("saved_at", 0))
		if t > best_time:
			best_time = t
			best = e["slot"]
	return best

static func save(w: World, path := PATH) -> bool:
	var data := {
		"world": _props(w, SKIP),
		"rng_seed": w.rng.seed,
		"rng_state": w.rng.state,
		"wild_seed": w.wild_rng.seed,
		"wild_state": w.wild_rng.state,
		"critter_seed": w.critter_rng.seed,
		"critter_state": w.critter_rng.state,
		"units": w.units.values().map(func(u): return _unit_data(u)),
		"graveyard": w.graveyard.map(func(u): return _unit_data(u)),
		"flags": w.flags.values().map(func(f): return _props(f, [])),
		"critters": w.critters.map(func(c): return _props(c, [])),
	}
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	# Write to a temp file first, so a crash mid-save never eats the campaign.
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(header_for(w))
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
	if typeof(raw) != TYPE_DICTIONARY:
		f.close()
		return null
	var first: Dictionary = raw
	var data: Dictionary = first
	var version := int(first.get("version", 0))
	if not first.has("world"):
		# Version 3 and later: the header comes first, then the world.
		var body = f.get_var()
		if typeof(body) != TYPE_DICTIONARY:
			f.close()
			return null
		data = body
	f.close()
	if version < OLDEST or version > VERSION or not data.has("world"):
		return null
	var w := World.new()
	var wd: Dictionary = data["world"]
	# A campaign keeps the map it started on: saves from before the maps grew are 144 by 108.
	w.map_w = int(wd.get("map_w", 144))
	w.map_h = int(wd.get("map_h", 108))
	_apply(w, wd)
	World.W = w.map_w
	World.H = w.map_h
	if w.terrain.size() != World.W * World.H:
		return null
	w.explored_count = w.explored.count(1)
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
	# The wilds: saves from before them start with a fresh set (Wildlife.update populates).
	w.wild_rng.seed = hash([w.seed_value, "wildlife"])
	w.critter_rng.seed = hash([w.seed_value, "critters"])
	if data.has("wild_state"):
		w.wild_rng.seed = data["wild_seed"]
		w.wild_rng.state = data["wild_state"]
	if data.has("critter_state"):
		w.critter_rng.seed = data["critter_seed"]
		w.critter_rng.state = data["critter_state"]
	for cd: Dictionary in data.get("critters", []):
		var c := Critter.new()
		_apply(c, cd)
		w.critters.append(c)
	# Saves from before tax collectors: the company hires its first one on the house.
	if w.collectors().is_empty() and not w.game_over:
		w._hire_collector()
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
	elif u is TaxCollector: cls = "TaxCollector"
	elif u is Monarch: cls = "Monarch"
	elif u is Treasure: cls = "Treasure"
	var metas := {}
	for m in u.get_meta_list():
		metas[m] = u.get_meta(m)
	return {"class": cls, "props": _props(u, []), "meta": metas}

static func _make_unit(ud: Dictionary) -> Unit:
	_rename_old_shrine(ud)
	var u: Unit = null
	match String(ud.get("class", "")):
		"Hero": u = Hero.new()
		"Monster": u = Monster.new()
		"Building": u = Building.new()
		"Lair": u = Lair.new()
		"Caravan": u = Caravan.new()
		"TaxCollector": u = TaxCollector.new()
		"Monarch": u = Monarch.new()
		"Treasure": u = Treasure.new()
		_: return null
	_apply(u, ud["props"])
	var metas: Dictionary = ud.get("meta", {})
	for m in metas:
		u.set_meta(m, metas[m])
	return u

## Old saves: a Mage Tower becomes the Kindler's Hearth and a Hedge Lodge the Hollow Grove.
static func _rename_old_shrine(ud: Dictionary) -> void:
	if String(ud.get("class", "")) != "Building":
		return
	var props: Dictionary = ud.get("props", {})
	var old := String(props.get("type_id", ""))
	if not Defs.OLD_SHRINES.has(old):
		return
	var nt: String = Defs.OLD_SHRINES[old]
	props["type_id"] = nt
	if String(props.get("display_name", "")) in ["", "Mage Tower", "Hedge Lodge"]:
		props["display_name"] = Defs.BUILDINGS[nt]["name"]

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
