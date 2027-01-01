extends Node2D
class_name WallTop
## The upper edge of a wall with floor behind it. Sorted by depth, so whoever walks along behind the
## wall is partly hidden by it. The chunk makes one of these per row of cells.

const RECESS := 4.0 # How far one can step behind the edge, in pixels
const DEPTH := 2.0  # Where the wall stands, measured from the top of its cells

var _pieces: Array = [] # [texture, where, part of the texture]

func _init(row: int) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	position = Vector2(0, row * WorldChunk.TILE_SIZE + DEPTH)

func add(texture: Texture2D, quarter: Vector2i, part: Rect2) -> void:
	var half := WorldChunk.TILE_SIZE / 2.0
	_pieces.append([texture, Rect2(Vector2(quarter) * half - position, Vector2(half, half)), part])

func _draw() -> void:
	for piece: Array in _pieces:
		draw_texture_rect_region(piece[0], piece[1], piece[2])
