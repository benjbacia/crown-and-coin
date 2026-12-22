class_name Overlay
extends Control
## 2D drawings that float over the 3D world: health bars, speech bubbles,
## bounty amounts, lair names and the selected hero's intent line.

var game  # main.gd
## Floating flourishes: damage numbers, misses, criticals, level-up and promotion cards.
## Each is {kind, id, pos:Vector2, age:float, ...} copied from World.fx_events.
var popups: Array[Dictionary] = []
const POPUP_LIFE := {"hit": 0.9, "bleed": 0.8, "miss": 0.8, "crit": 1.4, "level_up": 3.2, "promoted": 3.5, "heal": 1.2, "loot": 2.6, "broke": 2.0, "dance": 1.4}
## Which speech boxes to show, when heroes are set to speak less (Settings > Audio):
## hero id -> [the line, shown?], rolled once per line.
var heard := {}
const LOOT_COLORS := {"common": Color("f3e7c9"), "rare": Color("7fc8ff"), "legendary": Color("ffb347"), "promo": Color("e59cff")}

func _init(p_game) -> void:
	game = p_game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	var w: World = game.world
	for e: Dictionary in w.fx_events:
		if game.sfx != null:
			game.sfx.on_event(e)
		if e["kind"] in ["bells", "homecoming"]:
			if game.folk_view != null:
				game.folk_view.on_event(e)
			continue
		if e["kind"] == "trouble":
			game.show_toast("%s Select them and post a Rescue bounty (%s)." % [e["text"], Hotkeys.name_of(Hotkeys.flag_key("rescue"))])
			game.show_hero_alert(int(e["id"]), String(e["text"]))
			continue
		if e["kind"] == "alert":
			game.show_toast(String(e["text"]))
			if String(e.get("tag", "")) == "warband":
				game.add_shake(0.35)
				if Settings.get_bool("gameplay/pause_warband"):
					game.auto_pause(String(e["text"]))
			continue
		if e["kind"] in ["order", "power"]:
			var at: Vector2 = e.get("at", e["pos"])
			game.burst(game.ground_pos(at) + Vector3(0, 0.6, 0), game.BURST_COLORS["order"], 50)
			game.add_shake(0.45)
			continue
		if e["kind"] == "died" and not game.attract:
			game.add_shake(0.3)
			if Settings.get_bool("gameplay/pause_hero_died"):
				game.auto_pause("%s has fallen." % String(e.get("name", "A hero")))
		var u := w.get_unit(e["id"])
		if u != null and game.is_visible_unit(u) and e["kind"] in ["hit", "crit", "heal", "level_up", "promoted", "skill"]:
			game.burst_for(e, u)
		if u != null and game.is_visible_unit(u):
			var p: Dictionary = e.duplicate()
			p["age"] = 0.0
			popups.append(p)
	w.fx_events.clear()
	for p in popups:
		p["age"] = float(p["age"]) + delta * maxf(float(game.speed), 1.0)
		var u := w.get_unit(p["id"])
		if u != null:
			p["pos"] = u.pos
	popups = popups.filter(func(p: Dictionary) -> bool: return float(p["age"]) < float(POPUP_LIFE.get(p["kind"], 1.0)))
	if popups.size() > 60:
		popups = popups.slice(popups.size() - 60)
	queue_redraw()

func _screen(p: Vector2, lift: float) -> Vector2:
	return game.camera.unproject_position(game.ground_pos(p) + Vector3(0, lift, 0))

func _draw() -> void:
	var w: World = game.world
	var font := UITheme.body_font()
	for u in w.units.values():
		if not u.alive or not game.is_visible_unit(u):
			continue
		var lift := 1.0
		var width := 30.0
		if u is Building:
			lift = 1.6 if u.type_id == "castle" else 1.3
			width = 50.0
			if not u.built:
				_bar(_screen(u.pos, lift), width, u.build_progress, Color("63b3ed"))
				continue
		elif u is Treasure:
			continue
		elif u is Monster and u.marked():
			var ep := _screen(u.pos, 1.9)
			var elabel: String = u.display_name
			var esz := font.get_string_size(elabel, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			draw_string_outline(font, ep + Vector2(-esz.x / 2, -10), elabel, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0, 0, 0, 0.8))
			draw_string(font, ep + Vector2(-esz.x / 2, -10), elabel, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("ffd23f"))
		elif u is Lair:
			lift = 1.4
			width = 50.0
			var sp := _screen(u.pos, -0.2)
			var label := "%s  Lv %d" % [u.display_name, u.level]
			var sz := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			draw_string_outline(font, sp + Vector2(-sz.x / 2, 22), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color(0, 0, 0, 0.8))
			draw_string(font, sp + Vector2(-sz.x / 2, 22), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffd2c2"))
		if u is Hero and u.inside_id == 0 and u.bark_timer <= 0.0:
			_mood_mark(_screen(u.pos, 1.0), u as Hero)
		if u.hp < u.max_hp or u is Lair:
			_bar(_screen(u.pos, lift), width, u.hp_ratio())
	for f in w.active_flags():
		if f.type == "keepout":
			_ground_ring(f.tile, Defs.KEEP_OUT_RADIUS, Color(0.95, 0.35, 0.25, 0.75))
		var sp := _screen(f.tile + Vector2(0.45, -0.45), 1.35)
		var txt := "Keep Out" if f.type == "keepout" else "%dg" % f.reward
		if Settings.get_bool("accessibility/colorblind"):
			_flag_mark(sp + Vector2(-22, -5), f.type)
		draw_string_outline(font, sp + Vector2(-10, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.85))
		draw_string(font, sp + Vector2(-10, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f6e05e"))
	# The muster point, while a bounty on the warlord is up and the party hasn't gone in yet.
	for f in w.active_flags():
		if f.type == "attack" and (f.target_id == w.boss_id or f.target_id == w.hold_id) and not f.charging:
			var mp := w.muster_point()
			if w.is_explored(Vector2i(mp)):
				var at := _screen(mp, 0.05)
				draw_circle(at, 9.0, Color(1, 0.85, 0.3, 0.35))
				draw_arc(at, 9.0, 0.0, TAU, 20, Color("f6e05e"), 2.0)
				var txt := "Muster point"
				var sz := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
				draw_string_outline(font, at + Vector2(-sz.x / 2, -14), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color(0, 0, 0, 0.8))
				draw_string(font, at + Vector2(-sz.x / 2, -14), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("f6e05e"))
			break
	for h in w.heroes():
		if h.bark_timer > 0.0 and h.inside_id == 0 and _will_say(h):
			_speech(_screen(h.pos, 1.3), h, font)
	_draw_popups(font)
	# Selected hero: where are they headed?
	var sel = w.get_unit(game.selected_id)
	if sel is Hero and sel.alive:
		_party_marks(w, sel, font)
	if sel is Building and sel.alive and (sel.type_id == "trading_post" or sel.type_id == "waystation"):
		if sel.type_id == "trading_post":
			_route_marks(w, sel)
		else:
			_ground_ring(sel.pos, Defs.WAYSTATION_RANGE, Color(0.55, 0.85, 0.55, 0.8))
	if sel is Hero and sel.alive and sel.inside_id == 0:
		var target := Vector2(-1, -1)
		var f: RewardFlag = w.flags.get(sel.flag_id)
		if f != null:
			target = f.tile
		elif w.get_unit(sel.goal_target) != null and sel.goal in ["hunt", "rest", "shop", "repair", "drink", "brawl", "flee", "follow"]:
			target = w.get_unit(sel.goal_target).pos
		elif sel.goal in ["wander", "prowl", "patrol", "study"]:
			target = sel.goal_pos
		if target.x >= 0.0:
			draw_dashed_line(_screen(sel.pos, 0.05), _screen(target, 0.05), Color(1, 1, 0.5, 0.7), 2.0, 8.0)
	# Aiming a Captain's order: show where it will land.
	if String(game.mode).begins_with("order:"):
		var od: Dictionary = Defs.ORDERS[String(game.mode).substr(6)]
		var hp: Vector2 = game.hover_point()
		if od.has("radius") and hp.x >= 0.0:
			_ground_ring(game._mouse_ground(hp), float(od["radius"]), Color(1.0, 0.88, 0.45, 0.9))
	# Aiming a guild power: show the ground it covers.
	if String(game.mode).begins_with("power:"):
		var pd := Powers.power_of(w.get_unit(int(String(game.mode).substr(6))) as Building)
		var php: Vector2 = game.hover_point()
		if pd.has("radius") and php.x >= 0.0:
			_ground_ring(game._mouse_ground(php), float(pd["radius"]), Color(0.75, 0.85, 1.0, 0.9))
	# Consecrated ground: a pale gold ring while the blessing lasts.
	for z: Dictionary in w.consecrated:
		_ground_ring(z["pos"], float(Defs.POWERS["lamp_chapel"]["radius"]), Color(1.0, 0.95, 0.7, 0.7))
	_hover_tip(w, UITheme.body_font())

## The selected Trading Post's road: a dashed line to the village it trades with, and a ring
## around each Waystation showing how close a caravan must pass to stop in.
## A hero's spirits over their head: a small rain cloud when gloomy, a ring of sparks when elated.
func _mood_mark(p: Vector2, h: Hero) -> void:
	var mood := h.mood()
	if mood == "content":
		return
	var at := p
	p = Vector2.ZERO
	draw_set_transform(at, 0.0, Vector2(1.8, 1.8))
	var t := Time.get_ticks_msec() / 1000.0 + float(h.id) * 0.7
	if mood == "gloomy":
		var grey := Color(0.55, 0.6, 0.7, 0.9)
		for o in [Vector2(-5, 0), Vector2(0, -3), Vector2(5, 0)]:
			draw_circle(p + o, 4.0, grey)
		for i in 2:
			var f := fposmod(t * 1.4 + i * 0.5, 1.0)
			draw_line(p + Vector2(-3 + i * 6, 5 + f * 9.0), p + Vector2(-3 + i * 6, 8 + f * 9.0), Color(0.5, 0.7, 1.0, 1.0 - f), 1.5)
	else:
		for i in 3:
			var a := t * 2.0 + i * TAU / 3.0
			var s := p + Vector2(cos(a) * 9.0, -2.0 + sin(a) * 4.0)
			var k := 2.0 + sin(t * 6.0 + i) * 0.8
			var gold := Color("f6e05e")
			draw_line(s + Vector2(-k, 0), s + Vector2(k, 0), gold, 1.5)
			draw_line(s + Vector2(0, -k), s + Vector2(0, k), gold, 1.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _route_marks(w: World, post: Building) -> void:
	var gold := Color("f2c14e")
	var v := Trade.route(w, post)
	if v != null:
		draw_dashed_line(_screen(post.pos, 0.02), _screen(v.pos, 0.02), Color(gold, 0.8), 2.0, 8.0)
		draw_arc(_screen(v.pos, 0.02), 20.0, 0.0, TAU, 28, Color(gold, 0.9), 3.0)
	for s in Trade.waystations(w):
		_ground_ring(s.pos, Defs.WAYSTATION_RANGE, Color(0.55, 0.85, 0.55, 0.8))

## The selected hero's party: a gold ring at each member's feet and the banner over the leader.
func _party_marks(w: World, sel: Hero, font: Font) -> void:
	var p := Party.of(w, sel)
	if p.is_empty():
		return
	var gold := Color("f2c14e")
	var lead := w.get_unit(int(p["leader"])) as Hero
	for m in Party.members(w, p):
		if m != lead and lead != null and m.inside_id == 0 and lead.inside_id == 0 and game.is_visible_unit(m):
			draw_dashed_line(_screen(m.pos, 0.02), _screen(lead.pos, 0.02), Color(gold, 0.55), 1.5, 5.0)
	for m in Party.members(w, p):
		if m.inside_id != 0 or not game.is_visible_unit(m):
			continue
		var at := _screen(m.pos, 0.02)
		draw_arc(at, 15.0, 0.0, TAU, 28, Color(gold, 0.9), 3.0)
		if int(p["leader"]) == m.id:
			var txt := String(p["name"])
			var sz := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			var top := at + Vector2(0, 28)
			draw_string_outline(font, top + Vector2(-sz.x / 2, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color(0, 0, 0, 0.8))
			draw_string(font, top + Vector2(-sz.x / 2, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, gold)

## A circle on the ground, following the lie of the land.
func _ground_ring(centre: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		pts.append(_screen(centre + Vector2.from_angle(TAU * i / 32.0) * r, 0.08))
	draw_polyline(pts, col, 2.0, true)

## A small tooltip next to the cursor for whatever is under it in the world.
func _hover_tip(w: World, font: Font) -> void:
	var lines: Array[String] = []
	var f: RewardFlag = w.flags.get(game.hover_flag_id)
	var u := w.get_unit(game.hover_id)
	if f != null and f.active:
		if f.type == "keepout":
			lines = [f.label(w), "Heroes stay away from this ground. Click to select."]
		else:
			lines = [f.label(w), "%d on it, %d likely to take it. Click to select." % [f.assigned.size(), f.takers]]
	elif u != null and u.alive:
		if u is Hero:
			lines = [u.full_name(), "Lv %d %s, %s" % [u.level, u.class_title(), Hud.goal_words(u)], "HP %d/%d   Gold %d" % [u.hp, u.max_hp, u.gold]]
		elif u is Monster and w.is_boss(u):
			if w.dragon_awake:
				lines = ["%s (Lv %d)" % [u.display_name, u.level], "HP %d/%d" % [u.hp, u.max_hp], "Slay her, or select her to pay or hire. Double-click: Attack bounty"]
			else:
				lines = ["%s, %s (Lv %d)" % [u.display_name, w.act_data().get("boss_role", "the Warlord"), u.level], "HP %d/%d" % [u.hp, u.max_hp], "Slay them to win the act. Double-click: Attack bounty"]
		elif u is Monster and u.has_meta("mission_lead") and not Missions.mission_of(w, u).is_empty():
			lines = ["%s (Lv %d, %s)" % [u.display_name, u.level, u.weapon], "HP %d/%d" % [u.hp, u.max_hp],
				"Side mission: %s. Double-click: Attack bounty" % Defs.side_mission(String(u.get_meta("mission")))["title"]]
		elif u is Monster and u.elite:
			lines = ["%s (Elite, Lv %d, %s)" % [u.display_name, u.level, u.weapon], "HP %d/%d, always carries loot" % [u.hp, u.max_hp], "Double-click: Attack bounty"]
		elif u is Monster:
			lines = ["%s (Lv %d, %s)" % [u.display_name, u.level, u.weapon], "HP %d/%d" % [u.hp, u.max_hp], "Double-click: Attack bounty"]
		elif u is Treasure and u.type_id == "grave":
			lines = [u.display_name, "Dug up by %s" % u.opened_by if u.opened else "Fell on day %d. Only a Thief would rob it." % u.day]
		elif u is Treasure and u.type_id == "foe_grave":
			lines = [u.display_name, "Dug up by %s" % u.opened_by if u.opened else "%d gold. Only a Thief would bother." % u.gold]
		elif u is Treasure:
			lines = [u.display_name, ("Dug up by %s" % u.opened_by) if u.opened else ("Any hero may open it." if u.type_id == "chest" else ("%d gold of goods for the first hero here." % u.gold if u.type_id == "wreck" else "Thieves will dig it up."))]
		elif u is Lair and w.vault_ids.has(u.id):
			lines = ["%s (Lv %d)" % [u.display_name, u.level], "A Sovereign Mark lies inside (%d of %d found)" % [w.marks_recovered, w.marks_total], "Raze it to recover the Mark. Double-click: Attack bounty"]
		elif u is Lair and Missions.is_target(w, u.id):
			lines = ["%s (Lv %d)" % [u.display_name, u.level], "%d monsters inside" % u.spawned.size(),
				"Side mission: %s. Double-click: Attack bounty" % Defs.side_mission(String(u.get_meta("mission")))["title"]]
		elif u is Lair:
			lines = ["%s (Lv %d)" % [u.display_name, u.level], "%d monsters inside" % u.spawned.size(), "Double-click: Attack bounty"]
		elif u is Building:
			lines = [u.display_name, "HP %d/%d" % [u.hp, u.max_hp] if u.built else "Under construction %d%%" % int(u.build_progress * 100), "Double-click: Defend bounty"]
		elif u is Caravan:
			lines = ["Caravan", "HP %d/%d" % [u.hp, u.max_hp]]
		elif u is TaxCollector:
			lines = ["%s, tax collector" % u.display_name, "HP %d/%d, carrying %d gold" % [u.hp, u.max_hp, u.carrying], "Double-click: Defend bounty"]
		elif u is Monarch:
			lines = ["The Captain", "Lv %d Captain" % u.level, "HP %d/%d" % [u.hp, u.max_hp]]
	if lines.is_empty():
		return
	if game.touch_used:
		for i in lines.size():
			lines[i] = lines[i].replace("Double-click", "Double-tap").replace("Click to select", "Tap to select")
	var mp: Vector2 = game.hover_point()
	var width := 0.0
	for l in lines:
		width = maxf(width, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)
	var r := Rect2(mp + Vector2(18, 14), Vector2(width + 16, lines.size() * 18 + 10))
	draw_rect(r, Color(UITheme.PARCHMENT, 0.97))
	draw_rect(r, UITheme.IRON_EDGE, false, 1.0)
	for i in lines.size():
		draw_string(font, r.position + Vector2(8, 20 + i * 18), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UITheme.RUBRIC if i == 0 else UITheme.INK)

## A shape for each kind of flag, so colour never has to tell them apart alone.
func _flag_mark(c: Vector2, type: String) -> void:
	var col := Settings.flag_color(type)
	var r := 6.0
	draw_circle(c, r + 3.0, Color(0, 0, 0, 0.75))
	match type:
		"attack":   # a cross
			draw_line(c + Vector2(-r, -r), c + Vector2(r, r), col, 3.0)
			draw_line(c + Vector2(-r, r), c + Vector2(r, -r), col, 3.0)
		"explore":  # a ring
			draw_arc(c, r - 1.0, 0.0, TAU, 16, col, 2.5)
		"defend":   # a square
			draw_rect(Rect2(c - Vector2(r, r) * 0.8, Vector2(r, r) * 1.6), col)
		"escort":   # a diamond
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col)
		"rescue":   # a plus
			draw_rect(Rect2(c + Vector2(-r, -1.5), Vector2(r * 2, 3)), col)
			draw_rect(Rect2(c + Vector2(-1.5, -r), Vector2(3, r * 2)), col)
		_:          # Keep Out: a bar
			draw_rect(Rect2(c + Vector2(-r, -2), Vector2(r * 2, 4)), Color("e0e0e0"))

func _bar(p: Vector2, width: float, ratio: float, col := Color(-1, 0, 0)) -> void:
	var r := Rect2(p - Vector2(width / 2, 0), Vector2(width, 5))
	draw_rect(r.grow(1), Color(0, 0, 0, 0.75))
	var c := col
	if c.r < 0:
		c = Settings.health_color(ratio)
	draw_rect(Rect2(r.position, Vector2(width * clampf(ratio, 0, 1), 5)), c)

## Whether this hero's current line gets a speech box, at the chosen chattiness. Rolled once a line.
func _will_say(h: Hero) -> bool:
	var chance := Settings.chatter_chance()
	if chance >= 1.0:
		return true
	if chance <= 0.0:
		return false
	var seen: Array = heard.get(h.id, [])
	if seen.is_empty() or String(seen[0]) != h.bark:
		seen = [h.bark, randf() < chance]
		heard[h.id] = seen
	return bool(seen[1])

static var _speech_box: StyleBoxFlat

## A speech card: the hero's portrait on the left, their name in gold over the line they say.
func _speech(p: Vector2, h: Hero, font: Font) -> void:
	if _speech_box == null:
		_speech_box = UITheme.box(Color(UITheme.PANEL, 0.92), UITheme.PANEL_EDGE, 1, 6, 4, 0)
	var text: String = h.bark
	var name_font := UITheme.caps_font()
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	var name_size := name_font.get_string_size(h.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	var pw := 34.0
	var wide := maxf(size.x, name_size.x) + pw + 22
	var r := Rect2(p - Vector2(wide / 2, 52), Vector2(wide, 44))
	draw_style_box(_speech_box, r)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-6, -8.5), p + Vector2(6, -8.5), p + Vector2(0, -1)]), Color(UITheme.PANEL, 0.92))
	var pr := Rect2(r.position + Vector2(5, 5), Vector2(pw, 34))
	draw_rect(pr, Color("2a3040"))
	var tex: Texture2D = game.hud.icons.get_icon("portrait:" + Icons.hero_key(h))
	if tex != null:
		var ts := Vector2(Icons.PORTRAIT_SIZE)
		draw_texture_rect_region(tex, pr, Rect2(ts * Vector2(0.1, 0.05), ts * Vector2(0.8, 0.8)))
	draw_rect(pr, UITheme.PANEL_EDGE, false, 1.0)
	var tx := r.position.x + pw + 13
	draw_string(name_font, Vector2(tx, r.position.y + 16), h.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.RUBRIC)
	draw_string(font, Vector2(tx, r.position.y + 34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UITheme.INK)

func _draw_popups(font: Font) -> void:
	var cards: Array[Rect2] = []
	for p in popups:
		var age: float = p["age"]
		var life: float = POPUP_LIFE.get(p["kind"], 1.0)
		var fade := clampf((life - age) / 0.3, 0.0, 1.0)
		var base := _screen(p["pos"], 0.9)
		match p["kind"]:
			"hit", "crit":
				var amount: int = p.get("amount", 0)
				var ally: bool = p.get("ally", false)
				var crit: bool = p["kind"] == "crit"
				var rise := base + Vector2(0, -age * 28.0 - 8.0)
				var fs := 22 if crit else 15
				var col := Color("ff6b5b") if ally else Color.WHITE
				if p.get("effective", false) and not crit:
					col = Color("ffa040")
					fs = 19
				if crit:
					col = Color("ffd84a")
					var shake := Vector2(sin(age * 60.0), cos(age * 47.0)) * maxf(0.0, 0.3 - age) * 10.0
					rise += shake
					_outlined(font, rise + Vector2(-34, -20), "CRITICAL!", 13, Color("ff9a3a", fade))
				var txt := str(amount)
				var sz := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
				_outlined(font, rise - Vector2(sz.x / 2, 0), txt, fs, Color(col, fade))
			"bleed":
				var bt := str(int(p.get("amount", 0)))
				_outlined(font, base + Vector2(8, -age * 20.0 - 2.0), bt, 12, Color(0.85, 0.2, 0.2, fade))
			"miss":
				_outlined(font, base + Vector2(-14, -age * 24.0 - 8.0), "Miss", 13, Color(0.85, 0.85, 0.9, fade))
			"heal":
				var ht := "+%d" % int(p.get("amount", 0))
				_outlined(font, base + Vector2(-10, -age * 24.0 - 8.0), ht, 15, Color(0.45, 1.0, 0.55, fade))
			"dance":
				_outlined(font, base + Vector2(-22, -age * 22.0 - 14.0), "♪ Refreshed!", 13, Color(1.0, 0.75, 0.95, fade))
			"broke":
				_outlined(font, base + Vector2(-40, -age * 18.0 - 30.0), "%s broke!" % p.get("text", "Weapon"), 13, Color(1.0, 0.55, 0.4, fade))
			"loot":
				# A little item banner, coloured by rarity.
				var lt := "Got: %s" % p.get("text", "")
				var lc: Color = LOOT_COLORS.get(p.get("rarity", "common"), Color.WHITE)
				var lsz := font.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
				var lr := Rect2(base + Vector2(-lsz.x / 2 - 8, -66 - minf(age, 0.25) * 40.0), Vector2(lsz.x + 16, 22))
				draw_rect(lr, Color(0.08, 0.06, 0.04, 0.88 * fade))
				draw_rect(lr, Color(lc, fade), false, 1.5)
				draw_string(font, lr.position + Vector2(8, 16), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(lc, fade))
			"level_up":
				# Stack cards that would overlap, newest on top.
				var at := base + Vector2(0, -40)
				for c in cards:
					if c.has_point(at) or c.grow(30).has_point(at):
						at.y = c.position.y - 8.0
				var n: int = (p.get("gains", {}) as Dictionary).size()
				var vw := get_viewport_rect().size.x - 330.0
				at.x = clampf(at.x, 70.0, vw - 70.0)
				cards.append(Rect2(at - Vector2(62, 34 + n * 15), Vector2(124, 28 + n * 15)))
				_level_card(font, at, p, age, fade)
			"promoted":
				var t := "PROMOTED: %s" % p.get("title", "")
				var sz2 := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
				var r := Rect2(base + Vector2(-sz2.x / 2 - 10, -78 - minf(age, 0.3) * 40.0), Vector2(sz2.x + 20, 26))
				draw_rect(r, Color(0.55, 0.38, 0.05, 0.92 * fade))
				draw_rect(r, Color(1, 0.86, 0.35, fade), false, 2.0)
				draw_string(font, r.position + Vector2(10, 19), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.97, 0.85, fade))

## The level-up card: a blue panel that pops in, with each stat gain ticking on in turn.
func _level_card(font: Font, at: Vector2, p: Dictionary, age: float, fade: float) -> void:
	var gains: Dictionary = p.get("gains", {})
	var rows := gains.keys()
	var pop := minf(age / 0.15, 1.0)
	var r := Rect2(at - Vector2(62, 34 + rows.size() * 15), Vector2(124, 28 + rows.size() * 15))
	r = Rect2(r.get_center() - r.size * pop / 2.0, r.size * pop)
	if pop < 1.0:
		draw_rect(r, Color(0.2, 0.4, 0.85, 0.9))
		return
	draw_rect(r, Color(0.09, 0.2, 0.5, 0.93 * fade))
	draw_rect(r.grow(-2), Color(0.18, 0.38, 0.82, 0.55 * fade))
	draw_rect(r, Color(0.95, 0.82, 0.35, fade), false, 2.0)
	_outlined(font, r.position + Vector2(10, 20), "LEVEL UP!", 16, Color(1, 0.93, 0.5, fade))
	draw_string(font, r.position + Vector2(r.size.x - 34, 19), "Lv %d" % int(p.get("level", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, fade))
	for i in rows.size():
		if age < 0.25 + i * 0.22:
			break
		var k: String = rows[i]
		var y := r.position.y + 38 + i * 15
		draw_string(font, Vector2(r.position.x + 14, y), k, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.9, 0.93, 1, fade))
		draw_string(font, Vector2(r.position.x + 76, y), "+%d" % int(gains[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.55, 1, 0.6, fade))
		# Little upward arrow, like a stat ticking up.
		var ax := r.position.x + 104
		draw_colored_polygon(PackedVector2Array([Vector2(ax, y - 10), Vector2(ax - 5, y - 3), Vector2(ax + 5, y - 3)]), Color(0.55, 1, 0.6, fade))

func _outlined(font: Font, at: Vector2, text: String, size: int, col: Color) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0, 0, 0, 0.85 * col.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _bubble(p: Vector2, text: String, font: Font) -> void:
	if _speech_box == null:
		_speech_box = UITheme.box(Color(UITheme.PANEL, 0.92), UITheme.PANEL_EDGE, 1, 6, 4, 0)
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	var r := Rect2(p - Vector2(size.x / 2 + 8, size.y + 6), size + Vector2(16, 8))
	draw_style_box(_speech_box, r)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-5, 2), p + Vector2(5, 2), p + Vector2(0, 8)]), Color(UITheme.PANEL, 0.92))
	draw_string(font, Vector2(r.position.x + 8, r.position.y + size.y + 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UITheme.INK)
