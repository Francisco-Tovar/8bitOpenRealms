extends RefCounted
class_name DungeonLayout
## The world map as a pure function of the seed: endless, and split into places by distance from the start. Every wall between two chunks is described once,
## so both sides always agree on where the doorway is, whatever order chunks load in.

const SIZE := 16
const SOLID := 0
const FLOOR := 1
const DOOR := 2 # Floor on the chunk border; becomes wall while a boss arena is sealed

## The world starts as a dungeon and changes the further out you go. New places go at the end of the list.
enum Place { DUNGEON, FIELDS, TOWN }
const PLACES := [
	{"place": Place.DUNGEON, "from": 0.0},
	{"place": Place.FIELDS, "from": 8.0}, # Chunks from the start, give or take BORDER_WOBBLE
]
const BORDER_WOBBLE := 2.0

## Abandoned towns lie scattered through the far fields: at most one in each square of TOWN_GRID chunks.
const TOWN_FROM := 12.5
const TOWN_GRID := 7
const TOWN_RADIUS := 2.3

const EXTRA_DOOR_CHANCE := 0.45
const REGION_SIZE := 3 # Chunks per themed region

enum Room { HALLS, TUNNELS, TWIN, RING, CAVE, PILLARS, RUBBLE, GREAT_HALL }
const THEMES := [
	[Room.HALLS, Room.HALLS, Room.TUNNELS, Room.TWIN, Room.RUBBLE],         # Crypt
	[Room.CAVE, Room.CAVE, Room.CAVE, Room.TUNNELS, Room.RUBBLE],          # Cavern
	[Room.PILLARS, Room.PILLARS, Room.GREAT_HALL, Room.RING, Room.HALLS, Room.TWIN], # Keep
]

var world_seed: int = 0
var arenas: Dictionary = {} # chunk -> sub type ("TL", "TR", "BL", "BR")
var sealed: Dictionary = {} # chunk -> true while its doors are shut
var _cells: Dictionary = {} # chunk -> PackedByteArray
var _plans: Dictionary = {} # town chunk -> what stands on its four lots
var _noise := FastNoiseLite.new()

func _init(p_seed: int = 0) -> void:
	world_seed = p_seed
	_noise.seed = hash(p_seed)
	_noise.frequency = 1.0

func add_arena_chunk(chunk: Vector2i, sub_type: String) -> void:
	arenas[chunk] = sub_type
	for d: Vector2i in [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		_cells.erase(chunk + d)

func place_of(chunk: Vector2i) -> Place:
	if arenas.has(chunk):
		return Place.DUNGEON # The boss always sits in a stone keep
	var distance := chunk.length() + _noise.get_noise_2d(chunk.x * 0.23, chunk.y * 0.23) * 2.0 * BORDER_WOBBLE
	var found: Place = Place.DUNGEON
	for entry: Dictionary in PLACES:
		if distance >= entry["from"]:
			found = entry["place"]
	return Place.TOWN if found == Place.FIELDS and _town_at(chunk) else found

func _town_at(chunk: Vector2i) -> bool:
	var square := Vector2i((Vector2(chunk) / TOWN_GRID).floor())
	var rng := _rng(square, 7)
	var center := Vector2(square * TOWN_GRID) + Vector2(rng.randf_range(1.5, 4.5), rng.randf_range(1.5, 4.5))
	return center.length() >= TOWN_FROM and center.distance_to(chunk) <= TOWN_RADIUS

func is_open_country(chunk: Vector2i) -> bool:
	return place_of(chunk) != Place.DUNGEON

## -1 .. 1, changing slowly over the land: bare ground, tall grass, woods. `layer` picks a separate pattern.
func patch(chunk: Vector2i, x: int, y: int, layer: int) -> float:
	if layer == 0 and place_of(chunk) == Place.TOWN:
		# Cobbles on the streets, broken cobbles where they crumble and along their edges
		if is_street(chunk, x, y):
			return 1.0 if _noise.get_noise_2d((chunk.x * SIZE + x) * 0.31, (chunk.y * SIZE + y) * 0.31 + 900.0) > 0.16 else -1.0
		for n: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if is_street(chunk, x + n.x, y + n.y):
				return 1.0
		return 0.0
	return clampf(_noise.get_noise_2d((chunk.x * SIZE + x) * 0.09 + layer * 500.0, (chunk.y * SIZE + y) * 0.09) * 2.2, -1.0, 1.0)

## Cell type; x and y may run past the chunk border into the neighbours.
func cell(chunk: Vector2i, x: int, y: int) -> int:
	var c := chunk
	if x < 0:
		c.x -= 1
		x += SIZE
	elif x >= SIZE:
		c.x += 1
		x -= SIZE
	if y < 0:
		c.y -= 1
		y += SIZE
	elif y >= SIZE:
		c.y += 1
		y -= SIZE
	var value: int = get_cells(c)[y * SIZE + x]
	return SOLID if value == DOOR and sealed.has(c) else value

func is_floor(chunk: Vector2i, x: int, y: int) -> bool:
	return cell(chunk, x, y) != SOLID

## True for a cell that is built of dungeon stone. That includes the outer wall and the doorways of a
## dungeon where they stand on the first row of cells of the open country next to it.
func is_dungeon_stone(chunk: Vector2i, x: int, y: int) -> bool:
	var c := chunk + Vector2i(floori(float(x) / SIZE), floori(float(y) / SIZE))
	if not is_open_country(c):
		return true
	x = posmod(x, SIZE)
	y = posmod(y, SIZE)
	return (x == 0 and not is_open_country(c + Vector2i.LEFT)) or (x == SIZE - 1 and not is_open_country(c + Vector2i.RIGHT)) \
			or (y == 0 and not is_open_country(c + Vector2i.UP)) or (y == SIZE - 1 and not is_open_country(c + Vector2i.DOWN))

func get_cells(chunk: Vector2i) -> PackedByteArray:
	if not _cells.has(chunk):
		_cells[chunk] = _build_arena(chunk) if arenas.has(chunk) else _build_outside(chunk)
	return _cells[chunk]

func _build_outside(chunk: Vector2i) -> PackedByteArray:
	match place_of(chunk):
		Place.TOWN: return _build_town(chunk)
		Place.FIELDS: return _build_field(chunk)
	return _build_room(chunk)

# --- Towns ---------------------------------------------------------------------

## The street running south through a column of chunks: x = first cell, y = width.
func _street_x(column: int) -> Vector2i:
	return [Vector2i(6, 2), Vector2i(6, 3), Vector2i(7, 2), Vector2i(7, 3), Vector2i(8, 2)][_rng(Vector2i(column, 0), 8).randi() % 5]

## First row of the street running east through a row of chunks; it is three cells wide.
func _street_y(row: int) -> int:
	return 6 + _rng(Vector2i(0, row), 9).randi() % 2

## Streets belong to whole rows and columns of chunks, so they always meet at the chunk border.
func is_street(chunk: Vector2i, x: int, y: int) -> bool:
	var c := chunk + Vector2i(floori(float(x) / SIZE), floori(float(y) / SIZE))
	if place_of(c) != Place.TOWN:
		return false
	x = posmod(x, SIZE)
	y = posmod(y, SIZE)
	var south := _street_x(c.x)
	var east := _street_y(c.y)
	return (x >= south.x and x < south.x + south.y) or (y >= east and y < east + 3)

## What stands where: "houses" as {rect, kind}, "graves" and "yards" as Rect2i, all in cells.
func town_plan(chunk: Vector2i) -> Dictionary:
	get_cells(chunk)
	return _plans[chunk]

## A crossroads with four lots. Houses leave enough room on every side that _smooth never touches them.
func _build_town(chunk: Vector2i) -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(SIZE * SIZE)
	g.fill(FLOOR)
	var rng := _rng(chunk, 10)
	var closed := _wall_off(g, chunk)
	var plan := {"houses": [], "graves": [], "yards": []}
	var south := _street_x(chunk.x)
	var east := _street_y(chunk.y)
	for lot in 4:
		var left := lot % 2 == 0
		var top := lot < 2
		var area := Rect2i(2, 3, south.x - 2, east - 3)
		if not left:
			area.position.x = south.x + south.y
			area.size.x = 14 - area.position.x
		if not top:
			area.position.y = east + 3
			area.size.y = 13 - area.position.y
		var roll := rng.randf()
		var w := area.size.x - (1 if area.size.x > 4 and rng.randf() < 0.35 else 0)
		var h := area.size.y - (1 if area.size.y > 3 and rng.randf() < 0.35 else 0)
		var kind := rng.randi_range(0, 2) # Slate, clay, thatch
		var fate := rng.randf()
		if closed.has(Vector2i.LEFT if left else Vector2i.RIGHT) or closed.has(Vector2i.UP if top else Vector2i.DOWN):
			roll = 1.0
		if roll < 0.68:
			if fate < 0.24: kind = 3 # Burnt out
			elif h == 4 and fate > 0.72: kind = 4 # Chapel
			# Built up to the street, so doors open onto it
			var house := Rect2i(area.position.x if not left else area.end.x - w, area.end.y - h, w, h)
			plan["houses"].append({"rect": house, "kind": kind})
			_rect(g, house.position.x, house.position.y, house.end.x - 1, house.end.y - 1, SOLID)
		else:
			plan["graves" if roll < 0.82 else "yards"].append(area)
	_smooth(g)
	_plans[chunk] = plan
	return g

## Walls the sides that face a dungeon or an arena, apart from the doorway. Returns those sides.
func _wall_off(g: PackedByteArray, chunk: Vector2i) -> Array[Vector2i]:
	var closed: Array[Vector2i] = []
	for side: Array in [[Vector2i.UP, true, 0, 1], [Vector2i.DOWN, true, (SIZE - 1) * SIZE, 1], [Vector2i.LEFT, false, 0, SIZE], [Vector2i.RIGHT, false, SIZE - 1, SIZE]]:
		var other: Vector2i = chunk + side[0]
		if is_open_country(other):
			continue
		closed.append(side[0])
		var first: Vector2i = other if side[0] in [Vector2i.UP, Vector2i.LEFT] else chunk
		var door := doorway(first, side[1])
		for i in SIZE:
			if i < door.x or i >= door.x + door.y:
				g[side[2] + i * side[3]] = SOLID
	return closed

# --- Doorways ------------------------------------------------------------------

func _rng(chunk: Vector2i, salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, chunk.x, chunk.y, salt])
	return rng

## Every chunk keeps a door toward the origin, so the whole dungeon is reachable.
func _parent(chunk: Vector2i) -> Vector2i:
	if chunk == Vector2i.ZERO:
		return chunk
	var step_x := Vector2i(-signi(chunk.x), 0)
	var step_y := Vector2i(0, -signi(chunk.y))
	if chunk.x == 0:
		return chunk + step_y
	if chunk.y == 0:
		return chunk + step_x
	return chunk + (step_x if _rng(chunk, 1).randf() < 0.5 else step_y)

## Doorway between a chunk and its east / south neighbour: x = first cell, y = width (0 = no door).
func doorway(chunk: Vector2i, south: bool) -> Vector2i:
	var other := chunk + (Vector2i.DOWN if south else Vector2i.RIGHT)
	if arenas.has(chunk) and arenas.has(other):
		return Vector2i(0, SIZE)
	if arenas.has(chunk) or arenas.has(other):
		return Vector2i(6, 4)
	if is_open_country(chunk) and is_open_country(other):
		return Vector2i(0, SIZE)
	var rng := _rng(chunk, 3 if south else 2)
	var needed := _parent(chunk) == other or _parent(other) == chunk \
			or chunk == Vector2i.ZERO or other == Vector2i.ZERO
	if rng.randf() > EXTRA_DOOR_CHANCE and not needed:
		return Vector2i.ZERO
	var roll := rng.randf()
	var width := 3
	if roll > 0.85:
		width = rng.randi_range(8, 10)
	elif roll > 0.65:
		width = rng.randi_range(5, 6)
	elif roll > 0.35:
		width = 4
	return Vector2i(rng.randi_range(2, 14 - width), width)

# --- Rooms ---------------------------------------------------------------------

func _build_arena(chunk: Vector2i) -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(SIZE * SIZE)
	g.fill(FLOOR)
	var type: String = arenas[chunk]
	for i in SIZE:
		var edge := DOOR if i >= 6 and i <= 9 else SOLID
		if type.contains("T"): g[i] = edge
		if type.contains("B"): g[(SIZE - 1) * SIZE + i] = edge
		if type.contains("L"): g[i * SIZE] = edge
		if type.contains("R"): g[i * SIZE + SIZE - 1] = edge
	return g

## Open ground that runs on into the next chunk, with a few rocky outcrops. Only the side toward
## a dungeon or an arena is walled off, apart from its doorway.
func _build_field(chunk: Vector2i) -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(SIZE * SIZE)
	g.fill(FLOOR)
	var rng := _rng(chunk, 6)
	for i in rng.randi_range(0, 2):
		var w := rng.randi_range(3, 6)
		var h := rng.randi_range(2, 4)
		var x := rng.randi_range(3, 13 - w)
		var y := rng.randi_range(3, 13 - h)
		_rect(g, x, y, x + w - 1, y + h - 1, SOLID)
		if rng.randf() < 0.6: # A second block makes it less square
			_rect(g, x + rng.randi_range(-1, 2), y + rng.randi_range(-1, 2), x + w - rng.randi_range(0, 2), y + h, SOLID)
	_wall_off(g, chunk)
	_smooth(g)
	_join_pockets(g, rng)
	return g

func _build_room(chunk: Vector2i) -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(SIZE * SIZE)
	var rng := _rng(chunk, 4)

	if chunk == Vector2i.ZERO:
		_rect(g, 3, 3, 12, 12)
	else:
		var region := Vector2i(floori(float(chunk.x) / REGION_SIZE), floori(float(chunk.y) / REGION_SIZE))
		var theme: Array = THEMES[_rng(region, 5).randi() % THEMES.size()]
		_carve_room(g, theme[rng.randi() % theme.size()], rng)

	# Open the doorways and lead each one to the nearest floor.
	var n := doorway(chunk + Vector2i.UP, true)
	var s := doorway(chunk, true)
	var w := doorway(chunk + Vector2i.LEFT, false)
	var e := doorway(chunk, false)
	for i in range(n.x, n.x + n.y): g[i] = DOOR
	for i in range(s.x, s.x + s.y): g[(SIZE - 1) * SIZE + i] = DOOR
	for i in range(w.x, w.x + w.y): g[i * SIZE] = DOOR
	for i in range(e.x, e.x + e.y): g[i * SIZE + SIZE - 1] = DOOR
	var mouths: Array[Vector2i] = []
	if n.y > 0: mouths.append(Vector2i(n.x + n.y / 2, 2))
	if s.y > 0: mouths.append(Vector2i(s.x + s.y / 2, 13))
	if w.y > 0: mouths.append(Vector2i(2, w.x + w.y / 2))
	if e.y > 0: mouths.append(Vector2i(13, e.x + e.y / 2))
	for m in mouths:
		_lane(g, m, _nearest_floor(g, m), rng.randf() < 0.5)
	if n.y > 0: _rect(g, n.x, 1, n.x + n.y - 1, 2)
	if s.y > 0: _rect(g, s.x, 13, s.x + s.y - 1, 14)
	if w.y > 0: _rect(g, 1, w.x, 2, w.x + w.y - 1)
	if e.y > 0: _rect(g, 13, e.x, 14, e.x + e.y - 1)

	_smooth(g)
	_join_pockets(g, rng)
	return g

func _carve_room(g: PackedByteArray, room: int, rng: RandomNumberGenerator) -> void:
	match room:
		Room.HALLS:
			for i in rng.randi_range(1, 3):
				_random_rect(g, rng, 4, 9, 4, 8)
		Room.TUNNELS:
			var c := Vector2i(rng.randi_range(4, 11), rng.randi_range(4, 11))
			_rect(g, c.x - 1, c.y - 1, c.x + 1, c.y + 1)
			if rng.randf() < 0.6:
				_random_rect(g, rng, 3, 5, 3, 5)
		Room.TWIN:
			var flip := rng.randf() < 0.5
			var a := Vector2i(rng.randi_range(4, 6), rng.randi_range(4, 6))
			var b := Vector2i(rng.randi_range(4, 6), rng.randi_range(4, 6))
			var ax := 15 - a.x if flip else 1
			var bx := 1 if flip else 15 - b.x
			_rect(g, ax, 1, ax + a.x - 1, a.y)
			_rect(g, bx, 15 - b.y, bx + b.x - 1, 14)
			_lane(g, Vector2i(ax + a.x / 2, a.y / 2 + 1), Vector2i(bx + b.x / 2, 14 - b.y / 2), rng.randf() < 0.5)
		Room.RING:
			var x0 := rng.randi_range(1, 2)
			var y0 := rng.randi_range(1, 2)
			var x1 := rng.randi_range(12, 14)
			var y1 := rng.randi_range(12, 14)
			_rect(g, x0, y0, x1, y1)
			_bite_corners(g, rng, x0, y0, x1, y1)
			_rect(g, x0 + rng.randi_range(3, 4), y0 + rng.randi_range(3, 4), x1 - rng.randi_range(3, 4), y1 - rng.randi_range(3, 4), SOLID)
		Room.CAVE:
			_carve_cave(g, rng)
		Room.PILLARS:
			_rect(g, rng.randi_range(1, 3), rng.randi_range(1, 3), rng.randi_range(12, 14), rng.randi_range(12, 14))
			var gap := rng.randi_range(4, 5)
			for py in range(rng.randi_range(3, 4), 12, gap):
				for px in range(rng.randi_range(3, 4), 12, gap):
					if rng.randf() < 0.8:
						_rect(g, px, py, px + 1, py + 1, SOLID)
		Room.RUBBLE:
			_rect(g, 1, rng.randi_range(1, 2), 14, rng.randi_range(13, 14))
			for i in rng.randi_range(3, 6):
				var bw := rng.randi_range(2, 4)
				var bh := rng.randi_range(2, 4)
				var bx := rng.randi_range(1, 15 - bw)
				var by := rng.randi_range(1, 15 - bh)
				# Hug a side, so the middle stays open for fights
				if rng.randf() < 0.5:
					bx = 1 if rng.randf() < 0.5 else 15 - bw
				else:
					by = 1 if rng.randf() < 0.5 else 15 - bh
				_rect(g, bx, by, bx + bw - 1, by + bh - 1, SOLID)
		_:
			var x1 := rng.randi_range(12, 14)
			var y1 := rng.randi_range(12, 14)
			_rect(g, 1, 1, x1, y1)
			_bite_corners(g, rng, 1, 1, x1, y1)
			if rng.randf() < 0.5:
				var px := rng.randi_range(5, 9)
				var py := rng.randi_range(5, 9)
				_rect(g, px, py, px + rng.randi_range(1, 3), py + rng.randi_range(1, 2), SOLID)

func _bite_corners(g: PackedByteArray, rng: RandomNumberGenerator, x0: int, y0: int, x1: int, y1: int) -> void:
	for corner in 4:
		if rng.randf() < 0.6:
			var w := rng.randi_range(2, 4)
			var h := rng.randi_range(2, 4)
			var x := x0 if corner % 2 == 0 else x1 - w + 1
			var y := y0 if corner < 2 else y1 - h + 1
			_rect(g, x, y, x + w - 1, y + h - 1, SOLID)

func _carve_cave(g: PackedByteArray, rng: RandomNumberGenerator) -> void:
	for y in range(1, 15):
		for x in range(1, 15):
			g[y * SIZE + x] = SOLID if rng.randf() < 0.42 else FLOOR
	for pass_i in 3:
		var prev := g.duplicate()
		for y in range(1, 15):
			for x in range(1, 15):
				var walls := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if prev[(y + dy) * SIZE + x + dx] == SOLID:
							walls += 1
				g[y * SIZE + x] = SOLID if walls >= 5 else FLOOR

# --- Carving helpers (rooms stay inside cells 1..14) -----------------------------

func _rect(g: PackedByteArray, x0: int, y0: int, x1: int, y1: int, value: int = FLOOR) -> void:
	for y in range(maxi(1, y0), mini(14, y1) + 1):
		for x in range(maxi(1, x0), mini(14, x1) + 1):
			g[y * SIZE + x] = value

func _random_rect(g: PackedByteArray, rng: RandomNumberGenerator, w0: int, w1: int, h0: int, h1: int) -> void:
	var w := rng.randi_range(w0, w1)
	var h := rng.randi_range(h0, h1)
	var x := rng.randi_range(1, 15 - w)
	var y := rng.randi_range(1, 15 - h)
	_rect(g, x, y, x + w - 1, y + h - 1)

## L-shaped corridor, three cells wide.
func _lane(g: PackedByteArray, from: Vector2i, to: Vector2i, x_first: bool) -> void:
	var corner := Vector2i(to.x, from.y) if x_first else Vector2i(from.x, to.y)
	for leg: Array in [[from, corner], [corner, to]]:
		var a: Vector2i = leg[0]
		var b: Vector2i = leg[1]
		_rect(g, mini(a.x, b.x) - 1, mini(a.y, b.y) - 1, maxi(a.x, b.x) + 1, maxi(a.y, b.y) + 1)

func _nearest_floor(g: PackedByteArray, from: Vector2i) -> Vector2i:
	var best := Vector2i(8, 8)
	var best_d := 999
	for y in range(1, 15):
		for x in range(1, 15):
			if g[y * SIZE + x] == FLOOR:
				var d := absi(x - from.x) + absi(y - from.y)
				if d < best_d:
					best_d = d
					best = Vector2i(x, y)
	return best

## Only ever removes wall, so it cannot cut a room in two: no slivers thinner than two cells,
## no corridor too tight to walk, no walls touching only by a corner.
func _smooth(g: PackedByteArray) -> void:
	var changed := true
	while changed:
		changed = false
		for y in range(1, 15):
			for x in range(1, 15):
				var i := y * SIZE + x
				if g[i] == SOLID:
					if not _in_solid_block(g, x, y):
						g[i] = FLOOR
						changed = true
				elif _run(g, x, y, Vector2i.DOWN) < 3:
					var end := y
					while end < 14 and g[(end + 1) * SIZE + x] != SOLID:
						end += 1
					if end == 14:
						end = y
						while g[(end - 1) * SIZE + x] != SOLID:
							end -= 1
						end -= 2
					g[(end + 1) * SIZE + x] = FLOOR
					changed = true
				elif _run(g, x, y, Vector2i.RIGHT) < 2:
					g[i + (1 if x < 14 else -1)] = FLOOR
					changed = true
		for y in range(0, 15):
			for x in range(0, 15):
				var a := g[y * SIZE + x] == SOLID
				var b := g[y * SIZE + x + 1] == SOLID
				var c := g[(y + 1) * SIZE + x] == SOLID
				var d := g[(y + 1) * SIZE + x + 1] == SOLID
				if a != d or b != c or a == b:
					continue
				for p: Vector2i in [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x, y + 1), Vector2i(x + 1, y + 1)]:
					if g[p.y * SIZE + p.x] == SOLID and p.x > 0 and p.x < 15 and p.y > 0 and p.y < 15:
						g[p.y * SIZE + p.x] = FLOOR
						changed = true
						break

func _in_solid_block(g: PackedByteArray, x: int, y: int) -> bool:
	for oy in [-1, 0]:
		for ox in [-1, 0]:
			var i: int = (y + oy) * SIZE + x + ox
			if g[i] == SOLID and g[i + 1] == SOLID and g[i + SIZE] == SOLID and g[i + SIZE + 1] == SOLID:
				return true
	return false

## Length of the floor run through a cell; a doorway counts as open-ended.
func _run(g: PackedByteArray, x: int, y: int, dir: Vector2i) -> int:
	var length := 1
	for side in [1, -1]:
		var p: Vector2i = Vector2i(x, y) + dir * side
		while p.x >= 0 and p.x < SIZE and p.y >= 0 and p.y < SIZE:
			var v := g[p.y * SIZE + p.x]
			if v == SOLID:
				break
			if v == DOOR:
				return 99
			length += 1
			p += dir * side
	return length

func _join_pockets(g: PackedByteArray, rng: RandomNumberGenerator) -> void:
	for attempt in 12:
		var start := g.find(FLOOR)
		var seen := PackedByteArray()
		seen.resize(SIZE * SIZE)
		seen[start] = 1
		var stack: Array[int] = [start]
		while not stack.is_empty():
			var i: int = stack.pop_back()
			var x := i % SIZE
			for n in [i - SIZE, i + SIZE, i - 1 if x > 0 else -1, i + 1 if x < SIZE - 1 else -1]:
				if n >= 0 and n < SIZE * SIZE and g[n] != SOLID and seen[n] == 0:
					seen[n] = 1
					stack.append(n)
		var orphan := -1
		var main := PackedByteArray()
		main.resize(SIZE * SIZE)
		for i in g.size():
			if seen[i] == 1:
				main[i] = g[i]
			elif g[i] == FLOOR and orphan < 0:
				orphan = i
		if orphan < 0:
			return
		var from := Vector2i(orphan % SIZE, orphan / SIZE)
		_lane(g, from, _nearest_floor(main, from), rng.randf() < 0.5)
		_smooth(g)
