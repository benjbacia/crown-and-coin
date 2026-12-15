class_name Hud
extends CanvasLayer
## The on-screen interface: treasury bar, build and flag buttons, selection panel,
## hero roster and the Chronicle. Reads the game's World; changes it only through
## the same public calls a player would make.

var game  # main.gd
var world: World:
	get: return game.world
var top_label: Label
var tax_slider: HSlider
var tax_label: Label
var info: RichTextLabel
var action_box: HBoxContainer
var roster_box: VBoxContainer
var log_label: RichTextLabel
var hint_label: Label
var speed_buttons := {}
var game_over_label: Label

func _init(p_game) -> void:
	game = p_game
	layer = 2

func show_mode_hint(m: String) -> void:
	if m == "":
		hint_label.text = "Click to select. Right-drag or WASD to pan, wheel to zoom, Q/E to rotate, Space to pause."
	elif m.begins_with("build:"):
		hint_label.text = "Place the %s near the castle. Right-click to cancel, hold Shift to place several." % Defs.BUILDINGS[m.substr(6)]["name"]
	else:
		var tips := {"attack": "Click a monster or lair.", "explore": "Click somewhere in the fog.", "defend": "Click one of your buildings.", "escort": "Click a village. A caravan will leave the castle for it."}
		hint_label.text = "%s flag: %s Right-click to cancel." % [Defs.FLAG_TYPES[m.substr(5)]["name"], tips[m.substr(5)]]

func set_speed_buttons(s: float) -> void:
	for k in speed_buttons:
		speed_buttons[k].button_pressed = is_equal_approx(k, s)

func build() -> void:
	var theme := Theme.new()
	theme.default_font_size = 14
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.11, 0.1, 0.09, 0.92)
	panel_style.border_color = Color(0.55, 0.45, 0.3)
	panel_style.set_border_width_all(1)
	panel_style.set_content_margin_all(6)
	theme.set_stylebox("panel", "PanelContainer", panel_style)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme
	add_child(root)

	# Top bar
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	root.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 16)
	top.add_child(top_row)
	top_label = Label.new()
	top_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(top_label)
	tax_label = Label.new()
	top_row.add_child(tax_label)
	tax_slider = HSlider.new()
	tax_slider.min_value = 0
	tax_slider.max_value = 50
	tax_slider.step = 5
	tax_slider.value = world.tax_rate * 100
	tax_slider.custom_minimum_size = Vector2(140, 0)
	tax_slider.value_changed.connect(func(v): world.tax_rate = v / 100.0)
	top_row.add_child(tax_slider)
	for s in [0.0, 1.0, 2.0, 4.0]:
		var b := Button.new()
		b.text = "Pause" if s == 0.0 else "%dx" % int(s)
		b.toggle_mode = true
		b.button_pressed = s == 1.0
		b.pressed.connect(game.set_speed.bind(s))
		top_row.add_child(b)
		speed_buttons[s] = b

	# Bottom bar: build + flags
	var bottom := PanelContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(bottom)
	var bcol := VBoxContainer.new()
	bottom.add_child(bcol)
	hint_label = Label.new()
	hint_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.7))
	bcol.add_child(hint_label)
	var brow := HBoxContainer.new()
	bcol.add_child(brow)
	for t in Defs.BUILD_ORDER:
		var b := Button.new()
		b.text = "%s %dg" % [Defs.BUILDINGS[t]["name"], Defs.BUILDINGS[t]["cost"]]
		b.pressed.connect(game.set_mode.bind("build:" + t))
		brow.add_child(b)
	brow.add_child(VSeparator.new())
	var flag_colors := {"attack": Color("fc8181"), "explore": Color("90cdf4"), "defend": Color("9ae6b4"), "escort": Color("f6e05e")}
	for t in ["attack", "explore", "defend", "escort"]:
		var b := Button.new()
		b.text = "%s flag" % Defs.FLAG_TYPES[t]["name"]
		b.add_theme_color_override("font_color", flag_colors[t])
		b.pressed.connect(game.set_mode.bind("flag:" + t))
		brow.add_child(b)

	# Right panel: selection + roster
	var right := PanelContainer.new()
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.anchor_top = 0.0
	right.anchor_bottom = 1.0
	right.offset_left = -340
	right.offset_top = 44
	right.offset_bottom = -76
	root.add_child(right)
	var rcol := VBoxContainer.new()
	right.add_child(rcol)
	info = RichTextLabel.new()
	info.bbcode_enabled = true
	info.fit_content = true
	info.scroll_active = false
	info.custom_minimum_size = Vector2(320, 0)
	rcol.add_child(info)
	action_box = HBoxContainer.new()
	rcol.add_child(action_box)
	rcol.add_child(HSeparator.new())
	var roster_title := Label.new()
	roster_title.text = "Heroes"
	rcol.add_child(roster_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rcol.add_child(scroll)
	roster_box = VBoxContainer.new()
	roster_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(roster_box)

	# Chronicle, bottom-left
	var logp := PanelContainer.new()
	logp.anchor_top = 1.0
	logp.anchor_bottom = 1.0
	logp.offset_top = -250
	logp.offset_bottom = -80
	logp.offset_left = 6
	logp.offset_right = 560
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.06, 0.75)
	sb.set_content_margin_all(6)
	logp.add_theme_stylebox_override("panel", sb)
	logp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logp)
	log_label = RichTextLabel.new()
	log_label.bbcode_enabled = true
	log_label.scroll_following = true
	log_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	log_label.add_theme_font_size_override("normal_font_size", 13)
	logp.add_child(log_label)

	game_over_label = Label.new()
	game_over_label.set_anchors_preset(Control.PRESET_CENTER)
	game_over_label.add_theme_font_size_override("font_size", 32)
	game_over_label.visible = false
	root.add_child(game_over_label)
	show_mode_hint("")

var _roster_sig := ""
var _actions_sig := ""
var _log_count := -1

func refresh() -> void:
	var tod := world.time_of_day()
	var clock := "Night" if world.is_night() else ("Morning" if tod < 0.35 else ("Afternoon" if tod < 0.6 else "Evening"))
	top_label.text = "  Gold: %d     Day %d (%s)     Heroes: %d     Bounties: %d" % [
		world.gold, world.day_number(), clock, world.heroes().size(), world.active_flags().size()]
	tax_label.text = "Tax %d%%" % int(world.tax_rate * 100)
	if game.toast_timer > 0.0:
		hint_label.text = game.toast
	elif hint_label.text == game.toast:
		show_mode_hint(game.mode)

	if world.log_entries.size() != _log_count:
		_log_count = world.log_entries.size()
		var lines: Array[String] = []
		for e in world.log_entries.slice(maxi(0, _log_count - 30)):
			lines.append("[color=#c9a96e]Day %d.[/color] %s" % [e["day"], e["text"]])
		log_label.text = "\n".join(lines)

	info.text = _selection_text()
	_update_actions()
	_update_roster()
	if world.game_over and not game_over_label.visible:
		game_over_label.visible = true
		game_over_label.text = "The castle has fallen on day %d." % world.day_number()

func _selection_text() -> String:
	var f: RewardFlag = world.flags.get(game.selected_flag_id)
	if f != null and f.active:
		var who: Array[String] = []
		for id in f.assigned:
			var h = world.get_unit(id)
			if h: who.append(h.display_name)
		var t := "[b]%s[/b]\nReward: [color=#f6e05e]%d gold[/color]\n" % [f.label(world), f.reward]
		if f.type == "defend":
			t += "Ends on day %.1f\n" % f.expires_day
		t += "Taken by: %s" % (", ".join(who) if who.size() > 0 else "[i]nobody yet[/i]")
		return t
	var u := world.get_unit(game.selected_id)
	if u == null or not u.alive:
		return "[b]Nothing selected[/b]\nYou can't command heroes. Post bounties and they'll decide whether you're worth their time."
	if u is Hero:
		var h: Hero = u
		var traits: Array[String] = []
		for tr in h.traits:
			traits.append(Defs.TRAITS[tr]["name"])
		var friends: Array[String] = []
		for oid in h.relations:
			var o = world.get_unit(oid)
			if o == null or not o.alive: continue
			var rel: float = h.relations[oid]
			if rel >= 40: friends.append("[color=#9ae6b4]%s (friend)[/color]" % o.display_name)
			elif rel <= -30: friends.append("[color=#fc8181]%s (rival)[/color]" % o.display_name)
		var t := "[b]%s[/b]\nLevel %d %s (%s)   XP %d/%d\n" % [h.full_name(), h.level, h.class_title(), h.weapon, h.xp, Defs.xp_for_level(h.level)]
		t += "HP %d/%d   Atk %.0f   Def %.0f\n" % [h.hp, h.max_hp, h.atk, h.def]
		t += "Hit %d   Dodge %d   Crit %d\n" % [h.acc, h.dodge, h.crit]
		t += "Gold %d   Potions %d   Gear +%d\n" % [h.gold, h.potions, h.gear]
		t += "Traits: %s\n" % ", ".join(traits)
		t += "Fatigue %d   Morale %d   Loyalty %d\n" % [h.fatigue, h.morale, h.loyalty]
		t += "Kills %d   Bounties won %d\n" % [h.kills, h.bounties_won]
		if friends.size() > 0:
			t += "%s\n" % ", ".join(friends)
		t += "\n[i]%s[/i]" % h.thought
		return t
	if u is Monster:
		return "[b]%s[/b] (level %d, %s)\nHP %d/%d   Atk %.0f\n%s" % [u.display_name, u.level, u.weapon, u.hp, u.max_hp, u.atk, "Raiding!" if u.raiding else ""]
	if u is Lair:
		return "[b]%s[/b], level %d\nHP %d/%d\nMonsters: %d/%d\nGrows stronger every %d days it is left alone." % [
			u.display_name, u.level, u.hp, u.max_hp, u.spawned.size(), u.max_monsters(), int(Defs.LAIR_GROWTH_DAYS)]
	if u is Caravan:
		return "[b]Caravan[/b]\nHP %d/%d\nWaiting for an escort, or rolling on regardless." % [u.hp, u.max_hp]
	if u is Building:
		var b: Building = u
		var t := "[b]%s[/b]\nHP %d/%d\n" % [b.display_name, b.hp, b.max_hp]
		if not b.built:
			t += "Under construction: %d%%\n" % int(b.build_progress * 100)
		if b.type_id == "village":
			t += "Prosperity %.1f. Pays tax daily.\n" % b.prosperity
		if b.is_guild():
			var cls: Dictionary = Defs.HERO_CLASSES[b.def_data()["recruits"]]
			var living := b.recruits.filter(func(id): return world.units.has(id) and world.units[id].alive)
			t += "Recruits %s heroes (%d gold). %d/%d here.\n" % [cls["name"], cls["cost"], living.size(), Defs.MAX_HEROES_PER_GUILD]
		if b.type_id == "market":
			t += "Heroes buy gear and potions here. Their gold becomes yours.\n"
		if b.type_id == "tavern":
			t += "Heroes rest, drink and make friends here.\n"
		return t
	return ""

func _update_actions() -> void:
	var sig := "%d-%d-%d" % [game.selected_id, game.selected_flag_id, world.gold / 50]
	if sig == _actions_sig:
		return
	_actions_sig = sig
	for c in action_box.get_children():
		c.queue_free()
	var f: RewardFlag = world.flags.get(game.selected_flag_id)
	if f != null and f.active:
		_action("+50 gold", func(): world.raise_flag(f, 50); _actions_sig = "", world.gold >= 50)
		_action("+200 gold", func(): world.raise_flag(f, 200); _actions_sig = "", world.gold >= 200)
		_action("Withdraw (no refund)", func(): world.cancel_flag(f); game.selected_flag_id = 0, true)
		return
	var u := world.get_unit(game.selected_id)
	if u is Building and u.is_guild():
		var why := world.can_recruit(u)
		var cls: Dictionary = Defs.HERO_CLASSES[u.def_data()["recruits"]]
		_action("Recruit %s (%dg)" % [cls["name"], cls["cost"]], func(): world.recruit(u); _actions_sig = "", why == "")

func _action(text: String, cb: Callable, enabled: bool) -> void:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.pressed.connect(cb)
	action_box.add_child(b)

func _update_roster() -> void:
	var hs := world.heroes()
	var sig := ""
	for h in hs:
		sig += "%d:%d:%s:%d;" % [h.id, h.level, h.goal, int(h.hp_ratio() * 10)]
	if sig == _roster_sig:
		return
	_roster_sig = sig
	for c in roster_box.get_children():
		c.queue_free()
	var goal_words := {"flag": "on a bounty", "hunt": "hunting", "rest": "resting", "shop": "shopping", "drink": "drinking",
		"wander": "exploring", "patrol": "loitering", "flee": "fleeing!", "idle": "thinking"}
	for h in hs:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%s  L%d %s, %s" % [h.display_name, h.level, h.class_title(), goal_words.get(h.goal, h.goal)]
		b.pressed.connect(func(): game.selected_id = h.id; game.selected_flag_id = 0; game.focus(h.pos))
		roster_box.add_child(b)
