extends Control

var main_scene = "res://src/Main.tscn"

@onready var warrior_btn = $WarriorPos/WarriorBtn
@onready var knight_btn = $KnightPos/KnightBtn
@onready var warrior_label = $WarriorPos/Label
@onready var knight_label = $KnightPos/Label
@onready var warrior_sprite = $WarriorPos/AnimatedSprite2D
@onready var knight_sprite = $KnightPos/AnimatedSprite2D
@onready var fade_overlay = $FadeOverlay

var current_focus = ""

func _ready():
	# Initial highlight for the first character
	_on_btn_hover("Warrior")
	current_focus = "Warrior"
	
	# Connect hover signals
	warrior_btn.mouse_entered.connect(_on_btn_hover.bind("Warrior"))
	warrior_btn.mouse_exited.connect(_on_btn_unhover.bind("Warrior"))
	
	knight_btn.mouse_entered.connect(_on_btn_hover.bind("Knight"))
	knight_btn.mouse_exited.connect(_on_btn_unhover.bind("Knight"))
	
	# Fade in from black
	if fade_overlay:
		fade_overlay.visible = true
		var tween = create_tween()
		tween.tween_property(fade_overlay, "color:a", 0.0, 0.5)
		tween.finished.connect(func(): fade_overlay.visible = false)

func _input(event):
	# Basic keyboard navigation
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		if current_focus == "Warrior":
			_on_btn_unhover("Warrior")
			_on_btn_hover("Knight")
			current_focus = "Knight"
		else:
			_on_btn_unhover("Knight")
			_on_btn_hover("Warrior")
			current_focus = "Warrior"
	
	if event.is_action_pressed("ui_accept"):
		if current_focus == "Warrior":
			_on_warrior_pressed()
		elif current_focus == "Knight":
			_on_knight_pressed()

func _on_btn_hover(char_name: String):
	var label = warrior_label if char_name == "Warrior" else knight_label
	label.visible = true
	var tween = create_tween()
	tween.tween_property(label, "modulate:a", 1.0, 0.1).from(0.0)
	current_focus = char_name

func _on_btn_unhover(char_name: String):
	var label = warrior_label if char_name == "Warrior" else knight_label
	var tween = create_tween()
	tween.tween_property(label, "modulate:a", 0.0, 0.1)
	tween.finished.connect(func(): label.visible = false)

func _on_warrior_pressed():
	_start_transition("Warrior")

func _on_knight_pressed():
	_start_transition("Knight")

func _on_back_pressed():
	if fade_overlay:
		fade_overlay.visible = true
		fade_overlay.color.a = 0.0
		var tween = create_tween()
		tween.tween_property(fade_overlay, "color:a", 1.0, 0.3)
		tween.finished.connect(func(): get_tree().change_scene_to_file("res://src/UI/StartScreen.tscn"))
	else:
		get_tree().change_scene_to_file("res://src/UI/StartScreen.tscn")

func _start_transition(character_class: String):
	if StatBus:
		StatBus.selected_character = character_class
	
	if fade_overlay:
		fade_overlay.visible = true
		fade_overlay.color.a = 0.0
		var tween = create_tween()
		tween.tween_property(fade_overlay, "color:a", 1.0, 0.3)
		tween.finished.connect(func(): get_tree().change_scene_to_file(main_scene))
	else:
		get_tree().change_scene_to_file(main_scene)
