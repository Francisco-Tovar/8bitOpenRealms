extends Node2D

var knight_scene = preload("res://src/Player/Knight.tscn")
var warrior_scene = preload("res://src/Player/Warrior.tscn")
var main_scene = "res://src/Main.tscn"

@onready var camera = $Camera2D
@onready var knight_pos = $KnightPos
@onready var warrior_pos = get_node_or_null("WarriorPos")
@onready var fireplace = $Fireplace

@onready var knight_btn = $KnightPos/KnightBtn
@onready var knight_label = $KnightPos/KnightLabel
@onready var knight_sprite = $KnightPos/AnimatedSprite2D

@onready var warrior_btn: Button = $WarriorPos/WarriorBtn if has_node("WarriorPos/WarriorBtn") else null
@onready var warrior_label: Label = $WarriorPos/WarriorLabel if has_node("WarriorPos/WarriorLabel") else null
@onready var warrior_sprite: AnimatedSprite2D = $WarriorPos/AnimatedSprite2D if has_node("WarriorPos/AnimatedSprite2D") else null

@onready var fade_overlay = $CanvasLayer/UI/FadeOverlay
@onready var portal = $Portal
@onready var confirmation_ui = $CanvasLayer/UI/ConfirmationUI
@onready var yes_btn = $CanvasLayer/UI/ConfirmationUI/Panel/VBox/HBox/YesBtn
@onready var no_btn = $CanvasLayer/UI/ConfirmationUI/Panel/VBox/HBox/NoBtn

var current_instance: PlayerBase = null
var current_selected = ""
var current_focus = "Warrior"
var is_mouse_over_button = false
var _portal_body: PlayerBase = null

func _ready():
	y_sort_enabled = true
	fireplace.y_sort_enabled = true
	knight_pos.y_sort_enabled = true
	if warrior_pos:
		warrior_pos.y_sort_enabled = true
	
	if WorldManager:
		WorldManager.enabled = false
	
	current_focus = "Warrior" if warrior_pos != null else "Knight"
	_refresh_character_labels()
	_update_highlight()
	
	knight_btn.mouse_entered.connect(_on_btn_mouse_enter.bind("Knight"))
	knight_btn.mouse_exited.connect(_on_btn_mouse_exit.bind("Knight"))
	if warrior_btn:
		warrior_btn.mouse_entered.connect(_on_btn_mouse_enter.bind("Warrior"))
		warrior_btn.mouse_exited.connect(_on_btn_mouse_exit.bind("Warrior"))
	
	if fade_overlay:
		fade_overlay.visible = true
		var tween = create_tween()
		tween.tween_property(fade_overlay, "color:a", 0.0, 0.5)
		tween.finished.connect(func(): fade_overlay.visible = false)
	
	if has_node("FireAmbience"):
		var fire = $FireAmbience
		fire.finished.connect(func(): fire.play())
		if not fire.playing: fire.play()
		
	if portal: portal.body_entered.connect(_on_portal_entered)
	if yes_btn: yes_btn.pressed.connect(_on_yes_pressed)
	if no_btn: no_btn.pressed.connect(_on_no_pressed)

func _process(_delta):
	if is_instance_valid(current_instance):
		camera.global_position = current_instance.global_position
	else:
		camera.global_position = fireplace.global_position

func _input(event):
	if event.is_action("ui_accept"): return
	if is_mouse_over_button: return
	if event.is_action_pressed("ui_left"):
		current_focus = "Warrior" if warrior_pos != null else "Knight"
		_update_highlight()
	elif event.is_action_pressed("ui_right"):
		current_focus = "Knight"
		_update_highlight()

func _refresh_character_labels() -> void:
	if SaveManager and is_instance_valid(knight_label):
		var save = SaveManager.load_character("Knight")
		var lvl: int = int(save.get("level", 1))
		knight_label.text = "Lv.%d Knight" % lvl
	if SaveManager and is_instance_valid(warrior_label):
		var w_save = SaveManager.load_character("Warrior")
		var w_lvl: int = int(w_save.get("level", 1))
		warrior_label.text = "Lv.%d Warrior" % w_lvl

func _update_highlight():
	if is_instance_valid(knight_label):
		knight_label.visible = (current_selected != "Knight")
		knight_label.modulate.a = 1.0 if current_focus == "Knight" else 0.55
	if is_instance_valid(warrior_label):
		warrior_label.visible = (current_selected != "Warrior")
		warrior_label.modulate.a = 1.0 if current_focus == "Warrior" else 0.55

func _on_btn_mouse_enter(char_name: String):
	is_mouse_over_button = true
	current_focus = char_name
	_update_highlight()

func _on_btn_mouse_exit(_char_name: String):
	is_mouse_over_button = false

func _on_knight_pressed():
	if Input.is_action_pressed("ui_accept"): return
	_select_character("Knight")

func _on_warrior_pressed():
	if Input.is_action_pressed("ui_accept"): return
	_select_character("Warrior")

func _select_character(char_name: String):
	if current_selected == char_name: return
		
	if current_instance:
		current_instance.queue_free()
		current_instance = null
	
	# Restore both standby campfire sprites/buttons first
	knight_btn.visible = true
	knight_sprite.visible = true
	if warrior_btn: warrior_btn.visible = true
	if warrior_sprite: warrior_sprite.visible = true
	
	current_selected = char_name
	StatBus.selected_character = char_name
	
	var is_warrior = (char_name == "Warrior")
	var scene = warrior_scene if is_warrior else knight_scene
	var anchor_node: Node2D = warrior_pos if (is_warrior and warrior_pos != null) else knight_pos
	var inst: PlayerBase = scene.instantiate()
	current_instance = inst
	
	inst.y_sort_enabled = true
	inst.z_index = 0
	
	if inst.has_node("Camera2D"):
		inst.get_node("Camera2D").enabled = false
	if inst.has_node("PointLight2D"):
		inst.get_node("PointLight2D").enabled = false
	
	inst.can_shoot = false
	inst.can_melee = false
	
	anchor_node.add_child(inst)
	
	if SaveManager:
		SaveManager.apply_save(char_name, inst)
	
	if "speed_scale" in inst:
		inst.speed_scale = 4.0
	
	if is_warrior:
		if warrior_btn: warrior_btn.visible = false
		if warrior_sprite: warrior_sprite.visible = false
		if warrior_label: warrior_label.visible = false
		# Warrior internal sprite scale is 0.115 -> 4.35x node scale matches 0.50 lobby scale!
		inst.scale = Vector2(4.35, 4.35)
		inst.position = Vector2.ZERO
	else:
		knight_btn.visible = false
		knight_sprite.visible = false
		knight_label.visible = false
		inst.scale = knight_sprite.scale
		inst.position = Vector2(0.0, knight_sprite.offset.y * knight_sprite.scale.y)
	
	current_focus = char_name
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
		_portal_body = body as PlayerBase
		confirmation_ui.visible = true
		body.set_physics_process(false)

func _on_yes_pressed():
	if SaveManager and is_instance_valid(_portal_body) and not current_selected.is_empty():
		SaveManager.save_character(current_selected, _portal_body)
	
	if WorldManager:
		WorldManager.current_biome = load("res://src/World/Biomes/DungeonBiome.tres")
		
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
	if is_instance_valid(_portal_body):
		_portal_body.set_physics_process(true)
		_portal_body.global_position.y += 50
	_portal_body = null
