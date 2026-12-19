class_name SlotList
extends VBoxContainer
## The save slots as rows: what's in each, and a button to load or save there.
## Overwriting or deleting a campaign takes a second press, so a stray click costs nothing.

signal chosen(slot: String)

var saving := false        # true: the buttons save into slots; false: they load from them
var _armed := ""           # "save:<slot>" or "delete:<slot>" waiting for its second press

func _init(p_saving := false) -> void:
	saving = p_saving
	add_theme_constant_override("separation", 6)

func _ready() -> void:
	rebuild()

func rebuild() -> void:
	for c in get_children():
		c.queue_free()
	for e: Dictionary in SaveGame.list_slots():
		var slot: String = e["slot"]
		var h: Dictionary = e["header"]
		if saving and slot == SaveGame.AUTO:
			continue   # the autosave is the game's to write
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.INK_DIM, 0.14), Color(UITheme.INK_DIM, 0.55), 1, 2, 0, 8))
		add_child(row)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		row.add_child(line)
		var text := VBoxContainer.new()
		text.add_theme_constant_override("separation", 0)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.custom_minimum_size = Vector2(300, 0)
		line.add_child(text)
		var title := Label.new()
		title.text = e["name"]
		title.add_theme_color_override("font_color", UITheme.RUBRIC)
		title.add_theme_font_override("font", UITheme.title_font())
		title.uppercase = true
		text.add_child(title)
		var detail := Label.new()
		detail.text = describe(h)
		detail.add_theme_color_override("font_color", UITheme.INK_DIM if h.is_empty() else UITheme.INK)
		detail.add_theme_font_size_override("font_size", 14)
		text.add_child(detail)

		var act := Button.new()
		act.custom_minimum_size = Vector2(104, 40)
		act.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if saving:
			act.text = "Overwrite?" if _armed == "save:" + slot else "Save here"
			act.pressed.connect(_on_save.bind(slot, h.is_empty()))
		else:
			act.text = "Load"
			act.disabled = h.is_empty() or bool(h.get("game_over", false))
			act.pressed.connect(func(): chosen.emit(slot))
		line.add_child(act)
		var del := Button.new()
		del.text = "Sure?" if _armed == "delete:" + slot else "Delete"
		del.custom_minimum_size = Vector2(72, 40)
		del.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		del.disabled = h.is_empty()
		del.tooltip_text = "Deletes this saved campaign. There is no undo."
		del.pressed.connect(_on_delete.bind(slot))
		line.add_child(del)

## One line about a saved campaign, for a slot row.
static func describe(h: Dictionary) -> String:
	if h.is_empty():
		return "Empty"
	var parts: Array[String] = []
	if h.has("act"):
		parts.append("Act %s" % StoryPanel.roman(int(h["act"])))
	var day := "Day %d" % int(h.get("day", 1))
	var season: String = h.get("season", "")
	parts.append(day + (", " + season if season != "" else ""))
	parts.append("%s gold" % Hud._thousands(int(h.get("gold", 0))))
	var heroes := int(h.get("heroes", -1))
	if heroes >= 0:
		parts.append("%d hero%s" % [heroes, "" if heroes == 1 else "es"])
	if bool(h.get("victory", false)) and h.has("campaign_over") and not bool(h["campaign_over"]):
		parts.append("act won, ready to march on")
	elif bool(h.get("victory", false)):
		parts.append("won")
	elif bool(h.get("game_over", false)):
		parts.append("the Fort fell")
	var t := int(h.get("saved_at", 0))
	if t > 0:
		parts.append(when(t))
	return "  ·  ".join(parts)

## A save time in the player's own time zone: "today 14:02", or "16 Dec 14:02".
static func when(unix: int) -> String:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d := Time.get_datetime_dict_from_unix_time(unix + bias)
	var now := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system()) + bias)
	var clock := "%02d:%02d" % [d["hour"], d["minute"]]
	if d["year"] == now["year"] and d["month"] == now["month"] and d["day"] == now["day"]:
		return "today " + clock
	const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	return "%d %s %s" % [d["day"], MONTHS[int(d["month"]) - 1], clock]

func _on_save(slot: String, empty: bool) -> void:
	if empty or _armed == "save:" + slot:
		_armed = ""
		chosen.emit(slot)
	else:
		_armed = "save:" + slot
	rebuild()

func _on_delete(slot: String) -> void:
	if _armed == "delete:" + slot:
		_armed = ""
		SaveGame.delete(SaveGame.slot_path(slot))
	else:
		_armed = "delete:" + slot
	rebuild()
