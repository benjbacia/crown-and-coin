class_name Sprites
## Placeholder pixel art, drawn from text so there are no binary assets to manage yet.
## Each character is one pixel; see PALETTE. These get replaced by real art in build 5.

const PALETTE := {
	".": Color(0, 0, 0, 0),
	"k": Color("1b1b24"),
	"s": Color("f1c27d"),
	"w": Color("d8dee9"),
	"g": Color("6aa84f"),
	"G": Color("38761d"),
	"r": Color("e06666"),
	"y": Color("f6d55c"),
	"b": Color("8b5a2b"),
	"B": Color("5b3a1b"),
	"e": Color("9e9e9e"),
	"E": Color("5f5f5f"),
	"p": Color("8e7cc3"),
	"P": Color("5b4a99"),
	"u": Color("3d85c6"),
	"U": Color("1c4f80"),
	"o": Color("e69138"),
	"n": Color("2f6b3a"),
	"N": Color("1f4728"),
}

const ART := {
	"myrmidon": [
		"...kkkk.....",
		"..krrrrk....",
		"..kssssk....",
		"..kkssk....w",
		".kuuuuuk..w.",
		"kuUuuuUukw..",
		"ksUuuuUskk..",
		".kUuuuUk....",
		"..kbkkbk....",
		"..kBk.kBk...",
		"..kk...kk...",
		"............",
	],
	"cavalier": [
		".....kkk...w",
		"....kGGGk.w.",
		"....ksssk.w.",
		"...kGGGGkw..",
		"...kGgGGk...",
		"kkkkkgkkkkk.",
		"kbbbbbbbbbk.",
		"kbBbbbbbBbbk",
		".kbbbbbbbk.k",
		".kBk...kBk..",
		".kBk...kBk..",
		".kk.....kk..",
	],
	"fighter": [
		"...kkkk.....",
		"..kBBBBk....",
		"..kssssk.ee.",
		"..kkssk.eEe.",
		".korrrok.b..",
		"kssrrrrsskb.",
		"ks.rrrr.skb.",
		"..kbbbbk.b..",
		"..kbkkbk....",
		"..kBk.kBk...",
		"..kk...kk...",
		"............",
	],
	"cutthroat": [
		"...kkkk.....",
		"..kEEEEk....",
		"..kssssk....",
		"..kkkkkk...w",
		".kEbbbbEk.w.",
		"kEbbbbbbEw..",
		"ksbbbbbbsk..",
		".kbbbbbbk...",
		"..kEkkEk....",
		"..kEk.kEk...",
		"..kk...kk...",
		"............",
	],
	"goblin": [
		"............",
		"..k......k..",
		".kgk.kk.kgk.",
		"..kgkggkgk..",
		"...kgggk....",
		"...kryrk....",
		"..kgggggk...",
		".kgGgggGgk..",
		"..kGgggGk.b.",
		"...kbkbk.b..",
		"...kgkgk....",
		"...kk.kk....",
	],
	"wolf": [
		"............",
		"............",
		".k.k........",
		"kEkEk.......",
		"kEeeEkkkkkk.",
		"kreeEeeeeeEk",
		".kkeeeeeeeEk",
		"..keeEEEeek.",
		"..kEk...kEk.",
		"..kEk...kEk.",
		"..kk.....kk.",
		"............",
	],
	"skeleton": [
		"...kkkk.....",
		"..kwwwwk....",
		"..kwkwkw....",
		"..kwwwwk....",
		"...kwwk.....",
		"..kwkwkwk...",
		".kw.kwk.wk..",
		"...kwkwk....",
		"....kwk.....",
		"...kw.wk....",
		"...kw.wk....",
		"...kk.kk....",
	],
	"caravan": [
		"............",
		"..kkkkkkk...",
		".kwwwwwwwk..",
		".kwwwwwwwk..",
		".kbbbbbbbkk.",
		".kbbbbbbbkbk",
		"..kkkkkkkkbk",
		"..kBk...kBk.",
		"...k.....k..",
		"............",
		"............",
		"............",
	],
}

static var _cache: Dictionary = {}

static func get_tex(key: String) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var rows: Array = ART[key]
	var img := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			img.set_pixel(x, y, PALETTE.get(row[x], Color.MAGENTA))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

## Terrain painted at 16 pixels per tile with a little texture so it reads as pixel art.
static func terrain_texture(w: World, tile: int) -> ImageTexture:
	var img := Image.create(World.W * tile, World.H * tile, false, Image.FORMAT_RGB8)
	var r := RandomNumberGenerator.new()
	r.seed = w.seed_value
	var grass := [Color("7cb342"), Color("8bc34a"), Color("689f38")]
	var forest := [Color("33691e"), Color("2e5d1a"), Color("3f7a24")]
	var water := [Color("2b6cb0"), Color("3182ce"), Color("4299e1")]
	var stone := [Color("8d8478"), Color("a1998c"), Color("6f675d")]
	for ty in World.H:
		for tx in World.W:
			var t := w.terrain_at(Vector2i(tx, ty))
			var pal: Array = grass
			match t:
				Defs.TERRAIN_FOREST: pal = forest
				Defs.TERRAIN_WATER: pal = water
				Defs.TERRAIN_MOUNTAIN: pal = stone
			for py in tile:
				for px in tile:
					var roll := r.randf()
					var c: Color = pal[0] if roll < 0.75 else (pal[1] if roll < 0.9 else pal[2])
					img.set_pixel(tx * tile + px, ty * tile + py, c)
			# Details: trees, peaks, waves, flowers.
			var ox := tx * tile
			var oy := ty * tile
			match t:
				Defs.TERRAIN_FOREST:
					for i in 2:
						var cx := ox + 4 + r.randi() % 8
						var cy := oy + 4 + r.randi() % 6
						for dy in range(-3, 4):
							for dx in range(-3, 4):
								if abs(dx) + abs(dy) <= 3:
									img.set_pixel(clampi(cx + dx, ox, ox + tile - 1), clampi(cy + dy, oy, oy + tile - 1), Color("143510") if dy > 1 else (Color("4f9a33") if dy < -1 else Color("2a6a1c")))
						img.set_pixel(cx, mini(cy + 4, oy + tile - 1), Color("5b3a1b"))
				Defs.TERRAIN_MOUNTAIN:
					for dy in 10:
						for dx in range(-dy / 2, dy / 2 + 1):
							var c := Color("5f574d") if dx > 0 else Color("b8b0a3")
							if dy < 3:
								c = Color("f0f0f0")
							img.set_pixel(clampi(ox + 8 + dx, ox, ox + tile - 1), oy + 3 + dy, c)
				Defs.TERRAIN_WATER:
					if r.randf() < 0.4:
						var wx := ox + 2 + r.randi() % 10
						var wy := oy + 3 + r.randi() % 10
						for i in 4:
							img.set_pixel(wx + i, wy, Color("90cdf4"))
				Defs.TERRAIN_GRASS:
					if r.randf() < 0.08:
						img.set_pixel(ox + r.randi() % tile, oy + r.randi() % tile, [Color("f6e05e"), Color("fbb6ce"), Color("ffffff")][r.randi() % 3])
	return ImageTexture.create_from_image(img)
