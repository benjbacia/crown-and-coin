class_name Sfx
extends Node
## Sound effects and heroes' spoken lines (on the Effects and Voice buses; volumes in Settings), played for the World's presentation events
## (World.fx_events). Effects come from tools/gen_audio.py, voices from tools/gen_voices.py.
## No game rules here: the sim picks each line (VoiceLines) and this only plays its recording.
##
## Each class has two voices; a hero speaks with one for life, chosen by first name, with a
## small pitch nudge of their own so two Fighters don't sound like twins.

const SFX_DIR := "res://assets/audio/sfx/"
const VOICE_DIR := "res://assets/audio/voices/"
## First names that take a class's feminine voice; everyone else takes the masculine one.
const FEMININE := ["Agatha", "Agnes", "Allegra", "Annie", "Aveline", "Avis", "Beatrix", "Bertha", "Bess", "Bets",
	"Brenna", "Bryony", "Calla", "Cassia", "Cecily", "Celeste", "Clare", "Clemence", "Clemmie", "Constance", "Coralie",
	"Dagny", "Delphine", "Dorrit", "Dottie", "Dove", "Edda", "Eleanor", "Elowen", "Elspeth", "Esmé", "Faith", "Fern",
	"Gertie", "Gilda", "Greta", "Gwen", "Hesper", "Hettie", "Hetty", "Hild", "Hilde", "Honora", "Hulda", "Ilse",
	"Imogen", "Ines", "Isolde", "Jessamy", "Juniper", "Kestrel", "Lark", "Lettie", "Linnet", "Lirien", "Lottie", "Mab",
	"Mabry", "Mags", "Marigold", "Marta", "Matilda", "Maud", "Melisande", "Mercy", "Merry", "Minnie", "Mirela", "Molly",
	"Morwen", "Morwenna", "Nan", "Nell", "Nyra", "Odette", "Ottavia", "Ottoline", "Peg", "Peggy", "Perpetua",
	"Philippa", "Pippa", "Prudence", "Ragna", "Ragnhild", "Rosalind", "Rosie", "Rowena", "Sabeth", "Sable", "Saffron",
	"Seraphine", "Seren", "Siena", "Skye", "Sorrel", "Tamsin", "Tansy", "Theda", "Theodora", "Thessaly", "Tilly",
	"Ulla", "Vesna", "Viola", "Willa", "Wren", "Wynne", "Ysolde", "Ysra", "Zelda", "Zephyrine", "Teal", "Bryony", "Magpie"]
## Sound for a hero's swing, by weapon.
const WEAPON_SOUNDS := {"sword": ["clash_1", "clash_2", "clash_3"], "axe": ["thud_1", "thud_2"], "lance": ["thud_1", "clash_2"],
	"bow": ["bow"], "anima": ["magic_fire"], "light": ["magic_light"], "dark": ["magic_dark"], "staff": ["magic_light"]}
## Loudness in dB, by sound.
const GAIN := {"building_done": -4.0, "hire": -6.0, "flee": -10.0, "death": -5.0, "hurt": -13.0, "miss": -14.0, "swing": -10.0, "chirp": 0.0, "town_bell": -7.0, "cheer": -8.0}
## Shortest gap between two plays of the same sound, so a big brawl doesn't turn to noise (seconds).
const MIN_GAP := {"swing": 0.07, "hurt": 0.12, "miss": 0.12}
const POOL := 14
const MAX_CHIRPS := 2        # heroes talking at once
const HERO_CHIRP_GAP := 1.5  # one hero doesn't talk over themselves

var game   # main.gd
var players: Array[AudioStreamPlayer] = []
var streams := {}             # path -> AudioStream (or null when missing)
var last_play := {}           # sound key -> msec
var hero_last_chirp := {}     # hero id -> msec

func _init(p_game) -> void:
	game = p_game
	name = "Sfx"
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.apply_all()

func _ready() -> void:
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)

## Called by the overlay for every presentation event, before the events are cleared.
func on_event(e: Dictionary) -> void:
	if not Settings.sound_on() or game.attract:
		return
	# Events older than a couple of seconds (fast-forwarding, loading) aren't news any more.
	if game.world.time - float(e.get("time", game.world.time)) > 2.0:
		return
	var kind: String = e["kind"]
	var pos: Vector2 = e["pos"]
	var u: Unit = game.world.get_unit(e["id"])
	match kind:
		"built":
			# The player's own building: worth hearing even when it's off screen.
			_play("building_done", pos, 0.0, 1.0, true)
		"recruited":
			if u is Hero:
				_play("hire", pos, 0.0, 1.0, true)
				_chirp(u.id, u.display_name, u.type_id, e, pos, 0.5)
		"engage":
			if u is Hero and game.is_visible_unit(u):
				_chirp(u.id, u.display_name, u.type_id, e, pos)
		"hit", "crit", "miss":
			var by: Unit = game.world.get_unit(int(e.get("by", 0)))
			if by is Hero:
				if kind == "miss":
					_play_keyed("miss", "thud_2", pos, 1.25)
				else:
					var opts: Array = WEAPON_SOUNDS.get(String(e.get("weapon", "")), ["thud_1"])
					var crit_boost := 3.0 if kind == "crit" else 0.0
					_play_keyed("swing", String(opts[randi() % opts.size()]), pos, randf_range(0.93, 1.07), crit_boost)
			elif u is Hero and kind != "miss":
				_play_keyed("hurt", "hurt", pos, randf_range(0.9, 1.1))
		"flee":
			if u is Hero:
				_play("flee", pos)
				_chirp(u.id, u.display_name, u.type_id, e, pos)
		"bells":
			# The town's bell carries: heard wherever the camera is.
			_play("town_bell", pos, 0.0, 1.0, true)
		"homecoming":
			_play("cheer", pos, 0.0, 1.0, true)
		"died":
			_play("death", pos, 0.0, 1.0, true)
			_chirp(int(e["id"]), String(e.get("name", "")), String(e.get("type", "")), e, pos, 0.2, true)

## How loud something at this spot should be: full on screen, fading away off it (dB, or -INF).
func _distance_db(pos: Vector2, always: bool) -> float:
	var cam: Camera3D = game.camera
	if cam == null or not cam.is_inside_tree():
		return 0.0
	var rect := get_viewport().get_visible_rect()
	var sp := cam.unproject_position(game.ground_pos(pos))
	var off := maxf(0.0, maxf(maxf(rect.position.x - sp.x, sp.x - rect.end.x), maxf(rect.position.y - sp.y, sp.y - rect.end.y)))
	var frac := off / maxf(rect.size.x, 1.0)
	if frac <= 0.0:
		return 0.0
	if frac > 0.6:
		return -18.0 if always else -INF
	return -frac * 30.0

func _play_keyed(key: String, sound: String, pos: Vector2, pitch := 1.0, boost := 0.0) -> void:
	var now := Time.get_ticks_msec()
	if now - int(last_play.get(key, -100000)) < int(MIN_GAP.get(key, 0.0) * 1000.0):
		return
	last_play[key] = now
	_start(SFX_DIR + sound + ".wav", pos, float(GAIN.get(key, -6.0)) + boost, pitch, false)

func _play(sound: String, pos: Vector2, boost := 0.0, pitch := 1.0, always := false) -> void:
	_start(SFX_DIR + sound + ".wav", pos, float(GAIN.get(sound, -6.0)) + boost, pitch, always)

## Plays the line the sim picked for this event (e["line"]) in this hero's voice.
func _chirp(hero_id: int, hero_name: String, cls: String, e: Dictionary, pos: Vector2, delay := 0.0, always := false) -> void:
	var line := String(e.get("line", ""))
	if line == "":
		return
	var dying := String(e["kind"]) == "died"
	# Settings > Audio > Heroes speak: Often plays every line, Never none.
	var chance := Settings.chatter_chance()
	if chance <= 0.0 or (not dying and chance < 1.0 and randf() >= chance):
		return
	var now := Time.get_ticks_msec()
	if now - int(hero_last_chirp.get(hero_id, -100000)) < int(HERO_CHIRP_GAP * 1000.0) and not dying:
		return
	var talking := 0
	for p in players:
		if p.playing and p.has_meta("chirp"):
			talking += 1
	if talking >= MAX_CHIRPS and not dying:
		return
	hero_last_chirp[hero_id] = now
	var path := voice_path(hero_name, cls, line)
	var pitch := pitch_of(hero_name)
	if delay > 0.0:
		get_tree().create_timer(delay, true, false, true).timeout.connect(_start.bind(path, pos, float(GAIN["chirp"]), pitch, always, true))
	else:
		_start(path, pos, float(GAIN["chirp"]), pitch, always, true)

## "m" or "f": which of the class's two voices this hero speaks with.
static func voice_of(hero_name: String) -> String:
	return "f" if FEMININE.has(hero_name.get_slice(" ", 0)) else "m"

static func voice_path(hero_name: String, cls: String, line: String) -> String:
	return "%s%s/%s/%s.ogg" % [VOICE_DIR, cls, voice_of(hero_name), line]

## This hero's own pitch: a small nudge, the same every time they speak.
static func pitch_of(hero_name: String) -> float:
	var nudge := float(absi(hash(hero_name + "#pitch")) % 1000) / 1000.0
	return lerpf(0.96, 1.04, nudge)

func _start(path: String, pos: Vector2, db: float, pitch: float, always: bool, chirp := false) -> void:
	var dist := _distance_db(pos, always)
	if dist == -INF:
		return
	var stream := _stream(path)
	if stream == null:
		return
	var p := _free_player(chirp)
	if p == null:
		return
	p.stream = stream
	p.bus = Settings.bus("Voice" if chirp else "Effects")
	p.volume_db = db + dist
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	if chirp:
		p.set_meta("chirp", true)
	elif p.has_meta("chirp"):
		p.remove_meta("chirp")
	p.play()

func _stream(path: String) -> AudioStream:
	if not streams.has(path):
		streams[path] = load(path) if ResourceLoader.exists(path) else null
	return streams[path]

## An idle player, or else the one nearest done; chirps never cut off a death.
func _free_player(_chirp: bool) -> AudioStreamPlayer:
	var best: AudioStreamPlayer = null
	var best_left := INF
	for p in players:
		if not p.playing:
			return p
		var left := p.stream.get_length() - p.get_playback_position() if p.stream else 0.0
		if left < best_left:
			best_left = left
			best = p
	return best
