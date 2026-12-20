extends SceneTree
## Every item picture on one sheet, at three times pack size, to check the rendered icons.
## Runs headless: godot --headless --path . -s tools/item_sheet.gd -- --out=/tmp/items.png

const KINDS := ["sword", "lance", "axe", "bow", "anima", "light", "dark", "staff", "armor", "garb", "robe", "helm", "hood", "shield", "quiver", "barding", "scarves", "seal", "potion", "gold", "pack"]
const TIERS := ["iron", "steel", "silver", "legendary"]

func _init() -> void:
	var out_path := "/tmp/items.png"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	var px := 76
	var sheet := Image.create(px * KINDS.size(), px * TIERS.size(), false, Image.FORMAT_RGBA8)
	for row in TIERS.size():
		var metal := Color(String(ItemSlot.TIER_METAL[TIERS[row]]))
		var edge := Color(String(ItemSlot.RARITY_EDGE[["common", "common", "rare", "legendary"][row]]))
		for col in KINDS.size():
			var kind: String = KINDS[col]
			var accent := Color(String(ItemSlot.TOME_COVER.get(kind, "7a120c")))
			var at := Vector2i(col * px, row * px)
			sheet.blit_rect(ItemSlot.cell(edge, px).get_image(), Rect2i(0, 0, px, px), at)
			sheet.blend_rect(ItemSlot.icon(kind, metal, accent, px).get_image(), Rect2i(0, 0, px, px), at)
	sheet.resize(sheet.get_width() * 2, sheet.get_height() * 2, Image.INTERPOLATE_NEAREST)
	sheet.save_png(out_path)
	print("saved ", out_path)
	quit(0)
