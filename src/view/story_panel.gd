class_name StoryPanel
extends Control
## The act briefing: when an act begins, the Chronicler sets the scene. Pauses the campaign
## until the Captain is ready. Side missions use the same page for their letters.

var game   # main.gd
var title: Label
var place: Label
var body: Label
var go_btn: Button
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
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", UITheme.RUBRIC)
	col.add_child(title)
	place = Label.new()
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place.add_theme_font_size_override("font_size", 16)
	place.add_theme_color_override("font_color", UITheme.INK_DIM)
	col.add_child(place)
	body = Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(556, 0)
	body.add_theme_font_size_override("font_size", 17)
	body.add_theme_color_override("font_color", UITheme.INK)
	col.add_child(body)
	go_btn = Button.new()
	go_btn.custom_minimum_size = Vector2(0, 44)
	go_btn.add_theme_font_size_override("font_size", 17)
	go_btn.pressed.connect(close)
	col.add_child(go_btn)

## Shows this act's briefing and pauses the campaign.
func open() -> void:
	var w: World = game.world
	title.text = "Act %s: %s" % [roman(w.act), w.act_data()["title"]]
	place.text = "In %s" % w.act_data()["place"]
	body.text = Defs.act_text(w.act, "intro")
	go_btn.text = "To work"
	_show()

## Shows a side mission's letter: its story, what it asks and what it pays.
func open_mission(m: Dictionary) -> void:
	var w: World = game.world
	var d := Defs.side_mission(String(m["key"]))
	var left := Missions.days_left(w, m)
	var status := "Done" if m["state"] == "done" else ("Failed" if m["state"] == "failed" else ("No hurry" if left < 0 else ("Last day" if left <= 1 else "%d days left" % left)))
	title.text = String(d["title"])
	place.text = "A side mission from %s  ·  %s" % [Missions.giver(w, m), status]
	body.text = Missions.letter(w, m)
	go_btn.text = "Back to the map"
	_show()

func _show() -> void:
	_speed_before = game.speed if game.speed > 0.0 else 1.0
	game.set_speed(0.0)
	game.set_mode("")
	visible = true

func close() -> void:
	visible = false
	game.world.briefed = true
	game.set_speed(_speed_before)

const ROMAN := ["I", "II", "III", "IV", "V", "VI", "VII"]

static func roman(n: int) -> String:
	return String(ROMAN[clampi(n, 1, ROMAN.size()) - 1])
