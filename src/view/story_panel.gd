class_name StoryPanel
extends Control
## The act briefing: when an act begins, the Chronicler sets the scene. Pauses the campaign
## until the Captain is ready. Some acts open with a spoken scene first (see Scenes), and
## side missions use the same page for their letters.

var game   # main.gd
var title: Label
var place: Label
var body: Label
var go_btn: Button
var _speed_before := 1.0
# The spoken scene before the briefing: a portrait, a name and one line at a time.
var talk: HBoxContainer
var face: TextureRect
var speaker: Label
var line_label: Label
var skip_btn: Button
var _lines: Array = []
var _line := -1
var _done_text := "To work"   # the button under the page's own text

func _init(p_game) -> void:
	game = p_game
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(600, 0)
	panel.add_theme_stylebox_override("panel", UITheme.parchment_panel(22))
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	title = Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UITheme.title_font())
	title.uppercase = true
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", UITheme.RUBRIC)
	col.add_child(title)
	place = Label.new()
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place.add_theme_font_size_override("font_size", 16)
	place.add_theme_color_override("font_color", UITheme.INK_DIM)
	col.add_child(place)
	talk = HBoxContainer.new()
	talk.add_theme_constant_override("separation", 16)
	col.add_child(talk)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UITheme.parchment_panel(3))
	talk.add_child(frame)
	face = TextureRect.new()
	face.custom_minimum_size = Vector2(120, 130)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(face)
	var said := VBoxContainer.new()
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said.add_theme_constant_override("separation", 6)
	talk.add_child(said)
	speaker = Label.new()
	speaker.add_theme_font_override("font", UITheme.title_font())
	speaker.uppercase = true
	speaker.add_theme_font_size_override("font_size", 20)
	speaker.add_theme_color_override("font_color", UITheme.RUBRIC)
	said.add_child(speaker)
	line_label = Label.new()
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line_label.custom_minimum_size = Vector2(420, 120)
	line_label.add_theme_font_size_override("font_size", 17)
	line_label.add_theme_color_override("font_color", UITheme.INK)
	said.add_child(line_label)
	body = Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(556, 0)
	body.add_theme_font_size_override("font_size", 17)
	body.add_theme_color_override("font_color", UITheme.INK)
	col.add_child(body)
	go_btn = Button.new()
	go_btn.custom_minimum_size = Vector2(0, 44)
	go_btn.add_theme_font_size_override("font_size", 17)
	go_btn.pressed.connect(_on_go)
	skip_btn = Button.new()
	skip_btn.text = "Skip"
	skip_btn.custom_minimum_size = Vector2(110, 44)
	skip_btn.add_theme_font_size_override("font_size", 17)
	skip_btn.pressed.connect(_show_briefing)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	go_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(go_btn)
	buttons.add_child(skip_btn)
	col.add_child(buttons)

## Shows this act's opening scene, if it has one, then its briefing, and pauses the campaign.
func open() -> void:
	var w: World = game.world
	title.text = "Act %s: %s" % [roman(w.act), w.act_data()["title"]]
	place.text = "In %s" % w.act_data()["place"]
	body.text = Defs.act_text(w.act, "intro")
	_done_text = "To work"
	_show(Scenes.opening(w.act))

## Shows a side mission's letter: its story, what it asks and what it pays.
func open_mission(m: Dictionary) -> void:
	var w: World = game.world
	var d := Defs.side_mission(String(m["key"]))
	var left := Missions.days_left(w, m)
	var status := "Done" if m["state"] == "done" else ("Failed" if m["state"] == "failed" else ("No hurry" if left < 0 else ("Last day" if left <= 1 else "%d days left" % left)))
	title.text = String(d["title"])
	place.text = "A side mission from %s  ·  %s" % [Missions.giver(w, m), status]
	body.text = Missions.letter(w, m)
	_done_text = "Back to the map"
	_show([])

## `lines` is a spoken scene to play before the page's own text, or empty for none.
func _show(lines: Array) -> void:
	_speed_before = game.speed if game.speed > 0.0 else 1.0
	game.set_speed(0.0)
	game.set_mode("")
	_lines = lines
	_line = -1
	if _lines.is_empty():
		_show_briefing()
	else:
		_next_line()
	visible = true

func in_scene() -> bool:
	return _line >= 0

func _on_go() -> void:
	if in_scene():
		_next_line()
	else:
		close()

func _next_line() -> void:
	_line += 1
	if _line >= _lines.size():
		_show_briefing()
		return
	var l: Dictionary = _lines[_line]
	var who: Dictionary = Scenes.SPEAKERS[l["who"]]
	speaker.text = "%s, %s" % [who["name"], who["role"]]
	line_label.text = String(l["text"])
	face.texture = _face(who)
	talk.visible = true
	body.visible = false
	skip_btn.visible = true
	go_btn.text = "Continue" if _line < _lines.size() - 1 else "Continue to the briefing"

func _show_briefing() -> void:
	_line = -1
	talk.visible = false
	body.visible = true
	skip_btn.visible = false
	go_btn.text = _done_text

## A speaker's portrait, drawn like any hero's: their class in a kit of one tier.
func _face(who: Dictionary) -> Texture2D:
	var cls := String(who["class"])
	var fams := Defs.class_gear(cls)
	var g: Array[String] = []
	for slot: String in Defs.GEAR_SLOTS:
		g.append("%s_%s" % [who["tier"], fams[slot]] if fams.has(slot) else "")
	var ws: Array = Defs.HERO_CLASSES[cls]["weapons"]
	var weapon := "%s_%s" % [who["tier"], ws[0]] if not ws.is_empty() else ""
	return game.hud.icons.get_icon("portrait:hero:%s:0:%s:%s:%d" % [cls, ",".join(g), weapon, int(who["seed"])])

## Esc: skips the scene, or closes the briefing.
func close() -> void:
	if in_scene():
		_show_briefing()
		return
	visible = false
	game.world.briefed = true
	game.set_speed(_speed_before)

const ROMAN := ["I", "II", "III", "IV", "V", "VI", "VII"]

static func roman(n: int) -> String:
	return String(ROMAN[clampi(n, 1, ROMAN.size()) - 1])
