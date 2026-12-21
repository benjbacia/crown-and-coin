class_name Tex
## Procedurally generated, tileable textures for the painted-RTS look.
## Everything is made here from noise and simple patterns, so no outside art is needed.
## Textures are built once on first use and cached.

const SIZE := 128

static var _cache: Dictionary = {}

static func get_tex(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var img: Image
	match name:
		# Dark gothic ground: cold, muted and gritty, so the world sits with the stone and bronze interface.
		"grass": img = _noisy(Color("243420"), Color("4a5a36"), 0.06, 5, 11, 0.7)
		"grass_dark": img = _noisy(Color("162118"), Color("2f3d26"), 0.07, 4, 12, 0.6)
		"dirt": img = _noisy(Color("463a2c"), Color("7a6a54"), 0.08, 4, 21, 0.75)
		"sand": img = _noisy(Color("7a6f58"), Color("a99d80"), 0.08, 3, 31, 0.45)
		"rock": img = _rock()
		"snow": img = _noisy(Color("b9c2cf"), Color("e6ebf2"), 0.05, 3, 41, 0.15)
		# Rough-hewn masonry: dark, uneven blocks with deep mortar.
		"stone": img = _bricks(Color("55504a"), Color("7b756b"), Color("1f1c19"), 4, 8, 51)
		"marble": img = _bricks(Color("837f74"), Color("a8a293"), Color("45413b"), 4, 4, 54)   # pale weathered ashlar
		"dark_stone": img = _bricks(Color("34363e"), Color("4f525e"), Color("17181c"), 4, 6, 52)
		"cobble": img = _bricks(Color("4e4a44"), Color("6d675e"), Color("1d1b18"), 6, 6, 53)
		"plaster": img = _noisy(Color("8d806b"), Color("b2a68c"), 0.09, 3, 61, 0.3)
		"planks": img = _planks(Color("3d291a"), Color("66482e"), 71)
		"roof_tiles": img = _tiles(Color("3b1f1c"), Color("78392e"), 81)   # oxblood clay
		"thatch": img = _thatch(Color("4f3f23"), Color("857041"), 91)
		"roof_neutral": img = _tiles(Color("2e2f34"), Color("a3a5ad"), 82)   # slate, tinted per building
		"water": img = _noisy(Color.BLACK, Color.WHITE, 0.05, 3, 101, 0.2)
		_: img = _noisy(Color.MAGENTA, Color.WHITE, 0.1, 1, 1, 0.0)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_cache[name] = t
	return t

static func _noise(freq: float, octaves: int, seed_value: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = freq
	n.fractal_octaves = octaves
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	return n

static func _seamless(freq: float, octaves: int, seed_value: int) -> Image:
	var img := _noise(freq, octaves, seed_value).get_seamless_image(SIZE, SIZE, false, false, 0.1, true)
	img.convert(Image.FORMAT_L8)
	return img

## Two-colour noise, plus a sprinkle of per-pixel speckle for a painted, gritty finish.
static func _noisy(a: Color, b: Color, freq: float, octaves: int, seed_value: int, speckle: float) -> Image:
	var n := _seamless(freq, octaves, seed_value)
	var fine := _seamless(freq * 6.0, 1, seed_value + 7)
	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var v := n.get_pixel(x, y).r
			var f := fine.get_pixel(x, y).r - 0.5
			var c := a.lerp(b, clampf(v + f * speckle, 0.0, 1.0))
			out.set_pixel(x, y, c)
	return out

static func _rock() -> Image:
	var n := _seamless(0.06, 5, 201)
	var cracks := _noise(0.05, 1, 202)
	cracks.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	cracks.noise_type = FastNoiseLite.TYPE_CELLULAR
	var ci := cracks.get_seamless_image(SIZE, SIZE, false, false, 0.1, true)
	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var v := n.get_pixel(x, y).r
			var c := Color("3f3c38").lerp(Color("78736a"), v)
			var k := ci.get_pixel(x, y).r
			if k < 0.12:
				c = c.darkened(0.35)
			out.set_pixel(x, y, c)
	return out

## Running-bond bricks with mortar lines and per-brick tint.
static func _bricks(a: Color, b: Color, mortar: Color, rows: int, cols: int, seed_value: int) -> Image:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var n := _seamless(0.12, 2, seed_value)
	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var bh := SIZE / rows
	var bw := SIZE / cols
	var tints: Array[float] = []
	for i in rows * cols:
		tints.append(r.randf())
	for y in SIZE:
		var row := y / bh
		var off := (bw / 2) if row % 2 == 1 else 0
		for x in SIZE:
			var xx := (x + off) % SIZE
			var col := xx / bw
			var in_mortar := (y % bh) < 2 or (xx % bw) < 2
			var c: Color
			if in_mortar:
				c = mortar
			else:
				c = a.lerp(b, clampf(tints[row * cols + col] * 0.7 + n.get_pixel(x, y).r * 0.3, 0.0, 1.0))
				# Light top edge, dark bottom edge: a cheap bevel.
				if (y % bh) == 2:
					c = c.lightened(0.15)
				elif (y % bh) == bh - 1:
					c = c.darkened(0.2)
			out.set_pixel(x, y, c)
	return out

static func _planks(a: Color, b: Color, seed_value: int) -> Image:
	var grain := _noise(0.02, 3, seed_value)
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var pw := SIZE / 8
	var shades: Array[float] = []
	for i in 8:
		shades.append(r.randf())
	for y in SIZE:
		for x in SIZE:
			var p := x / pw
			var g := grain.get_noise_2d(x * 4.0, y * 0.4) * 0.5 + 0.5
			var c := a.lerp(b, clampf(shades[p] * 0.5 + g * 0.5, 0.0, 1.0))
			if x % pw == 0:
				c = c.darkened(0.45)
			out.set_pixel(x, y, c)
	return out

## Overlapping rows of rounded clay tiles.
static func _tiles(a: Color, b: Color, seed_value: int) -> Image:
	var n := _seamless(0.1, 2, seed_value)
	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var th := 16
	var tw := 16
	for y in SIZE:
		var row := y / th
		var off := (tw / 2) if row % 2 == 1 else 0
		var fy := float(y % th) / th
		for x in SIZE:
			var fx := float((x + off) % tw) / tw
			var curve := 1.0 - pow(absf(fx - 0.5) * 2.0, 2.0)
			var c := a.lerp(b, clampf(curve * 0.7 + n.get_pixel(x, y).r * 0.3, 0.0, 1.0))
			c = c.darkened(fy * 0.35)
			if fy > 0.88:
				c = c.darkened(0.4)
			out.set_pixel(x, y, c)
	return out

static func _thatch(a: Color, b: Color, seed_value: int) -> Image:
	var straw := _noise(0.05, 2, seed_value)
	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var v := straw.get_noise_2d(x * 3.0, y * 0.25) * 0.5 + 0.5
			var c := a.lerp(b, v)
			if y % 21 > 18:
				c = c.darkened(0.3)
			out.set_pixel(x, y, c)
	return out

## A StandardMaterial3D using a texture projected triplanar, so any primitive mesh can wear it.
static var _mats: Dictionary = {}

static func mat(name: String, tint := Color.WHITE, scale := 1.0) -> StandardMaterial3D:
	var key := "%s-%s-%s" % [name, tint, scale]   # not to_html(): that clamps, so every tint above 1 shared a key
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = get_tex(name)
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = false
	m.uv1_scale = Vector3.ONE * scale * 0.22
	m.roughness = 0.8
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[key] = m
	return m
