extends SceneTree
## Draws the ground tiles and scenery of the open-country places (grassy fields; later snow, mountains ...):
##   godot --headless --path . -s tools/build_country_art.gd
## The atlas has the same layout as the dungeon tileset, so Biome.gd needs no new rules. A new place
## needs a palette here, a line in PLACES (DungeonLayout.gd) and a Biome resource.

const PACK := "D:/GameAssets/Outdoor and Forest Tileset/Tilesets/Tileset-2.png"
const T := 32
const PLACES := {
	"fields": {
		"ground": "4f5d38", "ground_dark": "434f31", "ground_light": "5d6b41", "blade": "71804a", "blade_dark": "36412a",
		"bare": "62553f", "bare_dark": "51462f", "bare_light": "73654a",
		"rock": "5a5759", "rock_dark": "3b393f", "rock_light": "7a7672", "line": "15141a",
		"lip": "56653a", "lip_light": "6c7b47", "deep": "1f2a1b", "deep_light": "2a3823",
	},
	"town": {
		"ground": "4b4a3a", "ground_dark": "3f3f33", "ground_light": "575543", "blade": "68674b", "blade_dark": "35352b",
		"bare": "56555b", "bare_dark": "37363d", "bare_light": "6b6a6e",
		"rock": "56555b", "rock_dark": "38373e", "rock_light": "75737a", "line": "141318",
		"lip": "4e5038", "lip_light": "626346", "deep": "1e1e20", "deep_light": "29292b",
		"cobbles": "56555b",
	},
}
## Where each prop sits in the pack's sheet
const PROPS := {
	"tree_round": Rect2i(7, 4, 34, 41), "tree_pine": Rect2i(55, 3, 34, 42), "stump": Rect2i(16, 111, 16, 14),
	"rock_big": Rect2i(0, 175, 17, 17), "rock_small": Rect2i(17, 175, 15, 17), "bush": Rect2i(96, 115, 32, 26),
}

var _pal: Dictionary = {}
var _cells: Array[Vector3] = [] # Rock pattern: position and shade, repeats every tile

func _init() -> void:
	for place: String in PLACES:
		_pal = {}
		for key: String in PLACES[place]:
			_pal[key] = Color.html(PLACES[place][key])
		var dir := "res://src/Assets/World/%s/" % place
		DirAccess.make_dir_recursive_absolute(dir)
		_build_tiles(dir)
		if place == "town":
			continue # Its props come from build_town_art.gd
		_build_props(dir)
	quit()

func _rng(salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(salt * 7919 + 3)
	return rng

func _build_tiles(dir: String) -> void:
	var rng := _rng(99)
	_cells.clear()
	for i in 14:
		_cells.append(Vector3(rng.randf() * T, rng.randf() * T, rng.randf()))
	var atlas := Image.create(12 * T, 7 * T, false, Image.FORMAT_RGBA8)
	var put := func(img: Image, x: int, y: int) -> void: atlas.blit_rect(img, Rect2i(0, 0, T, T), Vector2i(x, y) * T)

	# Ground: plain, bare and lush
	for i in 4:
		put.call(_ground(i, "plain"), [0, 1, 0, 1][i], [4, 4, 6, 6][i])
	for i in 3:
		put.call(_ground(10 + i, "bare"), 2 + i, 6)
		put.call(_ground(20 + i, "lush"), 5 + i, 6)
	put.call(_ground(4, "plain"), 6, 3)

	# Ground in the shade of a rock face (above) or an outcrop (to the right)
	var foot := "lush" if _pal.has("cobbles") else "plain" # Trodden all around the houses
	put.call(_shaded(_ground(0, foot), true, false), 2, 4)
	put.call(_shaded(_ground(1, foot), true, false), 3, 4)
	put.call(_shaded(_ground(0, foot), true, true), 4, 4)
	put.call(_shaded(_ground(0, foot), false, true), 1, 5)
	put.call(_shaded(_ground(2, foot), false, true), 2, 5)
	put.call(_shaded(_ground(3, foot), false, true), 5, 4)

	# Top of an outcrop; the list names the sides that lie open
	for i in 3:
		put.call(_outcrop([], i), 0, i)
	put.call(_outcrop([Vector2i.UP]), 2, 2)
	put.call(_outcrop([Vector2i.DOWN]), 2, 0)
	put.call(_outcrop([Vector2i.LEFT]), 3, 1)
	put.call(_outcrop([Vector2i.RIGHT]), 1, 1)
	put.call(_outcrop([Vector2i.UP, Vector2i.LEFT]), 4, 0)
	put.call(_outcrop([Vector2i.UP, Vector2i.RIGHT]), 5, 0)
	put.call(_outcrop([Vector2i.DOWN, Vector2i.LEFT]), 4, 1)
	put.call(_outcrop([Vector2i.DOWN, Vector2i.RIGHT]), 5, 1)
	put.call(_outcrop([Vector2i(-1, -1)]), 3, 2)
	put.call(_outcrop([Vector2i(1, -1)]), 1, 2)
	put.call(_outcrop([Vector2i(-1, 1)]), 3, 0)
	put.call(_outcrop([Vector2i(1, 1)]), 1, 0)

	# The rock face below it
	put.call(_face(0, 0), 4, 3)
	put.call(_face(1, 0), 2, 1)
	put.call(_face(2, 0), 4, 2)
	put.call(_face(3, 0), 5, 2)
	put.call(_face(0, -1), 9, 4)
	put.call(_face(0, 1), 11, 4)
	assert(atlas.save_png(dir + "tileset_32.png") == OK)

func _ground(salt: int, kind: String) -> Image:
	var rng := _rng(salt + 200)
	var img := Image.create(T, T, false, Image.FORMAT_RGBA8)
	if _pal.has("cobbles") and kind != "plain":
		return _cobbles(salt, kind == "lush")
	img.fill(_pal["ground"])
	var spot := func(x: int, y: int, c: Color) -> void: img.set_pixel(posmod(x, T), posmod(y, T), c)
	for i in 16:
		var c: Color = _pal["ground_dark"] if i % 2 else _pal["ground_light"].lerp(_pal["ground"], 0.45)
		var at := Vector2i(rng.randi() % T, rng.randi() % T)
		for y in rng.randi_range(1, 3):
			for x in rng.randi_range(2, 6):
				spot.call(at.x + x + y % 2, at.y + y, c)
	if kind == "bare":
		# Worn through in many small places all over the tile, so neighbouring tiles run together
		for i in 34:
			var at := Vector2i(rng.randi() % T, rng.randi() % T)
			var wide := rng.randi_range(3, 8)
			var high := rng.randi_range(1, 3)
			for y in high:
				for x in range(y % 2, wide - (high - y) % 2):
					spot.call(at.x + x, at.y + y, _pal["bare_dark"] if y == high - 1 and i % 3 == 0 else _pal["bare"])
		for i in 7:
			var at := Vector2i(rng.randi() % T, rng.randi() % T)
			spot.call(at.x, at.y, _pal["bare_light"])
			spot.call(at.x + 1, at.y, _pal["bare_light"])
			spot.call(at.x, at.y + 1, _pal["bare_dark"])
			spot.call(at.x + 1, at.y + 1, _pal["bare_dark"])
	var tufts: int = {"plain": 3, "bare": 1, "lush": 13}[kind]
	for i in tufts:
		# A few blades leaning apart, dark at the foot
		var at := Vector2i(rng.randi() % T, rng.randi() % T)
		var tall := rng.randi_range(2, 3) + (1 if kind == "lush" else 0)
		for blade in [-2, 0, 2]:
			for h in tall - absi(blade) / 2:
				spot.call(at.x + blade + (signi(blade) if h > 1 else 0), at.y - h, _pal["blade_dark"] if h == 0 else (_pal["blade"] if h == tall - 1 else _pal["ground_light"]))
		spot.call(at.x - 1, at.y, _pal["blade_dark"])
		spot.call(at.x + 1, at.y, _pal["blade_dark"])
	return img

## Street: rounded stones in the joints of the rock pattern. Broken streets have lost some to the dirt.
func _cobbles(salt: int, broken: bool) -> Image:
	var img := _ground(salt, "plain")
	var rng := _rng(700)
	var stones: Array[Vector3] = []
	for row in 5:
		for i in 5: # Five rows of five, jittered, the same in every tile so the joints meet
			stones.append(Vector3((i + 0.5 * (row % 2)) * 6.4 + rng.randf_range(0, 2.2), row * 6.4 + rng.randf_range(0, 2.2), rng.randf()))
	var here := _rng(salt + 701)
	var lost := {}
	for i in stones.size():
		if here.randf() < (0.5 if broken else 0.06): lost[i] = true
		stones[i].z = here.randf()
	for y in T:
		for x in T:
			var best := 99.0
			var second := 99.0
			var found := 0
			for i in stones.size():
				var dx := absf(x - stones[i].x)
				var dy := absf(y - stones[i].y)
				var d := Vector2(minf(dx, T - dx), minf(dy, T - dy) * 1.12).length()
				if d < best:
					second = best
					best = d
					found = i
				elif d < second:
					second = d
			if lost.has(found):
				continue
			var c: Color = _pal["bare_dark"].darkened(0.12)
			if second - best > 1.3:
				c = _pal["bare"].lerp(_pal["bare_dark"], stones[found].z * 0.55)
				var up := posmod(int(stones[found].y) - y + T / 2, T) - T / 2
				if up >= 1 and second - best > 2.0: c = c.lerp(_pal["bare_light"], 0.4)
				elif up <= -2: c = c.darkened(0.12)
			img.set_pixel(x, y, c)
	return img

func _shaded(img: Image, top: bool, right: bool) -> Image:
	for y in T:
		for x in T:
			var dark := 0.0
			if top: dark = maxf(dark, 0.42 if y < 6 else (0.24 if y < 11 else 0.0))
			if right: dark = maxf(dark, 0.36 if x > 26 else (0.18 if x > 22 else 0.0))
			img.set_pixel(x, y, img.get_pixel(x, y).darkened(dark))
	return img

## Stones: x = shade 0..1, y = how close to a joint (0 = on it).
func _stone(x: float, y: float) -> Vector2:
	var best := 99.0
	var second := 99.0
	var shade := 0.0
	for c in _cells:
		var dx := absf(x - c.x)
		var dy := absf(y - c.y)
		var d := Vector2(minf(dx, T - dx), minf(dy, T - dy) * 1.35).length()
		if d < best:
			second = best
			best = d
			shade = c.z
		elif d < second:
			second = d
	return Vector2(shade, second - best)

func _rock(x: int, y: int, light: float) -> Color:
	var s := _stone(x, y)
	if s.y < 1.1:
		return _pal["rock_dark"].darkened(0.25)
	var c: Color = _pal["rock_dark"].lerp(_pal["rock"], 0.45 + 0.55 * s.x)
	if s.y > 3.0 and _stone(x, y - 2).y < 2.4: # The upper edge of each stone catches light
		c = _pal["rock_light"].lerp(c, 0.35)
	return c.darkened(maxf(0.0, -light)).lightened(maxf(0.0, light))

func _outcrop(open: Array, salt: int = 0) -> Image:
	var img := _ground(0, "plain")
	var rng := _rng(salt + 400)
	for y in T:
		for x in T:
			var dx := 99.0
			var dy := 99.0
			for side: Vector2i in open:
				if side.x != 0: dx = x + 0.5 if side.x < 0 else T - x - 0.5
				if side.y != 0: dy = y + 0.5 if side.y < 0 else T - y - 0.5
			var d := minf(dx, dy)
			if open.size() == 1 and open[0].x != 0 and open[0].y != 0:
				d = Vector2(dx, dy).length() # Only the corner cell is open
			elif open.size() == 2 and dx < 9.0 and dy < 9.0:
				d = 9.0 - Vector2(9.0 - dx, 9.0 - dy).length() # Rounded
			if d < 0.0:
				continue # Ground shows at the rounded corner
			var ragged := d + sin((x * 3 + y * 5) * TAU / T) * 0.9 + sin((x * 7 - y * 2) * TAU / T) * 0.7
			var c: Color
			if d < 1.6: c = _pal["line"]
			elif ragged < 8.0: c = _rock(x, y, 0.10 if d < 4.0 else 0.0)
			elif ragged < 9.2: c = _pal["line"].lerp(_pal["deep"], 0.4)
			elif ragged < 12.5: c = _pal["lip_light"] if (x * 5 + y * 3) % 7 < 2 else _pal["lip"]
			else:
				c = _pal["deep"]
				var leaf := _stone(posmod(x + 11, T), posmod(y + 7, T))
				if leaf.y > 2.6 and leaf.x > 0.35: c = _pal["deep_light"]
				if salt > 0 and rng.randf() < 0.05: c = _pal["lip"]
			img.set_pixel(x, y, c)
	return img

## side: -1 / 1 when the rock ends on the left / right.
func _face(salt: int, side: int) -> Image:
	var img := _ground(0, "plain")
	var rng := _rng(salt + 600)
	for y in T:
		for x in T:
			var edge := x if side < 0 else (T - 1 - x if side > 0 else 99)
			var foot := T - 4 + int(sin(x * 3 * TAU / T) * 1.2 + sin(x * 5 * TAU / T) * 0.9)
			if y > foot or edge < (2 if y > T - 9 else 1):
				if y > foot: # In the shade of the rock, like the tile below
					img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.42))
				continue
			var c := _rock(posmod(x + salt * 9, T), y, 0.0)
			c = c.darkened(0.45 if y < 4 else (0.12 + 0.012 * y))
			if y == foot or edge < 3: c = _pal["line"]
			img.set_pixel(x, y, c)
	# Moss, vines and cracks make some faces different
	if salt == 1:
		for i in 26:
			var at := Vector2i(rng.randi_range(4, 27), rng.randi_range(5, 24))
			img.set_pixelv(at, _pal["lip"])
			img.set_pixelv(at + Vector2i(1, 0), _pal["lip_light"].darkened(0.15))
	elif salt == 2:
		for vine in 4:
			var vx := 5 + vine * 7 + rng.randi_range(-1, 1)
			for y in rng.randi_range(10, 24):
				img.set_pixel(vx + (1 if y % 6 < 3 else 0), y, _pal["lip"].darkened(0.1))
				if y % 4 == 1: img.set_pixel(vx + 2, y, _pal["lip_light"].darkened(0.1))
	elif salt == 3:
		var cx := 14
		for y in range(5, 25):
			cx += rng.randi_range(-1, 1)
			img.set_pixel(cx, y, _pal["line"])
			img.set_pixel(cx + 1, y, _pal["rock_dark"].darkened(0.3))
	for x in range(0, T, 3): # Grass at the foot
		if (side < 0 and x < 3) or (side > 0 and x > 28): continue
		var h := rng.randi_range(2, 5)
		for i in h:
			img.set_pixel(x, T - 1 - i, (_pal["blade"] if i == h - 1 else _pal["ground_dark"]).darkened(0.35))
	return img

func _build_props(dir: String) -> void:
	var sheet := Image.load_from_file(PACK)
	sheet.convert(Image.FORMAT_RGBA8)
	for id: String in PROPS:
		var cut := sheet.get_region(PROPS[id])
		for y in cut.get_height():
			for x in cut.get_width():
				var c := cut.get_pixel(x, y)
				cut.set_pixel(x, y, Color(0, 0, 0, 0) if c.a < 0.6 else _grim(c))
		var used := cut.get_used_rect()
		var img := Image.create(used.size.x + 2, used.size.y + 2, false, Image.FORMAT_RGBA8)
		img.blit_rect(cut, used, Vector2i.ONE)
		var bare := img.duplicate() as Image
		for y in img.get_height():
			for x in img.get_width():
				if bare.get_pixel(x, y).a == 0.0:
					for n: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
						var p := Vector2i(x, y) + n
						if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height() and bare.get_pixelv(p).a > 0.0:
							img.set_pixel(x, y, Color.BLACK)
							break
		assert(img.save_png(dir + id + ".png") == OK)

## The pack is bright and cheerful; this world is not.
func _grim(c: Color) -> Color:
	var l := c.get_luminance()
	if c.r > c.g * 1.35: # Red bark turns brown
		return Color(l * 0.92, l * 0.70, l * 0.50)
	if c.g > c.r * 1.12: # Leaves
		return Color(l * 0.62, l * 0.80, l * 0.42).lerp(c.darkened(0.5), 0.2)
	return Color(l * 0.70, l * 0.68, l * 0.66)
