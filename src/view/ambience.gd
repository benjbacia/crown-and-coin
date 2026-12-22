class_name Ambience
extends Node3D
## The world's weather and its small lives: deer, hares and crows (Wildlife), chimney smoke, windows
## that light at dusk, rain, snow and fog (Weather), thunder, birdsong by day and wolves and owls by
## night. All of it dresses the view; no rule reads any of it. Turn it off in Settings > Display.

const SFX_DIR := "res://assets/audio/sfx/"
const FOG_DENSITY := {"fog": 0.009, "rain": 0.003, "snow": 0.004}
const DIM := {"fog": 0.3, "rain": 0.4, "snow": 0.2}
const SMOKE_RANGE := 60.0       # chimneys farther than this from the view don't smoke

var game   # main.gd
var critter_nodes := {}         # critter id -> Node3D
var critter_modes := {}         # critter id -> last mode (to hear a flock take off)
var rain: CPUParticles3D
var snow: CPUParticles3D
var rain_mat: StandardMaterial3D
var snow_mat: StandardMaterial3D
var smoke_mat: StandardMaterial3D
var smoke_scan := 0.0
var sky := {"kind": "clear", "amount": 0.0, "storm": false}
var overcast := 0.0
var flash := 0.0
var next_flash := 15.0
var thunder_in := -1.0
var bird_timer := 6.0
var wolf_timer := 20.0
var owl_timer := 30.0
var rain_player: AudioStreamPlayer
var shots: Array[AudioStreamPlayer] = []
var streams := {}
var clock := 0.0

func _init(p_game) -> void:
	game = p_game
	name = "Ambience"

func _ready() -> void:
	smoke_mat = _soft_mat(Color(0.6, 0.58, 0.58, 0.9))
	rain_mat = StandardMaterial3D.new()
	rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	rain_mat.albedo_color = Color(0.72, 0.8, 0.95, 0.0)
	rain = _make_rain()
	add_child(rain)
	snow_mat = _soft_mat(Color(1, 1, 1, 0.0))
	snow = _make_snow()
	add_child(snow)
	for i in 4:
		var p := AudioStreamPlayer.new()
		add_child(p)
		shots.append(p)
	rain_player = AudioStreamPlayer.new()
	add_child(rain_player)

## A soft round puff texture on an unshaded, billboarded, alpha-blended material.
func _soft_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = c
	m.albedo_texture = _puff_texture()
	return m

static var _puff: Texture2D
static func _puff_texture() -> Texture2D:
	if _puff == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 32
		t.height = 32
		_puff = t
	return _puff

func _quality() -> int:
	return Settings.get_int("display/quality")

func _make_rain() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = [600, 1100, 1600][_quality()]
	p.lifetime = 0.8
	p.local_coords = false
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(24, 0.2, 24)
	p.direction = Vector3(-0.1, -1, 0)
	p.spread = 3.0
	p.initial_velocity_min = 22.0
	p.initial_velocity_max = 28.0
	p.gravity = Vector3.ZERO
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.5)
	q.material = rain_mat
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
	return p

func _make_snow() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = [400, 800, 1300][_quality()]
	p.lifetime = 6.0
	p.local_coords = false
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(24, 0.2, 24)
	p.direction = Vector3(0.2, -1, 0.1)
	p.spread = 25.0
	p.initial_velocity_min = 1.4
	p.initial_velocity_max = 2.4
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.14)
	q.material = snow_mat
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
	return p

# ---------------------------------------------------------------- the loop

func update(delta: float) -> void:
	clock += delta
	var world: World = game.world
	var enabled := Settings.get_bool("display/ambience")
	_sky(delta, world, enabled)
	_windows()
	smoke_scan -= delta
	if smoke_scan <= 0.0:
		smoke_scan = 1.0
		_smoke(enabled)
	_critters(delta, world, enabled)
	_sound(delta, world, enabled)

## Rain, snow and fog follow the sim's sky. They hang round the camera, so wherever you look it is weather.
func _sky(delta: float, world: World, enabled: bool) -> void:
	sky = Weather.at(world) if enabled else {"kind": "clear", "amount": 0.0, "storm": false}
	var kind: String = sky["kind"]
	var amount: float = sky["amount"]
	overcast = lerpf(overcast, amount if kind != "clear" else 0.0, minf(1.0, delta * 1.5))
	var centre: Vector3 = game.cam_target
	rain.global_position = centre + Vector3(0, 18, 0)
	snow.global_position = centre + Vector3(0, 14, 0)
	var raining := kind == "rain" and amount > 0.03
	rain.emitting = raining
	rain_mat.albedo_color.a = amount * (0.55 if bool(sky["storm"]) else 0.35)
	var snowing := kind == "snow" and amount > 0.03
	snow.emitting = snowing
	snow_mat.albedo_color.a = amount * 0.9
	# Fog: thick in a fog, a haze in rain and snow, and the world's own colours dimmed under cloud.
	var env: Environment = game.env
	var density := 0.0
	if kind != "clear":
		density = float(FOG_DENSITY[kind]) * amount * (1.5 if bool(sky["storm"]) else 1.0)
	env.fog_enabled = density > 0.0003
	env.fog_density = density
	var dark: float = game.dark
	env.fog_light_color = Color(0.66, 0.69, 0.74).lerp(Color(0.09, 0.1, 0.16), dark)
	env.fog_sky_affect = 1.0
	var dim := 0.0
	if kind != "clear":
		dim = float(DIM[kind]) * amount
	game.sun.light_energy *= 1.0 - dim
	env.ambient_light_energy *= 1.0 - dim * 0.4
	if kind == "fog":
		env.background_color = env.fog_light_color.lerp(Color(0.05, 0.06, 0.1), 0.5)
	else:
		env.background_color = Color(0.05, 0.06, 0.1)
	# Lightning in a storm: a short white flash, then the thunder.
	flash = maxf(0.0, flash - delta * 5.0)
	if flash > 0.0:
		game.sun.light_energy += flash * 1.4
		env.ambient_light_energy += flash * 0.6
	if raining and bool(sky["storm"]) and amount > 0.8 and Settings.get_bool("accessibility/screen_shake"):
		next_flash -= delta
		if next_flash <= 0.0:
			next_flash = randf_range(14.0, 34.0)
			flash = 0.8
			thunder_in = randf_range(0.5, 2.2)
	if thunder_in >= 0.0:
		thunder_in -= delta
		if thunder_in < 0.0:
			_shot("thunder", -9.0, randf_range(0.85, 1.1))

## Windows and lanterns burn low by day and bright from dusk, and brighter again under a grey sky.
func _windows() -> void:
	var need: float = clampf(float(game.dark) + overcast * 0.45, 0.0, 1.0)
	var glass := Models.window_glass()
	glass.emission_energy_multiplier = lerpf(0.12, 2.2, need)
	glass.albedo_color = Color("5a4a3a").lerp(Color("ff9f3a"), need)

## Every chimney gets a wisp of smoke, only while its building stands finished and in view.
func _smoke(enabled: bool) -> void:
	var centre: Vector3 = game.cam_target
	var winter: bool = game.world.season() == 3
	var dark: float = game.dark
	smoke_mat.albedo_color = Color(0.7, 0.68, 0.68, 0.9).lerp(Color(0.25, 0.26, 0.34, 0.9), dark)
	for n in get_tree().get_nodes_in_group("smoke_point"):
		var pt := n as Node3D
		if pt == null or not pt.is_inside_tree():
			continue
		var puffs: CPUParticles3D = pt.get_node_or_null("Smoke")
		var near := pt.global_position.distance_to(centre) < SMOKE_RANGE
		var done := true
		var b := pt.get_parent() as Node3D
		if b != null and b.scale.y < 0.99:
			done = false   # still going up
		var live := enabled and near and done and pt.is_visible_in_tree()
		if puffs == null:
			if not live:
				continue
			puffs = _make_smoke(float(pt.get_meta("smoke", 1.0)))
			pt.add_child(puffs)
		puffs.emitting = live
		var life := 4.5 if winter else 3.5   # cold air: it climbs slowly and hangs about
		if not is_equal_approx(puffs.lifetime, life):
			puffs.lifetime = life

func _make_smoke(strength: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Smoke"
	p.amount = int(clampf(6.0 * strength, 4.0, 16.0))
	p.lifetime = 3.5
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.03
	p.direction = Vector3(0, 1, 0)
	p.spread = 8.0
	p.initial_velocity_min = 0.22
	p.initial_velocity_max = 0.34
	p.gravity = Vector3(0.1, 0.05, 0.04)   # a breeze from the west
	p.damping_min = 0.05
	p.damping_max = 0.1
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 2.2))
	p.scale_amount_curve = curve
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.add_point(0.12, Color(1, 1, 1, 0.9))
	g.add_point(0.65, Color(1, 1, 1, 0.5))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0))
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.24 * (0.7 + 0.3 * strength)
	q.material = smoke_mat
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 8, 8))
	return p

# ---------------------------------------------------------------- the creatures

func _critters(delta: float, world: World, enabled: bool) -> void:
	var live := {}
	for c: Critter in world.critters:
		live[c.id] = true
	for id in critter_nodes.keys():
		if not live.has(id):
			critter_nodes[id].queue_free()
			critter_nodes.erase(id)
			critter_modes.erase(id)
	for c: Critter in world.critters:
		var n: Node3D = critter_nodes.get(c.id)
		if n == null:
			n = CritterModels.make(c)
			add_child(n)
			n.position = game.ground_pos(c.pos)
			critter_nodes[c.id] = n
			critter_modes[c.id] = c.mode
		# Out of sight in the fog of war, or switched off.
		n.visible = enabled and world.is_explored(Vector2i(c.pos))
		if not n.visible:
			n.position = game.ground_pos(c.pos)
			continue
		var target: Vector3 = game.ground_pos(c.pos)
		var flat := Vector2(target.x - n.position.x, target.z - n.position.z)
		var moving := flat.length() > 0.004
		if moving:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(flat.x, flat.y), minf(1.0, delta * 10.0))
		var lift := CritterModels.animate(n, c, moving, clock)
		var follow := 1.0 - exp(-delta * (9.0 if c.mode == "flee" else 5.0))
		n.position.x = lerpf(n.position.x, target.x, follow)
		n.position.z = lerpf(n.position.z, target.z, follow)
		n.position.y = target.y + lift
		if c.kind == "crow" and c.mode == "flee" and critter_modes.get(c.id, "") != "flee":
			_caw(c)
		critter_modes[c.id] = c.mode

# ---------------------------------------------------------------- sound

func _stream(name: String) -> AudioStream:
	if not streams.has(name):
		var path := SFX_DIR + name + ".wav"
		streams[name] = load(path) if ResourceLoader.exists(path) else null
	return streams[name]

func _shot(name: String, db: float, pitch := 1.0) -> void:
	if not Settings.sound_on() or not Settings.get_bool("display/ambience"):
		return
	var s := _stream(name)
	if s == null:
		return
	for p in shots:
		if not p.playing:
			p.stream = s
			p.bus = Settings.bus("Effects")
			p.volume_db = db
			p.pitch_scale = pitch
			p.play()
			return

func _caw(c: Critter) -> void:
	var db: float = game.sfx._distance_db(c.pos, false)
	if db == -INF:
		return
	_shot("crow", -12.0 + db, randf_range(0.9, 1.1))

func _sound(delta: float, world: World, enabled: bool) -> void:
	var quiet: bool = not enabled or not Settings.sound_on() or game.attract
	# The rain: a loop that swells with the downpour.
	var raining: bool = sky["kind"] == "rain" and float(sky["amount"]) > 0.03 and not quiet
	if raining:
		if rain_player.stream == null:
			var s := _stream("rain_loop")
			if s is AudioStreamWAV:
				var loop: AudioStreamWAV = (s as AudioStreamWAV).duplicate()
				loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
				loop.loop_begin = 0
				loop.loop_end = loop.data.size() / 2
				rain_player.stream = loop
		rain_player.bus = Settings.bus("Effects")
		rain_player.volume_db = lerpf(-38.0, -17.0 if not bool(sky["storm"]) else -12.0, float(sky["amount"]))
		if rain_player.stream != null and not rain_player.playing:
			rain_player.play()
	elif rain_player.playing:
		rain_player.stop()
	if quiet:
		return
	var dark: float = game.dark
	var wet: bool = sky["kind"] == "rain" and float(sky["amount"]) > 0.3
	# Birdsong by day, thickest in spring and summer; none in the rain or the cold.
	if dark < 0.2 and not wet and world.season() != 3:
		bird_timer -= delta
		if bird_timer <= 0.0:
			bird_timer = randf_range(5.0, 11.0) if world.season() < 2 else randf_range(10.0, 20.0)
			_shot("songbird_%d" % (1 + randi() % 3), randf_range(-26.0, -20.0), randf_range(0.9, 1.15))
	# Night: wolves, if the wilds have any, and owls.
	if dark > 0.6:
		if _has_wolves(world):
			wolf_timer -= delta
			if wolf_timer <= 0.0:
				wolf_timer = randf_range(22.0, 50.0)
				_shot("wolf_howl_%d" % (1 + randi() % 2), randf_range(-24.0, -17.0), randf_range(0.9, 1.1))
		if not wet:
			owl_timer -= delta
			if owl_timer <= 0.0:
				owl_timer = randf_range(16.0, 38.0)
				_shot("owl", randf_range(-27.0, -21.0), randf_range(0.9, 1.1))

func _has_wolves(world: World) -> bool:
	for l in world.lairs():
		if l.type_id == "wolf_den" and world.is_explored(Vector2i(l.pos)):
			return true
	for m in world.monsters():
		if m.type_id == "wolf":
			return true
	return false
