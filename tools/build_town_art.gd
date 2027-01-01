extends SceneTree
## Draws the derelict houses and the props of the abandoned towns:
##   godot --headless --path . -s tools/build_town_art.gd
## Houses are at twice the world's pixel size, like the ground tiles; props are at world size.

const DIR := "res://src/Assets/World/town/"
const HouseScript := preload("res://src/World/House.gd")
const LINE := Color("141318")
const DARK := Color("1b1920")
const ROOFS := {
	"slate": ["4a5060", "3a3f4e", "5f6677"], "clay": ["6e4438", "55342e", "875947"],
	"thatch": ["6b5a3c", "53452f", "85714c"], "chapel": ["434956", "343944", "5a6170"],
}
const PLASTER := ["7b7365", "6b6357", "8a8272"]
const STONE := ["66656b", "4b4a51", "7d7b80"]
const WOOD := ["5a4432", "433225", "715741"]

## Small props as letters: . nothing, # outline, others see COLORS
const COLORS := {
	"#": "17151b", "w": "715741", "v": "5a4432", "u": "433225", "s": "7d7b80", "t": "66656b", "d": "4b4a51",
	"i": "4c4f5b", "j": "343743", "k": "6a6e7c", "o": "1b1920", "b": "2e4a5a", "m": "5b6642", "y": "ffc45c", "z": "ffeeb0", "g": "3a3942",
}
const PROPS := {
	"grave_stone": [
		"...######...", "..#ssssst#..", ".#sstttttd#.", ".#sttttttd#.", ".#stoootod#.", ".#sttttttd#.",
		".#stotoood#.", ".#sttttttd#.", ".#mttttttd#.", ".#mmtttdtd#.", "#mdddddddmm#", "############"],
	"grave_cross": [
		"...####...", "...#st#...", "...#st#...", ".###st###.", "#sssttttd#", "#dddtdddd#", ".###st###.",
		"...#st#...", "...#td#...", "...#st#...", "..##td##..", ".#mmtdmm#.", ".########."],
	"fence_iron": [
		"..#......#......", ".#k#....#k#.....", ".#k#....#k#...#.", "##k######k#####k", "#kikkkkkkikkkkki", "#jijjjjjjijjjjji",
		"##i######i#####i", ".#i#....#i#...#i", ".#i#....#i#...#i", "##i######i#####i", "#kikkkkkkikkkkki", "##i######i#####i", ".#j#....#j#...#j", ".###....###...##"],
	"fence_wood": [
		"..###......###..", ".#wwv#....#wvv#.", ".#wvu#....#wvu#.", "##wvu######wvu##", "wwwvuwwwwwwwvuww", "uuuvuuuuuuuuvuuu",
		"##wvu######wvu##", ".#wvu#...#wwvu#.", "##wvu####vv##u##", "wwwvuwwwvu##vuww", "uuuvuuu###.#vuuu", "##vuu##....#vu##", ".#vuu#.....#vu#.", ".#####.....####."],
	"well": [
		"......########......", "....##vwwwwwwv##....", "..##vwvwvwvwvwvv##..", ".#vwvwvwvwvwvwvwvu#.", "#vuvuvuvuvuvuvuvuuu#", "####################",
		"..#wu#........#wu#..", "..#wu#..#.....#wu#..", "..#wu#..#.....#wu#..", "..#wu#..#.....#wu#..", "..#wu#.###....#wu#..", ".##wu##vvu####uwu##.",
		"#sstts#vuu#ststtssd#", "#tddoooo#ooooooddtd#", "#dooooooooooooooood#", "#sdoooooooooooooodd#", "#stsdddooooooddsttd#", "#ttd#tsst#sstd#ttsd#",
		"#####dttd#dttd######", "#std#####dd####tstd#", "#ttsd#sttsd#stt#ttd#", "#mtdd#tttdd#ttd#dmm#", ".#mm##ddddd#ddd##m#.", "..################.."],
	"lamp": [
		"...###...", "..#iij#..", ".#iiijj#.", "##j###j##", ".#j#oo#..", ".#j#oo#..", ".#jo##j#.", ".#######.", "...#j#...", "...#k#...",
		"...#i#...", "...#i#...", "...#i#...", "...#i#...", "...#i#...", "...#i#...", "...#i#...", "..##i##..", "..#kij#..", ".#kiijj#.", ".#######."],
	"lamp_lit": [
		"...###...", "..#iij#..", ".#iiijj#.", "##j###j##", ".#jyyyj#.", ".#jyzyj#.", ".#jyyyj#.", ".#######.", "...#j#...", "...#k#...",
		"...#i#...", "...#i#...", "...#i#...", "...#i#...", "...#i#...", "...#i#...", "...#i#...", "..##i##..", "..#kij#..", ".#kiijj#.", ".#######."],
	"cart": [
		"..........................##", "........................##w#", "..####################.#wu#.", ".#wwwwwwwwwwwwwwwwwwww##wu#.", ".#vuvvvvuvvvvuuvvvvuvu#wu#..", ".#uuuuuuuuuuuuuuuuuuuuuu##..",
		".#wwwwwww###wwwwwwwwwwu#....", ".#vvvvv##wwv##vvv#vvvvu#....", ".#uuuu#wv#u#vv#u##uuuuu#....", ".####u#v##u##v####..####....", "....#wv##uvu##vv#..#v#......", "....#vuuuvwvuuuu#..#u#......",
		"....#vv##uvu##vu#.#vv#......", ".....#v##u##v#u#..#u#.......", ".....#vv#u#vvu#...##........", "......##vuuu##..............", "........####................"],
	"rubble": [
		"......##.........", "....##sd#..###...", "...#sstd#.#wwv##.", ".###ttdd####uwwv#", "#sd#dd##std##uu#.", "#tdd###stdd#std#.", "##########.####.."],
}

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for id: String in PROPS:
		var map: Array = PROPS[id]
		var img := Image.create(map[0].length(), map.size(), false, Image.FORMAT_RGBA8)
		for y in map.size():
			assert(map[y].length() == map[0].length(), "%s line %d" % [id, y])
			for x in map[y].length():
				if map[y][x] != ".": img.set_pixel(x, y, Color(COLORS[map[y][x]]))
		_save(img, id)
	_dead_tree()
	for id in ["rock_small"]:
		_save(Image.load_from_file("res://src/Assets/World/fields/%s.png" % id), id)
	_ragged_edge()
	for w in [4, 5, 6]:
		for h in [3, 4]:
			for kind: String in HouseScript.KINDS:
				if kind != "chapel" or h == 4:
					_save(_house(kind, w, h), "house_%s_%dx%d" % [kind, w, h])
	quit()

func _save(img: Image, id: String) -> void:
	assert(img.save_png(DIR + id + ".png") == OK)

## Grass of the fields growing over the first cells of a town. Drawn along the top; the game turns it.
func _ragged_edge() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var tiles := Image.load_from_file("res://src/Assets/World/fields/tileset_32.png")
	tiles.convert(Image.FORMAT_RGBA8)
	var img := Image.create(512, 40, false, Image.FORMAT_RGBA8)
	for x in 512:
		var deep := 15.0 + sin(x * TAU / 512.0 * 7.0) * 6.0 + sin(x * TAU / 512.0 * 19.0 + 1.0) * 5.0 + sin(x * TAU / 512.0 * 53.0) * 3.0
		for y in 40:
			if y < deep or (y < deep + 9.0 and rng.randf() < 0.35 * (1.0 - (y - deep) / 9.0)):
				img.set_pixel(x, y, tiles.get_pixel(x % 32, 4 * 32 + y % 32))
	_save(img, "edge")

func _dead_tree() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var img := Image.create(36, 44, false, Image.FORMAT_RGBA8)
	_branch(img, rng, Vector2(18, 41), -PI / 2, 13.0, 4.6)
	for x in [-4, -3, 3, 4]: # Roots
		img.set_pixel(18 + x, 41, Color(WOOD[1]))
		img.set_pixel(18 + x - signi(x), 40, Color(WOOD[1]))
	var used := img.get_used_rect().grow(1).intersection(Rect2i(0, 0, 36, 44))
	var bare := img.duplicate() as Image
	for y in 44:
		for x in 36:
			if bare.get_pixel(x, y).a > 0.0: continue
			for n: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var p := Vector2i(x, y) + n
				if Rect2i(0, 0, 36, 44).has_point(p) and bare.get_pixelv(p).a > 0.0:
					img.set_pixel(x, y, LINE)
					break
	_save(img.get_region(used), "tree_dead")

func _branch(img: Image, rng: RandomNumberGenerator, from: Vector2, angle: float, length: float, thick: float) -> void:
	var at := from
	for i in int(length):
		at += Vector2.from_angle(angle)
		angle += rng.randf_range(-0.12, 0.12)
		var t := maxf(1.0, lerpf(thick, thick * 0.65, i / length))
		for o in int(ceilf(t)):
			var p := Vector2i(int(at.x - t / 2.0 + o), int(at.y))
			if Rect2i(1, 1, 34, 42).has_point(p):
				img.set_pixelv(p, Color(["7a6f62", "5c5248", "443c37"][clampi(int(3.0 * o / t), 0, 2)]))
	if length > 4.0:
		for side in [-1, 1]:
			_branch(img, rng, at, angle + side * rng.randf_range(0.35, 0.75), length * rng.randf_range(0.62, 0.8), thick * 0.6)

# --- Houses --------------------------------------------------------------------

func _house(kind: String, w: int, h: int) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, w, h, 5])
	var wide := w * 32
	var tall := (h + 1) * 32
	var img := Image.create(wide, tall, false, Image.FORMAT_RGBA8)
	var eaves := (h - 1) * 32 + 8 # The roof hangs over the wall
	_wall(img, rng, kind, w, eaves - 6, tall - 5)
	if kind == "ruin":
		_burnt(img, rng, wide, eaves)
	else:
		_roof(img, rng, kind, wide, eaves)
	# Weeds along the foot of the wall
	for x in range(3, wide - 3, 2):
		if absi(x - HouseScript.door_x(w) * 2) < 12: continue
		for i in rng.randi_range(0, 5):
			img.set_pixel(x, tall - 5 - i, Color("5b6642") if i > 2 else Color("3f452f"))
	return img

func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)

func _box(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h).intersection(Rect2i(Vector2i.ZERO, img.get_size())), c)

func _wall(img: Image, rng: RandomNumberGenerator, kind: String, w: int, top: int, foot: int) -> void:
	var wide := w * 32
	var stone := kind == "chapel" or kind == "ruin"
	for y in range(top, foot + 1):
		for x in range(4, wide - 4):
			var c: Color
			if stone or y > foot - 12: # Stone plinth under every wall
				var row := (y - top) / 8
				var bx := (x + (row % 2) * 7) / 14
				var salt := absi(hash([bx, row, kind])) % 100 / 100.0
				c = Color(STONE[0]).lerp(Color(STONE[1]), salt * 0.8)
				if (y - top) % 8 == 7 or (x + (row % 2) * 7) % 14 == 0: c = Color(STONE[1]).darkened(0.35)
				elif (y - top) % 8 == 0: c = c.lerp(Color(STONE[2]), 0.45)
			else:
				var blotch := sin(x * 0.21 + y * 0.13) + sin(x * 0.07 - y * 0.31 + w)
				c = Color(PLASTER[0]).lerp(Color(PLASTER[1 if blotch < 0.0 else 2]), clampf(absf(blotch) * 0.35, 0.0, 0.6))
				if blotch < -1.35: # Plaster fallen off, laths behind
					c = Color(WOOD[1 if y % 4 == 0 else 0]).darkened(0.15)
			var under := y - top - 6
			c = c.darkened(0.48 if under < 5 else (0.24 if under < 9 else 0.08))
			img.set_pixel(x, y, c)
	if not stone:
		for i in w + 1: # Timber frame
			var x := clampi(i * 32 - 2, 4, wide - 8)
			_box(img, x, top, 4, foot - top - 11, Color(WOOD[1]).darkened(0.12))
			_box(img, x, top, 1, foot - top - 11, Color(WOOD[0]))
		_box(img, 4, foot - 13, wide - 8, 3, Color(WOOD[1]).darkened(0.1))
	_box(img, 4, top, 2, foot - top + 1, LINE)
	_box(img, wide - 6, top, 2, foot - top + 1, LINE)
	_box(img, 4, foot, wide - 8, 1, LINE)
	var middle := HouseScript.door_x(w) * 2
	_door(img, rng, middle, foot, kind)
	for wx: int in HouseScript.windows_x(w):
		_window(img, rng, wx * 2, foot - 24, kind)

func _door(img: Image, rng: RandomNumberGenerator, x: int, foot: int, kind: String) -> void:
	_box(img, x - 11, foot - 37, 22, 38, LINE)
	_box(img, x - 9, foot - 35, 18, 36, DARK)
	if kind == "ruin":
		return # Nothing left but the hole
	var ajar := kind == "clay"
	for i in range(0, 16, 4):
		if ajar and i > 7: break
		_box(img, x - 8 + i, foot - 34, 3, 34, Color(WOOD[0 if i % 8 else 1]))
		_box(img, x - 8 + i, foot - 34, 1, 34, Color(WOOD[2]).darkened(0.15))
	for y in [foot - 28, foot - 9]:
		_box(img, x - 8, y, 8 if ajar else 15, 2, Color("34343c"))
	if kind == "thatch" or kind == "slate": # Nailed shut
		for i in 24:
			_box(img, x - 12 + i, foot - 25 + i / 3, 1, 4, Color(WOOD[2]))
			_box(img, x - 12 + i, foot - 13 - i / 4, 1, 4, Color(WOOD[2]).darkened(0.1))
			_px(img, x - 12 + i, foot - 21 + i / 3, LINE)
			_px(img, x - 12 + i, foot - 9 - i / 4, LINE)
	if kind == "chapel": # Pointed arch
		for i in 9:
			_box(img, x - 9, foot - 35 + i, maxi(0, 7 - i), 1, LINE)
			_box(img, x + 9 - maxi(0, 7 - i), foot - 35 + i, maxi(0, 7 - i), 1, LINE)

func _window(img: Image, rng: RandomNumberGenerator, x: int, y: int, kind: String) -> void:
	_box(img, x - 9, y - 11, 18, 20, LINE)
	_box(img, x - 8, y - 10, 16, 18, Color(WOOD[1]))
	_box(img, x - 6, y - 8, 12, 14, DARK)
	if kind == "ruin":
		for i in 5: _box(img, x - 7 + i * 3, y - 14 - rng.randi_range(0, 5), 3, 5, Color(DARK, 1.0).lightened(0.03)) # Soot
		return
	_box(img, x - 1, y - 8, 2, 14, Color(WOOD[1]))
	_box(img, x - 6, y - 2, 12, 1, Color(WOOD[1]))
	for i in 3: # Shards still in the frame
		var sx := x - 6 + rng.randi_range(0, 10)
		_box(img, sx, y - 8 + (0 if i % 2 else 11), 2, 3, Color("55687a"))
	if rng.randf() < 0.45:
		for i in 20:
			_box(img, x - 10 + i, y - 6 + i / 4, 1, 4, Color(WOOD[2]).darkened(0.08))
			_px(img, x - 10 + i, y - 2 + i / 4, LINE)
	_box(img, x - 10, y + 8, 20, 2, Color(STONE[2]))

func _roof(img: Image, rng: RandomNumberGenerator, kind: String, wide: int, eaves: int) -> void:
	var ridge := int(eaves * 0.36)
	var base := Color(ROOFS[kind][0])
	var low := Color(ROOFS[kind][1])
	var high := Color(ROOFS[kind][2])
	var step := 9 if kind == "thatch" else 7
	var span := 4 if kind == "thatch" else 9
	var holes: Array[Vector3] = []
	for i in rng.randi_range(1, 2) + (1 if wide > 150 else 0):
		holes.append(Vector3(rng.randf_range(18, wide - 18), rng.randf_range(ridge + 12, eaves - 14), rng.randf_range(8, 15)))
		if kind == "chapel" and absf(holes[-1].x - wide / 2.0) < 30.0: # Clear of the cross
			holes[-1].x = 30.0 if holes[-1].x < wide / 2.0 else wide - 30.0
	for y in eaves:
		for x in wide:
			var front := y > ridge
			var row := (y - ridge) / step if front else (ridge - y) / 5
			var col := (x + (row % 2) * (span / 2) + (row * 3 if kind == "thatch" else 0)) / span
			var salt := absi(hash([col, row, front, kind])) % 1000 / 1000.0
			var in_row := (y - ridge) % step if front else 4 - (ridge - y) % 5
			var c := base.lerp(low, salt * 0.75)
			if salt > 0.93: c = low.darkened(0.3) # Slipped tile
			if in_row == 0: c = c.lerp(high, 0.55)
			elif in_row >= step - 2 and front: c = low.darkened(0.28)
			if (x + (row % 2) * (span / 2) + (row * 3 if kind == "thatch" else 0)) % span == 0: c = c.darkened(0.22)
			if not front: c = c.darkened(0.34)
			else: c = c.darkened(0.16 * float(y - ridge) / (eaves - ridge))
			# Moss creeping up from the eaves
			var moss := sin(x * 0.11 + wide) + sin(x * 0.043 + 2.0) + sin(y * 0.17 + x * 0.05)
			if front and moss > 1.25: c = c.lerp(Color("515a39"), 0.55)
			if absi(y - ridge) <= 2: c = high if y < ridge else (base if y == ridge else low.darkened(0.2))
			if x < 2 or x >= wide - 2 or y < 2 or y >= eaves - 2: c = LINE
			elif x < 5 or x >= wide - 5: c = Color(WOOD[1 if x < 5 else 0]).darkened(0.1) if front else c # Barge boards
			for hole in holes:
				var d := Vector2(x - hole.x, (y - hole.y) * 1.25).length() + sin(x * 0.9) * 1.6 + sin(y * 1.3 + x * 0.4) * 1.6
				if d < hole.z - 2.0:
					c = DARK
					if posmod(x - 6, 16) < 3: c = Color(WOOD[1]).darkened(0.25) # Rafters
					if posmod(y - ridge, 14) < 2: c = Color(WOOD[1]).darkened(0.05)
					if d > hole.z - 4.0 and y < hole.y: c = Color("0f0e13")
				elif d < hole.z: c = LINE
			img.set_pixel(x, y, c)
	if kind == "chapel":
		_cross(img, wide / 2, ridge + 22)
	else:
		_chimney(img, 26 if rng.randf() < 0.5 else wide - 42, maxi(2, ridge - 14))

func _chimney(img: Image, x: int, y: int) -> void:
	_box(img, x, y, 16, 24, LINE)
	for row in 5:
		for i in 14:
			var c := Color(STONE[0 if (i + row * 4) / 7 % 2 else 1])
			if (i + row * 4) % 7 == 0: c = Color(STONE[1]).darkened(0.3)
			for k in 4: _px(img, x + 1 + i, y + 3 + row * 4 + k, c.lightened(0.08) if k == 0 else c)
	_box(img, x + 1, y + 1, 14, 5, Color(STONE[2]))
	_box(img, x + 4, y + 2, 8, 3, DARK)

func _cross(img: Image, x: int, y: int) -> void:
	for pass_i in 2:
		var grow := 2 - pass_i * 2
		var c := LINE if pass_i == 0 else Color("8c8a90")
		_box(img, x - 2 - grow, y - 16 - grow, 4 + grow * 2, 30 + grow * 2, c)
		_box(img, x - 9 - grow, y - 9 - grow, 18 + grow * 2, 4 + grow * 2, c)
	_box(img, x + 1, y - 16, 1, 30, Color("66656b"))

## No roof any more: black walls around ash and fallen beams.
func _burnt(img: Image, rng: RandomNumberGenerator, wide: int, eaves: int) -> void:
	for y in eaves:
		for x in wide:
			var edge := mini(mini(x, wide - 1 - x), y)
			var jag := int(sin(x * 0.35) * 2.0 + sin(x * 0.13 + 1.0) * 2.0) if y < 12 else 0
			if edge < 2: img.set_pixel(x, y, LINE)
			elif edge < 9 + jag:
				var salt := absi(hash([x / 9, y / 7])) % 100 / 100.0
				var c := Color(STONE[0]).lerp(Color(STONE[1]), salt).darkened(0.12)
				if x % 9 == 0 or y % 7 == 0: c = c.darkened(0.3)
				img.set_pixel(x, y, c)
			elif edge < 11 + jag: img.set_pixel(x, y, LINE)
			else:
				var ash := absi(hash([x / 3, y / 2, 4])) % 100
				img.set_pixel(x, y, Color("221f24") if ash < 60 else (Color("2c282b") if ash < 90 else Color("3b3636")))
	for i in 5 + wide / 40: # Beams that came down
		var at := Vector2(rng.randf_range(14, wide - 14), rng.randf_range(16, eaves - 12))
		var dir := Vector2.from_angle(rng.randf_range(-1.0, 1.0))
		var long := rng.randf_range(18, 44)
		for k in int(long):
			var p := Vector2i(at + dir * (k - long / 2.0))
			if p.x < 12 or p.x > wide - 13 or p.y < 14 or p.y > eaves - 8: continue
			_box(img, p.x, p.y, 2, 1, Color(WOOD[0]).darkened(0.1))
			_box(img, p.x, p.y + 1, 2, 2, Color(WOOD[1]).darkened(0.35))
			_px(img, p.x, p.y + 3, LINE)
	# The front wall broke off at different heights
	for x in range(4, wide - 4):
		var top := eaves - 6 + int(4.0 + sin(x * 0.09) * 4.0 + sin(x * 0.31) * 2.0)
		for y in range(eaves - 8, top): _px(img, x, y, Color("221f24"))
		_box(img, x, top, 1, 2, LINE)
		_box(img, x, top + 2, 1, 2, Color(STONE[2]).darkened(0.15))
