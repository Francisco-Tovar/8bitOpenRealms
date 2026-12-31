extends Node
class_name RoomGenerator

static func generate_random_room(force_all_open: bool = false, rng: RandomNumberGenerator = null) -> Array[String]:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var grid = []
	for y in range(16):
		grid.append([])
		for x in range(16):
			grid[y].append("O")
	
	# Determine closed exits (never close exits on forced-open rooms like spawn)
	var roll = rng.randf()
	var closed_count = 0
	if not force_all_open:
		if roll < 0.10:    # 10% probability for 2 closed exits
			closed_count = 2
		elif roll < 0.35:  # 25% probability for 1 closed exit
			closed_count = 1
		
	var closed_sides = []
	if closed_count > 0:
		var possible_sides = ["top", "bottom", "left", "right"]
		# Deterministic Fisher-Yates shuffle using chunk rng instead of global RNG
		for i in range(possible_sides.size() - 1, 0, -1):
			var j = rng.randi_range(0, i)
			var tmp = possible_sides[i]
			possible_sides[i] = possible_sides[j]
			possible_sides[j] = tmp
		closed_sides = possible_sides.slice(0, closed_count)
	
	# 1. Base Cross (Respecting closed boundaries)
	var start_x = 3 if "left" in closed_sides else 0
	var end_x = 12 if "right" in closed_sides else 15
	var start_y = 3 if "top" in closed_sides else 0
	var end_y = 12 if "bottom" in closed_sides else 15

	for y in range(16):
		for x in range(16):
			if (y >= 6 and y <= 9) and (x >= start_x and x <= end_x):
				grid[y][x] = "."
			if (x >= 6 and x <= 9) and (y >= start_y and y <= end_y):
				grid[y][x] = "."
				
	# 2. Additive Mutation (Confined strictly to center 3..12 bounds to protect seals)
	var mutations = rng.randi_range(2, 4)
	for i in range(mutations):
		var w = rng.randi_range(4, 7)
		var h = rng.randi_range(4, 7)
		var sx = rng.randi_range(3, 12 - w)
		var sy = rng.randi_range(3, 12 - h)
		for y in range(sy, sy + h + 1):
			for x in range(sx, sx + w + 1):
				grid[y][x] = "."
				
	# 3. Wall Tracing and Final Formatting
	var output: Array[String] = []
	for y in range(16):
		var row = ""
		for x in range(16):
			if grid[y][x] == ".":
				if x == 0 or x == 15 or y == 0 or y == 15:
					row += "+" # Open entry
				else:
					row += "." # Internal floor
			else: # grid[y][x] == "O"
				# Forced outer wall for double-seal (covers 6..9 corridor + shoulders)
				if "top" in closed_sides and y == 0 and x >= 5 and x <= 10:
					row += "O"
				elif "bottom" in closed_sides and y == 15 and x >= 5 and x <= 10:
					row += "O"
				elif "left" in closed_sides and x == 0 and y >= 5 and y <= 10:
					row += "O"
				elif "right" in closed_sides and x == 15 and y >= 5 and y <= 10:
					row += "O"
				else:
					# Normal wall tracing
					var neighbor_is_floor = false
					for dy in range(-1, 2):
						for dx in range(-1, 2):
							var ny = y + dy
							var nx = x + dx
							if ny >= 0 and ny < 16 and nx >= 0 and nx < 16:
								if grid[ny][nx] == ".":
									neighbor_is_floor = true
									break
						if neighbor_is_floor: break
					
					if neighbor_is_floor:
						row += "#"
					else:
						row += "O"
		output.append(row)
		
	return output
