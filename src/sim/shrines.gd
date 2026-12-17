class_name Shrines
## Rival shrines: the Lamp Chapel (light, Monks), the Kindler's Hearth (anima, Mages) and the
## Hollow Grove (dark, Shamans). Rules only; the state lives on World (shrine_alone_type,
## shrine_alone_since, shrine_devoted, shrines_burned).
##   Only Defs.SHRINE_MAX shrines may stand at once, so raising two locks out the third.
##   Each standing (finished) shrine blesses the whole company; one standing alone for a full day
##     blesses twice as strongly (sole devotion).
##   When a shrine burns and the company raises a different one, the burned shrine's heroes sulk.
##   Heroes of two rival shrines start a little cooler toward each other.

static func is_shrine(type_id: String) -> bool:
	return Defs.SHRINES.has(type_id)

## Shrines on the map, finished or not.
static func standing(w: World) -> Array:
	return w.buildings(false).filter(func(b): return b.alive and is_shrine(b.type_id))

## Finished shrines: the ones that bless and recruit.
static func blessing_shrines(w: World) -> Array:
	return standing(w).filter(func(b): return b.built)

## How strongly a shrine's blessing works now: 0 with none finished, 1, or 2 under sole devotion.
static func blessing(w: World, type_id: String) -> float:
	if not blessing_shrines(w).any(func(b): return b.type_id == type_id):
		return 0.0
	return 2.0 if devoted(w) and w.shrine_alone_type == type_id else 1.0

## True once one shrine has stood alone for a full day.
static func devoted(w: World) -> bool:
	return w.shrine_alone_type != "" and w.time - w.shrine_alone_since >= Defs.SOLE_DEVOTION_DAYS * Defs.DAY_LENGTH

## "" if a shrine of this type can be raised now, otherwise why not.
static func can_place(w: World, type_id: String) -> String:
	if not is_shrine(type_id):
		return ""
	var up := standing(w)
	if up.size() >= Defs.SHRINE_MAX:
		var names: Array = up.map(func(b): return b.display_name)
		return "The %s already stand. Only %d shrines may stand at once, and the patrons don't share." % [" and the ".join(names), Defs.SHRINE_MAX]
	return ""

## A shrine was placed: if another patron's shrine burned and the company has moved on, its
## heroes take it badly.
static func on_placed(w: World, b: Building) -> void:
	if not is_shrine(b.type_id):
		return
	for burned: String in w.shrines_burned.duplicate():
		if standing(w).any(func(o): return o.type_id == burned):
			w.shrines_burned.erase(burned)
			continue
		if burned == b.type_id:
			w.shrines_burned.erase(burned)
			continue
		var hurt: Array[String] = []
		for h: Hero in w.heroes():
			if String(h.class_data().get("guild", "")) == burned:
				h.loyalty = clampf(h.loyalty - Defs.SHRINE_SWITCH_LOYALTY, 0.0, 100.0)
				w.note(h, "Saw the company raise the %s after the %s burned." % [b.display_name, Defs.BUILDINGS[burned]["name"]])
				hurt.append(h.display_name)
		w.shrines_burned.erase(burned)
		if not hurt.is_empty():
			w.chronicle("shrine_switched", {"heroes": w._join(hurt), "shrine": b.display_name,
				"old": Defs.BUILDINGS[burned]["name"], "patron": Defs.SHRINES[burned]["patron"]})

## A shrine burned: remember it, so raising a different one costs its heroes' goodwill.
static func on_destroyed(w: World, b: Building) -> void:
	if is_shrine(b.type_id) and not w.shrines_burned.has(b.type_id):
		w.shrines_burned.append(b.type_id)

## A hero just joined at a shrine: heroes of the other standing shrine start a little cooler.
static func on_recruit(w: World, h: Hero, guild: Building) -> void:
	if not is_shrine(guild.type_id):
		return
	var rivals := {}
	for b in standing(w):
		if b.type_id != guild.type_id:
			rivals[b.type_id] = true
	if rivals.is_empty():
		return
	for o: Hero in w.heroes():
		if o != h and rivals.has(String(o.class_data().get("guild", ""))):
			o.change_relation(h.id, -Defs.SHRINE_RIVAL_COOL)
			h.change_relation(o.id, -Defs.SHRINE_RIVAL_COOL)

## Sole devotion: keeps track of a shrine standing alone.
static func update(w: World) -> void:
	var up := blessing_shrines(w)
	var types := {}
	for b in up:
		types[b.type_id] = true
	if up.size() == 1 and standing(w).size() == 1:
		var t: String = types.keys()[0]
		if w.shrine_alone_type != t:
			w.shrine_alone_type = t
			w.shrine_alone_since = w.time
			w.shrine_devoted = false
		elif not w.shrine_devoted and devoted(w):
			w.shrine_devoted = true
			w.chronicle("shrine_devoted", {"shrine": up[0].display_name, "patron": Defs.SHRINES[t]["patron"], "blessing": Defs.SHRINES[t]["blessing"]})
	else:
		w.shrine_alone_type = ""
		w.shrine_devoted = false

# ---------------------------------------------------------------- blessings

## Lamplight: extra sight at night for every hero.
static func night_sight(w: World) -> float:
	return Defs.LAMPLIGHT_SIGHT * blessing(w, "lamp_chapel") if w.is_night() else 0.0

## Lamplight: extra damage against the undead.
static func undead_bonus(w: World, t: Unit) -> float:
	if t is Monster and Defs.is_undead(t.type_id):
		return Defs.LAMPLIGHT_UNDEAD * blessing(w, "lamp_chapel")
	return 0.0

## Kindled Hearths: how much faster research, Fort ranks and building upgrades run.
static func work_speed(w: World) -> float:
	return 1.0 + Defs.KINDLED_SPEED * blessing(w, "kindlers_hearth")

## Hollow Bargain: how much more gold lairs pay their clearers.
static func lair_gold_mult(w: World) -> float:
	return 1.0 + Defs.HOLLOW_BARGAIN * blessing(w, "hollow_grove")

## A line for a shrine's card: its patron, its blessing and whether it's doubled.
static func card_line(w: World, b: Building) -> String:
	var d: Dictionary = Defs.SHRINES[b.type_id]
	var mult := blessing(w, b.type_id)
	var state := "[color=#6b5232](blesses once finished)[/color]" if mult == 0.0 else ("[color=#8a5a00](doubled: sole devotion)[/color]" if mult >= 2.0 else "")
	var t := "Patron: %s\nBlessing: [b]%s[/b] %s\n[color=#6b5232]%s[/color]\n" % [d["patron"], d["blessing"], state, d["desc"]]
	if mult > 0.0 and mult < 2.0 and w.shrine_alone_type == b.type_id:
		var left := Defs.SOLE_DEVOTION_DAYS * Defs.DAY_LENGTH - (w.time - w.shrine_alone_since)
		t += "[color=#6b5232]Standing alone: the blessing doubles in %.1f days.[/color]\n" % maxf(0.0, left / Defs.DAY_LENGTH)
	return t
