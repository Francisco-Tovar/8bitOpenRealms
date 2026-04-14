extends Control

@export var meter_name: String = "HP"
@export var min_angle: float = -45.0
@export var max_angle: float = 45.0
@export var show_decoration: bool = true
@export var needle_color: Color = Color.BLACK

var target_angle: float = 45.0 
var current_angle: float = 45.0

func _ready() -> void:
	$Label.text = meter_name
	$Label.visible = false # Hide top label as requested
	if has_node("BGNameLabel"):
		$BGNameLabel.text = meter_name
		$BGNameLabel.visible = show_decoration
	if $Needle:
		$Needle.color = needle_color
	queue_redraw()

func set_value(current: float, max_val: float) -> void:
	var ratio = clamp(current / max_val, 0.0, 1.0)
	target_angle = lerp(min_angle, max_angle, ratio)

func _process(delta: float) -> void:
	current_angle = lerp(current_angle, target_angle, delta * 5.0)
	var jitter = randf_range(-1.0, 1.0)
	if $Needle:
		$Needle.rotation_degrees = current_angle + jitter

func _draw():
	if not show_decoration: return
	
	var center = Vector2(size.x / 2.0, size.y - 4)
	var radius = size.y * 0.75
	
	# Draw main arc
	draw_arc(center, radius, deg_to_rad(-90 + min_angle), deg_to_rad(-90 + max_angle), 32, Color.BLACK, 1.5)
	
	# Draw marks
	for i in range(11):
		var ratio = i / 10.0
		var angle = lerp(min_angle, max_angle, ratio)
		var rad = deg_to_rad(-90 + angle)
		
		var inner = radius - 4
		var outer = radius + 2
		if i % 5 == 0: # Major marks
			inner -= 4
			outer += 2
			
		var p1 = center + Vector2(cos(rad), sin(rad)) * inner
		var p2 = center + Vector2(cos(rad), sin(rad)) * outer
		draw_line(p1, p2, Color.BLACK, 1.2)
