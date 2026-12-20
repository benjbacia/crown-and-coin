class_name CodexPanel
extends Control
## The Captain's field book: one button per hero class and monster type. Each page shows the
## portrait, a little lore and the typing (weapon, movement, role and what they're strong or
## weak against) from Codex. Pauses the campaign while it's open; Esc, K, Close or a tap
## outside the book puts it away.

const ROW_H := 40          # list buttons stay finger-sized
const LOCKED := "? ? ?"

var game   # main.gd
var list: VBoxContainer
var portrait: TextureRect
var title: Label
var where: Label
var body: RichTextLabel
var body_scroll: ScrollContainer
var list_scroll: ScrollContainer
var buttons := {}          # "class:myrmidon" / "monster:goblin" -> Button
var current := ""
var _group := ButtonGroup.new()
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
	panel.custom_minimum_size = Vector2(960, 600)
	panel.add_theme_stylebox_override("panel", UITheme.parchment_panel(22))
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	var book := Label.new()
	book.text = "The Captain's Field Book"
	book.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book.add_theme_font_override("font", UITheme.title_font())
	book.uppercase = true
	book.add_theme_font_size_override("font_size", 30)
	book.add_theme_color_override("font_color", UITheme.RUBRIC)
	head.add_child(book)
	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(110, 44)
	close_btn.tooltip_text = "Put the book away (Esc or %s)" % Hotkeys.name_of(Hotkeys.key("codex"))
	close_btn.pressed.connect(close)
	head.add_child(close_btn)
	col.add_child(HSeparator.new())

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)
	col.add_child(row)

	list_scroll = ScrollContainer.new()
	list_scroll.custom_minimum_size = Vector2(250, 500)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(list_scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	list_scroll.add_child(list)
	_section("Hero classes")
	for cid: String in Codex.classes():
		_entry_button("class:" + cid, String(Defs.HERO_CLASSES[cid]["name"]))
	_section("Monsters")
	for mid: String in Codex.monsters():
		_entry_button("monster:" + mid, String(Defs.MONSTERS[mid]["name"]))

	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 10)
	row.add_child(page)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	page.add_child(top)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UITheme.iron_frame(2))
	frame.custom_minimum_size = Vector2(124, 134)
	top.add_child(frame)
	portrait = TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	frame.add_child(portrait)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(names)
	title = Label.new()
	title.add_theme_font_override("font", UITheme.title_font())
	title.uppercase = true
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", UITheme.RUBRIC)
	names.add_child(title)
	where = Label.new()
	where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	where.add_theme_font_size_override("font_size", 16)
	where.add_theme_color_override("font_color", UITheme.INK_DIM)
	names.add_child(where)

	body_scroll = ScrollContainer.new()
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(body_scroll)
	body = RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("normal_font_size", 16)
	body.add_theme_font_size_override("italics_font_size", 17)
	body.add_theme_font_size_override("bold_font_size", 20)
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	body_scroll.add_child(body)

func _section(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UITheme.caps_font())
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", UITheme.RUBRIC)
	list.add_child(l)

func _entry_button(key: String, text: String) -> void:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = _group
	b.custom_minimum_size = Vector2(0, ROW_H)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.set_meta("name", text)
	b.pressed.connect(show_entry.bind(key))
	list.add_child(b)
	buttons[key] = b

## Opens the book, at a page if given ("class:knight", "monster:wolf"), and pauses the campaign.
func open(key := "") -> void:
	var w: World = game.world
	for k: String in buttons:
		var b: Button = buttons[k]
		var known := not k.begins_with("monster:") or Codex.monster_known(w, k.substr(8))
		b.disabled = not known
		b.text = String(b.get_meta("name")) if known else LOCKED
		b.tooltip_text = "" if known else "The company hasn't met one of these yet."
	if not visible:
		_speed_before = game.speed
		game.set_speed(0.0)
		game.set_mode("")
	visible = true
	if key == "" or not buttons.has(key) or (buttons[key] as Button).disabled:
		key = current if buttons.has(current) and not (buttons[current] as Button).disabled else "class:" + String(Codex.classes()[0])
	show_entry(key)

func close() -> void:
	if not visible:
		return
	visible = false
	game.set_speed(_speed_before)

func toggle() -> void:
	if visible:
		close()
	else:
		open()

## The book key for a unit on the map, or "" if the book has no page for it.
static func key_for(u: Unit) -> String:
	if u is Hero:
		return "class:" + u.type_id
	if u is Monster and Defs.MONSTERS.has(u.type_id):
		return "monster:" + u.type_id
	return ""

func show_entry(key: String) -> void:
	current = key
	var is_class := key.begins_with("class:")
	var id := key.substr(6 if is_class else 8)
	var e := Codex.class_entry(id) if is_class else Codex.monster_entry(id)
	var b: Button = buttons[key]
	b.button_pressed = true
	list_scroll.ensure_control_visible.call_deferred(b)
	title.text = e["name"]
	where.text = e["where"]
	var icons: Icons = game.hud.icons
	portrait.texture = icons.get_icon("portrait:%s:%s" % ["hero" if is_class else "monster", id])
	body.text = page_text(e)
	body_scroll.scroll_vertical = 0

## BBCode for a page: the lore, then each type tag with its strengths and weaknesses.
static func page_text(e: Dictionary) -> String:
	var t := "[i]%s[/i]\n\n" % e["lore"]
	t += "[font_size=22][color=%s][b]Typing[/b][/color][/font_size]\n" % UITheme.BB_RUBRIC
	for tag: Dictionary in e["tags"]:
		t += "[color=%s][b]%s[/b][/color]" % [UITheme.BB_RUBRIC, tag["name"]]
		if String(tag["desc"]) != "":
			t += "   [color=%s]%s[/color]" % [UITheme.BB_MUTED, tag["desc"]]
		t += "\n"
		for g: String in tag["good"]:
			t += "    [color=%s]Strong:[/color] %s\n" % [UITheme.BB_GOOD, g]
		for b: String in tag["bad"]:
			t += "    [color=%s]Weak:[/color] %s\n" % [UITheme.BB_BAD, b]
		for n: String in tag.get("notes", []):
			t += "    %s\n" % n
	return t.strip_edges()
