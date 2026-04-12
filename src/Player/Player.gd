extends CharacterBody2D
class_name Player

@export var base_speed: float = 100.0
@export var dodge_speed: float = 300.0
@export var dodge_duration: float = 0.2

var is_dodging: bool = false
var dodge_timer: float = 0.0
var dodge_direction: Vector2 = Vector2.ZERO

func _physics_process(delta: float) -> void:
    if is_dodging:
        dodge_timer -= delta
        velocity = dodge_direction * dodge_speed
        if dodge_timer <= 0.0:
            is_dodging = false
            # Revert collision masks if giving i-frames
    else:
        var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
        velocity = input_dir.normalized() * base_speed
        
        if Input.is_action_just_pressed("dodge") and input_dir != Vector2.ZERO:
            is_dodging = true
            dodge_timer = dodge_duration
            dodge_direction = input_dir.normalized()
            AudioManager.play_tactile_clack() # Tactile feedback for dash
            
    move_and_slide()
    
    # Notify WorldManager of position every frame (or could limit to timer)
    if WorldManager and WorldManager.has_method("update_grid"):
        WorldManager.update_grid(global_position)
