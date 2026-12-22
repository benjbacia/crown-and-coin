extends Node3D
## The game screen: an isometric 3D view of the World, plus the HUD.
## All game rules live in src/sim; this file only shows them and turns clicks into
## calls on the World's public API.

const PITCH := -35.0
const EDGE_MARGIN := 8.0   # pixels from the window's edge that scroll the map

var world: World
var speed := 1.0
var accum := 0.0
var mode := ""            # "", "build:<type>", "flag:<type>", "order:<key>" (a Captain's order)
var selected_id := 0
var selected_flag_id := 0
var toast := ""
var toast_timer := 0.0
## A hero in trouble: the HUD shows a button that jumps to them, for a few seconds.
var alert_hero_id := 0
var alert_text := ""
var alert_timer := 0.0

var terrain: Terrain3D
var camera: Camera3D
var cam_target := Vector3.ZERO
const PROMOTED_SCALE := 1.07
var cam_size := 12.0
var cam_yaw := 45.0
var cam_yaw_goal := 45.0
var sun: DirectionalLight3D
var dark := 0.0   # 0 by day to 1 at night (see _update_daylight)
var ambience: Ambience
var env: Environment
var unit_nodes := {}      # unit id -> Node3D
var flag_nodes := {}      # flag id -> Node3D
var mission_nodes := {}   # side mission key -> its notice post
var ring: MeshInstance3D
var ghost: MeshInstance3D
var hud: Hud
var overlay: Overlay
var sfx: Sfx
var dragging := false
var right_press := Vector2(-1, -1)  # where a right-click started, to tell a click from a drag
var hover_id := 0         # unit under the mouse, for world tooltips
var hover_flag_id := 0
var fog_timer := 0.0

# Touch screens: one finger taps, double-taps, long-presses and drags; two fingers pinch and pan.
const TAP_SLOP := 14.0       # pixels a finger may wander and still count as a tap
const LONG_PRESS := 0.5      # seconds
const DOUBLE_TAP := 0.35     # seconds between taps
var touches := {}            # finger index -> Vector2
var touch_start := Vector2.ZERO
var touch_time := 0.0        # how long the only finger has been down
var touch_moved := false     # the finger dragged, so it isn't a tap
var touch_multi := false     # a second finger joined this gesture
var touch_long := false      # this press already fired its long-press
var last_tap_time := -10.0
var last_tap_pos := Vector2.ZERO
var touch_used := false      # last input came from a touch screen
var tip_pos := Vector2(-1, -1)  # where a long-press tooltip is pinned
var pinch_dist := 0.0
var pinch_mid := Vector2.ZERO
var anim_time := 0.0
var sprite_filter: SpriteFilter
var folk_view: FolkView       # the town's people and its bunting and boards
const ATTACK_ANIM := 0.8   # seconds a hero's attack move takes at most, from the blow
var mouse_seen := false      # a real mouse has moved over the window (edge scrolling waits for it)
var shake := 0.0             # screen shake left, 0..1
var known_lairs := {}        # lair id -> true: lairs that were already there (auto-pause on new ones)

var bot: Bot = null          # --demo: let the scripted monarch play
var screenshot_path := ""    # --screenshot=path: save a frame and quit
var screenshot_timer := 2.0
var persist := false         # autosave and continue the campaign (the real game, not tests or demos)
var saved_day := 0
var act_saved := false       # the won act has been written to the autosave
var attract := false         # the title screen's backdrop: the bot plays, no HUD, no input, no saves

func _ready() -> void:
	Settings.apply_all()
	add_to_group("settings_listeners")
	touch_used = OS.has_feature("mobile")
	var seed := randi() % 100000
	var args := OS.get_cmdline_user_args()
	if GameLaunch.args_used and get_tree().current_scene == self:
		args = PackedStringArray()   # options were for the first scene; this one came from the menus
	if get_tree().current_scene == self:
		GameLaunch.args_used = true
	for a in args:
		if a.begins_with("--seed="):
			seed = int(a.substr(7))
	var launch := GameLaunch.take()
	if attract:
		args = PackedStringArray(["--demo", "--advance=150"])
	persist = not attract and get_tree().current_scene == self and (args.is_empty() or args.has("--continue") or not launch.is_empty())
	var resumed := false
	var load_slot := ""
	if launch.get("mode", "") == "load":
		load_slot = launch["slot"]
	elif launch.is_empty() and persist:
		load_slot = SaveGame.latest_slot()   # run straight into the game: carry on the latest campaign
	if launch.get("mode", "") == "world":
		world = launch["world"]   # the next act of the campaign, straight from the victory screen
		resumed = world != null
		if resumed and persist:
			SaveGame.save_slot(world, SaveGame.AUTO)
	elif load_slot != "":
		world = SaveGame.load_slot(load_slot)
		if world != null and world.act_won():
			# Saved on the victory screen of an act: march on to the next one.
			world = World.next_act(world)
			if persist:
				SaveGame.save_slot(world, SaveGame.AUTO)
		resumed = world != null and not world.game_over
		if not resumed and launch.get("mode", "") == "load":
			show_toast("That campaign couldn't be loaded, so here's a new one.")
	if not resumed:
		if int(launch.get("seed", -1)) >= 0:
			seed = int(launch["seed"])
		world = World.new()
		world.setup(seed)
		if persist:
			SaveGame.save_slot(world, SaveGame.AUTO)   # so Continue finds the new campaign
	saved_day = world.day_number()
	for a in args:
		if a == "--demo":
			bot = Bot.new(world)
		elif a == "--gothic":
			HeroModels.gothic = true   # the default; kept so old commands still work
		elif a == "--classic":
			HeroModels.gothic = false   # the earlier rounded, ink-outlined heroes
		elif a == "--ride-out":
			world.ride_out()
		elif a.begins_with("--advance="):
			var secs := float(a.substr(10))
			var t := 0.0
			while t < secs:
				if bot: bot.tick(World.STEP)
				world.tick(World.STEP)
				t += World.STEP
		elif a.begins_with("--screenshot="):
			screenshot_path = a.substr(13)

	terrain = Terrain3D.new()
	add_child(terrain)
	terrain.setup(world)
	_setup_lighting()
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.1
	camera.far = 400.0
	add_child(camera)
	cam_target = ground_pos(world.castle().pos)

	ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.5
	ring.mesh = torus
	ring.material_override = Models.mat(Color(1, 0.95, 0.4), true)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = false
	add_child(ring)
	ghost = MeshInstance3D.new()
	ghost.mesh = Models.box(1, 0.3, 1)
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.visible = false
	add_child(ghost)

	sprite_filter = SpriteFilter.new()
	add_child(sprite_filter)
	folk_view = FolkView.new(self)
	add_child(folk_view)
	var overlay_layer := CanvasLayer.new()
	overlay_layer.layer = 1
	add_child(overlay_layer)
	overlay = Overlay.new(self)
	overlay_layer.add_child(overlay)
	sfx = Sfx.new(self)
	add_child(sfx)
	ambience = Ambience.new(self)
	add_child(ambience)
	hud = Hud.new(self)
	add_child(hud)
	hud.build()
	if persist and not world.briefed and not world.game_over and world.day_number() <= 1:
		hud.story_panel.open()   # a new act: the Chronicler sets the scene
	if attract:
		hud.visible = false
		overlay_layer.visible = false
		set_process_input(false)
		set_process_unhandled_input(false)
		cam_size = 16.0

	if args.has("--follow") and not world.heroes().is_empty():
		var h: Hero = world.heroes()[0]
		selected_id = h.id
		focus(h.pos)
	if args.has("--ride-out") and world.monarch() != null:
		selected_id = world.monarch_id
		focus(world.monarch().pos)
	if resumed:
		var mon := world.monarch()
		focus(mon.pos if mon != null and not mon.inside else world.castle().pos)
		if launch.get("mode", "") == "world" or (world.day_number() <= 1 and world.act > 1 and not world.briefed):
			show_toast("Act %s: %s. The company makes camp in %s." % [StoryPanel.roman(world.act), world.act_data()["title"], world.act_data()["place"]])
		else:
			show_toast("Welcome back, Captain. Day %d of Act %s." % [world.day_number(), StoryPanel.roman(world.act)])
		saved_day = world.day_number()
	if args.has("--close"):
		cam_size = 9.0
	for l in world.lairs():
		known_lairs[l.id] = true
	_apply_quality()
	_update_camera(0.0)

func _setup_lighting() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.shadow_enabled = Settings.get_int("display/quality") > 0
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.9)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.adjustment_enabled = true
	# Jewel tones: punchy saturation and contrast, nothing muddy.
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.08
	env.adjustment_brightness = 0.98
	we.environment = env
	add_child(we)

# ---------------------------------------------------------------- helpers used by Hud / Overlay

func ground_pos(p: Vector2) -> Vector3:
	return Vector3(p.x, terrain.height_at(p), p.y)

func focus(p: Vector2) -> void:
	cam_target = ground_pos(p)

func set_mode(m: String) -> void:
	mode = m
	hud.show_mode_hint(m)

func set_speed(s: float) -> void:
	speed = s
	hud.set_speed_buttons(s)

func select_unit(id: int, center := false) -> void:
	selected_id = id
	selected_flag_id = 0
	var u := world.get_unit(id)
	if center and u != null:
		focus(u.pos)

func select_flag(id: int) -> void:
	selected_flag_id = id
	selected_id = 0
	var f: RewardFlag = world.flags.get(id)
	if f != null:
		focus(f.tile)

## Posts a bounty with its default reward and selects it. Returns false (with a toast) if it can't.
func post_flag(type: String, target: Unit, at: Vector2) -> bool:
	var reward: int = Defs.FLAG_TYPES[type]["default_reward"]
	var why := world.can_place_flag(type, target, at, reward)
	if why != "":
		show_toast(why)
		return false
	var f := world.place_flag(type, target, at, reward)
	selected_flag_id = f.id
	selected_id = 0
	set_mode("")
	return true

## Gives a Captain's order at a point, or on the hero under the cursor. Returns false (with a toast) if it can't.
func give_order(key: String, mp: Vector2, p: Vector2) -> bool:
	var target: Unit = _flag_target("rescue", mp) if Defs.ORDERS[key]["target"] == "hero" else null
	var why := Fort.can_order(world, key, p, target)
	if why != "":
		show_toast(why)
		return false
	Fort.give_order(world, key, p, target)
	show_toast("%s!" % Defs.ORDERS[key]["name"])
	set_mode("")
	return true

## A guild's power: at once if it needs no target, otherwise the next click on the map aims it.
func start_power(b: Building) -> void:
	var d := Powers.power_of(b)
	if d.is_empty():
		return
	if String(d["target"]) == "none":
		use_power(b.id, Vector2.ZERO, Vector2(-1, -1))
	else:
		set_mode("power:%d" % b.id)

func use_power(building_id: int, mp: Vector2, p: Vector2) -> bool:
	var b := world.get_unit(building_id) as Building
	var d := Powers.power_of(b)
	if d.is_empty():
		set_mode("")
		return false
	var target: Unit = null
	match String(d["target"]):
		"building": target = _flag_target("power_building", mp)
		"monster": target = _flag_target("power_monster", mp)
		"lair": target = _flag_target("power_lair", mp)
		"friend": target = _flag_target("power_friend", mp)
	var why := Powers.can_use(world, b, p, target)
	if why != "":
		show_toast(why)
		return false
	Powers.use(world, b, p, target)
	show_toast("%s!" % d["name"])
	set_mode("")
	return true

func show_toast(text: String) -> void:
	toast = text
	toast_timer = 2.5

func show_hero_alert(id: int, text: String) -> void:
	alert_hero_id = id
	alert_text = text
	alert_timer = 15.0

## Clicking the alert: select the hero and bring the camera to them.
func go_to_alert() -> void:
	if alert_hero_id != 0 and world.get_unit(alert_hero_id) != null:
		select_unit(alert_hero_id, true)
	alert_timer = 0.0

func is_visible_unit(u: Unit) -> bool:
	if u is Hero:
		return u.inside_id == 0
	if u is Monarch:
		return not u.inside
	if u is TaxCollector:
		return not u.inside
	if u is Monster or u is Lair or u is Treasure:
		return world.is_explored(Vector2i(u.pos))
	return true

# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	anim_time += delta
	accum += delta * speed * Settings.get_float("gameplay/pace")
	var steps := 0
	while accum >= World.STEP and steps < 60:
		if bot: bot.tick(World.STEP)
		world.tick(World.STEP)
		accum -= World.STEP
		steps += 1
	if steps >= 60:
		accum = 0.0
	fog_timer -= delta
	if fog_timer <= 0.0:
		fog_timer = 0.5
		terrain.refresh()
	toast_timer -= delta
	alert_timer -= delta
	if attract:
		cam_yaw_goal += delta * 2.5
	_autosave()
	_watch_new_lairs()
	_touch_hold(delta)
	_pan_keys(delta)
	_update_camera(delta)
	_update_daylight()
	ambience.update(delta)
	_sync_units(delta)
	_sync_flags()
	_sync_missions()
	_update_ring()
	_update_ghost()
	_update_hover()
	_spin(delta)
	hud.refresh()
	if screenshot_path != "":
		screenshot_timer -= delta
		if screenshot_timer <= 0.0:
			get_viewport().get_texture().get_image().save_png(screenshot_path)
			get_tree().quit()

## Saves to the autosave once a day, and clears it when the campaign ends, so Continue never
## offers a finished one. Slots the player saved by hand are left alone.
func _autosave() -> void:
	if not persist:
		return
	if world.act_won():
		# Between acts: keep the won act in the autosave, so Continue marches on to the next one.
		if not act_saved:
			act_saved = true
			SaveGame.save_slot(world, SaveGame.AUTO)
		return
	if world.game_over:
		var auto := SaveGame.slot_path(SaveGame.AUTO)
		if SaveGame.exists(auto):
			SaveGame.delete(auto)
		return
	var every := Settings.get_int("gameplay/autosave_days")
	if every > 0 and world.day_number() - saved_day >= every:
		saved_day = world.day_number()
		SaveGame.save_slot(world, SaveGame.AUTO)

## Writes the autosave now, if this is a real campaign still being fought (or between acts).
func autosave_now() -> void:
	if persist and world != null and (not world.game_over or world.act_won()):
		SaveGame.save_slot(world, SaveGame.AUTO)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and hud != null and not attract:
		# Android's back button opens the game menu, or closes whatever is open.
		if hud.help_panel.visible:
			hud.toggle_help()
		elif mode != "":
			set_mode("")
		else:
			hud.toggle_menu()
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		autosave_now()

## Saves this campaign into one of the player's slots.
func save_to(slot: String) -> bool:
	var ok := SaveGame.save_slot(world, slot)
	show_toast(("Saved to %s." % SaveGame.slot_name(slot)) if ok else "The campaign couldn't be saved.")
	return ok

## Leaves for the title screen, saving first.
func to_main_menu() -> void:
	autosave_now()
	persist = false
	GameLaunch.to_menu(get_tree())

## Saves, then closes the game.
func quit_game() -> void:
	autosave_now()
	persist = false
	get_tree().quit()

## Leaves a won act for the next one: a new map, with the veterans, the Captain and the war chest.
func march_on() -> void:
	if not world.act_won():
		return
	var nw := World.next_act(world)
	persist = false   # the next scene saves the new act itself
	GameLaunch.start_world(get_tree(), nw)

## Abandons this campaign and starts a fresh one.
func new_reign() -> void:
	persist = false   # don't let the closing scene save over the fresh start
	GameLaunch.new_campaign(get_tree())

## Loads a saved campaign in place of this one. Progress since the last save is left behind.
func load_from(slot: String) -> void:
	persist = false
	GameLaunch.load_campaign(get_tree(), slot)

func _cam_axes() -> Array:
	var yaw := deg_to_rad(cam_yaw)
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	return [right, fwd]

func _pan_keys(delta: float) -> void:
	if hud.menu_open():
		return
	var dir := Vector2.ZERO
	if Input.is_key_pressed(Hotkeys.key("pan_left")) or Input.is_key_pressed(KEY_LEFT): dir.x -= 1
	if Input.is_key_pressed(Hotkeys.key("pan_right")) or Input.is_key_pressed(KEY_RIGHT): dir.x += 1
	if Input.is_key_pressed(Hotkeys.key("pan_up")) or Input.is_key_pressed(KEY_UP): dir.y += 1
	if Input.is_key_pressed(Hotkeys.key("pan_down")) or Input.is_key_pressed(KEY_DOWN): dir.y -= 1
	var speed_mul := 1.0
	var edge := _edge_dir()
	if dir == Vector2.ZERO and edge != Vector2.ZERO:
		dir = edge
		speed_mul = Settings.edge_scroll_speed()
	if dir != Vector2.ZERO:
		var ax := _cam_axes()
		cam_target += (ax[0] * dir.x + ax[1] * dir.y) * cam_size * 1.2 * speed_mul * delta

## Which way the mouse pushes the map when it rests at the window's edge (Settings > Gameplay).
func _edge_dir() -> Vector2:
	if not mouse_seen or touch_used or dragging or Settings.edge_scroll_speed() <= 0.0:
		return Vector2.ZERO
	if not get_window().has_focus():
		return Vector2.ZERO
	var rect := get_viewport().get_visible_rect()
	var mp := get_viewport().get_mouse_position()
	if not rect.has_point(mp):
		return Vector2.ZERO
	var dir := Vector2.ZERO
	if mp.x <= rect.position.x + EDGE_MARGIN: dir.x -= 1
	if mp.x >= rect.end.x - EDGE_MARGIN: dir.x += 1
	if mp.y <= rect.position.y + EDGE_MARGIN: dir.y += 1
	if mp.y >= rect.end.y - EDGE_MARGIN: dir.y -= 1
	return dir

func _update_camera(delta: float) -> void:
	cam_yaw = lerpf(cam_yaw, cam_yaw_goal, minf(1.0, delta * 8.0)) if delta > 0.0 else cam_yaw_goal
	cam_target.x = clampf(cam_target.x, 0.0, World.W)
	cam_target.z = clampf(cam_target.z, 0.0, World.H)
	camera.size = cam_size
	camera.rotation_degrees = Vector3(PITCH, cam_yaw, 0)
	camera.position = cam_target + camera.transform.basis.z * 80.0
	if shake > 0.0:
		shake = maxf(0.0, shake - delta * 2.5)
		var amp := shake * shake * cam_size * 0.025
		camera.position += camera.transform.basis.x * randf_range(-amp, amp) + camera.transform.basis.y * randf_range(-amp, amp)

## A jolt of the camera for something heavy landing (off in Settings > Accessibility).
func add_shake(amount: float) -> void:
	if attract or not Settings.get_bool("accessibility/screen_shake"):
		return
	shake = clampf(maxf(shake, amount), 0.0, 1.0)

func _update_daylight() -> void:
	var t := world.time_of_day()
	dark = 0.0
	if t > 0.7:
		dark = clampf((t - 0.7) / 0.1, 0.0, 1.0)
	elif t < 0.12:
		dark = clampf(1.0 - (t - 0.02) / 0.1, 0.0, 1.0)
	sun.light_energy = lerpf(0.85, 0.4, dark)
	sun.light_color = Color(1.0, 0.95, 0.84).lerp(Color(0.62, 0.7, 1.0), dark)
	env.ambient_light_energy = lerpf(0.38, 0.24, dark)
	env.ambient_light_color = Color(0.75, 0.78, 0.9).lerp(Color(0.5, 0.55, 0.72), dark)

# ---------------------------------------------------------------- syncing 3D nodes with the World

## Waterwheels, floating mana crystals and anything else in the "spin" group.
func _spin(delta: float) -> void:
	for n in get_tree().get_nodes_in_group("spin"):
		var n3 := n as Node3D
		var axis: Vector3 = n3.get_meta("spin_axis", Vector3.UP)
		n3.rotate_object_local(axis, float(n3.get_meta("spin_speed", 1.0)) * delta)

## Spell and combat particles: a burst of glowing sparks, coloured by what caused it.
const BURST_COLORS := {"anima": Color("ff8a2a"), "light": Color("fff2a0"), "dark": Color("b45cff"), "staff": Color("7dffb0"),
	"crit": Color("ffd23f"), "heal": Color("7dffb0"), "level_up": Color("6fd3ff"), "promoted": Color("ffd23f"),
	"skill": Color("9ad0ff"), "order": Color("ffe08a")}

func burst_for(e: Dictionary, u: Unit) -> void:
	var kind: String = e["kind"]
	var col: Color
	var amount := 14
	if kind == "hit" or kind == "crit":
		var weapon: String = e.get("weapon", "")
		if kind == "crit":
			col = BURST_COLORS["crit"]
			amount = 26
		elif Defs.is_magic(weapon):
			col = BURST_COLORS[weapon]
			amount = 20
		else:
			return   # plain hits just get the damage number
	else:
		col = BURST_COLORS.get(kind, Color.WHITE)
		amount = 30 if kind in ["level_up", "promoted"] else 16
	burst(ground_pos(u.pos) + Vector3(0, 0.5, 0), col, amount)

func burst(at: Vector3, col: Color, amount := 18) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = _particles(amount)
	p.lifetime = 0.6
	p.explosiveness = 0.9
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -3.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var m := SphereMesh.new()
	m.radius = 0.035
	m.height = 0.07
	m.radial_segments = 6
	m.rings = 3
	m.material = Models.glow(col, 2.5)
	p.mesh = m
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)

## A key for how a unit should look; its model is rebuilt when this changes
## (heroes graduating or promoting, villages growing into towns).
func _look(u: Unit) -> String:
	if u is Hero:
		var h: Hero = u
		return "%s-%s-%s-%s" % [h.type_id, h.promoted, str(h.gear_slots), h.weapon_item]
	if u is Building and u.type_id == "village":
		return World.settlement_tier(u)
	if u is Treasure:
		return "opened" if u.opened else "shut"
	return ""

func _make_node(u: Unit) -> Node3D:
	var n := _make_model(u)
	# Ink outlines: thin on people and monsters, a little heavier on buildings.
	# Gothic heroes are shaded and textured instead; a line round every rivet muddies them.
	if not (HeroModels.gothic and (u is Hero or u is Monarch or u is Monster)):
		Models.outline(n, 0.026 if (u is Building or u is Lair) else (0.008 if (u is Hero or u is Monarch) else 0.016))
	return n

func _make_model(u: Unit) -> Node3D:
	if u is Hero:
		var hh: Hero = u
		return Models.hero(hh.type_id, hh.promoted, hh.gear_slots, hh.weapon_item, hh.id)
	if u is Monarch:
		return Models.hero("monarch")
	if u is Monster:
		var mm := Models.monster(u.type_id)
		if u.marked():
			Models.elite_mark(mm)
		return mm
	if u is Treasure:
		return Models.treasure(u.type_id, u.level, u.opened)
	if u is Building:
		return Models.building(u.type_id, u.size, World.settlement_tier(u) if u.type_id == "village" else "")
	if u is Lair:
		return Models.lair(u.type_id)
	if u is Caravan:
		return Models.caravan()
	if u is TaxCollector:
		return Models.collector()
	return Node3D.new()

func _sync_units(delta: float) -> void:
	for id in unit_nodes.keys():
		var gone: Unit = world.units.get(id)
		if gone == null or not gone.alive:
			unit_nodes[id].queue_free()
			unit_nodes.erase(id)
	for u in world.units.values():
		if not u.alive:
			continue
		var n: Node3D = unit_nodes.get(u.id)
		# Rebuild a hero's model when they graduate or promote.
		if n != null and n.get_meta("look", "") != _look(u):
			n.queue_free()
			unit_nodes.erase(u.id)
			n = null
		if n == null:
			n = _make_node(u)
			n.set_meta("look", _look(u))
			if not (u is Building or u is Lair):
				n.scale = Vector3.ONE * (1.35 * (1.4 if u is Monster and u.marked() else 1.0))
				if u is Hero and (u as Hero).promoted:
					n.scale *= PROMOTED_SCALE   # a promoted hero stands a little taller
			add_child(n)
			n.position = ground_pos(u.pos)
			if u is Building or u is Lair:
				n.position.y = _footprint_height(u.pos, u.radius)
			unit_nodes[u.id] = n
		n.visible = is_visible_unit(u)
		if u is Building:
			n.scale = Vector3(1, lerpf(0.15, 1.0, u.build_progress), 1)
			continue
		if u is Lair or u is Treasure:
			continue
		var target := ground_pos(u.pos)
		var moved := Vector2(target.x - n.position.x, target.z - n.position.z)
		var moving := moved.length() > 0.002
		if moving:
			var face := atan2(moved.x, moved.y)
			n.rotation.y = lerp_angle(n.rotation.y, face, minf(1.0, delta * 12.0))
		if n.has_meta("rig") or n.has_meta("beast"):
			# Heroes, the monarch and the monsters are jointed: walk, idle and strike.
			var swing := -1.0
			var span := minf(ATTACK_ANIM, u.cooldown * 0.9)
			if not moving and u.cooldown > 0.0 and u.cd_timer > u.cooldown - span:
				swing = clampf((u.cd_timer - (u.cooldown - span)) / span, 0.0, 1.0)
				swing = 1.0 - swing   # cd_timer counts down from the moment of the attack
			if n.has_meta("rig"):
				target.y += HeroRig.animate(n, moving, swing, anim_time, float(u.id) * 0.37)
				if u is Hero:
					target.y += _mood_pose(n, u as Hero, moving, swing, delta)
			else:
				target.y += GothicFoes.animate(n, moving, swing, anim_time, float(u.id) * 0.37)
		elif moving:
			target.y += absf(sin(anim_time * 14.0 + u.id)) * 0.05
		elif u.cd_timer > u.cooldown - 0.25:
			target += n.transform.basis.z * 0.08   # a quick lunge when attacking
		n.position = target

## How a hero's spirits show: the gloomy slump forward and sink a little, the elated stand tall
## and bounce on the spot when they are not walking or fighting. Returns how far to lift the model.
func _mood_pose(n: Node3D, h: Hero, moving: bool, swing: float, delta: float) -> float:
	var mood := h.mood()
	var lean := 0.0
	var lift := 0.0
	if mood == "gloomy":
		lean = deg_to_rad(16.0 if not moving else 9.0)
		lift = -0.03
	elif mood == "elated" and not moving and swing < 0.0 and h.inside_id == 0 and world.time - h.last_hit_time > 3.0:
		lift = absf(sin(anim_time * 5.0 + float(h.id) * 0.9)) * 0.09
	n.rotation.x = lerpf(n.rotation.x, lean, minf(1.0, delta * 4.0))
	return lift

func _footprint_height(p: Vector2, r: float) -> float:
	var h := -INF
	for o in [Vector2(-r, -r), Vector2(r, -r), Vector2(-r, r), Vector2(r, r), Vector2.ZERO]:
		h = maxf(h, terrain.height_at(p + o * 0.8))
	return maxf(h, 0.0)

func _sync_flags() -> void:
	for id in flag_nodes.keys():
		var old: RewardFlag = world.flags.get(id)
		if old == null or not old.active:
			flag_nodes[id].queue_free()
			flag_nodes.erase(id)
	for f in world.active_flags():
		var n: Node3D = flag_nodes.get(f.id)
		if n == null:
			n = Models.flag(Settings.flag_color(f.type))
			add_child(n)
			flag_nodes[f.id] = n
		n.position = ground_pos(f.tile + Vector2(0.45, -0.45))
		n.rotation.y = sin(anim_time * 2.0 + f.id) * 0.2

## A notice post stands wherever an open side mission is: at the spot to find, or beside its
## lair or village. Named monsters wear their own mark instead.
func _sync_missions() -> void:
	var open := {}
	for m: Dictionary in Missions.active(world):
		var p: Vector2 = m["pos"]
		if p.x < 0.0 or Defs.side_mission(String(m["key"]))["kind"] == "slay":
			continue
		open[m["key"]] = true
		var n: Node3D = mission_nodes.get(m["key"])
		if n == null:
			n = Models.mission_marker()
			Models.outline(n, 0.016)
			add_child(n)
			mission_nodes[m["key"]] = n
		var beside := int(m["target_id"]) != 0 or int(m["village_id"]) != 0
		n.position = ground_pos(p + (Vector2(1.6, 1.6) if beside else Vector2.ZERO))
		n.rotation.y = 0.6 + sin(anim_time * 1.5) * 0.15
	for key in mission_nodes.keys():
		if not open.has(key):
			mission_nodes[key].queue_free()
			mission_nodes.erase(key)

## Opens a side mission's letter and looks at where it is.
func open_mission(key: String) -> void:
	var m := Missions.find(world, key)
	if m.is_empty():
		return
	var p: Vector2 = m["pos"]
	if p.x >= 0.0:
		focus(p)
	hud.story_panel.open_mission(m)

func _update_ring() -> void:
	var u := world.get_unit(selected_id)
	if u != null and u.alive and is_visible_unit(u):
		ring.visible = true
		ring.position = ground_pos(u.pos) + Vector3(0, 0.04, 0)
		var s := maxf(u.radius * 2.2, 0.7)
		ring.scale = Vector3(s, 1, s)
		return
	var f: RewardFlag = world.flags.get(selected_flag_id)
	ring.visible = f != null and f.active
	if ring.visible:
		ring.position = ground_pos(f.tile + Vector2(0.45, -0.45)) + Vector3(0, 0.04, 0)
		ring.scale = Vector3(0.6, 1, 0.6)

func _update_ghost() -> void:
	if not mode.begins_with("build:"):
		ghost.visible = false
		return
	var type := mode.substr(6)
	var size: int = Defs.BUILDINGS[type]["size"]
	var p := _mouse_ground()
	var tile := Vector2i(p.floor()) - Vector2i(size / 2, size / 2)
	var ok := world.can_place_building(type, tile) == ""
	ghost.visible = true
	var centre := Vector2(tile) + Vector2(size, size) / 2.0
	ghost.position = ground_pos(centre) + Vector3(0, 0.15, 0)
	ghost.scale = Vector3(size, 1, size)
	ghost.material_override = Models.mat(Color(0.3, 1, 0.3, 0.45) if ok else Color(1, 0.3, 0.3, 0.45), true)

# ---------------------------------------------------------------- input

## Where the mouse ray meets the ground, marching along the ray over the height map.
func _mouse_ground(mp := Vector2(-1, -1)) -> Vector2:
	if mp.x < 0.0:
		mp = get_viewport().get_mouse_position()
	var origin := camera.project_ray_origin(mp)
	var dir := camera.project_ray_normal(mp)
	var t := (origin.y - 3.0) / -dir.y if dir.y < 0.0 else 0.0
	var last := origin + dir * t
	for i in 200:
		var p := origin + dir * t
		if p.y <= terrain.height_at(Vector2(p.x, p.z)):
			return Vector2(p.x, p.z)
		last = p
		t += 0.05
	return Vector2(last.x, last.z)

## Picks what's under the cursor in screen space, so tall models are easy to click.
## Small things (heroes, monsters, flags) win over the building they stand in front of.
func _pick(mp: Vector2) -> Array:
	var best: Array = []
	var best_d := 26.0
	for f in world.active_flags():
		var d := camera.unproject_position(ground_pos(f.tile + Vector2(0.45, -0.45)) + Vector3(0, 0.9, 0)).distance_to(mp)
		if d < best_d:
			best_d = d
			best = ["flag", f.id]
	for u in world.units.values():
		if not u.alive or not is_visible_unit(u) or u is Building or u is Lair:
			continue
		var d := camera.unproject_position(ground_pos(u.pos) + Vector3(0, 0.4, 0)).distance_to(mp)
		if d < best_d:
			best_d = d
			best = ["unit", u.id]
	if not best.is_empty():
		return best
	var px_per_unit := get_viewport().get_visible_rect().size.y / cam_size
	var best_b := INF
	for u in world.units.values():
		if not u.alive or not is_visible_unit(u) or not (u is Building or u is Lair):
			continue
		var d := camera.unproject_position(ground_pos(u.pos) + Vector3(0, 0.5, 0)).distance_to(mp)
		if d < u.radius * px_per_unit * 1.1 and d < best_b:
			best_b = d
			best = ["unit", u.id]
	return best

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_touch(event)
		return
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return  # the mouse that Godot fakes from touches: the touch handlers already dealt with it
	if event is InputEventMouseMotion:
		mouse_seen = true
	if event is InputEventMouseMotion and touch_used:
		touch_used = false
		hud.show_mode_hint(mode)
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			cam_size = clampf(cam_size / 1.12, 6.0, 40.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			cam_size = clampf(cam_size * 1.12, 6.0, 40.0)
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if mode != "":
				set_mode("")
			else:
				dragging = true
				right_press = mb.position
		elif mb.button_index == MOUSE_BUTTON_RIGHT and not mb.pressed:
			dragging = false
			if right_press.x >= 0.0 and mb.position.distance_to(right_press) < 6.0 and _monarch_selected():
				order_monarch(mb.position)
			right_press = Vector2(-1, -1)
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and mb.double_click and mode == "":
			_double_click(mb.position)
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_click(mb.position)
	elif event is InputEventMouseMotion and dragging:
		_pan_screen((event as InputEventMouseMotion).relative)

## Moves the camera so the ground follows a drag of `rel` pixels.
func _pan_screen(rel: Vector2) -> void:
	var ax := _cam_axes()
	var scale := cam_size / get_viewport().get_visible_rect().size.y
	cam_target -= ax[0] * rel.x * scale
	cam_target += ax[1] * rel.y * scale / sin(deg_to_rad(-PITCH))

# ---------------------------------------------------------------- touch

func _touch(event: InputEvent) -> void:
	if not touch_used:
		touch_used = true
		hud.show_mode_hint(mode)
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			touches[st.index] = st.position
			if touches.size() == 1:
				touch_start = st.position
				touch_time = 0.0
				touch_moved = false
				touch_multi = false
				touch_long = false
				tip_pos = Vector2(-1, -1)
			else:
				touch_multi = true
				_pinch_reset()
		else:
			touches.erase(st.index)
			_pinch_reset()
			if touches.is_empty() and not (touch_multi or touch_moved or touch_long):
				_tap(st.position)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		touches[sd.index] = sd.position
		if touches.size() >= 2:
			_pinch_update()
		elif not touch_multi and not touch_long:
			if not touch_moved and sd.position.distance_to(touch_start) > TAP_SLOP:
				touch_moved = true
			if touch_moved:
				_pan_screen(sd.relative * Settings.get_float("controls/touch_pan"))

## A quick tap selects or places; two quick taps in the same spot post a bounty, like a double-click.
func _tap(p: Vector2) -> void:
	if mode == "" and anim_time - last_tap_time < DOUBLE_TAP and p.distance_to(last_tap_pos) < 40.0:
		last_tap_time = -10.0
		_double_click(p)
		return
	last_tap_time = anim_time
	last_tap_pos = p
	# With Your Majesty selected, tapping the ground or a monster gives an order.
	if mode == "" and _monarch_selected():
		var hit := _pick(p)
		var u: Unit = world.get_unit(hit[1]) if hit.size() == 2 and hit[0] == "unit" else null
		if u == null or u is Monster or u is Lair:
			order_monarch(p)
			return
	_click(p)

func _monarch_selected() -> bool:
	var m := world.monarch()
	return m != null and not m.inside and selected_id == m.id

## Orders Your Majesty to attack what's under the point, or walk there.
func order_monarch(mp: Vector2) -> void:
	var hit := _pick(mp)
	if hit.size() == 2 and hit[0] == "unit":
		var u := world.get_unit(hit[1])
		if u is Monster or u is Lair:
			world.order_monarch_attack(u)
			show_toast("The Captain draws steel.")
			return
	world.order_monarch_move(_mouse_ground(mp))

## M: ride out, select Your Majesty, or (if already selected) ride home.
func monarch_key() -> void:
	var m := world.monarch()
	if m == null:
		return
	if m.inside:
		var why := world.ride_out()
		if why != "":
			show_toast(why)
			return
		select_unit(m.id, true)
		show_toast("The Captain rides out. %s to give orders." % ("Tap the map" if touch_used else "Right-click"))
	elif selected_id == m.id:
		world.recall_monarch()
		show_toast("The Captain rides home.")
	else:
		select_unit(m.id, true)

## Holding one finger still shows the tooltip for what's under it, or cancels placing.
func _touch_hold(delta: float) -> void:
	if touches.size() != 1 or touch_moved or touch_multi or touch_long:
		return
	touch_time += delta
	if touch_time < LONG_PRESS:
		return
	touch_long = true
	if mode != "":
		set_mode("")
		show_toast("Cancelled.")
	else:
		tip_pos = touch_start

func _two_fingers() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for k in touches:
		var p: Vector2 = touches[k]
		out.append(p)
		if out.size() == 2:
			break
	return out

func _pinch_reset() -> void:
	if touches.size() < 2:
		return
	var f := _two_fingers()
	pinch_dist = f[0].distance_to(f[1])
	pinch_mid = (f[0] + f[1]) / 2.0

func _pinch_update() -> void:
	var f := _two_fingers()
	var d := f[0].distance_to(f[1])
	var mid := (f[0] + f[1]) / 2.0
	if pinch_dist > 1.0 and d > 1.0:
		cam_size = clampf(cam_size * pow(pinch_dist / d, Settings.get_float("controls/touch_zoom")), 6.0, 40.0)
	_pan_screen((mid - pinch_mid) * Settings.get_float("controls/touch_pan"))
	pinch_dist = d
	pinch_mid = mid

## Where world tooltips point: the mouse, or on a touch screen the last long-press.
func hover_point() -> Vector2:
	if touch_used:
		return tip_pos
	return get_viewport().get_mouse_position()

## Keyboard shortcuts run before the interface sees the key, so a focused button
## never swallows Space or Tab. See hotkeys.gd for the full list.
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.keycode
	var shift: bool = event.shift_pressed
	var handled := true
	if hud.menu_open():
		# The game menu takes the keyboard while it's up; only Esc (close) gets through.
		if k == KEY_ESCAPE or (k == Hotkeys.key("codex") and hud.codex.visible) or (k == Hotkeys.key("inventory") and hud.inventory.visible):
			hud.toggle_menu()
			get_viewport().set_input_as_handled()
		elif k == Hotkeys.key("next_hero") and hud.inventory.visible:
			hud.inventory.turn(-1 if shift else 1)
			get_viewport().set_input_as_handled()
		return
	if k == KEY_ESCAPE:
		if hud.big_map != null and hud.big_map.visible:
			hud.toggle_big_map()
		elif hud.help_panel.visible:
			hud.toggle_help()
		elif mode != "":
			set_mode("")
		elif selected_id != 0 or selected_flag_id != 0:
			selected_id = 0
			selected_flag_id = 0
		else:
			hud.toggle_menu()
	else:
		var action := Hotkeys.action_for(k)
		if action == "" and k == KEY_BACKSPACE:
			action = "withdraw"
		handled = _hotkey(action, shift)
	if handled:
		get_viewport().set_input_as_handled()

## Runs a bound action (see hotkeys.gd). False when the key isn't bound to one.
func _hotkey(action: String, shift: bool) -> bool:
	if action.begins_with("build:"):
		set_mode(action)
		hud.show_tab("build")
		return true
	if action.begins_with("flag:"):
		var type := action.substr(5)
		hud.show_tab("bounties")
		# With something suitable selected, post straight onto it.
		var sel := world.get_unit(selected_id)
		if sel != null and sel.alive and type in ["attack", "defend", "escort", "rescue"] and world.can_place_flag(type, sel, sel.pos, 0) == "":
			post_flag(type, sel, sel.pos)
		else:
			set_mode(action)
		return true
	match action:
		"help":
			hud.toggle_help()
		"map":
			hud.toggle_big_map()
		"codex":
			var sel := world.get_unit(selected_id)
			hud.codex.open(CodexPanel.key_for(sel) if sel != null and sel.alive else "")
		"inventory":
			# The selected hero's pack, or the first hero's if nobody is selected.
			var who := world.get_unit(selected_id) as Hero
			if who == null or not who.alive:
				_cycle_hero(1)
				who = world.get_unit(selected_id) as Hero
			if who == null or not hud.inventory.open(who):
				show_toast("No hero to look at yet.")
		"pause":
			set_speed(0.0 if speed > 0.0 else 1.0)
		"faster", "slower":
			var i := Hotkeys.SPEEDS.find(speed)
			i = clampi(i + (1 if action == "faster" else -1), 1, Hotkeys.SPEEDS.size() - 1)
			set_speed(Hotkeys.SPEEDS[i])
		"rotate_left":
			cam_yaw_goal -= 90.0
		"rotate_right":
			cam_yaw_goal += 90.0
		"castle":
			focus(world.castle().pos)
		"monarch":
			monarch_key()
		"next_hero":
			_cycle_hero(-1 if shift else 1)
		"recruit":
			if not hud.press_action("recruit"):
				show_toast("Select a finished guild to recruit from.")
		"raise":
			if not hud.press_action("raise200" if shift else "raise50"):
				show_toast("Select a bounty to raise it.")
		"withdraw":
			hud.press_action("withdraw")
		_:
			return false   # unbound, or a camera pan key (held, see _pan_keys)
	return true

# ---------------------------------------------------------------- settings

## Settings changed while the game is up (see settings.gd).
func settings_changed(k: String) -> void:
	if k == "display/quality":
		_apply_quality()
	elif k == "display/sprite_filter":
		sprite_filter.apply()
	elif k == "accessibility/colorblind":
		for id in flag_nodes.keys():
			flag_nodes[id].queue_free()
		flag_nodes.clear()   # rebuilt in the new colours next frame
	if hud != null:
		hud.settings_changed(k)

## Low drops shadows and draws the 3D view at three-quarter size; High smooths edges.
func _apply_quality() -> void:
	var q := Settings.get_int("display/quality")
	if sun != null:
		sun.shadow_enabled = q > 0
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X if q >= 2 else Viewport.MSAA_DISABLED
	vp.scaling_3d_scale = 0.75 if q == 0 else 1.0

## How many sparks a burst gets at this quality.
func _particles(n: int) -> int:
	return maxi(4, n / 2) if Settings.get_int("display/quality") == 0 else n

## Auto-pause (Settings > Gameplay) when a new lair turns up where the company can see it.
func _watch_new_lairs() -> void:
	for l in world.lairs():
		if known_lairs.has(l.id) or not world.is_explored(Vector2i(l.pos)):
			continue
		known_lairs[l.id] = true
		if Settings.get_bool("gameplay/pause_new_lair"):
			auto_pause("A new lair: the %s." % l.display_name)

## Stops the clock for something the player asked to be woken for.
func auto_pause(why: String) -> void:
	if attract or bot != null or speed == 0.0 or hud.menu_open():
		return
	set_speed(0.0)
	show_toast("Paused. %s" % why)

func _cycle_hero(step: int) -> void:
	var hs := world.heroes()
	if hs.is_empty():
		return
	var i := -1
	for j in hs.size():
		if hs[j].id == selected_id:
			i = j
	i = posmod(i + step, hs.size()) if i >= 0 else 0
	select_unit(hs[i].id, true)

## Double-click shortcuts: unexplored land -> Explore, monster or lair -> Attack,
## your own building, hero, caravan or tax collector -> Defend.
func _double_click(mp: Vector2) -> void:
	if world.game_over:
		return
	var hit := _pick(mp)
	if not hit.is_empty() and hit[0] == "unit":
		var u := world.get_unit(hit[1])
		if u is Monster or u is Lair:
			post_flag("attack", u, u.pos)
		elif u is Building or u is Hero or u is Caravan or u is TaxCollector:
			post_flag("defend", u, u.pos)
		return
	if not hit.is_empty():
		return  # double-clicked a flag: nothing to do
	post_flag("explore", null, _mouse_ground(mp))

func _update_hover() -> void:
	hover_id = 0
	hover_flag_id = 0
	if dragging or get_viewport().gui_get_hovered_control() != null:
		return
	var hp := hover_point()
	if hp.x < 0.0:
		return
	var hit := _pick(hp)
	if hit.is_empty():
		return
	if hit[0] == "flag":
		hover_flag_id = hit[1]
	else:
		hover_id = hit[1]

func _click(mp: Vector2) -> void:
	if world.game_over:
		return
	var p := _mouse_ground(mp)
	if mode.begins_with("build:"):
		var type := mode.substr(6)
		var size: int = Defs.BUILDINGS[type]["size"]
		var tile := Vector2i(p.floor()) - Vector2i(size / 2, size / 2)
		var why := world.can_place_building(type, tile)
		if why != "":
			show_toast(why)
			return
		world.place_building(type, tile)
		if not Input.is_key_pressed(KEY_SHIFT):
			set_mode("")
		return
	if mode.begins_with("flag:"):
		var type := mode.substr(5)
		post_flag(type, _flag_target(type, mp), p)
		return
	if mode.begins_with("order:"):
		give_order(mode.substr(6), mp, p)
		return
	if mode.begins_with("power:"):
		use_power(int(mode.substr(6)), mp, p)
		return
	var hit := _pick(mp)
	selected_flag_id = 0
	selected_id = 0
	if hit.is_empty():
		return
	if hit[0] == "flag":
		selected_flag_id = hit[1]
	else:
		selected_id = hit[1]

func _flag_target(type: String, mp: Vector2) -> Unit:
	if type == "explore" or type == "keepout":
		return null
	var best: Unit = null
	var best_d := 60.0
	for u in world.units.values():
		if not u.alive or not is_visible_unit(u):
			continue
		var ok := false
		match type:
			"attack": ok = u is Monster or u is Lair
			"defend": ok = u is Building or u is Hero or u is Caravan or u is TaxCollector
			"escort": ok = u is Building and u.type_id == "village"
			"rescue": ok = u is Hero
			"power_building": ok = u is Building
			"power_monster": ok = u is Monster
			"power_lair": ok = u is Lair
			"power_friend": ok = u is Building or u is Hero
		if ok:
			var d := camera.unproject_position(ground_pos(u.pos) + Vector3(0, 0.4, 0)).distance_to(mp)
			if d < best_d:
				best_d = d
				best = u
	return best
