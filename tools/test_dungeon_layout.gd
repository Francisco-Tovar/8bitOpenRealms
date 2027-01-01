extends SceneTree
## Checks the dungeon map over many seeds:
##   godot --headless --path . -s tools/test_dungeon_layout.gd

const Layout := preload("res://src/World/DungeonLayout.gd")
const N := 16
var _towns := 0
var _houses := 0

func _init() -> void:
	var problems := {}
	var rooms := 0
	var floor_cells := 0
	var shapes := {}
	var worst_ms := 0.0
	for s in 12:
		var map: RefCounted = Layout.new(s * 7919 + 1)
		if s % 3 == 2:
			for o: Vector2i in {Vector2i(0, 0): 0, Vector2i(1, 0): 0, Vector2i(0, 1): 0, Vector2i(1, 1): 0}:
				map.add_arena_chunk(Vector2i(3, 2) + o, ("T" if o.y == 0 else "B") + ("L" if o.x == 0 else "R"))
		var radius := 5
		for cy in range(-radius, radius + 1):
			for cx in range(-radius, radius + 1):
				var c := Vector2i(cx, cy)
				var t := Time.get_ticks_usec()
				var g: PackedByteArray = map.get_cells(c)
				worst_ms = maxf(worst_ms, (Time.get_ticks_usec() - t) / 1000.0)
				rooms += 1
				shapes[g] = true
				for i in N:
					# Two fields share an open edge; only its corners may differ, where a wall ends
					if i in [0, N - 1] and map.is_open_country(c): continue
					if (g[i * N + N - 1] == 0) != (map.get_cells(c + Vector2i.RIGHT)[i * N] == 0): _add(problems, "door mismatch east", c, s)
					if (g[(N - 1) * N + i] == 0) != (map.get_cells(c + Vector2i.DOWN)[i] == 0): _add(problems, "door mismatch south", c, s)
				for y in N:
					for x in N:
						if g[y * N + x] == 0: continue
						floor_cells += 1
						if not map.is_floor(c, x, y - 1) and not map.is_floor(c, x, y + 1): _add(problems, "one-cell corridor", c, s)
				if not _is_connected(g): _add(problems, "room split in two", c, s)
		if _reachable(map, radius) != (radius * 2 + 1) ** 2: _add(problems, "unreachable room", Vector2i.ZERO, s)
	_check_country(problems)
	print("Rooms %d, distinct layouts %d, average floor %.0f%%, slowest room %.1f ms" % [rooms, shapes.size(), 100.0 * floor_cells / rooms / 256.0, worst_ms])
	for p: String in problems: print("FAIL ", p, " ", problems[p])
	print("PASS" if problems.is_empty() else "FAILED")
	quit(0 if problems.is_empty() else 1)

## Fields begin some way out in every direction, join up without gaps and never trap anyone.
func _check_country(problems: Dictionary) -> void:
	var fields := 0
	var nearest := 99.0
	for s in 6:
		var map: RefCounted = Layout.new(s * 104729 + 5)
		var again: RefCounted = Layout.new(s * 104729 + 5)
		for dir: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.ONE, -Vector2.ONE]:
			if not map.is_open_country(Vector2i(dir * 14)): _add(problems, "no fields 14 chunks out", Vector2i(dir * 14), s)
		for cy in range(-13, 19):
			for cx in range(-13, 19):
				var c := Vector2i(cx, cy)
				if not map.is_open_country(c): continue
				nearest = minf(nearest, c.length())
				# The border and one wedge of open land are enough to see every kind of neighbour
				if c.length() > 11.0 and (cx < 0 or cy < 0): continue
				fields += 1
				var g: PackedByteArray = map.get_cells(c)
				if g != again.get_cells(c): _add(problems, "same seed, different field", c, s)
				if not _is_connected(g): _add(problems, "field split in two", c, s)
				if g.count(0) > 110: _add(problems, "field is not open", c, s)
				if map.place_of(c) == Layout.Place.TOWN: _check_town(problems, map, c, s, g)
				for y in N:
					for x in N:
						if g[y * N + x] != 0 and not map.is_floor(c, x, y - 1) and not map.is_floor(c, x, y + 1): _add(problems, "one-cell gap in a field", c, s)
				for side: Array in [[Vector2i.UP, N * 0, 1], [Vector2i.DOWN, (N - 1) * N, 1], [Vector2i.LEFT, 0, N], [Vector2i.RIGHT, N - 1, N]]:
					var o: PackedByteArray = map.get_cells(c + side[0])
					var back: int = {Vector2i.UP: (N - 1) * N, Vector2i.DOWN: 0, Vector2i.LEFT: N - 1, Vector2i.RIGHT: 0}[side[0]]
					var way := 0
					for i in range(1, N - 1):
						var here := g[side[1] + i * side[2]] != 0
						if here != (o[back + i * side[2]] != 0): _add(problems, "field edge does not match", c, s)
						way += int(here)
					if map.is_open_country(c + side[0]) and way != N - 2: _add(problems, "wall between two fields", c, s)
		if _reachable(map, 12) != 25 * 25: _add(problems, "unreachable chunk", Vector2i.ZERO, s)
	if nearest < 5.0: _add(problems, "fields too close to the start", Vector2i.ZERO, 0)
	if _towns < 40: _add(problems, "hardly any towns", Vector2i.ZERO, 0)
	print("Open chunks %d, nearest %.1f chunks from the start; town chunks %d with %d houses" % [fields, nearest, _towns, _houses])

## Houses keep their exact shape, stand clear of the streets, and streets go on next door.
func _check_town(problems: Dictionary, map: RefCounted, c: Vector2i, s: int, g: PackedByteArray) -> void:
	_towns += 1
	var solid := 0
	for house: Dictionary in map.town_plan(c)["houses"]:
		_houses += 1
		var r: Rect2i = house["rect"]
		if r.size.x < 4 or r.size.x > 6 or r.size.y < 3 or r.size.y > 4: _add(problems, "house without a picture", c, s)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				solid += int(g[y * N + x] == 0)
				if map.is_street(c, x, y): _add(problems, "house on the street", c, s)
		solid -= r.get_area()
	if solid != 0: _add(problems, "house was cut into", c, s)
	for i in N:
		if map.place_of(c + Vector2i.RIGHT) == Layout.Place.TOWN and map.is_street(c, N - 1, i) != map.is_street(c + Vector2i.RIGHT, 0, i): _add(problems, "street ends at the border", c, s)

func _add(problems: Dictionary, what: String, chunk: Vector2i, s: int) -> void:
	if not problems.has(what): problems[what] = [0, chunk, s]
	problems[what][0] += 1

func _is_connected(g: PackedByteArray) -> bool:
	var total := g.size() - g.count(0)
	var stack: Array[int] = [g.find(1)]
	var seen := {stack[0]: true}
	while not stack.is_empty():
		var i: int = stack.pop_back()
		for n in [i - N, i + N, i - 1 if i % N > 0 else -1, i + 1 if i % N < N - 1 else -1]:
			if n >= 0 and n < g.size() and g[n] != 0 and not seen.has(n):
				seen[n] = true
				stack.append(n)
	return seen.size() == total

func _reachable(map: RefCounted, radius: int) -> int:
	var seen := {Vector2i.ZERO: true}
	var stack: Array[Vector2i] = [Vector2i.ZERO]
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for step: Array in [[c + Vector2i.RIGHT, c, false], [c + Vector2i.LEFT, c + Vector2i.LEFT, false], [c + Vector2i.DOWN, c, true], [c + Vector2i.UP, c + Vector2i.UP, true]]:
			var o: Vector2i = step[0]
			if maxi(absi(o.x), absi(o.y)) <= radius and not seen.has(o) and map.doorway(step[1], step[2]).y > 0:
				seen[o] = true
				stack.append(o)
	return seen.size()
