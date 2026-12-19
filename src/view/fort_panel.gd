class_name FortPanel
extends VBoxContainer
## The sidebar's Fort page: the Fort's rank and the button to raise it, and the Captain's orders.
## Choosing an order puts the game in "order:<key>" mode; the next click on the map gives it.
## Also holds the card lines the HUD shows for the Fort, guilds, towers and heroes' skills.

var game  # main.gd
var rank_label: RichTextLabel
var rank_btn: Button
var order_buttons := {}   # order key -> Button
var roll_box: VBoxContainer
var _roll_sig := ""
var _release_armed := 0   # the uid whose Release button has been pressed once

func _init(p_game) -> void:
	game = p_game
	add_theme_constant_override("separation", 6)
	rank_label = RichTextLabel.new()
	rank_label.bbcode_enabled = true
	rank_label.fit_content = true
	rank_label.scroll_active = false
	rank_label.add_theme_font_size_override("normal_font_size", 14)
	add_child(rank_label)
	rank_btn = Button.new()
	rank_btn.pressed.connect(func(): Fort.rank_up(game.world))
	add_child(rank_btn)
	var title := Label.new()
	title.text = "Captain's orders"
	title.add_theme_color_override("font_color", UITheme.RUBRIC)
	title.add_theme_font_override("font", UITheme.title_font())
	title.uppercase = true
	title.add_theme_font_size_override("font_size", 20)
	add_child(title)
	var tip := Label.new()
	tip.text = "Paid from the war chest. Pick one,\nthen click the map (or a hero, to recall)."
	tip.add_theme_font_size_override("font_size", 12)
	tip.add_theme_color_override("font_color", UITheme.INK_DIM)
	add_child(tip)
	for k: String in Defs.ORDERS:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(func(): game.set_mode("order:" + k))
		add_child(b)
		order_buttons[k] = b
	var roll_title := Label.new()
	roll_title.text = "Veterans' Roll"
	roll_title.add_theme_color_override("font_color", UITheme.RUBRIC)
	roll_title.add_theme_font_override("font", UITheme.title_font())
	roll_title.uppercase = true
	roll_title.add_theme_font_size_override("font_size", 20)
	roll_title.tooltip_text = "Heroes left behind when the company marched on. They keep their level, gear and growth.\nRehiring costs %d gold a level, %d more if promoted, and they reach the Fort at dawn." % [Defs.ROLL_FEE_PER_LEVEL, Defs.ROLL_FEE_PROMOTED]
	roll_title.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(roll_title)
	roll_box = VBoxContainer.new()
	roll_box.add_theme_constant_override("separation", 4)
	add_child(roll_box)

func refresh() -> void:
	var w: World = game.world
	var t := "[b]%s[/b]  [color=#9c907a](rank %d of %d)[/color]\n" % [Fort.rank_name(w), w.fort_rank, Fort.max_rank()]
	if w.rank_left > 0.0:
		t += "[color=#c9b47a]Building the %s: %.1f days left[/color]" % [Fort.rank_name(w, w.fort_rank + 1), w.rank_left]
	else:
		t += "[color=#9c907a]%s[/color]" % Defs.FORT_RANKS[w.fort_rank - 1]["desc"]
	rank_label.text = t
	if w.fort_rank >= Fort.max_rank():
		rank_btn.visible = false
	else:
		rank_btn.visible = true
		var d: Dictionary = Defs.FORT_RANKS[w.fort_rank]
		var why := Fort.can_rank_up(w)
		rank_btn.text = "Raise to %s  %dg" % [d["name"], int(d["cost"])]
		rank_btn.disabled = why != ""
		rank_btn.tooltip_text = rank_tip(w) + ("" if why == "" else "\n\n" + why)
	for k: String in order_buttons:
		var b: Button = order_buttons[k]
		var od: Dictionary = Defs.ORDERS[k]
		var why := Fort.can_order(w, k, Vector2.ZERO, null, false)
		var status := ""
		if w.fort_rank < int(od["rank"]):
			status = "  (%s)" % Fort.rank_name(w, int(od["rank"]))
		elif Fort.order_wait(w, k) > 0.0:
			status = "  (%ds)" % ceili(Fort.order_wait(w, k))
		b.text = "%s  %dg%s" % [od["name"], int(od["cost"]), status]
		b.disabled = why != ""
		b.tooltip_text = "%s\n\nCosts %d gold. Can be given again after %d seconds.%s" % [od["desc"], int(od["cost"]), int(od["cd"]), "" if why == "" else "\n\n" + why]
		b.button_pressed = game.mode == "order:" + k
	_refresh_roll(w)

## The Veterans' Roll: one row per veteran, with Rehire and Release.
func _refresh_roll(w: World) -> void:
	var sig := "%d-%d-%d" % [w.gold / 50, _release_armed, int(w.game_over)]
	for e: Dictionary in w.roll:
		sig += "|%d%s" % [int(e["uid"]), e["coming"]]
	if sig == _roll_sig:
		return
	_roll_sig = sig
	for c in roll_box.get_children():
		c.queue_free()
	if w.roll.is_empty():
		var l := Label.new()
		l.text = "Nobody waits here yet. Heroes who\ndon't march on at the end of an act\nwait here to be rehired." if w.act == 1 else "Nobody is waiting on the Roll."
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_color", UITheme.INK_DIM)
		roll_box.add_child(l)
		return
	for e: Dictionary in w.roll:
		var uid := int(e["uid"])
		var cls: Dictionary = Defs.HERO_CLASSES.get(String(e["class"]), {})
		var who := Label.new()
		who.text = "%s, Lv %d %s%s" % [e["name"], int(e["level"]), cls.get("name", ""), " (promoted)" if bool(e["promoted"]) else ""]
		who.add_theme_font_size_override("font_size", 13)
		who.tooltip_text = roll_tip(e)
		who.mouse_filter = Control.MOUSE_FILTER_PASS
		roll_box.add_child(who)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		roll_box.add_child(row)
		var hire := Button.new()
		hire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hire.add_theme_font_size_override("font_size", 13)
		hire.set_meta("action", "rehire:%d" % uid)
		if bool(e["coming"]):
			hire.text = "On the road: here at dawn"
			hire.disabled = true
		else:
			var why := w.can_rehire(uid)
			hire.text = "Rehire  %dg" % World.rehire_cost(e)
			hire.disabled = why != ""
			hire.tooltip_text = "Pay the fee now; %s reaches the Fort at the next dawn, with loyalty %d.%s" % [e["name"], int(Defs.REHIRE_LOYALTY), "" if why == "" else "\n\n" + why]
			hire.pressed.connect(func(): w.rehire(uid); _roll_sig = "")
		row.add_child(hire)
		var rel := Button.new()
		rel.add_theme_font_size_override("font_size", 13)
		rel.set_meta("action", "release:%d" % uid)
		rel.text = "Sure?" if _release_armed == uid else "Release"
		rel.disabled = bool(e["coming"])
		var legs := World.roll_legendaries(e)
		rel.tooltip_text = "Let %s go for good.%s" % [e["name"], (" Their %s go to the next Trading Wagon." % ", ".join(legs.map(func(it): return Hero.item_name(it)))) if not legs.is_empty() else ""]
		rel.pressed.connect(func():
			if _release_armed == uid:
				_release_armed = 0
				w.release(uid)
			else:
				_release_armed = uid
			_roll_sig = "")
		row.add_child(rel)

## A Roll entry's details for its tooltip: when they were left, gear and friends.
static func roll_tip(e: Dictionary) -> String:
	var props: Dictionary = e["data"]["props"]
	var lines: Array[String] = ["Left behind in Act %s." % StoryPanel.roman(int(e["left_act"]))]
	var wpn: String = props.get("weapon_item", "")
	var gear: Dictionary = props.get("gear_slots", {})
	var kit: Array[String] = []
	if wpn != "":
		kit.append(Hero.item_name(wpn))
	for slot in gear:
		kit.append(Hero.item_name(String(gear[slot])))
	if not kit.is_empty():
		lines.append("Gear: " + ", ".join(kit))
	var sk: Array = props.get("skills", [])
	if not sk.is_empty():
		lines.append("Skills: " + ", ".join(sk.map(func(k): return String(Defs.SKILLS[k]["name"]) if Defs.SKILLS.has(k) else String(k))))
	return "\n".join(lines)

## What the next rank costs, needs and opens.
static func rank_tip(w: World) -> String:
	if w.fort_rank >= Fort.max_rank():
		return ""
	var d: Dictionary = Defs.FORT_RANKS[w.fort_rank]
	return "%s\n\nCosts %d gold and takes %d days. Needs %d finished guilds.\nOpens: %s." % [
		d["desc"], int(d["cost"]), int(d["days"]), int(d["guilds"]), ", ".join(Fort.rank_unlocks(w.fort_rank + 1))]

## A line for the selected guild or Guard Tower: its level, and what upgrading brings.
static func building_line(w: World, b: Building) -> String:
	var t := "Level %d of %d" % [b.level, Defs.MAX_BUILDING_LEVEL]
	if b.upgrade_left > 0.0:
		t += "  [color=#c9b47a](upgrading: %.1f days left)[/color]" % b.upgrade_left
	t += "\n"
	var pd := Powers.power_of(b)
	if not pd.is_empty():
		var state := "opens at level %d" % Defs.POWER_LEVEL if b.level < Defs.POWER_LEVEL else ("ready" if Powers.wait(w, b) <= 0.0 else "ready in %.1f days" % (Powers.wait(w, b) / Defs.DAY_LENGTH))
		t += "Power: [hint=\"%s\"][color=#7fb2ea]%s[/color][/hint] [color=#9c907a](%s)[/color]\n" % [String(pd["desc"]).replace("\"", "'"), pd["name"], state]
	if b.is_guild():
		var taught: Array[String] = []
		for l in range(2, b.level + 1):
			var sk := Fort.skill_for(b.type_id, l)
			if sk != "":
				taught.append(skill_bb(sk))
		if not taught.is_empty():
			t += "Teaches: %s\n" % ", ".join(taught)
	elif b.type_id == "guard_tower" and b.level > 1:
		t += "[color=#c9b47a]%s[/color]\n" % Defs.TOWER_LEVELS[b.level]["name"]
	return t

## A skill's name with its description on hover.
static func skill_bb(key: String) -> String:
	var d: Dictionary = Defs.SKILLS[key]
	return "[hint=\"%s\"][color=#7fb2ea]%s[/color][/hint]" % [String(d["desc"]).replace("\"", "'"), d["name"]]

## The hero's skills, for the end of the hero card's first line ("" if they know none).
static func skills_line(h: Hero) -> String:
	if h.skills.is_empty():
		return ""
	var parts: Array[String] = []
	for k: String in h.skills:
		parts.append(skill_bb(k))
	return "   " + ", ".join(parts)

## The flag card's line on who is likely to take a bounty.
static func takers_line(f: RewardFlag) -> String:
	var on := f.assigned.size()
	return "Likely takers: [color=#c9b47a]%d[/color] hero%s interested, %d on it now\n" % [f.takers, "" if f.takers == 1 else "es", on]
