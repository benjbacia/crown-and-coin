class_name InventoryPanel
extends Control
## A hero's pack, laid out like a classic RPG inventory screen: the hero in the middle with
## what they wield and wear in slots around them, the pack and potion belt as rows of squares,
## their purse, and a note on whatever slot the pointer is over. It only shows: heroes choose,
## wear and sell their own kit, as they do everything else. Pauses the campaign while it's
## open; Esc, the pack key, Close or a tap outside puts it away.

const SLOT := 76
const PACK_SLOT := 76
const PACK_COLS := 4

var game   # main.gd
var hero_id := 0
var title: Label
var subtitle: Label
var figure: TextureRect
var stats: Label
var equip := {}                       # "weapon" / gear slot -> ItemSlot
var captions := {}                    # same keys -> Label
var pack_slots: Array[ItemSlot] = []
var belt_slots: Array[ItemSlot] = []
var purse: ItemSlot
var pack_head: Label
var belt_head: Label
var purse_label: Label
var pack_row: GridContainer
var belt_row: GridContainer
var detail: RichTextLabel
var current: ItemSlot
var _speed_before := 1.0

func _init(p_game) -> void:
	game = p_game
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			close())
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(880, 0)
	panel.add_theme_stylebox_override("panel", UITheme.parchment_panel(22))
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 0)
	head.add_child(names)
	title = Label.new()
	title.add_theme_font_override("font", UITheme.title_font())
	title.uppercase = true
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UITheme.RUBRIC)
	names.add_child(title)
	subtitle = Label.new()
	subtitle.add_theme_color_override("font_color", UITheme.INK_DIM)
	names.add_child(subtitle)
	var step_key := Hotkeys.name_of(Hotkeys.key("next_hero"))
	for step: int in [-1, 1]:
		var b := Button.new()
		b.text = "<" if step < 0 else ">"
		b.custom_minimum_size = Vector2(48, 44)
		b.tooltip_text = "The %s hero's pack (%s%s)" % ["previous" if step < 0 else "next", "Shift+" if step < 0 else "", step_key]
		b.pressed.connect(turn.bind(step))
		head.add_child(b)
	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(110, 44)
	close_btn.tooltip_text = "Close the pack (Esc or %s)" % Hotkeys.name_of(Hotkeys.key("inventory"))
	close_btn.pressed.connect(close)
	head.add_child(close_btn)
	col.add_child(HSeparator.new())

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	col.add_child(row)

	# Left: the hero, with what they wield and wear around them.
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	row.add_child(left)
	var doll := Control.new()
	doll.custom_minimum_size = Vector2(SLOT * 2 + 212, 340)
	left.add_child(doll)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UITheme.iron_frame(2))
	frame.position = Vector2(SLOT + 16, 0)
	frame.size = Vector2(180, 340)
	doll.add_child(frame)
	figure = TextureRect.new()
	figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	figure.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	frame.add_child(figure)
	var right_x := SLOT + 212
	_equip_slot(doll, "weapon", Vector2(0, 40))
	_equip_slot(doll, "extra", Vector2(0, 190))
	_equip_slot(doll, "head", Vector2(right_x, 40))
	_equip_slot(doll, "body", Vector2(right_x, 190))
	stats = Label.new()
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_color_override("font_color", UITheme.INK)
	left.add_child(stats)

	# Right: pack, belt and purse, then the note on the slot in hand.
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)
	pack_head = _heading(right)
	pack_row = GridContainer.new()
	pack_row.columns = PACK_COLS
	pack_row.add_theme_constant_override("h_separation", 2)   # a tight grid, cell against cell
	pack_row.add_theme_constant_override("v_separation", 2)
	right.add_child(pack_row)
	var lower := HBoxContainer.new()
	lower.add_theme_constant_override("separation", 28)
	right.add_child(lower)
	var belt_col := VBoxContainer.new()
	lower.add_child(belt_col)
	belt_head = _heading(belt_col)
	belt_row = GridContainer.new()
	belt_row.columns = 8
	belt_row.add_theme_constant_override("h_separation", 6)
	belt_col.add_child(belt_row)
	var purse_col := VBoxContainer.new()
	lower.add_child(purse_col)
	_heading(purse_col).text = "Purse"
	var purse_row := HBoxContainer.new()
	purse_row.add_theme_constant_override("separation", 10)
	purse_col.add_child(purse_row)
	purse = _slot(56)
	purse_row.add_child(purse)
	purse_label = Label.new()
	purse_label.add_theme_font_size_override("font_size", 20)
	purse_label.add_theme_color_override("font_color", UITheme.INK)
	purse_row.add_child(purse_label)
	var note := PanelContainer.new()
	note.add_theme_stylebox_override("panel", UITheme.iron_frame(10))
	note.size_flags_vertical = Control.SIZE_EXPAND_FILL
	note.custom_minimum_size = Vector2(0, 118)
	right.add_child(note)
	detail = RichTextLabel.new()
	detail.bbcode_enabled = true
	detail.scroll_active = false
	detail.add_theme_font_size_override("normal_font_size", 15)
	detail.add_theme_font_size_override("bold_font_size", 19)
	detail.add_theme_font_size_override("italics_font_size", 15)
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(detail)

	var foot := Label.new()
	foot.text = "Heroes choose, wear and sell their own kit. A Market, an Armoury and a Trading Wagon give them more to choose from."
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_theme_font_override("font", UITheme.italic_font())
	foot.add_theme_color_override("font_color", UITheme.INK_DIM)
	col.add_child(foot)

func _heading(parent: Control) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", UITheme.caps_font())
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", UITheme.RUBRIC)
	parent.add_child(l)
	return l

func _slot(px: int) -> ItemSlot:
	var s := ItemSlot.new(px)
	s.picked.connect(pick)
	return s

func _equip_slot(doll: Control, key: String, at: Vector2) -> void:
	var s := _slot(SLOT)
	s.position = at
	s.size = Vector2(SLOT, SLOT)
	s.set_meta("where", key)
	doll.add_child(s)
	equip[key] = s
	var cap := Label.new()
	cap.position = at + Vector2(-16, SLOT + 2)
	cap.size = Vector2(SLOT + 32, 22)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_theme_font_size_override("font_size", 14)
	cap.add_theme_color_override("font_color", UITheme.INK_DIM)
	doll.add_child(cap)
	captions[key] = cap

func hero() -> Hero:
	var w: World = game.world
	return w.get_unit(hero_id) as Hero

## Opens the pack of a hero and pauses the campaign. False if there's no such hero.
func open(h: Hero) -> bool:
	if h == null or not h.alive:
		return false
	if not visible:
		_speed_before = game.speed
		game.set_speed(0.0)
		game.set_mode("")
	visible = true
	show_hero(h)
	return true

func close() -> void:
	if not visible:
		return
	visible = false
	game.set_speed(_speed_before)

## Flips to the next (or previous) hero's pack, selecting them on the map too.
func turn(step: int) -> void:
	game._cycle_hero(step)
	var w: World = game.world
	var h := w.get_unit(game.selected_id) as Hero
	if h != null and h.alive:
		show_hero(h)

func show_hero(h: Hero) -> void:
	hero_id = h.id
	title.text = "%s's Pack" % h.full_name()
	subtitle.text = "Level %d %s" % [h.level, h.class_title()]
	var icons: Icons = game.hud.icons
	figure.texture = icons.get_icon(Icons.hero_key(h))
	stats.text = "Atk %.0f   Def %.0f   Hit %d   Dodge %d   Crit %d" % [h.atk, h.def, h.acc, h.dodge, h.crit] if h.can_fight() \
		else "Heal %.0f   Def %.0f   Dodge %d" % [h.heal_power, h.def, h.dodge]
	# Wielded and worn.
	var wslot: ItemSlot = equip["weapon"]
	var allowed := h.weapons_allowed()
	wslot.ghost = String(allowed[0]) if not allowed.is_empty() else ""
	var mx := Hero.max_uses(h.weapon_item)
	wslot.fill(h.weapon_item, float(h.weapon_uses) / mx if h.weapon_item != "" and mx > 0 else -1.0, 0, icons.item_icon(h.type_id, h.promoted, h.weapon_item))
	(captions["weapon"] as Label).text = "Weapon"
	var fams := h.gear_families()
	for slot: String in Defs.GEAR_SLOTS:
		var s: ItemSlot = equip[slot]
		var cap: Label = captions[slot]
		s.visible = fams.has(slot)
		cap.visible = s.visible
		s.ghost = String(fams.get(slot, ""))
		var worn := String(h.gear_slots.get(slot, ""))
		s.fill(worn, -1.0, 0, icons.item_icon(h.type_id, h.promoted, worn, h.gear_slots))
		cap.text = Defs.gear_noun(h.type_id, slot)
	# The pack: one square per item, and empty squares up to what they can carry.
	var n := maxi(Defs.MAX_BAG, h.bag.size())
	_resize(pack_slots, pack_row, n, PACK_SLOT, "pack")
	var seen := {}
	for i in n:
		var s := pack_slots[i]
		var it: String = h.bag[i] if i < h.bag.size() else ""
		var wear := -1.0
		if Defs.WEAPONS.has(it) and not Hero.unbreakable(it):
			# Only one of a pair can be part-worn: the pack keeps a single wear count per kind.
			wear = float(h.uses_of(it) if not seen.has(it) else Hero.max_uses(it)) / maxf(1.0, Hero.max_uses(it))
			seen[it] = true
		s.set_meta("where", "pack")
		s.fill(it, wear, 0, icons.item_icon(h.type_id, h.promoted, it, h.gear_slots))
	pack_head.text = "Pack  %d / %d" % [h.bag.size(), Defs.MAX_BAG]
	n = maxi(Defs.MAX_POTIONS, h.potions)
	_resize(belt_slots, belt_row, n, 56, "potion")
	for i in n:
		belt_slots[i].set_meta("where", "belt")
		belt_slots[i].fill("potion" if i < h.potions else "")
	belt_head.text = "Belt  %d / %d" % [h.potions, Defs.MAX_POTIONS]
	purse.set_meta("where", "purse")
	purse.fill("gold")
	purse_label.text = "%d gold" % h.gold
	pick(wslot)

func _resize(list: Array[ItemSlot], row: GridContainer, n: int, px: int, ghost: String) -> void:
	while list.size() < n:
		var s := _slot(px)
		s.ghost = ghost
		row.add_child(s)
		list.append(s)
	while list.size() > n:
		var s: ItemSlot = list.pop_back()
		if current == s:
			current = null
		row.remove_child(s)
		s.queue_free()

## Shows the note for a slot (the pointer is over it, or it was tapped).
func pick(s: ItemSlot) -> void:
	if current != null and is_instance_valid(current):
		current.selected = false
	current = s
	s.selected = true
	var h := hero()
	detail.text = note_for(h, s.item, String(s.get_meta("where", ""))) if h != null else ""

## BBCode for a slot: what's in it, what it does, and what the hero means to do with it.
static func note_for(h: Hero, item: String, where: String) -> String:
	var head := "[color=%s][b]%s[/b][/color]\n"
	match where:
		"purse":
			return (head % [UITheme.BB_RUBRIC, "Purse: %d gold" % h.gold]) + "Their own coin, earned from bounties and loot after the company's cut. They spend it on weapons, gear, potions and the odd drink. %d gold earned so far." % h.gold_earned
		"belt":
			var t := head % [UITheme.BB_RUBRIC, "Potion" if item != "" else "Empty loop"]
			t += "Drunk in a panic when a fight turns, or handed to a friend being rescued. "
			t += "They carry %d of %d, and buy more at a Market or Waystation for %d gold each." % [h.potions, Defs.MAX_POTIONS, Defs.POTION_PRICE]
			return t
	if item == "":
		match where:
			"weapon":
				return (head % [UITheme.BB_BAD, "Bare hands"]) + "Nothing to fight with. They'll buy a weapon at a Market as soon as they can afford one."
			"pack":
				return (head % [UITheme.BB_MUTED, "Empty"]) + "Room for one more find. A hero carries up to %d spare things and drops the cheapest when the pack overflows." % Defs.MAX_BAG
		return (head % [UITheme.BB_MUTED, "Empty"]) + "Nothing worn here."
	var col: String = Hud.RARITY_COLORS.get(World.item_rarity(item), UITheme.BB_INK)
	var t := head % [col, Hero.item_name(item)]
	if Defs.WEAPONS.has(item):
		var d: Dictionary = Defs.WEAPONS[item]
		var might := ("Heal +%d" if d["type"] == "staff" else "Might +%d") % int(d["might"])
		t += "%s %s.  %s,  Hit %+d,  Crit +%d\n" % [String(d["tier"]).capitalize(), String(Defs.WEAPON_NOUNS.get(d["type"], "tome" if d["type"] != "staff" else "staff")).to_lower(), might, int(d["hit"]), int(d["crit"])]
		var left := h.weapon_uses if where == "weapon" else h.uses_of(item)
		var lasts := "Never wears out." if Hero.unbreakable(item) else "%d of %d uses left." % [left, int(d["uses"])]
		t += "[color=%s]%s  Needs level %d.  Worth %d gold.[/color]\n" % [UITheme.BB_MUTED, lasts, int(d["min_level"]), int(d["value"])]
	elif Defs.GEAR.has(item):
		var d: Dictionary = Defs.GEAR[item]
		var bits := _gear_bits(d["stats"], h.role())
		t += "%s %s.  %s\n" % [String(d["tier"]).capitalize(), String(Defs.GEAR_FAMILIES[d["family"]]["noun"]).to_lower(), ",  ".join(bits) if not bits.is_empty() else "No bonus"]
		if Defs.LEGENDARY_GEAR.has(item):
			t += "%s\n" % String(Defs.LEGENDARY_GEAR[item]["desc"])
		t += "[color=%s]Never wears out.  Needs level %d.  Worth %d gold.[/color]\n" % [UITheme.BB_MUTED, int(d["min_level"]), int(d["value"])]
	elif Defs.PROMO_ITEMS.has(item):
		t += "%s\n" % String(Defs.PROMO_ITEMS[item]["desc"])
	t += "[i]%s[/i]" % plan_for(h, item, where)
	return t

## One line on what the hero means to do with an item.
static func plan_for(h: Hero, item: String, where: String) -> String:
	if where == "weapon":
		return "In hand." if not h.weapon_worn() else "In hand, and nearly worn through. They're looking for a replacement."
	if where != "pack":
		return "Worn."
	if item == h.fallback_weapon():
		return "Kept for the day the %s breaks." % Hero.item_name(h.weapon_item)
	if h.spare_items().has(item):
		var fits := (Defs.WEAPONS.has(item) and h.could_wield(item)) or (Defs.GEAR.has(item) and h.fits_gear(item))
		return "No better than what they have. Bound for the Trading Wagon." if fits else "No use to a %s. Bound for the Trading Wagon, or a friend who can use it." % h.class_title()
	if Defs.PROMO_ITEMS.has(item):
		return "Kept for the day they reach level %d and can promote." % Defs.PROMOTION_LEVEL
	var d: Dictionary = Defs.WEAPONS.get(item, Defs.GEAR.get(item, {}))
	if h.level < int(d.get("min_level", 1)):
		return "Kept for level %d, when they can use it." % int(d["min_level"])
	return "Kept as a spare."

static func _gear_bits(st: Dictionary, role: String) -> Array[String]:
	var bits: Array[String] = []
	for k: String in st:
		match k:
			"def": bits.append("Def +%d" % int(st[k]))
			"dodge": bits.append("Dodge +%d" % int(st[k]))
			"crit": bits.append("Crit +%d" % int(st[k]))
			"speed": bits.append("Speed +%.1f" % float(st[k]))
			"sight": bits.append("Sight +%d" % int(st[k]))
			"focus":
				match role:
					"healer": bits.append("Healing +%d%%" % int(float(st[k]) * Defs.FOCUS_HEAL * 100))
					"dancer": bits.append("Dodge +%d" % int(float(st[k]) * Defs.FOCUS_DODGE))
					_: bits.append("Hit +%d" % int(float(st[k]) * Defs.FOCUS_HIT))
			"dance": bits.append("Dances refresh %d%% more" % int(float(st[k]) * 100))
	return bits
