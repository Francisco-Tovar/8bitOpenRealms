extends Node
class_name RoomGenerator

static func generate_random_room() -> Array[String]:
	var grid = []
	for y in range(16):
		grid.append([])
		for x in range(16):
			grid[y].append("O")
	
	# 1. Base Cross (4-tile wide)
	for y in range(16):
		for x in range(16):
			if (x >= 6 and x <= 9) or (y >= 6 and y <= 9):
				grid[y][x] = "."
				
	# 2. Additive Mutation
	var mutations = randi_range(3, 6)
	for i in range(mutations):
		var w = randi_range(4, 8)
		var h = randi_range(4, 8)
		var sx = randi_range(2, 14 - w)
		var sy = randi_range(2, 14 - h)
		for y in range(sy, sy + h):
			for x in range(sx, sx + w):
				grid[y][x] = "."
				
	# 3. Wall Tracing and Final Formatting
	var output: Array[String] = []
	for y in range(16):
		var row = ""
		for x in range(16):
			var cell = grid[y][x]
			if cell == ".":
				if x == 0 or x == 15 or y == 0 or y == 15:
					row += "+"
				else:
					row += "."
			else: # cell == "O"
				var neighbor_is_floor = false
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if dy == 0 and dx == 0: continue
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
