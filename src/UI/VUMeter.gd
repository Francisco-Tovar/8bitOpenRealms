extends Control

@export var min_angle: float = -45.0
@export var max_angle: float = 45.0

var target_angle: float = 45.0 # Max by default
var current_angle: float = 45.0

func _ready() -> void:
    if StatBus:
        StatBus.hp_changed.connect(_on_hp_changed)

func _on_hp_changed(current: float, max_val: float) -> void:
    var ratio = clamp(current / max_val, 0.0, 1.0)
    target_angle = lerp(min_angle, max_angle, ratio)

func _process(delta: float) -> void:
    # Smoothly move towards target
    current_angle = lerp(current_angle, target_angle, delta * 5.0)
    
    # Add random jitter for analog feel
    var jitter = randf_range(-1.5, 1.5)
    
    if $Needle:
        $Needle.rotation_degrees = current_angle + jitter
