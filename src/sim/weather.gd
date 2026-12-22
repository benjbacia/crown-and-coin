class_name Weather
## The sky: fair, rain, fog or (in winter) snow, in half-day spells. It is worked out from the map
## seed and the clock alone, so there is nothing to save and a loaded game sees the same sky.
## It only dresses the view; no rule reads it.

const SPELL_DAYS := 0.5

## Tools and tests can pin the sky: "clear", "rain", "storm", "fog" or "snow". "" lets the seed decide.
static var override := ""

static func set_override(kind: String) -> void:
	override = kind

static func spell_at(w: World) -> int:
	return int(floor(w.time / (Defs.DAY_LENGTH * SPELL_DAYS)))

## "clear", "rain", "fog" or "snow" for a spell. `storm` marks the heavier rains.
static func kind_of(w: World, spell: int) -> Dictionary:
	var day := int(floor(float(spell) * SPELL_DAYS)) + 1
	if day <= Defs.WEATHER_FAIR_DAYS:
		return {"kind": "clear", "storm": false}
	var chances: Dictionary = Defs.WEATHER_CHANCE[int((day - 1) / Defs.SEASON_DAYS) % 4]
	var roll := float(hash([w.seed_value, w.act, spell, "sky"]) & 0xFFFF) / 65535.0
	for k: String in ["rain", "fog", "snow"]:
		roll -= float(chances[k])
		if roll < 0.0:
			var storm := k == "rain" and (hash([w.seed_value, spell, "storm"]) & 0xFF) < 70
			return {"kind": k, "storm": storm}
	return {"kind": "clear", "storm": false}

## What the sky is doing now: {kind, amount (0 to 1, easing in and out), storm}.
static func at(w: World) -> Dictionary:
	if override != "":
		return {"kind": "rain" if override == "storm" else override, "amount": 0.0 if override == "clear" else 1.0, "storm": override == "storm"}
	var spell := spell_at(w)
	var here := kind_of(w, spell)
	if here["kind"] == "clear":
		return {"kind": "clear", "amount": 0.0, "storm": false}
	var frac := w.time / (Defs.DAY_LENGTH * SPELL_DAYS) - float(spell)
	var amount := 1.0
	# Ease in unless the same sky was already there, and out unless it carries on.
	if kind_of(w, spell - 1)["kind"] != here["kind"]:
		amount = minf(amount, frac / 0.25)
	if kind_of(w, spell + 1)["kind"] != here["kind"]:
		amount = minf(amount, (1.0 - frac) / 0.25)
	return {"kind": here["kind"], "amount": smoothstep(0.0, 1.0, clampf(amount, 0.0, 1.0)), "storm": here["storm"]}
