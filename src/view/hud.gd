class_name Hud
extends CanvasLayer
## The on-screen interface, laid out like a classic RTS: a framed sidebar on the right
## with the map, treasury and Build / Bounties / Heroes tabs of picture buttons; a unit
## card along the bottom; the Chronicle in the corner. Reads the World and changes it
## only through the same public calls a player would make.

const SIDEBAR_W := 326
const CARD_H := 178
const LOG_W := 506          # the Chronicle's width where there is room for it
const LOG_MIN_W := 380
const INFO_MIN_W := 230     # the least width the selection's description keeps beside its buttons
const GOAL_WORDS := {"flag": "on a bounty", "hunt": "hunting", "rest": "resting", "shop": "shopping", "repair": "at the smithy", "brawl": "brawling at the tavern", "drink": "drinking",
	"wander": "exploring", "prowl": "looking for a fight", "follow": "with their party", "patrol": "loitering", "flee": "fleeing!", "idle": "thinking", "train": "training", "study": "doing fieldwork",
	"support": "helping out", "visit": "visiting a village", "trade": "at the wagon", "open": "after a treasure chest", "rob": "digging up a grave"}

var game  # main.gd
var world: World:
	get: return game.world
var icons: Icons

var day_label: Label
var goal_label: Label
var game_over_stats: Label
var gold_label: Label
var tax_label: Label
var tax_slider: HSlider
var speed_buttons := {}
var tab_buttons := {}
var pages := {}
var build_buttons := {}
var flag_buttons := {}
var bounty_list: VBoxContainer
var life_orb: Orb
var morale_orb: Orb
var orb_figures: Array[TextureRect] = []
const ORB := 104
var roster_box: VBoxContainer
var fort_panel: FortPanel
var card: PanelContainer
var portrait: TextureRect
var info: RichTextLabel
var action_box: GridContainer
var action_scroll: ScrollContainer
var card_row: HBoxContainer
var portrait_frame: PanelContainer
var sidebar: PanelContainer
var top_bar: PanelContainer
var chronicle: PanelContainer
var help_scroll: ScrollContainer
var help_body: VBoxContainer
var log_label: RichTextLabel
var hint_label: Label
var alert_button: Button
var help_panel: PanelContainer
var game_over_panel: PanelContainer
var game_over_label: Label
var game_over_body: Label
var march_btn: Button
var muster_scroll: ScrollContainer
var muster_box: VBoxContainer
var new_campaign_btn: Button
var game_menu: GameMenu
var help_grid: GridContainer
var story_panel: StoryPanel
var mission_panel: PanelContainer
var mission_list: VBoxContainer
var _mission_sig := ""
var codex: CodexPanel
var inventory: InventoryPanel
var region_label: Label
var big_map: PanelContainer
var hud_root: Control
var region_timer := 0.0
var _settle_armed := ""

var _roster_sig := ""
var roster_sort: String = "default"
var roster_sort_desc: bool = true
const ROSTER_SORTS := [["default", "Order hired"], ["level", "Level"], ["class", "Class"], ["gold", "Gold carried"], ["health", "Health"], ["kills", "Kills"]]
var _bounty_sig := ""
var _actions_sig := ""
var _portrait_key := ""
var _log_count := -1

func _init(p_game) -> void:
	game = p_game
	layer = 2

# ---------------------------------------------------------------- layout

func build() -> void:
	icons = Icons.new()
	add_child(icons)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.make()
	add_child(root)
	hud_root = root
	_build_top_bar(root)
	_build_sidebar(root)
	_build_card(root)
	_build_missions(root)
	_build_chronicle(root)
	_build_help(root)
	_build_game_over(root)
	game_menu = GameMenu.new(game)
	root.add_child(game_menu)
	story_panel = StoryPanel.new(game)
	root.add_child(story_panel)
	codex = CodexPanel.new(game)
	root.add_child(codex)
	inventory = InventoryPanel.new(game)
	root.add_child(inventory)
	show_mode_hint("")
	show_tab("build")
	root.resized.connect(_fit_layout)
	top_bar.resized.connect(_fit_layout)
	sidebar.minimum_size_changed.connect(_fit_layout)
	card.resized.connect(_fit_actions)
	_fit_layout()

# ---------------------------------------------------------------- keeping it all on screen

## The window changed shape, or the interface or text size did: share the bottom edge between
## the Chronicle and the selection card, keep the side missions clear of the top bar, and keep
## the hotkey sheet inside the window.
func _fit_layout() -> void:
	var view := hud_root.size
	# Large text can make the sidebar's tabs wider than the sidebar: it widens to hold them.
	var side_w := maxf(SIDEBAR_W, sidebar.get_combined_minimum_size().x + 6.0)
	sidebar.offset_left = -side_w
	top_bar.offset_right = -side_w - 6
	card.offset_right = -side_w - 6
	hint_label.offset_right = -side_w - 6
	var log_w := clampf(view.x * 0.32, LOG_MIN_W, LOG_W)
	chronicle.offset_right = 6 + log_w
	card.offset_left = 6 + log_w + 8
	hint_label.offset_left = card.offset_left
	mission_panel.position.y = top_bar.position.y + top_bar.size.y + 6
	_place_orbs()
	_fit_help()
	_fit_actions()

## The globes sit on the card's top rim at its two ends, with their figures on the inside.
func _place_orbs() -> void:
	var view := hud_root.size
	var left := card.offset_left
	var right := view.x + card.offset_right
	var top := view.y + card.offset_top
	life_orb.position = Vector2(left - 4, top - ORB + 14)
	morale_orb.position = Vector2(right - ORB + 4, top - ORB + 14)
	var roomy := right - left > 520.0   # on a narrow window the figures step aside
	for i in orb_figures.size():
		var fig := orb_figures[i]
		fig.visible = roomy
		fig.position = Vector2(left + ORB - 14 if i == 0 else right - ORB - fig.size.x + 14, top - fig.size.y + 10)

## What the globes show: the life of whatever is selected (the Fort when nothing is), and the
## morale of the selected hero (the whole company's when it isn't a hero).
func _update_orbs() -> void:
	_place_orbs()   # the card grows when it has many buttons
	var u := world.get_unit(game.selected_id)
	if u == null or not u.alive:
		u = world.castle()
	var red := Color("3a8fd9") if Settings.get_bool("accessibility/colorblind") else Color("b3140c")
	if u != null:
		life_orb.set_level(u.hp / maxf(u.max_hp, 1.0), red)
		life_orb.tooltip_text = "Life: %d of %d\n%s" % [int(ceil(u.hp)), int(u.max_hp), "The Fort. If it falls, the act is lost." if u == world.castle() else u.display_name]
	var hero := u as Hero
	var blue := Color("e69f00") if Settings.get_bool("accessibility/colorblind") else Color("1f4fc4")
	if hero != null:
		morale_orb.set_level(hero.morale / 100.0, blue)
		morale_orb.tooltip_text = "Morale: %d of 100\n%s. Low morale makes a hero more likely to desert." % [int(hero.morale), hero.display_name]
	else:
		var hs := world.heroes()
		var sum := 0.0
		for h: Hero in hs:
			sum += h.morale
		var avg := sum / hs.size() if not hs.is_empty() else 0.0
		morale_orb.set_level(avg / 100.0, blue)
		morale_orb.tooltip_text = "Company morale: %d of 100\nThe average of every hero on your pay." % int(avg) if not hs.is_empty() else "Company morale\nNo heroes on your pay yet."

## The hotkey sheet is as big as its list, up to the size of the window. Past that it scrolls.
func _fit_help() -> void:
	var view := hud_root.size
	var want := help_body.get_combined_minimum_size()
	help_scroll.custom_minimum_size = Vector2(minf(want.x + 16, view.x - 60), minf(want.y, view.y - 110))

## The selection's buttons stand in as many columns as it takes to show them all, so long as
## the description beside them keeps a readable width. Past that the card stands taller, and
## past that the buttons scroll.
func _fit_actions() -> void:
	var live: Array[Control] = []
	for c in action_box.get_children():
		if not c.is_queued_for_deletion():
			live.append(c as Control)
	if live.is_empty():
		action_box.columns = 1
		portrait_frame.visible = true
		_set_card_height(CARD_H)
		return
	var cell := Vector2(action_box.custom_minimum_size.x, 1.0)
	for b in live:
		cell = cell.max(b.get_combined_minimum_size())
	var v_sep := action_box.get_theme_constant("v_separation")
	var h_sep := action_box.get_theme_constant("h_separation")
	var gap := card_row.get_theme_constant("separation")
	# On a narrow card the picture gives way before the words do.
	portrait_frame.visible = card_row.size.x >= 140.0 + INFO_MIN_W + cell.x + 2.0 * gap
	var room := card_row.size.x - 140.0 - INFO_MIN_W - 2.0 * gap
	var most := maxi(1, int((room + h_sep) / (cell.x + h_sep)))
	var chrome := card.get_theme_stylebox("panel").get_minimum_size().y
	var rows := maxi(1, int((CARD_H - chrome + v_sep) / (cell.y + v_sep)))
	action_box.columns = clampi(ceili(float(live.size()) / rows), 1, most)
	var need := ceili(float(live.size()) / action_box.columns)
	_set_card_height(need * (cell.y + v_sep) - v_sep + chrome)

func _set_card_height(want: float) -> void:
	var h := clampf(want, CARD_H, maxf(CARD_H, hud_root.size.y * 0.4))
	if is_equal_approx(card.offset_top, -h - 6.0):
		return
	card.offset_top = -h - 6.0
	hint_label.offset_top = -h - 40.0
	hint_label.offset_bottom = -h - 10.0

func _build_top_bar(root: Control) -> void:
	var top := PanelContainer.new()
	top_bar = top
	top.anchor_right = 1.0
	top.offset_right = -SIDEBAR_W - 6
	top.offset_left = 6
	top.offset_top = 6
	root.add_child(top)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	top.add_child(rows)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	rows.add_child(row)
	goal_label = Label.new()
	goal_label.mouse_filter = Control.MOUSE_FILTER_PASS
	goal_label.add_theme_color_override("font_color", UITheme.RUBRIC)
	goal_label.add_theme_font_size_override("font_size", 14)
	rows.add_child(goal_label)
	day_label = Label.new()
	day_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	day_label.clip_text = true   # large text (Settings) shortens the date rather than pushing Menu off the bar
	day_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	day_label.add_theme_font_override("font", UITheme.caps_font())
	day_label.add_theme_font_size_override("font_size", 19)
	day_label.tooltip_text = "Each day lasts a minute at normal speed. Monsters raid at night."
	day_label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(day_label)
	tax_label = Label.new()
	tax_label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(tax_label)
	tax_slider = HSlider.new()
	tax_slider.min_value = 0
	tax_slider.max_value = 50
	tax_slider.step = 5
	tax_slider.value = world.tax_rate * 100
	tax_slider.custom_minimum_size = Vector2(130, 24)
	tax_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tax_tip := "Tax rate. Villages pay more and the company takes this share of heroes' loot.\nAbove 20%, heroes lose loyalty every day, and disloyal heroes leave."
	tax_slider.tooltip_text = tax_tip
	tax_label.tooltip_text = tax_tip
	tax_slider.value_changed.connect(func(v): world.tax_rate = v / 100.0)
	row.add_child(tax_slider)
	row.add_child(VSeparator.new())
	var tips := {0.0: "Pause (%s)", 1.0: "Normal speed", 2.0: "Double speed", 4.0: "Quadruple speed"}
	for s in Hotkeys.SPEEDS:
		var b := Button.new()
		b.text = "II" if s == 0.0 else "%dx" % int(s)
		b.custom_minimum_size = Vector2(44, 0)
		b.toggle_mode = true
		b.button_pressed = s == 1.0
		b.tooltip_text = (tips[s] % "Space") if s == 0.0 else "%s. [ and ] change speed." % tips[s]
		b.pressed.connect(game.set_speed.bind(s))
		row.add_child(b)
		speed_buttons[s] = b
	var book := Button.new()
	book.text = "Book"
	book.tooltip_text = "The Captain's field book: lore and typing for every hero class and monster (%s)" % Hotkeys.name_of(Hotkeys.key("codex"))
	book.pressed.connect(func(): codex.toggle())
	row.add_child(book)
	var help := Button.new()
	help.text = "?"
	help.custom_minimum_size = Vector2(36, 0)
	help.tooltip_text = "Hotkeys and controls (F1)"
	help.pressed.connect(toggle_help)
	row.add_child(help)
	var menu := Button.new()
	menu.text = "Menu"
	menu.tooltip_text = "Save, load, or leave the campaign (Esc)"
	menu.pressed.connect(toggle_menu)
	row.add_child(menu)

func _build_sidebar(root: Control) -> void:
	var side := PanelContainer.new()
	sidebar = side
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.anchor_bottom = 1.0
	side.offset_left = -SIDEBAR_W
	side.offset_right = -6
	side.offset_top = 6
	side.offset_bottom = -6
	root.add_child(side)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	side.add_child(col)

	var title := Label.new()
	title.text = "Crown & Coin"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UITheme.logo_font())
	title.uppercase = true
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", UITheme.RUBRIC)
	col.add_child(title)

	var map_center := CenterContainer.new()
	col.add_child(map_center)
	var map_frame := PanelContainer.new()
	map_frame.add_theme_stylebox_override("panel", UITheme.iron_frame(0))
	map_center.add_child(map_frame)
	map_frame.add_child(Minimap.new(game))
	# Where the camera is looking, by name, and the way to the large map.
	var where := HBoxContainer.new()
	where.alignment = BoxContainer.ALIGNMENT_CENTER
	where.add_theme_constant_override("separation", 8)
	col.add_child(where)
	region_label = Label.new()
	region_label.add_theme_font_size_override("font_size", 14)
	region_label.mouse_filter = Control.MOUSE_FILTER_STOP
	where.add_child(region_label)
	var map_btn := Button.new()
	map_btn.text = "Map (%s)" % Hotkeys.name_of(Hotkeys.key("map"))
	map_btn.tooltip_text = "Open the large map: the regions and landmarks the company has found, by name."
	map_btn.focus_mode = Control.FOCUS_NONE
	map_btn.pressed.connect(toggle_big_map)
	where.add_child(map_btn)

	# The treasury: the sum written out large beside the company's wax seal.
	var treasury := HBoxContainer.new()
	treasury.alignment = BoxContainer.ALIGNMENT_CENTER
	treasury.add_theme_constant_override("separation", 10)
	treasury.tooltip_text = "The company war chest."
	treasury.mouse_filter = Control.MOUSE_FILTER_PASS
	col.add_child(treasury)
	var seal := TextureRect.new()
	seal.texture = UITheme.wax_seal()
	seal.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	treasury.add_child(seal)
	gold_label = Label.new()
	gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gold_label.add_theme_font_override("font", UITheme.title_font())
	gold_label.uppercase = true
	gold_label.add_theme_font_size_override("font_size", 30)
	gold_label.add_theme_color_override("font_color", UITheme.INK)
	gold_label.mouse_filter = Control.MOUSE_FILTER_PASS
	treasury.add_child(gold_label)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	col.add_child(tabs)
	for t in [["build", "Build", "Buildings for the company's march"], ["bounties", "Bounties", "Reward flags: the only orders heroes listen to"], ["heroes", "Heroes", "Everyone currently on your payroll (Tab cycles)"], ["fort", "Fort", "The Fort's rank, and the Captain's orders"]]:
		var b := Button.new()
		b.text = t[1]
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = t[2]
		b.pressed.connect(show_tab.bind(t[0]))
		tabs.add_child(b)
		tab_buttons[t[0]] = b

	var stack := Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(stack)

	# Build page
	var build_grid := GridContainer.new()
	build_grid.columns = 3
	build_grid.add_theme_constant_override("h_separation", 5)   # three cameos and a scroll bar fill the sidebar exactly
	build_grid.add_theme_constant_override("v_separation", 6)
	for t in Defs.BUILD_ORDER:
		var d: Dictionary = Defs.BUILDINGS[t]
		var key := Hotkeys.build_key_name(t)
		var b := _cameo(icons.get_icon("building:" + t), "%dg" % d["cost"], key, _build_tip(t), Vector2(92, 118), d["name"])
		b.pressed.connect(game.set_mode.bind("build:" + t))
		build_grid.add_child(b)
		build_buttons[t] = b
	var build_scroll := ScrollContainer.new()
	build_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	build_scroll.add_child(build_grid)
	pages["build"] = _page(stack, build_scroll)

	# Bounties page
	var bcol := VBoxContainer.new()
	var flag_grid := GridContainer.new()
	flag_grid.columns = 3
	flag_grid.add_theme_constant_override("h_separation", 4)
	for t in ["attack", "explore", "defend", "escort", "rescue", "keepout"]:
		var d: Dictionary = Defs.FLAG_TYPES[t]
		var b := _cameo(bounty_icon(t, 96), d["name"], Hotkeys.name_of(Hotkeys.flag_key(t)), _flag_tip(t), Vector2(68, 78))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # room for the name at large text sizes
		b.pressed.connect(game.set_mode.bind("flag:" + t))
		flag_grid.add_child(b)
		flag_buttons[t] = b
	bcol.add_child(flag_grid)
	var open_title := Label.new()
	open_title.text = "Open bounties"
	open_title.add_theme_color_override("font_color", UITheme.RUBRIC)
	open_title.add_theme_font_override("font", UITheme.title_font())
	open_title.uppercase = true
	open_title.add_theme_font_size_override("font_size", 20)
	bcol.add_child(open_title)
	var bscroll := ScrollContainer.new()
	bscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bcol.add_child(bscroll)
	bounty_list = VBoxContainer.new()
	bounty_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bscroll.add_child(bounty_list)
	pages["bounties"] = _page(stack, bcol)

	# Heroes page
	var hscroll := ScrollContainer.new()
	roster_box = VBoxContainer.new()
	roster_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hscroll.add_child(roster_box)
	var hcol := VBoxContainer.new()
	var sort_row := HBoxContainer.new()
	var sort_label := Label.new()
	sort_label.text = "Sort"
	sort_label.add_theme_color_override("font_color", UITheme.INK_DIM)
	sort_row.add_child(sort_label)
	var sort_pick := OptionButton.new()
	sort_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sort_pick.tooltip_text = "Order the roster by level, class, gold, health or kills."
	for sd: Array in ROSTER_SORTS:
		sort_pick.add_item(sd[1])
	sort_pick.item_selected.connect(func(i: int): roster_sort = ROSTER_SORTS[i][0]; _roster_sig = "")
	sort_row.add_child(sort_pick)
	var sort_dir := Button.new()
	sort_dir.text = "High first"
	sort_dir.tooltip_text = "Flip between highest-first and lowest-first (A to Z for class)."
	sort_dir.pressed.connect(func():
		roster_sort_desc = not roster_sort_desc
		sort_dir.text = "High first" if roster_sort_desc else "Low first"
		_roster_sig = "")
	sort_row.add_child(sort_dir)
	hcol.add_child(sort_row)
	hscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hcol.add_child(hscroll)
	pages["heroes"] = _page(stack, hcol)

	# Fort page
	var fscroll := ScrollContainer.new()
	fscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fort_panel = FortPanel.new(game)
	fort_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fscroll.add_child(fort_panel)
	pages["fort"] = _page(stack, fscroll)

func _page(stack: Control, content: Control) -> Control:
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	stack.add_child(content)
	return content

## A square picture button with a cost or name underneath and its hotkey in the corner.
## With a title, the title sits under the picture and the caption (the cost) below it.
func _cameo(tex: Texture2D, caption: String, key: String, tip: String, min_size := Vector2(94, 104), title := "") -> Button:
	var b := Button.new()
	b.custom_minimum_size = min_size
	b.tooltip_text = tip
	b.add_theme_stylebox_override("normal", UITheme.iron_frame())
	var pic := TextureRect.new()
	pic.texture = tex
	b.set_meta("pic", pic)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 4
	pic.offset_right = -4
	pic.offset_top = 6
	pic.offset_bottom = -38 if title != "" else -20
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	if title != "":
		var name_label := Label.new()
		name_label.text = title
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.clip_text = true
		name_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		name_label.offset_left = 2
		name_label.offset_right = -2
		name_label.offset_top = -39
		name_label.offset_bottom = -21
		name_label.add_theme_font_size_override("font_size", 13)
		name_label.add_theme_color_override("font_color", UITheme.PARCH_TEXT)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(name_label)
	var cap := Label.new()
	cap.text = caption
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.clip_text = true
	cap.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	cap.offset_top = -22
	cap.offset_bottom = -3
	cap.add_theme_font_size_override("font_size", 15)
	cap.add_theme_color_override("font_color", UITheme.GILT)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(cap)
	var k := Label.new()
	k.text = key
	k.position = Vector2(7, 3)
	k.add_theme_font_override("font", UITheme.caps_font())
	k.add_theme_font_size_override("font_size", 13)
	k.add_theme_color_override("font_color", UITheme.PARCH_DIM)
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(k)
	b.set_meta("key_label", k)
	return b

func _build_tip(t: String) -> String:
	var d: Dictionary = Defs.BUILDINGS[t]
	var key := Hotkeys.build_key_name(t)
	return "%s%s\nCost: %d gold\n\n%s" % [d["name"], "  (%s)" % key if key != "" else "", d["cost"], d["desc"]]

func _flag_tip(t: String) -> String:
	var d: Dictionary = Defs.FLAG_TYPES[t]
	var tip := "%s flag  (%s)\n%s: %d gold\n\n%s" % [d["name"], Hotkeys.name_of(Hotkeys.flag_key(t)), "Cost" if t == "keepout" else "Default reward", d["default_reward"], d["desc"]]
	if t in ["attack", "explore", "defend"]:
		tip += "\n\nShortcut: double-click %s." % {"attack": "a monster or lair", "explore": "unexplored land", "defend": "your building or hero"}[t]
	return tip

func _build_card(root: Control) -> void:
	card = PanelContainer.new()
	card.anchor_top = 1.0
	card.anchor_bottom = 1.0
	card.anchor_right = 1.0
	card.offset_left = LOG_W + 14
	card.offset_right = -SIDEBAR_W - 6
	card.offset_top = -CARD_H - 6
	card.offset_bottom = -6
	root.add_child(card)
	var row := HBoxContainer.new()
	card_row = row
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UITheme.iron_frame(2))
	frame.custom_minimum_size = Vector2(140, 140)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait_frame = frame
	row.add_child(frame)
	portrait = TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(portrait)
	info = RichTextLabel.new()
	info.bbcode_enabled = true
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.scroll_active = true   # a long card scrolls rather than spilling past the frame
	info.add_theme_font_size_override("normal_font_size", 14)
	row.add_child(info)
	# The buttons: in columns when there are many (see _fit_actions), and scrolling past that
	# rather than running off the bottom of the window.
	action_scroll = ScrollContainer.new()
	action_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(action_scroll)
	action_box = GridContainer.new()
	action_box.columns = 1
	action_box.custom_minimum_size = Vector2(170, 0)
	action_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_box.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	action_scroll.add_child(action_box)

	hint_label = Label.new()
	hint_label.anchor_top = 1.0
	hint_label.anchor_bottom = 1.0
	hint_label.anchor_right = 1.0
	hint_label.offset_left = LOG_W + 14
	hint_label.offset_right = -SIDEBAR_W - 6
	hint_label.offset_top = -CARD_H - 40
	hint_label.offset_bottom = -CARD_H - 10
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_color_override("font_color", Color("f3e6c5"))
	hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	hint_label.add_theme_constant_override("outline_size", 5)
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hint_label)

	# Two globes ride the card's top corners, each with a bronze figure beside it: life on the
	# left, morale on the right.
	life_orb = Orb.new(Color("b3140c"), ORB)
	morale_orb = Orb.new(Color("1f4fc4"), ORB)
	for o: Orb in [life_orb, morale_orb]:
		root.add_child(o)
	for pair: Array in [["knight", 28.0], ["mage", -28.0]]:
		var fig := TextureRect.new()
		fig.texture = icons.statue(String(pair[0]), float(pair[1]))
		fig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fig.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fig.size = Vector2(76, 126)
		fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(fig)
		orb_figures.append(fig)

	alert_button = Button.new()
	alert_button.anchor_top = 1.0
	alert_button.anchor_bottom = 1.0
	alert_button.anchor_left = 0.5
	alert_button.anchor_right = 0.5
	alert_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	alert_button.add_theme_stylebox_override("normal", UITheme.bevel(Color("9c2f22"), Color("ef7a66")))
	alert_button.add_theme_stylebox_override("hover", UITheme.bevel(Color("b83a2a"), Color("ffd9cf")))
	alert_button.add_theme_stylebox_override("pressed", UITheme.bevel(Color("b83a2a"), Color("ffd9cf")))
	alert_button.tooltip_text = "Select this hero and jump the camera to them."
	alert_button.pressed.connect(func(): game.go_to_alert())
	alert_button.visible = false
	root.add_child(alert_button)

## Open side missions, under the top bar: what each asks and how long is left. Click one to read
## its letter and look at where it is. Hidden when there are none.
func _build_missions(root: Control) -> void:
	mission_panel = PanelContainer.new()
	mission_panel.offset_left = 6
	mission_panel.offset_top = 92
	mission_panel.custom_minimum_size = Vector2(330, 0)
	mission_panel.visible = false
	root.add_child(mission_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	mission_panel.add_child(col)
	var title := Label.new()
	title.text = "Side missions"
	title.add_theme_color_override("font_color", UITheme.RUBRIC)
	title.add_theme_font_override("font", UITheme.title_font())
	title.uppercase = true
	title.add_theme_font_size_override("font_size", 18)
	col.add_child(title)
	mission_list = VBoxContainer.new()
	mission_list.add_theme_constant_override("separation", 3)
	col.add_child(mission_list)

func _update_missions() -> void:
	var open := Missions.active(world) if not world.game_over else []
	var sig := ""
	for m: Dictionary in open:
		sig += "%s:%d:%d;" % [m["key"], int(m["have"]), Missions.days_left(world, m)]
	mission_panel.visible = not open.is_empty()
	if sig == _mission_sig:
		return
	_mission_sig = sig
	for c in mission_list.get_children():
		c.queue_free()
	for m: Dictionary in open:
		var d := Defs.side_mission(String(m["key"]))
		var left := Missions.days_left(world, m)
		var goal := Missions.text(world, m, "goal")
		if Missions.progress(m) != "":
			goal += " (%s)" % Missions.progress(m)
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(310, 0)
		b.text = "%s%s\n%s" % [d["title"], "" if left < 0 else ("  ·  last day" if left <= 1 else "  ·  %d days" % left), goal]
		b.add_theme_font_size_override("font_size", 13)
		b.tooltip_text = "%s\n\nReward: %s.\n\nClick to read the letter and see where it is." % [Missions.text(world, m, "how"), Missions.reward_text(d)]
		b.pressed.connect(game.open_mission.bind(String(m["key"])))
		mission_list.add_child(b)

func _build_chronicle(root: Control) -> void:
	var logp := PanelContainer.new()
	chronicle = logp
	logp.anchor_top = 1.0
	logp.anchor_bottom = 1.0
	logp.offset_top = -CARD_H - 6
	logp.offset_bottom = -6
	logp.offset_left = 6
	logp.offset_right = 6 + LOG_W
	root.add_child(logp)
	var col := VBoxContainer.new()
	logp.add_child(col)
	var title := Label.new()
	title.text = "The Company Chronicle"
	title.add_theme_color_override("font_color", UITheme.RUBRIC)
	title.add_theme_font_override("font", UITheme.title_font())
	title.uppercase = true
	title.add_theme_font_size_override("font_size", 22)
	col.add_child(title)
	log_label = RichTextLabel.new()
	log_label.bbcode_enabled = true
	log_label.scroll_following = true
	log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_label.add_theme_font_size_override("normal_font_size", 15)
	col.add_child(log_label)

func _build_help(root: Control) -> void:
	help_panel = PanelContainer.new()
	help_panel.set_anchors_preset(Control.PRESET_CENTER)
	help_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	help_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	help_panel.add_theme_stylebox_override("panel", UITheme.parchment_panel(18))
	help_panel.visible = false
	root.add_child(help_panel)
	var col := VBoxContainer.new()
	help_panel.add_child(col)
	var title := Label.new()
	title.text = "Hotkeys and controls"
	title.add_theme_font_override("font", UITheme.title_font())
	title.uppercase = true
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UITheme.RUBRIC)
	col.add_child(title)
	help_scroll = ScrollContainer.new()
	col.add_child(help_scroll)
	col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_scroll.add_child(col)
	help_body = col
	help_grid = GridContainer.new()
	help_grid.columns = 2
	help_grid.add_theme_constant_override("h_separation", 24)
	col.add_child(help_grid)
	_fill_help()
	var mouse := Label.new()
	mouse.text = "\nDouble-click unexplored land to post an Explore flag, a monster or lair for Attack,\nor your own building or hero for Defend."
	mouse.add_theme_color_override("font_color", UITheme.INK_DIM)
	col.add_child(mouse)
	var jobs := Label.new()
	jobs.text = "Side missions come up as an act goes on and are listed under the top bar. They are optional:\nclick one to read its letter, then answer it with bounties like anything else."
	jobs.add_theme_color_override("font_color", UITheme.INK_DIM)
	col.add_child(jobs)
	var saves := Label.new()
	saves.text = "Your campaign is autosaved when you close the game, and on the schedule in Settings.\nEsc or the Menu button saves to a slot, loads one, changes settings, or starts a new campaign."
	saves.add_theme_color_override("font_color", UITheme.INK_DIM)
	col.add_child(saves)

func _build_game_over(root: Control) -> void:
	game_over_panel = PanelContainer.new()
	game_over_panel.set_anchors_preset(Control.PRESET_CENTER)
	game_over_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	game_over_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	game_over_panel.visible = false
	root.add_child(game_over_panel)
	var col := VBoxContainer.new()
	game_over_panel.add_child(col)
	col.add_theme_constant_override("separation", 8)
	game_over_label = Label.new()
	game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_label.add_theme_font_override("font", UITheme.title_font())
	game_over_label.uppercase = true
	game_over_label.add_theme_font_size_override("font_size", 30)
	game_over_label.add_theme_color_override("font_color", UITheme.RUBRIC)
	col.add_child(game_over_label)
	game_over_body = Label.new()
	game_over_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	game_over_body.custom_minimum_size = Vector2(580, 0)
	game_over_body.add_theme_color_override("font_color", UITheme.INK)
	game_over_body.visible = false
	col.add_child(game_over_body)
	game_over_stats = Label.new()
	game_over_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(game_over_stats)
	# The muster: tick who marches on with the Captain.
	muster_scroll = ScrollContainer.new()
	muster_scroll.custom_minimum_size = Vector2(580, 230)
	muster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	muster_scroll.visible = false
	col.add_child(muster_scroll)
	muster_box = VBoxContainer.new()
	muster_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	muster_box.add_theme_constant_override("separation", 2)
	muster_scroll.add_child(muster_box)
	march_btn = Button.new()
	march_btn.custom_minimum_size = Vector2(0, 44)
	march_btn.add_theme_font_size_override("font_size", 17)
	march_btn.visible = false
	march_btn.pressed.connect(func(): game.march_on())
	col.add_child(march_btn)
	new_campaign_btn = Button.new()
	new_campaign_btn.text = "Begin a new campaign"
	new_campaign_btn.pressed.connect(func(): game.new_reign())
	col.add_child(new_campaign_btn)
	var title_screen := Button.new()
	title_screen.text = "Back to the title screen"
	title_screen.pressed.connect(func(): game.to_main_menu())
	col.add_child(title_screen)

# ---------------------------------------------------------------- called by main.gd

func _fill_help() -> void:
	for c in help_grid.get_children():
		help_grid.remove_child(c)
		c.queue_free()
	for r in Hotkeys.help_rows():
		var k := Label.new()
		k.text = r[0]
		k.add_theme_color_override("font_color", UITheme.RUBRIC)
		help_grid.add_child(k)
		var v := Label.new()
		v.text = r[1]
		help_grid.add_child(v)
	if help_scroll != null and hud_root != null:
		_fit_help.call_deferred()

## Keys rebound or flag colours changed in Settings: bring the labels, tips and icons up to date.
func settings_changed(k: String) -> void:
	if k == "keys" or k == "accessibility/colorblind" or k.begins_with("controls"):
		for t in build_buttons:
			var b: Button = build_buttons[t]
			(b.get_meta("key_label") as Label).text = Hotkeys.build_key_name(t)
			b.tooltip_text = _build_tip(t)
		for t in flag_buttons:
			var b: Button = flag_buttons[t]
			(b.get_meta("key_label") as Label).text = Hotkeys.name_of(Hotkeys.flag_key(t))
			b.tooltip_text = _flag_tip(t)
			(b.get_meta("pic") as TextureRect).texture = bounty_icon(t, 96)
		_fill_help()
		_bounty_sig = ""
		_actions_sig = ""
		_portrait_key = ""

func show_tab(name: String) -> void:
	for k in pages:
		pages[k].visible = k == name
		tab_buttons[k].button_pressed = k == name

## The large map, in the middle of the screen. It doesn't pause anything or take the keyboard:
## the camera still pans under it, and a click on it moves the view.
func toggle_big_map() -> void:
	if big_map == null:
		big_map = PanelContainer.new()
		big_map.add_theme_stylebox_override("panel", UITheme.iron_frame(6))
		big_map.set_anchors_preset(Control.PRESET_CENTER)
		big_map.grow_horizontal = Control.GROW_DIRECTION_BOTH
		big_map.grow_vertical = Control.GROW_DIRECTION_BOTH
		big_map.offset_left = -SIDEBAR_W * 0.5
		big_map.offset_right = -SIDEBAR_W * 0.5
		big_map.add_child(Minimap.new(game, true))
		big_map.visible = false
		hud_root.add_child(big_map)
	big_map.visible = not big_map.visible

## The name of the country under the middle of the screen, and how things stand there.
func _update_region_label() -> void:
	var w: World = game.world
	var at := Vector2(game.cam_target.x, game.cam_target.z)
	var reg := w.region_data(w.region_at(at))
	var known: bool = reg["found"] or w.is_explored(Vector2i(at))
	var text: String = reg["name"] if known else "Uncharted country"
	text = text.substr(0, 1).to_upper() + text.substr(1)
	if region_label.text != text:
		region_label.text = text
	var lairs := w.lairs_in(reg["id"]).filter(func(l): return w.is_explored(Vector2i(l.pos)))
	var state := "Quiet: no lair stands here, and its villages grow faster." if reg["quiet"] else ("%d known lair%s." % [lairs.size(), "" if lairs.size() == 1 else "s"])
	region_label.tooltip_text = "%s. %s" % [text, state] if known else "Nobody from the company has been here yet."

func toggle_help() -> void:
	help_panel.visible = not help_panel.visible
	_fit_help()

func toggle_menu() -> void:
	if codex.visible:
		codex.close()
	elif inventory.visible:
		inventory.close()
	elif story_panel.visible:
		story_panel.close()
	elif game_menu.visible:
		game_menu.back_or_close()
	else:
		help_panel.visible = false
		game_menu.open()

func menu_open() -> bool:
	return (game_menu != null and game_menu.visible) or (story_panel != null and story_panel.visible) or (codex != null and codex.visible) or (inventory != null and inventory.visible)

func show_mode_hint(m: String) -> void:
	var cancel := "Long-press to cancel" if game.touch_used else "Right-click to cancel"
	if m == "":
		hint_label.text = ""
	elif m.begins_with("build:"):
		hint_label.text = ("Place the %s near the fort. %s." % [Defs.BUILDINGS[m.substr(6)]["name"], cancel]) + ("" if game.touch_used else " Hold Shift to place several.")
	elif m.begins_with("power:"):
		var pd := Powers.power_of(world.get_unit(int(m.substr(6))) as Building)
		var ptips := {"point": "Click the spot.", "building": "Click one of your buildings.", "monster": "Click a monster.", "lair": "Click a lair the company has found.", "friend": "Click one of your heroes or buildings."}
		var ptip: String = ptips.get(String(pd.get("target", "point")), "Click the spot.")
		if game.touch_used:
			ptip = ptip.replace("Click", "Tap")
		hint_label.text = "%s (%dg): %s %s." % [pd.get("name", ""), int(pd.get("cost", 0)), ptip, cancel]
	elif m.begins_with("order:"):
		var od: Dictionary = Defs.ORDERS[m.substr(6)]
		var otip := "Click one of your heroes." if od["target"] == "hero" else "Click where it should land."
		if game.touch_used:
			otip = otip.replace("Click", "Tap")
		hint_label.text = "%s (%dg): %s %s." % [od["name"], int(od["cost"]), otip, cancel]
	else:
		var tips := {"attack": "Click a monster or lair.", "explore": "Click somewhere in the fog.", "defend": "Click one of your buildings or heroes.", "escort": "Click a village. A caravan will leave the fort for it, and pays more the farther it goes.", "rescue": "Click a wounded hero.", "keepout": "Click the ground heroes should stay away from."}
		var tip: String = tips[m.substr(5)]
		if game.touch_used:
			tip = tip.replace("Click", "Tap")
		hint_label.text = "%s flag: %s %s." % [Defs.FLAG_TYPES[m.substr(5)]["name"], tip, cancel]

func set_speed_buttons(s: float) -> void:
	for k in speed_buttons:
		speed_buttons[k].button_pressed = is_equal_approx(k, s)

## Runs the action button for a hotkey on the current selection, if there is one.
func press_action(id: String) -> bool:
	for b in action_box.get_children():
		if b.get_meta("action", "") == id and not b.disabled:
			b.emit_signal("pressed")
			return true
	return false

# ---------------------------------------------------------------- per-frame refresh

func refresh() -> void:
	region_timer -= get_process_delta_time()
	if region_timer <= 0.0:
		region_timer = 0.3
		_update_region_label()
	var tod := world.time_of_day()
	var clock := "Night" if world.is_night() else ("Morning" if tod < 0.35 else ("Afternoon" if tod < 0.6 else "Evening"))
	var sd := world.season_data()
	day_label.text = "Day %d  ·  %s, Year %d  ·  %s  ·  %d heroes" % [world.day_number(), sd["name"], world.year(), clock, world.heroes().size()]
	var effects := {"Spring": "Lairs breed faster and villages grow quickly.", "Summer": "Good travelling weather.",
		"Autumn": "Harvest: villages pay half again as much tax.", "Winter": "Travel is slow, villages pay less, and lairs breed slowly."}
	day_label.tooltip_text = "Each day lasts a minute at normal speed. Monsters raid at night.\nSeasons last %d days. %s: %s" % [Defs.SEASON_DAYS, sd["name"], effects[sd["name"]]]
	gold_label.text = "%s gold" % _thousands(world.gold)
	gold_label.get_parent().tooltip_text = "The company war chest.\n%s gold is waiting in strongboxes around the map for the tax collectors." % _thousands(world.uncollected())
	tax_label.text = "Tax %d%%" % int(world.tax_rate * 100)
	var alert_hero := world.get_unit(game.alert_hero_id) if game.alert_hero_id != 0 else null
	alert_button.visible = game.alert_timer > 0.0 and alert_hero != null and alert_hero.alive
	if alert_button.visible:
		alert_button.text = "%s  ·  Go to hero" % game.alert_text
		alert_button.offset_top = hint_label.offset_top - 44
		alert_button.offset_bottom = hint_label.offset_top - 6
		alert_button.offset_left = -170
		alert_button.offset_right = 170
	if game.toast_timer > 0.0:
		hint_label.text = game.toast
	elif hint_label.text == game.toast:
		show_mode_hint(game.mode)
	for t in build_buttons:
		build_buttons[t].disabled = world.gold < Defs.BUILDINGS[t]["cost"]
	if world.log_entries.size() != _log_count:
		_log_count = world.log_entries.size()
		var lines: Array[String] = []
		for e in world.log_entries.slice(maxi(0, _log_count - 40)):
			lines.append("[color=#c9b47a]Day %d.[/color] %s" % [e["day"], e["text"]])
		log_label.text = "\n".join(lines)
	_update_card()
	_update_orbs()
	_update_actions()
	_update_roster()
	_update_bounties()
	if pages["fort"].visible:
		fort_panel.refresh()
	_update_goal()
	_update_missions()
	if world.game_over and not game_over_panel.visible:
		_show_game_over()

## The end of an act or of the campaign: what happened, and what comes next.
func _show_game_over() -> void:
	game_over_panel.visible = true
	var st := world.stats
	var tally := "%s slain, %s cleared, %s fallen, %s paid." % [
		_count(st["monster_kills"], "monster"), _count(st["lairs_cleared"], "lair"), _count(st["hero_deaths"], "hero", "heroes"),
		_count(st["bounties_paid"], "bounty", "bounties")]
	var jobs := int(st.get("missions_done", 0))
	if jobs > 0:
		tally += " %s done." % _count(jobs, "side mission")
	game_over_label.add_theme_color_override("font_color", UITheme.RUBRIC if world.victory else UITheme.INK)
	march_btn.visible = world.act_won()
	game_over_body.visible = false
	if world.act_won():
		var nxt := Defs.act(world.act + 1)
		game_over_label.text = "  Act %s won: %s  " % [StoryPanel.roman(world.act), world.act_data()["title"]]
		game_over_body.text = "%s\n\n%s" % [world.game_over_reason, Defs.act_text(world.act, "outro")]
		game_over_body.visible = true
		game_over_stats.text = tally
		_fill_muster()
		march_btn.text = "March on to Act %s: %s" % [StoryPanel.roman(world.act + 1), nxt["title"]]
		new_campaign_btn.text = "Abandon this campaign and begin a new one"
		return
	muster_scroll.visible = false
	new_campaign_btn.text = "Begin a new campaign"
	if world.victory and world.ending != "":
		var e: Dictionary = Defs.ENDINGS[world.ending]
		game_over_label.text = "  %s  " % e["title"]
		game_over_body.text = "%s\n\n%s" % [e["text"], Defs.CAMPAIGN_EPILOGUE]
		game_over_body.visible = true
		var c := world.campaign
		game_over_stats.text = "The campaign took %d days over %d acts: %s slain, %s cleared, %s fallen, %s paid." % [
			int(c.get("days", 0)) + world.day_number(), world.act,
			_count(int(c.get("monster_kills", 0)) + st["monster_kills"], "monster"), _count(int(c.get("lairs_cleared", 0)) + st["lairs_cleared"], "lair"),
			_count(int(c.get("hero_deaths", 0)) + st["hero_deaths"], "hero", "heroes"), _count(int(c.get("bounties_paid", 0)) + st["bounties_paid"], "bounty", "bounties")]
		var all_jobs := int(c.get("missions_done", 0)) + jobs
		if all_jobs > 0:
			game_over_stats.text += " %s done along the way." % _count(all_jobs, "side mission")
		return
	game_over_label.text = "  %s  " % (world.game_over_reason if world.game_over_reason != "" else "The campaign has ended on day %d." % world.day_number())
	game_over_stats.text = tally + ("\nThe roads are safe, and the taverns will be busy for a month." if world.victory else "")

## The muster screen: every hero who could march on, with the Captain's pick ticked.
func _fill_muster() -> void:
	for c in muster_box.get_children():
		muster_box.remove_child(c)
		c.queue_free()
	var cands := world.muster_candidates()
	var picked := world.march_pick_ids()
	var limit := world.march_limit()
	muster_scroll.visible = not cands.is_empty()
	var story: Array = world.story_heroes().map(func(h): return h.display_name)
	var head := Label.new()
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size = Vector2(560, 0)
	head.add_theme_color_override("font_color", UITheme.INK)
	if cands.is_empty():
		head.text = ("Marching on with the Captain: %s." % ", ".join(story)) if not story.is_empty() else "Nobody is left to march on but the Captain."
		game_over_stats.text += "\n" + head.text
		head.free()
		return
	head.text = "Pick up to %d heroes to march on (%d picked).%s The rest wait on the Veterans' Roll, to be rehired in a later act." % [
		limit, picked.size(), (" %s always come%s." % [", ".join(story), "s" if story.size() == 1 else ""]) if not story.is_empty() else ""]
	muster_box.add_child(head)
	for h: Hero in cands:
		var cb := CheckBox.new()
		cb.button_pressed = picked.has(h.id)
		cb.disabled = not cb.button_pressed and picked.size() >= limit
		cb.text = muster_line(h)
		cb.tooltip_text = _gear_plain(h)
		cb.add_theme_font_size_override("font_size", 13)
		cb.set_meta("hero_id", h.id)
		cb.toggled.connect(func(_on: bool):
			world.toggle_march(h.id)
			_fill_muster.call_deferred())
		muster_box.add_child(cb)

## One hero on the muster screen: level, class, skills and friends.
func muster_line(h: Hero) -> String:
	var t := "%s, Lv %d %s" % [h.display_name, h.level, h.class_title()]
	if not h.skills.is_empty():
		t += "  ·  " + ", ".join(h.skills.map(func(k): return String(Defs.SKILLS[k]["name"]) if Defs.SKILLS.has(k) else String(k)))
	var friends: Array[String] = []
	for oid in h.relations:
		var o := world.get_unit(int(oid))
		if o is Hero and o.alive and Defs.support_rank(float(h.relations[oid])) >= 1:
			friends.append(o.display_name)
	if not friends.is_empty():
		t += "  ·  friends: " + ", ".join(friends)
	return t

## A hero's weapon and armour, as plain text for a tooltip.
func _gear_plain(h: Hero) -> String:
	var kit: Array[String] = []
	if h.weapon_item != "":
		kit.append(Hero.item_name(h.weapon_item))
	for slot in h.gear_slots:
		kit.append(Hero.item_name(String(h.gear_slots[slot])))
	return "Gear: " + (", ".join(kit) if not kit.is_empty() else "nothing to speak of")

## What a hero is up to, in a couple of words. A warden or a rider on their rounds is on patrol;
## everyone else with nothing on is loitering.
static func goal_words(h: Hero) -> String:
	if h.goal == "patrol" and String(h.temperament().get("patrol", "town")) in ["works", "range"]:
		return "on patrol"
	return GOAL_WORDS.get(h.goal, h.goal)

static func _count(n: int, one: String, many := "") -> String:
	return "%d %s" % [n, one if n == 1 else (many if many != "" else one + "s")]

## The act's goal, the warband clock and the act's own rule, in the top bar.
func _update_goal() -> void:
	if world.game_over:
		goal_label.text = ""
		return
	var head := "Act %s  ·  " % StoryPanel.roman(world.act)
	var t := ""
	var tip := ""
	var lord := world.boss()
	var hold := world.hold()
	if world.dragon_awake and lord != null:
		t = "Goal: settle %s's account. Slay her, or select her to pay (%dg) or hire her (%dg)" % [lord.display_name.get_slice(",", 0), Defs.DEBT_PAY, world.hire_cost()]
		tip = "%s is awake at the %s. Slay her for the classic ending, pay the debt (%d gold) to let her sleep, or, if Princess Elowen is still with the company, hire her (%d gold).\nSelect her or the fort to pay or hire." % [
			lord.display_name, world.hold_name(), Defs.DEBT_PAY, world.hire_cost()]
	elif lord != null:
		t = "Goal: slay %s at %s" % [lord.display_name, world.hold_name()]
		if hold == null:
			t = "Goal: slay %s. The %s is razed; they stand alone." % [lord.display_name, world.hold_name()]
		elif world.day_number() >= Defs.WARBAND_START_DAY - 3:
			var days := world.next_warband_day - world.day_number()
			t += "  ·  Next warband %s" % ("tonight" if days <= 0 else ("in %d day%s" % [days, "" if days == 1 else "s"]))
		tip = ("%s holds %s at the far edge of the map. Slay them to win the act.\n" % [lord.display_name, world.hold_name()]
			+ "Heroes below level %d won't take a bounty on them. Those who do gather out of reach and charge together, %d at a time.\n" % [Defs.BOSS_MIN_LEVEL, Defs.BOSS_MUSTER]
			+ ("From day %d the stronghold sends a warband against the nearest settlement every %d nights, bigger each time. Raze it to stop them." % [Defs.WARBAND_START_DAY, Defs.WARBAND_EVERY] if hold != null else "With the stronghold razed, no more warbands will come, and %s no longer recovers between fights." % lord.display_name))
	elif world.marks_total > 0:
		t = "Goal: raze the Cinder Vaults and recover the Sovereign Marks (%d of %d)" % [world.marks_recovered, world.marks_total]
		tip = "Each Cinder Vault hides a Sovereign Mark. Post Attack bounties on them; raze them all to win the act. Every Mark recovered slows Morvaunt's interest."
	else:
		goal_label.text = ""
		return
	var rate := world.interest_rate()
	if rate > 0.0:
		var due := world.interest_due_in()
		t += "  ·  Interest %d%% %s" % [int(round(rate * 100.0)), "due tomorrow" if due <= 1 else "in %d days" % due]
		tip += "\n\nMorvaunt is calling in the debt: every %d days, %d%% of the war chest above %d gold turns to cinders. Spend it before she takes it." % [Defs.INTEREST_EVERY, int(round(rate * 100.0)), Defs.INTEREST_FLOOR]
	if world.act_data().get("rule", "") == "lances":
		tip += "\n\nThe Gilded Lances poach any Attack bounty that no hero has taken within %d days, and keep the reward." % Defs.LANCES_POACH_DAYS
	if world.act_data().get("outlawed", false):
		tip += "\n\nThe company is outlawed: the fort earns nothing. Only villages pay."
	goal_label.text = head + t
	goal_label.tooltip_text = tip

static func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out

func _icon_key_for(u: Unit) -> String:
	if u is Hero: return Icons.hero_key(u)
	if u is Monarch: return "hero:monarch"
	if u is Monster: return "monster:" + u.type_id
	if u is Building: return "building:" + u.type_id
	if u is Lair: return "lair:" + u.type_id
	if u is Caravan: return "caravan:"
	if u is TaxCollector: return "collector:"
	if u is Treasure: return "treasure:%s:%d:%d" % [u.type_id, u.level, 1 if u.opened else 0]
	return ""

func _update_card() -> void:
	var key := ""
	var f: RewardFlag = world.flags.get(game.selected_flag_id)
	var u := world.get_unit(game.selected_id)
	if f != null and f.active:
		key = "flag:" + Settings.flag_hex(f.type)
	elif u != null and u.alive:
		key = _icon_key_for(u)
	else:
		key = "building:castle"
	if key.begins_with("hero:") or key.begins_with("monster:") or key.begins_with("collector:"):
		key = "portrait:" + key
	if key != _portrait_key:
		_portrait_key = key
		portrait.texture = icons.get_icon(key)
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# Names and titles in the card are set large in blackletter.
	info.text = _selection_text().replace("[b]", "[font_size=20][color=%s][b]" % UITheme.BB_RUBRIC).replace("[/b]", "[/b][/color][/font_size]")

func _bar(value: float, max_value: float, color: String, width := 14) -> String:
	var n := int(round(clampf(value / maxf(max_value, 1.0), 0.0, 1.0) * width))
	return "[color=%s]%s[/color][color=#2b2622]%s[/color]" % [color, "█".repeat(n), "█".repeat(width - n)]

func _selection_text() -> String:
	var f: RewardFlag = world.flags.get(game.selected_flag_id)
	if f != null and f.active:
		var who: Array[String] = []
		for id in f.assigned:
			var h = world.get_unit(id)
			if h: who.append(h.display_name)
		if f.type == "keepout":
			return "[b]%s[/b]\nHeroes inside now: %d\n\n[color=#9c907a]%s[/color]" % [f.label(world), Fort.heroes_inside(world, f), Defs.FLAG_TYPES["keepout"]["desc"]]
		var t := "[b]%s[/b]\nReward: [color=#c9b47a]%d gold[/color]\n" % [f.label(world), f.reward]
		t += FortPanel.takers_line(f)
		if f.type == "defend":
			t += "Ends on day %.1f\n" % f.expires_day
		t += "Taken by: %s\n\n[color=#9c907a]%s[/color]" % [", ".join(who) if who.size() > 0 else "[i]nobody yet[/i]", Defs.FLAG_TYPES[f.type]["desc"]]
		return t
	var u := world.get_unit(game.selected_id)
	if u == null or not u.alive:
		var how := "Double-tap the map to post a bounty. Long-press anything to learn what it is." if game.touch_used else "Press F1 for hotkeys. Double-click the map to post a bounty."
		return "[b]The Captain[/b]\nYou can't command heroes. Post bounties and they'll decide whether you're worth their time.\n\n[color=#9c907a]%s[/color]" % how
	if u is Hero:
		var h: Hero = u
		var traits: Array[String] = []
		for tr in h.traits:
			traits.append("[hint=\"%s\"]%s[/hint]" % [Defs.TRAITS[tr]["desc"], Defs.TRAITS[tr]["name"]])
		var friends: Array[String] = []
		for oid in h.relations:
			var o = world.get_unit(oid)
			if o == null or not o.alive: continue
			var rel: float = h.relations[oid]
			var rank := Defs.support_rank(rel)
			if rank > 0: friends.append("[hint=\"Support %s: +%d hit, +%d dodge, +%d crit when fighting side by side.\"][color=#6fdc5a]%s (support %s)[/color][/hint]" % [
				Defs.SUPPORT_LETTERS[rank], rank * Defs.SUPPORT_HIT, rank * Defs.SUPPORT_DODGE, rank * Defs.SUPPORT_CRIT, o.display_name, Defs.SUPPORT_LETTERS[rank]])
			elif rel <= -30: friends.append("[color=#e85544]%s (rival)[/color]" % o.display_name)
		var t := "[b]%s[/b]   [color=#c9b47a]Lv %d %s[/color]%s\n" % [h.full_name(), h.level, h.class_title(), FortPanel.skills_line(h)]
		var party := Party.of(world, h)
		if not party.is_empty():
			var mates: Array[String] = []
			for m in Party.mates(world, h):
				mates.append(m.display_name + (" (leader)" if Party.is_leader(world, m) else ""))
			t += "[hint=\"Party members follow their leader on bounties and hunts when they're fit to, take heart from each other, and split loot and bounties evenly.\"][color=#c9b47a]%s %s[/color][/hint] with %s\n" % [
				"Leads" if Party.is_leader(world, h) else "Rides with", party["name"], ", ".join(mates)]
		t += "HP %s %d/%d   XP %s\n" % [_bar(h.hp, h.max_hp, "#c0261a"), h.hp, h.max_hp, _bar(h.xp, Defs.xp_for_level(h.level), "#5a6fe0", 8)]
		t += "Atk %.0f  Def %.0f  Hit %d  Dodge %d  Crit %d   Gold %d  Potions %d\n" % [h.atk, h.def, h.acc, h.dodge, h.crit, h.gold, h.potions]
		t += _armour_line(h) + "\n"
		var tm := h.temperament()
		if not tm.is_empty():
			t += "Lives for: [hint=\"%s\"][color=#c9b47a]%s[/color][/hint]   " % [tm["desc"], tm["motive"]]
		t += "Traits: %s   Morale %d  Loyalty %d  Fatigue %d\n" % [", ".join(traits), h.morale, h.loyalty, h.fatigue]
		t += _gear_line(h) + "\n"
		if friends.size() > 0:
			t += "%s\n" % ", ".join(friends)
		t += "[i][color=#ddd3bb]\"%s\"[/color][/i]" % h.thought
		if not h.history.is_empty():
			t += "\n[color=#9c907a]%s[/color]" % "  ·  ".join(h.history.slice(maxi(0, h.history.size() - 2)))
		return t
	if u is Monarch:
		var m: Monarch = u
		var what := "Riding home." if m.returning else ("In battle." if m.order_target_id != 0 else ("On the march." if m.order_pos.x >= 0.0 else "Awaiting orders."))
		var how := "Tap the map to walk, tap a monster to attack." if game.touch_used else "Right-click to walk, right-click a monster to attack."
		return "[b]The Captain[/b]   [color=#c9b47a]Lv %d Captain[/color]\nHP %s %d/%d   XP %s\nAtk %.0f  Def %.0f  Hit %d  Dodge %d  Crit %d   Kills %d\nHeroes within %d tiles fight harder and take heart. If the Captain falls, the campaign ends.\n[color=#9c907a]%s %s[/color]" % [
			m.level, _bar(m.hp, m.max_hp, "#c0261a"), m.hp, m.max_hp, _bar(m.xp, Defs.xp_for_level(m.level), "#5a6fe0", 8),
			m.atk, m.def, m.acc, m.dodge, m.crit, m.kills, int(Defs.MONARCH_AURA), what, how]
	if u is Monster and world.is_boss(u):
		var role := "Dragon, Lv %d, %s" % [u.level, u.weapon] if world.dragon_awake else "%s, Lv %d, %s" % [world.act_data().get("boss_role", "Warlord"), u.level, u.weapon]
		var what := ("Slay her, or pay the debt (%dg) or hire her (%dg) with the buttons below." % [Defs.DEBT_PAY, world.hire_cost()]) if world.dragon_awake else "Slay them to win the act."
		return "[b]%s[/b]   [color=#e85544]%s[/color]\nHP %s %d/%d   Atk %.0f  Def %.0f\n\n[color=#9c907a]%s Heroes below level %d won't take this bounty; the rest gather at a muster point and charge %d at a time. %s[/color]" % [
			u.display_name, role, _bar(u.hp, u.max_hp, "#e85544"), u.hp, u.max_hp, u.atk, u.def,
			what, Defs.BOSS_MIN_LEVEL, Defs.BOSS_MUSTER, "Recovers quickly between fights while the stronghold stands." if world.hold() != null else "With the stronghold razed, they no longer recover."]
	if u is Lair and world.vault_ids.has(u.id):
		return "[b]%s[/b]   [color=#e85544]Level %d[/color]\nHP %s %d/%d\nGarrison: %d of %d\n\n[color=#9c907a]A Sovereign Mark is sinking into the ground inside. Raze it to recover the Mark: %d of %d found so far.[/color]" % [
			u.display_name, u.level, _bar(u.hp, u.max_hp, "#e85544"), u.hp, u.max_hp, u.spawned.size(), u.max_monsters(), world.marks_recovered, world.marks_total]
	if (u is Monster or u is Lair) and u.has_meta("mission") and Missions.is_target(world, u.id):
		var sm := Missions.mission_of(world, u)
		var left := Missions.days_left(world, sm)
		return "[b]%s[/b]   [color=#e85544]Lv %d[/color]\nHP %s %d/%d   %s\n\n[color=#9c907a]Side mission: %s. %s%s\nReward: %s.[/color]" % [
			u.display_name, u.level, _bar(u.hp, u.max_hp, "#e85544"), u.hp, u.max_hp,
			("Atk %.0f  Def %.0f" % [u.atk, u.def]) if u is Monster else "Garrison: %d of %d" % [u.spawned.size(), u.max_monsters()],
			Defs.side_mission(String(sm["key"]))["title"], Missions.text(world, sm, "goal"),
			"" if left < 0 else (", by tomorrow" if left <= 1 else ", within %d days" % left), Missions.reward_text(Defs.side_mission(String(sm["key"])))]
	if u is Monster and u.elite:
		return "[b]%s[/b]   [color=#e85544]Elite, Lv %d, %s[/color]\nHP %s %d/%d   Atk %.0f  Def %.0f\n\n[color=#9c907a]One of the %s's best. Much tougher than the rest, worth %d gold, and always carrying something worth having for whoever does the most to bring it down.[/color]" % [
			u.display_name, u.level, u.weapon, _bar(u.hp, u.max_hp, "#e85544"), u.hp, u.max_hp, u.atk, u.def,
			world.get_unit(u.lair_id).display_name if world.get_unit(u.lair_id) != null else "wilds", u.gold_value]
	if u is Treasure:
		var tr: Treasure = u
		var desc: String = tr.def_data()["desc"]
		if tr.type_id == "grave":
			var t := "[b]%s[/b]\n[i]%s, fell on day %d.[/i]\n" % [tr.display_name, tr.buried_name, tr.day]
			if tr.opened:
				t += "[color=#e85544]Dug up by %s.[/color]" % tr.opened_by
			else:
				t += "Buried with %s%d gold.\n\n[color=#9c907a]%s[/color]" % [("the %s and " % Hero.item_name(tr.item)) if tr.item != "" else "", tr.gold, desc]
			return t + "\n[color=#9c907a]%s[/color]" % _grave_fades(tr)
		if tr.type_id == "foe_grave":
			var who := ("A %s" % tr.buried_name) if tr.buried <= 1 else "A %s and %d more" % [tr.buried_name, tr.buried - 1]
			var t := "[b]%s[/b]\n[i]%s, buried on day %d.[/i]\n" % [tr.display_name, who, tr.day]
			if tr.opened:
				t += "[color=#e85544]Dug up by %s.[/color]" % tr.opened_by
			else:
				t += "%d gold in their pockets.\n\n[color=#9c907a]%s[/color]" % [tr.gold, desc]
			return t + "\n[color=#9c907a]%s[/color]" % _grave_fades(tr)
		if tr.opened:
			return "[b]%s[/b]\n[color=#e85544]Dug up by %s.[/color]\n\n[color=#9c907a]%s[/color]" % [tr.display_name, tr.opened_by, desc]
		if tr.type_id == "wreck":
			return "[b]%s[/b]\n%d gold of goods still in it.\n\n[color=#9c907a]%s[/color]" % [tr.display_name, tr.gold, desc]
		return "[b]%s[/b]\n\n[color=#9c907a]%s[/color]" % [tr.display_name, desc]
	if u is Monster:
		return "[b]%s[/b]   [color=#e85544]Lv %d, %s[/color]\nHP %s %d/%d   Atk %.0f\n%s" % [u.display_name, u.level, u.weapon, _bar(u.hp, u.max_hp, "#e85544"), u.hp, u.max_hp, u.atk, ("Marching on %s!" % world.get_unit(u.march_id).display_name if world.get_unit(u.march_id) != null else "On the warpath!") if u.warband else ("Raiding!" if u.raiding else "")]
	if u is Lair and u.id == world.hold_id:
		return "[b]%s[/b]   [color=#e85544]Level %d[/color]\nHP %s %d/%d\nGarrison: %d of %d\n\n[color=#9c907a]%s's stronghold. Grows stronger every %d days, and from day %d sends a warband every %d nights. Razing it stops the warbands, but only slaying %s wins the act.[/color]" % [
			u.display_name, u.level, _bar(u.hp, u.max_hp, "#e85544"), u.hp, u.max_hp, u.spawned.size(), u.max_monsters(),
			world.boss().display_name if world.boss() != null else "The warlord", int(u.def_data()["growth_days"]), Defs.WARBAND_START_DAY, Defs.WARBAND_EVERY,
			world.boss().display_name if world.boss() != null else "the warlord"]
	if u is Lair:
		return "[b]%s[/b]   [color=#e85544]Level %d[/color]\nHP %s %d/%d\nMonsters: %d of %d\n\n[color=#9c907a]Grows stronger every %d days it is left alone. Double-click it to post an Attack bounty.[/color]" % [
			u.display_name, u.level, _bar(u.hp, u.max_hp, "#e85544"), u.hp, u.max_hp, u.spawned.size(), u.max_monsters(), int(Defs.LAIR_GROWTH_DAYS)]
	if u is TaxCollector:
		var c: TaxCollector = u
		var doing := {"home": "Resting at the fort between rounds.", "rounds": "On the rounds, emptying strongboxes.",
			"returning": "Carrying the takings home to the fort.", "fleeing": "Running for the fort!"}
		var stop := world.get_unit(c.stop_id)
		return "[b]%s[/b]   [color=#c9b47a]Tax collector[/color]\nHP %s %d/%d\nCarrying %d gold. Brought home %d so far.\n%s%s\n[color=#9c907a]Carries the strongboxes' gold home. Monsters hunt collectors and keep the purse.[/color]" % [
			c.display_name, _bar(c.hp, c.max_hp, "#c0261a"), c.hp, c.max_hp, c.carrying, c.collected, doing.get(c.state, ""),
			(" Next stop: the %s." % stop.display_name) if stop != null and c.state == "rounds" else ""]
	if u is Caravan:
		var cv: Caravan = u
		var to := world.get_unit(cv.dest_id)
		var state := "Waiting at the gate for an escort. It leaves without one soon enough." if cv.waiting < Defs.CARAVAN_WAIT and cv.pos.distance_to(cv.from) < 0.1 else "On the road."
		return "[b]%s[/b]\nHP %s %d/%d\nBound for %s with %d gold of trade%s.\n%s\n\n[color=#9c907a]It pays the war chest when it arrives. If it is lost, half the goods lie in the wreck for the first hero to reach it.[/color]" % [
			cv.display_name, _bar(cv.hp, cv.max_hp, "#c0261a"), cv.hp, cv.max_hp, to.display_name if to != null else "nowhere", Trade.worth(cv),
			", a fifth more for the stop at the waystation" if not cv.stops.is_empty() else "", state]
	if u is Building:
		var b: Building = u
		var t := "[b]%s[/b]\nHP %s %d/%d\n" % [b.display_name, _bar(b.hp, b.max_hp, "#c0261a"), b.hp, b.max_hp]
		if not b.built:
			t += "Under construction: %d%%\n" % int(b.build_progress * 100)
		if b.type_id == "village":
			var tier := World.settlement_tier(b)
			var next := ""
			if tier != "town":
				next = "  (a town at %.1f)" % Defs.TOWN_PROSPERITY
			t += "%s, prosperity %.1f%s\n" % [tier.capitalize(), b.prosperity, next]
			t += "[color=#9c907a]Grows when left in peace; raids and high taxes hold it back. Destroyed villages become outlaw ruins.[/color]\n"
		if b.type_id == "village" and not b.visited:
			t += "[color=#c9b47a]Unvisited: the first hero to arrive gets a gift.[/color] Pays no tax until found.\n"
		if b.is_guild():
			var living := b.recruits.filter(func(id): return world.units.has(id) and world.units[id].alive)
			t += "Heroes from here: %d of %d\n" % [living.size(), Defs.MAX_HEROES_PER_GUILD]
		if b.can_upgrade_kind():
			t += FortPanel.building_line(world, b)
		if Shrines.is_shrine(b.type_id):
			t += Shrines.card_line(world, b)
		if b.type_id == "castle":
			t += "[color=#c9b47a]%s[/color] (rank %d of %d)%s\n" % [Fort.rank_name(world), world.fort_rank, Fort.max_rank(),
				"  building the %s: %.1f days left" % [Fort.rank_name(world, world.fort_rank + 1), world.rank_left] if world.rank_left > 0.0 else ("" if world.fort_rank >= Fort.max_rank() else "  Raise it from the Fort tab.")]
			if world.research_current != "":
				t += "Researching %s: %.1f days left\n" % [Defs.RESEARCH[world.research_current]["name"], maxf(0.0, world.research_left)]
			var done: Array[String] = []
			for rk: String in world.research_done:
				done.append(String(Defs.RESEARCH[rk]["name"]))
			if not done.is_empty():
				t += "[color=#c9b47a]Research: %s[/color]\n" % ", ".join(done)
		if b.type_id == "tavern" and b.built:
			var names: Array[String] = []
			for pid in world.parties:
				var pd: Dictionary = world.parties[pid]
				names.append("%s (%d)" % [pd["name"], (pd["members"] as Array).size()])
			t += "Parties: %s\n" % (", ".join(names) if not names.is_empty() else "[i]none yet[/i]. Friends who drink here may team up.")
		if b.type_id != "castle" and (b.coffer > 0 or b.type_id == "village" or b.type_id in ["market", "blacksmith", "tavern", "training_yard", "waystation"]):
			t += "Strongbox: %d gold, waiting for a tax collector.\n" % b.coffer
		if b.type_id == "castle":
			t += "Tax collectors: %d. Uncollected around the map: %d gold.\n" % [world.collectors().size(), world.uncollected()]
		if b.type_id == "market":
			t += ("[color=#c9b47a]Armoury: Silver gear on sale.[/color]\n" if b.armoury else "Sells Steel weapons and gear. No Armoury yet, so Silver only comes from loot and the Wagon.\n")
		if b.type_id == "blacksmith":
			t += "Mends worn Steel, Silver, Keen and legendary weapons for %d%% of their price. Iron never wears out.\n" % int(Defs.REPAIR_SHARE * 100.0)
		if b.type_id == "trading_post" and b.built:
			t += "[color=#c9b47a]%s[/color]\nA caravan leaves every dawn.\n" % Trade.post_line(world, b)
		if b.type_id == "trading_wagon":
			if world.wagon.is_empty():
				t += "Nothing for sale yet.\n"
			else:
				var names: Array[String] = []
				for l: Dictionary in world.wagon.slice(0, 6):
					names.append("%s %dg" % [_item_bb(l["item"]), l["price"]])
				t += "For sale: %s%s\n" % [", ".join(names), " and %d more" % (world.wagon.size() - 6) if world.wagon.size() > 6 else ""]
		t += "\n[color=#9c907a]%s[/color]" % b.def_data().get("desc", "")
		return t
	return ""

func _update_actions() -> void:
	var mon0 := world.monarch()
	var sel_b := world.get_unit(game.selected_id) as Building
	var sig := "%d-%d-%d-%s-%d-%s%d-%s%s-%d%s-%s" % [game.selected_id, game.selected_flag_id, world.gold / 50, mon0.inside if mon0 else false, int(mon0.hp_ratio() * 2) if mon0 else 0, world.research_current, world.research_done.size(), _settle_armed, world.dragon_awake,
		world.fort_rank, world.rank_left > 0.0, "%d%s%d%d" % [sel_b.level, sel_b.upgrade_left > 0.0, int(Powers.wait(world, sel_b) > 0.0), Powers.answerers(world, sel_b).size()] if sel_b != null else ""]
	var sel_u := world.get_unit(game.selected_id)
	if sel_u is Building and sel_u.type_id == "tavern":
		sig += "-%d-%s" % [world.parties.size(), str(Party.charter_pick(world, sel_u).map(func(h): return h.id))]
	if sel_u is Building and sel_u.type_id == "trading_post":
		sig += "-%d-%s-%d" % [sel_u.route_id, sel_u.standing, Trade.routes(world, sel_u).size()]
	if sig == _actions_sig:
		return
	_actions_sig = sig
	for c in action_box.get_children():
		action_box.remove_child(c)
		c.queue_free()
	_fill_actions()
	_fit_actions()

func _fill_actions() -> void:
	var f: RewardFlag = world.flags.get(game.selected_flag_id)
	if f != null and f.active and f.type == "keepout":
		_action("withdraw", "Take it down  (Del)", "Pull up the sign. Heroes go back to treating the ground like anywhere else.", func(): world.cancel_flag(f); game.selected_flag_id = 0, true)
		return
	if f != null and f.active:
		var g := Hotkeys.name_of(Hotkeys.key("raise"))
		_action("raise50", "+50 gold  (%s)" % g, "Raise the reward. Heroes reconsider bigger bounties.", func(): world.raise_flag(f, 50); _actions_sig = "", world.gold >= 50)
		_action("raise200", "+200 gold  (Shift+%s)" % g, "Raise the reward a lot.", func(): world.raise_flag(f, 200); _actions_sig = "", world.gold >= 200)
		_action("withdraw", "Withdraw  (Del)", "Take the flag down. The gold is not refunded: the Captain's word is the company's bond.", func(): world.cancel_flag(f); game.selected_flag_id = 0, true)
		return
	var u := world.get_unit(game.selected_id)
	if u is Building and u.is_guild():
		var first := true
		for cid: String in u.recruit_classes():
			var why := world.can_recruit(u, cid)
			var cls: Dictionary = Defs.HERO_CLASSES[cid]
			var tip := "Hire a %s for %d gold. They'll pick their own traits, and their own fights.\n\n%s" % [cls["name"], cls["cost"], class_blurb(cid)]
			if why != "":
				tip += "\n\n" + why
			_action("recruit" if first else "recruit:" + cid, "Recruit %s %dg%s" % [cls["name"], cls["cost"], "  (R)" if first else ""], tip,
				func(): world.recruit(u, cid); _actions_sig = "", why == "")
			first = false
	if u is Building and u.type_id == "market" and u.built and not u.armoury:
		var awhy := world.can_buy_armoury(u)
		_action("armoury", "Build Armoury %dg" % Defs.ARMOURY_COST, "Stock Silver gear at this Market. Heroes level %d and up buy it with their own gold, and every coin comes back to the war chest.%s" % [
			int(Defs.GEAR_MIN_LEVEL["silver"]), "" if awhy == "" else "\n\n" + awhy], func(): world.buy_armoury(u); _actions_sig = "", awhy == "")
	if u is Building and u.type_id == "trading_post" and u.built:
		var all := Trade.routes(world, u)
		var now := Trade.route(world, u)
		var nxt: Building = all[(all.find(now) + 1) % all.size()] if all.size() > 1 else null
		var door: Vector2 = u.pos + Vector2(0, u.radius + 0.6)
		_action("route", "Change route", "Send tomorrow's caravan somewhere else. It costs nothing to change.%s\n\nA caravan pays %d gold and %d more for every tile of road, a quarter more in a town and a quarter less in a hamlet. Villages appear here once a hero has found them." % [
			("\n\nNext: %s, %d tiles, %d gold a caravan." % [nxt.display_name, int(round(u.pos.distance_to(nxt.pos))), Trade.pay(door, nxt)]) if nxt != null else "\n\nThere is no other village to choose yet.",
			Defs.CARAVAN_BASE, Defs.CARAVAN_PER_TILE], func(): Trade.next_route(world, u); _actions_sig = "", nxt != null)
		_action("standing", "Standing escort: %s" % ("on" if u.standing else "off"), "Put a %d gold Escort bounty on every caravan this post sends, paid at dawn and shared by the heroes who see it in. If nobody earns it, the gold comes back. Without it the caravan waits a short while at the gate and then goes alone." % Defs.POST_ESCORT_REWARD,
			func(): Trade.set_standing(u, not u.standing); _actions_sig = "", true)
	if u is Building and u.type_id == "tavern" and u.built:
		var cwhy := Party.can_charter(world, u)
		var pick := Party.charter_pick(world, u)
		var who := ", ".join(pick.map(func(h): return h.display_name)) if pick.size() >= 2 else ""
		_action("charter", "Charter a party %dg" % Defs.PARTY_CHARTER_COST, "Buy the round and the banner: the best fighter in town leads up to %d heroes who get on with them (one healer or dancer at most, no rivals). They follow their leader, take heart from each other and split loot evenly.%s%s" % [
			Defs.PARTY_MAX, "" if who == "" else "\n\nWould band together: " + who, "" if cwhy == "" else "\n\n" + cwhy],
			func(): Party.charter(world, u); _actions_sig = "", cwhy == "")
	if u is Building and u.built and not Powers.power_of(u).is_empty():
		var pd := Powers.power_of(u)
		var pwhy := Powers.can_use(world, u, Vector2(-1, -1), null, false)
		var classes: Array = pd["heroes"]
		var would := "" if classes.is_empty() else "\n\nWould answer now: %d." % Powers.answerers(world, u).size()
		var wait_days := Powers.wait_after(u) / Defs.DAY_LENGTH
		_action("power", "%s  %dg" % [pd["name"], int(pd["cost"])], "%s%s\n\nPaid up front and never refunded. Can be used again after %s.%s" % [
			pd["desc"], would, "a day" if wait_days >= 0.99 else "two thirds of a day", "" if pwhy == "" else "\n\n" + pwhy],
			func(): game.start_power(u); _actions_sig = "", pwhy == "")
	if u is Building and u.can_upgrade_kind() and u.built and u.level < Defs.MAX_BUILDING_LEVEL and u.upgrade_left <= 0.0:
		var uwhy := Fort.can_upgrade(world, u)
		_action("upgrade", "Upgrade to level %d  %dg" % [u.level + 1, Fort.upgrade_cost(u)], "%s Takes %d day%s.%s" % [
			Fort.upgrade_blurb(u), int(Defs.UPGRADE_LEVELS[u.level + 1]["days"]), "" if int(Defs.UPGRADE_LEVELS[u.level + 1]["days"]) == 1 else "s", "" if uwhy == "" else "\n\n" + uwhy],
			func(): Fort.upgrade(world, u); _actions_sig = "", uwhy == "")
	if u is Building and u.type_id == "castle" and u.alive:
		for rk: String in Defs.RESEARCH:
			if world.has_research(rk) or rk == world.research_current:
				continue
			var rd: Dictionary = Defs.RESEARCH[rk]
			var rwhy := world.can_research(rk)
			_action("research:" + rk, "Research %s %dg" % [rd["name"], int(rd["cost"])], "%s Takes %d days.%s" % [rd["desc"], int(rd["days"]), "" if rwhy == "" else "\n\n" + rwhy],
				func(): world.start_research(rk); _actions_sig = "", rwhy == "")
	if world.dragon_awake and not world.game_over and ((u is Monster and world.is_boss(u)) or (u is Building and u.type_id == "castle")):
		_settle_actions()
	if u != null and u.alive and (u is Building or u is Hero or u is Caravan or u is TaxCollector):
		_action("defend", "Defend bounty  (%s)" % Hotkeys.name_of(Hotkeys.flag_key("defend")), "Pay heroes to guard this for 2 days. Default reward %d gold.%s" % [Defs.FLAG_TYPES["defend"]["default_reward"], _takers_tip("defend", u)],
			func(): game.post_flag("defend", u, u.pos), world.gold >= Defs.FLAG_TYPES["defend"]["default_reward"])
	var mon := world.monarch()
	if mon != null and ((u is Building and u.type_id == "castle" and mon.inside) or u == mon):
		var key := Hotkeys.name_of(Hotkeys.key("monarch"))
		if mon.inside:
			var why := "" if mon.hp >= mon.max_hp * 0.5 else "The Captain is still recovering."
			_action("ride_out", "Ride out  (%s)" % key, "Leave the fort in person. You control the Captain directly, and heroes nearby fight harder and take heart. If the Captain falls, the campaign ends.%s" % ("" if why == "" else "\n\n" + why),
				func(): game.monarch_key(); _actions_sig = "", why == "")
		else:
			_action("ride_home", "Ride home  (%s)" % key, "Back to the safety of the fort, where the Captain heals.", func(): world.recall_monarch(); _actions_sig = "", true)
	if u is Hero and u.alive:
		var rwhy := world.can_place_flag("rescue", u, u.pos, Defs.FLAG_TYPES["rescue"]["default_reward"])
		_action("rescue", "Rescue bounty  (%s)" % Hotkeys.name_of(Hotkeys.flag_key("rescue")), "Pay heroes to reach %s, patch them up and see them home. Default reward %d gold.%s%s" % [
			u.display_name, Defs.FLAG_TYPES["rescue"]["default_reward"], _takers_tip("rescue", u), "" if rwhy == "" else "\n\n" + rwhy],
			func(): game.post_flag("rescue", u, u.pos), rwhy == "")
		_action("inventory", "Pack  (%s)" % Hotkeys.name_of(Hotkeys.key("inventory")), "Look through %s's pack: what they wield, wear and carry, and what they mean to do with it." % u.display_name,
			func(): inventory.open(u as Hero), true)
	var book_key := CodexPanel.key_for(u) if u != null and u.alive else ""
	if book_key != "":
		var what := String(Defs.HERO_CLASSES[u.type_id]["name"]) if u is Hero else String(Defs.MONSTERS[u.type_id]["name"])
		_action("codex", "About: %s  (%s)" % [what, Hotkeys.name_of(Hotkeys.key("codex"))], "Open the field book at this page: lore, and what it's strong and weak against.",
			func(): codex.open(book_key), true)
	if u != null and u.alive and (u is Monster or u is Lair):
		_action("attack", "Attack bounty  (%s)" % Hotkeys.name_of(Hotkeys.flag_key("attack")), "Pay heroes to kill this. Default reward %d gold.%s" % [Defs.FLAG_TYPES["attack"]["default_reward"], _takers_tip("attack", u)],
			func(): game.post_flag("attack", u, u.pos), world.gold >= Defs.FLAG_TYPES["attack"]["default_reward"])

## "Likely takers at the default reward: N", for a bounty's action tooltip.
func _takers_tip(type: String, target: Unit) -> String:
	var n := Fort.takers_if_posted(world, type, target, int(Defs.FLAG_TYPES[type]["default_reward"]))
	return "" if n < 0 else "\nLikely takers at that price: %d of %d heroes." % [n, world.heroes().size()]

const TIER_COLORS := {"iron": "#b8a48c", "steel": "#8fb4d6", "silver": "#e8e6e0", "legendary": "#ff9d4a"}

## Body, head and extra pieces, coloured by tier.
func _armour_line(h: Hero) -> String:
	var parts: Array[String] = []
	for slot: String in Defs.GEAR_SLOTS:
		if not h.gear_slots.has(slot):
			continue
		var it: String = h.gear_slots[slot]
		var tier: String = Defs.GEAR[it]["tier"]
		parts.append("[hint=\"%s\"][color=%s]%s[/color][/hint]" % [_gear_tip(it), TIER_COLORS[tier], h.gear_display(slot)])
	var t := "Wears: " + ", ".join(parts)
	t += "\n" + _growth_line(h)
	return t

const GRADE_COLORS := {"A": "#c9b47a", "B": "#6fdc5a", "C": "#8fb4d6", "D": "#9c907a", "E": "#d98a78"}

## Growth: "?" until Muster Rolls, then grades, then grades with the exact numbers (Royal Ledger).
func _growth_line(h: Hero) -> String:
	var tip := "How fast this hero grows each stat as they level, graded A (gifted) to E (slow) against their class."
	if not world.growth_grades_shown():
		tip += " Research Muster Rolls at the fort to see the grades."
	elif not world.growth_numbers_shown():
		tip += " Research the Paymaster's Ledger at the fort to see the exact numbers."
	var g: Array[String] = []
	for stat: String in Defs.GROWTH_STATS:
		var label: String = Defs.GROWTH_STAT_NAMES[stat]
		var grade := h.growth_grade(stat)
		if not world.growth_grades_shown() or grade == "":
			g.append("%s ?" % label)
		elif not h.grows(stat):
			g.append("%s -" % label)
		elif world.growth_numbers_shown():
			g.append("%s [color=%s]%s[/color] %.2fx" % [label, GRADE_COLORS[grade], grade, h.growth(stat)])
		else:
			g.append("%s [color=%s]%s[/color]" % [label, GRADE_COLORS[grade], grade])
	return "[hint=\"%s\"][color=#9c907a]Growth:[/color] %s[/hint]" % [tip, ", ".join(g)]

## Plain-text growth grades for tooltips, or "" while they're hidden.
func _growth_plain(h: Hero) -> String:
	if not world.growth_grades_shown():
		return ""
	var g: Array[String] = []
	for stat: String in Defs.GROWTH_STATS:
		if h.grows(stat) and h.growth_grade(stat) != "":
			g.append("%s %s" % [Defs.GROWTH_STAT_NAMES[stat], h.growth_grade(stat)])
	return "Growth: " + ", ".join(g)

static func _gear_tip(item: String) -> String:
	var d: Dictionary = Defs.GEAR[item]
	var bits: Array[String] = []
	var st: Dictionary = d["stats"]
	for k: String in st:
		match k:
			"def": bits.append("Def +%d" % int(st[k]))
			"dodge": bits.append("Dodge +%d" % int(st[k]))
			"crit": bits.append("Crit +%d" % int(st[k]))
			"speed": bits.append("Speed +%.1f" % float(st[k]))
			"focus": bits.append("Focus %d (+%d hit, or +%d%% healing, or +%d dodge for Dancers)" % [int(st[k]), int(st[k] * Defs.FOCUS_HIT), int(st[k] * Defs.FOCUS_HEAL * 100), int(st[k] * Defs.FOCUS_DODGE)])
			"dance": bits.append("Dances refresh %d%% more" % int(float(st[k]) * 100))
	var tip := "%s (%s, %s slot). %s" % [d["name"], Defs.GEAR_FAMILIES[d["family"]]["noun"], d["slot"], ", ".join(bits) if not bits.is_empty() else "No bonus"]
	if Defs.LEGENDARY_GEAR.has(item):
		tip += ". " + String(Defs.LEGENDARY_GEAR[item]["desc"])
	tip += ". Needs Lv %d. Worth %dg. Never wears out." % [d["min_level"], d["value"]]
	return tip

## Weapon with wear, carried loot, and what would promote them.
func _gear_line(h: Hero) -> String:
	var parts: Array[String] = []
	if h.weapon_item != "":
		var mx := Hero.max_uses(h.weapon_item)
		var col := "#e85544" if h.weapon_uses < mx * 0.2 else "#ddd3bb"
		if Hero.unbreakable(h.weapon_item):
			parts.append("Weapon: %s" % _item_bb(h.weapon_item))
		else:
			parts.append("Weapon: %s [color=%s]%d/%d[/color]" % [_item_bb(h.weapon_item), col, h.weapon_uses, mx])
	elif h.role() == "fighter":
		parts.append("[color=#e85544]Weapon: bare hands![/color]")
	if not h.bag.is_empty():
		var items: Array[String] = []
		for it in h.bag:
			items.append(_item_bb(it))
		parts.append("Bag: " + ", ".join(items))
	if not h.promoted and h.class_data().has("promotion"):
		var fits: Array[String] = []
		for k: String in Defs.PROMO_ITEMS:
			if h.item_fits(k):
				fits.append(Defs.PROMO_ITEMS[k]["name"])
		parts.append("[color=#9c907a]Promotes to %s at Lv %d with a %s[/color]" % [h.class_data()["promotion"]["name"], Defs.PROMOTION_LEVEL, " or ".join(fits)])
	elif h.class_data().has("trainee"):
		parts.append("[color=#9c907a]Becomes a %s at Lv %d[/color]" % [Defs.HERO_CLASSES[h.class_data()["trainee"]]["name"], Defs.GRADUATION_LEVEL])
	return "   ".join(parts)

const RARITY_COLORS := {"common": "#ddd3bb", "rare": "#8a8cff", "legendary": "#ffb347", "promo": "#e59cff"}

func _item_bb(item: String) -> String:
	var tip := ""
	if Defs.WEAPONS.has(item):
		var d: Dictionary = Defs.WEAPONS[item]
		var stat := "Heal +%d" % d["might"] if d["type"] == "staff" else "Mt +%d" % d["might"]
		var lasts := "Never wears out" if Hero.unbreakable(item) else "%d uses" % int(d["uses"])
		tip = "%s (%s). %s, Hit %+d, Crit +%d. %s. Needs Lv %d. Worth %dg." % [d["name"], d["type"], stat, d["hit"], d["crit"], lasts, d["min_level"], d["value"]]
	elif Defs.PROMO_ITEMS.has(item):
		tip = Defs.PROMO_ITEMS[item]["desc"]
	elif Defs.GEAR.has(item):
		tip = _gear_tip(item)
	return "[hint=\"%s\"][color=%s]%s[/color][/hint]" % [tip, RARITY_COLORS.get(World.item_rarity(item), "#ddd3bb"), Hero.item_name(item)]

## One line about what a class is for, for tooltips.
static func class_blurb(cid: String) -> String:
	var c: Dictionary = Defs.HERO_CLASSES[cid]
	var bits: Array[String] = []
	var ws: Array = c.get("weapons", [])
	bits.append("Wields: %s." % (", ".join(ws) if not ws.is_empty() else "nothing; dances instead"))
	match c.get("role", "fighter"):
		"healer": bits.append("Heals other heroes.")
		"dancer": bits.append("Refreshes tired heroes.")
	match c.get("move", "foot"):
		"fly": bits.append("Flies over water and mountains. Weak to bows.")
		"wade": bits.append("Wades through water.")
		"climb": bits.append("Climbs mountains.")
	var tm: Dictionary = Defs.TEMPERAMENTS.get(c.get("temperament", ""), {})
	if not tm.is_empty():
		bits.append("Lives for %s: %s" % [String(tm["motive"]).to_lower(), tm["desc"]])
	if c.has("promotion"):
		bits.append("Promotes to %s." % c["promotion"]["name"])
	if c.has("trainee"):
		bits.append("Grows into a %s at Lv %d." % [Defs.HERO_CLASSES[c["trainee"]]["name"], Defs.GRADUATION_LEVEL])
	return " ".join(bits)

## Pay or hire the Hoard-Mother. Either ends the campaign, so each takes a second press.
func _settle_actions() -> void:
	var terms := {
		"pay": ["Pay the debt %dg" % Defs.DEBT_PAY, "Empty %d gold onto the hoard and sign a new contract. Morvaunt goes back to sleep and the campaign ends." % Defs.DEBT_PAY],
		"hire": ["Hire her %dg" % world.hire_cost(), "Princess Elowen tears up the old contract and Morvaunt joins the company for %d gold. The campaign ends." % world.hire_cost()],
	}
	for kind: String in ["pay", "hire"]:
		var why := world.can_settle(kind)
		var label: String = terms[kind][0]
		var tip: String = terms[kind][1]
		if why != "":
			tip += "\n\n" + why
		if _settle_armed == kind:
			label = "Sure? This ends the campaign"
		_action("settle:" + kind, label, tip, func():
			if _settle_armed == kind:
				_settle_armed = ""
				world.settle(kind)
			else:
				_settle_armed = kind
			_actions_sig = "", why == "")

func _action(id: String, text: String, tip: String, cb: Callable, enabled: bool) -> void:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.disabled = not enabled
	b.set_meta("action", id)
	b.pressed.connect(cb)
	action_box.add_child(b)

func _sort_roster(hs: Array) -> void:
	if roster_sort == "default":
		return
	var key := func(h: Hero) -> Variant:
		match roster_sort:
			"level": return h.level
			"class": return h.class_title()
			"gold": return h.gold
			"health": return h.hp_ratio()
			"kills": return h.kills
		return h.id
	var desc := roster_sort_desc and roster_sort != "class"
	if roster_sort == "class":
		desc = not roster_sort_desc  # "High first" reads Z to A for text
	hs.sort_custom(func(a: Hero, b: Hero) -> bool:
		var ka: Variant = key.call(a)
		var kb: Variant = key.call(b)
		if ka == kb:
			return a.id < b.id
		return ka > kb if desc else ka < kb)

func _update_roster() -> void:
	if not pages["heroes"].visible:
		return
	var hs: Array = world.heroes().duplicate()
	_sort_roster(hs)
	var sig := roster_sort + str(roster_sort_desc) + ";"
	for h in hs:
		sig += "%d:%d:%s:%d:%d:%d:%d;" % [h.id, h.level, h.goal, int(h.hp_ratio() * 10), game.selected_id, h.history.size(), h.gold]
	sig += "f%d r%d" % [world.fallen.size(), world.research_done.size()]
	if sig == _roster_sig:
		return
	_roster_sig = sig
	for c in roster_box.get_children():
		c.queue_free()
	if hs.is_empty():
		var l := Label.new()
		l.text = "No heroes yet. Build a guild,\nthen select it and recruit."
		l.add_theme_color_override("font_color", UITheme.INK_DIM)
		roster_box.add_child(l)
	for h in hs:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 62)
		b.clip_contents = true
		# A selected row keeps its dark face (the lettering is light) and takes a gold edge.
		b.add_theme_stylebox_override("pressed", UITheme.bevel(Color("4a120d"), UITheme.GILT))
		b.add_theme_stylebox_override("hover_pressed", UITheme.bevel(Color("5e1810"), UITheme.GILT))
		var line := HBoxContainer.new()
		line.set_anchors_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 6
		line.offset_right = -8
		line.offset_top = 5
		line.offset_bottom = -5
		line.add_theme_constant_override("separation", 8)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(line)
		var face := TextureRect.new()
		face.texture = icons.get_icon("portrait:" + Icons.hero_key(h))
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		face.custom_minimum_size = Vector2(44, 50)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(face)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_theme_constant_override("separation", 1)
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(words)
		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(top)
		var who := Label.new()
		who.text = h.display_name
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		who.add_theme_font_override("font", UITheme.caps_font())
		who.add_theme_font_size_override("font_size", 15)
		top.add_child(who)
		var purse := Label.new()
		purse.text = "%dg" % h.gold
		purse.add_theme_font_size_override("font_size", 14)
		purse.add_theme_color_override("font_color", UITheme.RUBRIC)
		top.add_child(purse)
		var what := Label.new()
		what.text = "Lv %d %s  ·  %s" % [h.level, h.class_title(), goal_words(h)]
		what.clip_text = true
		what.add_theme_font_size_override("font_size", 14)
		what.add_theme_color_override("font_color", Color("c4b9a0"))
		words.add_child(what)
		var hp := ProgressBar.new()
		hp.show_percentage = false
		hp.custom_minimum_size = Vector2(0, 5)
		hp.value = h.hp_ratio() * 100.0
		var hr: float = h.hp_ratio()
		var fill := Color("e0352a") if hr < 0.35 else (Color("c98a2a") if hr < 0.7 else Color("b0241a"))
		hp.add_theme_stylebox_override("background", UITheme.box(Color("0a0908"), Color(0, 0, 0, 0), 0, 0, 0, 0))
		hp.add_theme_stylebox_override("fill", UITheme.box(fill, Color(0, 0, 0, 0), 0, 0, 0, 0))
		hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(hp)
		b.set_meta("hero_id", h.id)
		b.tooltip_text = h.thought + ("\n\n" + "\n".join(h.history.slice(maxi(0, h.history.size() - 8))) if not h.history.is_empty() else "")
		var gp := _growth_plain(h)
		if gp != "":
			b.tooltip_text = gp + "\n" + b.tooltip_text
		b.toggle_mode = true
		b.button_pressed = h.id == game.selected_id
		b.pressed.connect(func(): game.select_unit(h.id, true))
		roster_box.add_child(b)
	if not world.fallen.is_empty():
		var head := Label.new()
		head.text = "The Fallen"
		head.add_theme_color_override("font_color", UITheme.RUBRIC)
		roster_box.add_child(head)
		for i in range(world.fallen.size() - 1, -1, -1):
			var d: Dictionary = world.fallen[i]
			var l := Label.new()
			l.text = "%s, Lv %d %s\nDay %d, %s" % [d["name"], d["level"], d["class"], d["day"], d["killer"]]
			l.add_theme_font_size_override("font_size", 12)
			l.add_theme_color_override("font_color", UITheme.INK_DIM)
			var hist: Array = d["history"]
			l.tooltip_text = "%d kills.\n\n%s" % [d["kills"], "\n".join(hist)]
			l.mouse_filter = Control.MOUSE_FILTER_PASS
			roster_box.add_child(l)

func _update_bounties() -> void:
	if not pages["bounties"].visible:
		return
	var fs := world.active_flags()
	var sig := ""
	for f in fs:
		sig += "%d:%d:%d:%d;" % [f.id, f.reward, f.assigned.size(), f.takers]
	if sig == _bounty_sig:
		return
	_bounty_sig = sig
	for c in bounty_list.get_children():
		c.queue_free()
	if fs.is_empty():
		var l := Label.new()
		l.text = "No bounties posted. Heroes are\ngetting bored, and so is the Captain."
		l.add_theme_color_override("font_color", UITheme.INK_DIM)
		bounty_list.add_child(l)
	for f in fs:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if f.type == "keepout":
			b.text = "%s\nHeroes keep away" % f.label(world)
		else:
			b.text = "%s\n%d on it, %d likely" % [f.label(world), f.assigned.size(), f.takers]
		b.icon = bounty_icon(f.type, 44)
		b.add_theme_constant_override("h_separation", 8)
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_color_override("font_color", Color(Settings.flag_hex(f.type)).lightened(0.35))
		b.tooltip_text = "Select this bounty and jump to it."
		b.pressed.connect(func(): game.select_flag(f.id))
		bounty_list.add_child(b)

## The picture of a kind of bounty: a banner in its colour with its device on it.
static func bounty_icon(type: String, px: int) -> Texture2D:
	return ItemSlot.icon("bounty_" + type, Color("cfc6b4"), Settings.flag_color(type), px)

## How long a grave has left before the wilds take it back.
func _grave_fades(tr: Treasure) -> String:
	var left := tr.until - world.day()
	if tr.until <= 0.0 or left > 1.0:
		return "Gone in a couple of days."
	return "Gone by this time tomorrow." if left > 0.5 else "Nearly gone."
