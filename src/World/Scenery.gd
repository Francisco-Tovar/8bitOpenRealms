extends Sprite2D
class_name Scenery
## A tree, rock or bush in open country. The world sorts it by depth against everyone who walks there.

const KINDS := {
	"tree_round": {"solid": Vector2(10, 6), "shadow": 13.0, "weight": 3, "group": "woods"},
	"tree_pine": {"solid": Vector2(10, 6), "shadow": 12.0, "weight": 4, "group": "woods"},
	"stump": {"solid": Vector2(11, 6), "shadow": 8.0, "weight": 1, "group": "woods"},
	"rock_big": {"solid": Vector2(13, 7), "shadow": 9.0, "weight": 2, "group": "open"},
	"rock_small": {"solid": Vector2.ZERO, "shadow": 6.0, "weight": 2, "group": "open"},
	"bush": {"solid": Vector2.ZERO, "shadow": 12.0, "weight": 3, "group": "open"},
	# Abandoned towns
	"tree_dead": {"solid": Vector2(8, 5), "shadow": 9.0, "weight": 3, "group": "dead"},
	"rubble": {"solid": Vector2.ZERO, "shadow": 8.0, "weight": 1, "group": "rubble"},
	"grave_stone": {"solid": Vector2(9, 4), "shadow": 6.0},
	"grave_cross": {"solid": Vector2(6, 4), "shadow": 5.0},
	"fence_iron": {"solid": Vector2(16, 4), "shadow": 0.0},
	"fence_wood": {"solid": Vector2(16, 4), "shadow": 0.0},
	"well": {"solid": Vector2(13, 8), "shadow": 9.0},
	"cart": {"solid": Vector2(20, 7), "shadow": 13.0},
	"lamp": {"solid": Vector2(4, 4), "shadow": 4.0},
	"lamp_lit": {"solid": Vector2(4, 4), "shadow": 4.0, "light": Vector2(0, -19)},
}

var lift: float # The node sits this much above the foot of the art, so its depth matches the feet of the hero
var _shadow: float

static func pick(group: String, rng: RandomNumberGenerator) -> String:
	var total := 0
	for kind: Dictionary in KINDS.values():
		total += int(kind["weight"]) if kind.get("group", "") == group else 0
	var roll := rng.randi_range(1, total)
	for id: String in KINDS:
		if KINDS[id].get("group", "") == group:
			roll -= int(KINDS[id]["weight"])
			if roll <= 0:
				return id
	return ""

func setup(kind: String, dir: String, mirrored: bool) -> void:
	texture = load(dir + kind + ".png")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flip_h = mirrored
	centered = false
	_shadow = KINDS[kind]["shadow"]
	var solid: Vector2 = KINDS[kind]["solid"]
	lift = 6.0 if solid == Vector2.ZERO else 3.0
	offset = Vector2(-texture.get_width() / 2, 3 + lift - texture.get_height())
	if solid != Vector2.ZERO:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = solid
		shape.shape = rect
		body.add_child(shape)
		body.position.y = lift
		add_child(body)
	if KINDS[kind].has("light"):
		add_child(House.glow(KINDS[kind]["light"] + Vector2(0, lift), 1.5))
	if _shadow <= 0.0:
		return
	var ground := ShadowBlob.new()
	ground.radius = _shadow
	ground.position.y = lift
	ground.z_index = -5 # On the ground, under everyone's feet
	add_child(ground)

class ShadowBlob extends Node2D:
	var radius := 10.0
	func _draw() -> void:
		draw_set_transform(Vector2(1, 1), 0.0, Vector2(1.0, 0.38))
		draw_circle(Vector2.ZERO, radius, Color(0, 0, 0, 0.32))
