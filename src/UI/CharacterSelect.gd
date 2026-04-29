extends Node2D

var warrior_scene = preload("res://src/Player/Warrior.tscn")
var knight_scene = preload("res://src/Player/Knight.tscn")
var main_scene = "res://src/Main.tscn"

@onready var camera = $Camera2D
@onready var warrior_pos = $WarriorPos
@onready var knight_pos = $KnightPos
@onready var fireplace = $Fireplace

@onready var warrior_btn = $SelectionLayer/WarriorBtn
@onready var knight_btn = $SelectionLayer/KnightBtn
@onready var warrior_label = $SelectionLayer/WarriorLabel
@onready var knight_label = $SelectionLayer/KnightLabel
@onready var warrior_sprite = $WarriorPos/AnimatedSprite2D
@onready var knight_sprite = $KnightPos/AnimatedSprite2D
@onready var fade_overlay = $CanvasLayer/UI/FadeOverlay
@onready var portal = $Portal
@onready var confirmation_ui = $CanvasLayer/UI/ConfirmationUI
@onready var yes_btn = $CanvasLayer/UI/ConfirmationUI/Panel/VBox/HBox/YesBtn
@onready var no_btn = $CanvasLayer/UI/ConfirmationUI/Panel/VBox/HBox/NoBtn

var current_instance: PlayerBase = null
var current_selected = ""
var current_focus = "Warrior"
var is_mouse_over_button = false

func _ready():
	# Enable Y-sorting
	y_sort_enabled = true
	fireplace.y_sort_enabled = true
	warrior_pos.y_sort_enabled = true
	knight_pos.y_sort_enabled = true
	
	# Disable WorldManager
	if WorldManager:
		WorldManager.enabled = false
	
	# Initial focus
	current_focus = "Warrior"
	_update_highlight()
	
	# Connect signals
	warrior_btn.mouse_entered.connect(_on_btn_mouse_enter.bind("Warrior"))
	warrior_btn.mouse_exited.connect(_on_btn_mouse_exit.bind("Warrior"))
	knight_btn.mouse_entered.connect(_on_btn_mouse_enter.bind("Knight"))
	knight_btn.mouse_exited.connect(_on_btn_mouse_exit.bind("Knight"))
	
	# Fade in
	if fade_overlay:
		fade_overlay.visible = true
		var tween = create_tween()
		tween.tween_property(fade_overlay, "color:a", 0.0, 0.5)
		tween.finished.connect(func(): fade_overlay.visible = false)
		
	# Setup Portal
	if portal:
		portal.body_entered.connect(_on_portal_entered)
	
	# Setup Confirmation UI
	if yes_btn:
		yes_btn.pressed.connect(_on_yes_pressed)
	if no_btn:
		no_btn.pressed.connect(_on_no_pressed)

func _process(_delta):
	# Camera follow logic
	if is_instance_valid(current_instance):
		camera.global_position = current_instance.global_position
	else:
		# Centered on fireplace by default
		camera.global_position = fireplace.global_position
	
	# Manual UI positioning (World to Screen)
	# This keeps the buttons 'attached' to the world characters while staying in a static CanvasLayer
	if warrior_btn:
		var warrior_screen_pos = get_viewport().get_screen_transform() * (get_canvas_transform() * warrior_pos.global_position)
		warrior_btn.position = warrior_screen_pos + Vector2(-80, -150)
		warrior_label.position = warrior_screen_pos + Vector2(-100, -180)
		
	if knight_btn:
		var knight_screen_pos = get_viewport().get_screen_transform() * (get_canvas_transform() * knight_pos.global_position)
		knight_btn.position = knight_screen_pos + Vector2(-70, -80)
		knight_label.position = knight_screen_pos + Vector2(-100, -110)

func _input(event):
	if event.is_action("ui_accept"):
		return
	if is_mouse_over_button:
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		current_focus = "Knight" if current_focus == "Warrior" else "Warrior"
		_update_highlight()

func _update_highlight():
	warrior_label.visible = (current_selected != "Warrior" and current_focus == "Warrior")
	knight_label.visible = (current_selected != "Knight" and current_focus == "Knight")
	
	warrior_label.modulate.a = 1.0 if current_focus == "Warrior" else 0.5
	knight_label.modulate.a = 1.0 if current_focus == "Knight" else 0.5

func _on_btn_mouse_enter(char_name: String):
	is_mouse_over_button = true
	current_focus = char_name
	_update_highlight()

func _on_btn_mouse_exit(_char_name: String):
	is_mouse_over_button = false

func _on_warrior_pressed():
	if Input.is_action_pressed("ui_accept"): return
	_select_character("Warrior")

func _on_knight_pressed():
	if Input.is_action_pressed("ui_accept"): return
	_select_character("Knight")

func _select_character(char_name: String):
	if current_selected == char_name: return
		
	if current_instance:
		current_instance.queue_free()
		current_instance = null
	
	warrior_btn.visible = true
	warrior_sprite.visible = true
	knight_btn.visible = true
	knight_sprite.visible = true
	
	current_selected = char_name
	StatBus.selected_character = char_name
	
	var scene = warrior_scene if char_name == "Warrior" else knight_scene
	var inst = scene.instantiate()
	current_instance = inst
	
	inst.y_sort_enabled = true
	inst.z_index = 0
	
	if inst.has_node("Camera2D"):
		inst.get_node("Camera2D").enabled = false
	if inst.has_node("PointLight2D"):
		inst.get_node("PointLight2D").enabled = false
	
	var target_pos = warrior_pos if char_name == "Warrior" else knight_pos
	target_pos.add_child(inst)
	
	# BOOST SPEED
	inst.move_speed *= 4.0
	if "dodge_speed" in inst:
		inst.dodge_speed *= 4.0
	
	if char_name == "Warrior":
		warrior_btn.visible = false
		warrior_sprite.visible = false
		warrior_label.visible = false
		current_focus = "Knight"
	else:
		knight_btn.visible = false
		knight_sprite.visible = false
		knight_label.visible = false
		current_focus = "Warrior"
	
	var ref_sprite = warrior_sprite if char_name == "Warrior" else knight_sprite
	if char_name == "Warrior":
		inst.scale = ref_sprite.scale * 10.0
	else:
		inst.scale = ref_sprite.scale
	
	inst.position = Vector2.ZERO
	if char_name == "Warrior":
		inst.position.y = ref_sprite.offset.y * ref_sprite.scale.y
	else:
		inst.position.y = ref_sprite.offset.y * ref_sprite.scale.y
	
	_update_highlight()

func _on_back_pressed():
	if Input.is_action_pressed("ui_accept"): return
	if fade_overlay:
		fade_overlay.visible = true
		fade_overlay.color.a = 0.0
		var tween = create_tween()
		tween.tween_property(fade_overlay, "color:a", 1.0, 0.3)
		tween.finished.connect(func(): get_tree().change_scene_to_file("res://src/UI/StartScreen.tscn"))
	else:
		get_tree().change_scene_to_file("res://src/UI/StartScreen.tscn")

func _on_portal_entered(body):
	if body.is_in_group("player"):
		confirmation_ui.visible = true
		# Freeze player movement? 
		if body.has_method("set_physics_process"):
			body.set_physics_process(false)

func _on_yes_pressed():
	if fade_overlay:
		fade_overlay.visible = true
		fade_overlay.color.a = 0.0
		var tween = create_tween()
		tween.tween_property(fade_overlay, "color:a", 1.0, 0.5)
		tween.finished.connect(func(): get_tree().change_scene_to_file(main_scene))
	else:
		get_tree().change_scene_to_file(main_scene)

func _on_no_pressed():
	confirmation_ui.visible = false
	if is_instance_valid(current_instance):
		current_instance.set_physics_process(true)
		# Push player back a bit so they don't immediately re-trigger
		current_instance.global_position.y += 50
