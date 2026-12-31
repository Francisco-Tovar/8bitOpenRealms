extends Node2D
## Campfire Lobby — 100% Warrior Single-Class Focus.
## Auto-embodies the playable Warrior wearing their live modular WarriorAvatar gear
## right by the campfire so you can inspect gear ([I]) or walk straight into the Realm Portal!

var warrior_scene: PackedScene = preload("res://src/Player/Warrior.tscn")
var main_scene: String = "res://src/Main.tscn"

@onready var camera: Camera2D = $Camera2D
@onready var knight_pos: Node2D = get_node_or_null("KnightPos")
@onready var warrior_pos: Node2D = get_node_or_null("WarriorPos")
@onready var fireplace: Node2D = $Fireplace

@onready var warrior_btn: Button = $WarriorPos/WarriorBtn if has_node("WarriorPos/WarriorBtn") else null
@onready var warrior_label: Label = $WarriorPos/WarriorLabel if has_node("WarriorPos/WarriorLabel") else null
@onready var warrior_sprite: AnimatedSprite2D = $WarriorPos/AnimatedSprite2D if has_node("WarriorPos/AnimatedSprite2D") else null

@onready var ui_root: Control = $CanvasLayer/UI
@onready var back_btn: Button = $CanvasLayer/UI/BackBtn if has_node("CanvasLayer/UI/BackBtn") else null
@onready var fade_overlay: ColorRect = $CanvasLayer/UI/FadeOverlay
@onready var portal: Area2D = $Portal
@onready var confirmation_ui: Control = $CanvasLayer/UI/ConfirmationUI
@onready var yes_btn: Button = $CanvasLayer/UI/ConfirmationUI/Panel/VBox/HBox/YesBtn
@onready var no_btn: Button = $CanvasLayer/UI/ConfirmationUI/Panel/VBox/HBox/NoBtn

var current_instance: PlayerBase = null
var current_selected: String = "Warrior"
var _portal_body: PlayerBase = null

var _camp_backdrop: ColorRect = null
var _camp_equip_modal: EquipmentModal = null
var _camp_talent_modal: TalentTreeModal = null
var _camp_banner_lbl: Label = null

func _ready() -> void:
	y_sort_enabled = true
	if fireplace:
		fireplace.y_sort_enabled = true
	if warrior_pos:
		warrior_pos.y_sort_enabled = true

	# Hide & disable legacy Knight campfire slot completely (100% Warrior focus!)
	if knight_pos:
		knight_pos.visible = false
		knight_pos.process_mode = Node.PROCESS_MODE_DISABLED

	if WorldManager:
		WorldManager.enabled = false
	if StatBus:
		StatBus.selected_character = "Warrior"

	_build_camp_equipment_ui()
	_embody_warrior_at_campfire()

	if fade_overlay:
		fade_overlay.visible = true
		var tween: Tween = create_tween()
		tween.tween_property(fade_overlay, "color:a", 0.0, 0.5)
		tween.finished.connect(func(): fade_overlay.visible = false)

	if has_node("FireAmbience"):
		var fire: AudioStreamPlayer = $FireAmbience
		fire.finished.connect(func(): fire.play())
		if not fire.playing:
			fire.play()

	if portal:
		portal.body_entered.connect(_on_portal_entered)
	if yes_btn:
		yes_btn.pressed.connect(_on_yes_pressed)
	if no_btn:
		no_btn.pressed.connect(_on_no_pressed)

func _process(_delta: float) -> void:
	if is_instance_valid(current_instance):
		camera.global_position = current_instance.global_position
	elif fireplace:
		camera.global_position = fireplace.global_position

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if confirmation_ui and confirmation_ui.visible:
			return
		match event.physical_keycode:
			KEY_I, KEY_C, KEY_TAB, KEY_B:
				_toggle_camp_equipment()
				get_viewport().set_input_as_handled()
			KEY_T:
				_toggle_camp_talents()
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				if (_camp_equip_modal and _camp_equip_modal.visible) or (_camp_talent_modal and _camp_talent_modal.visible):
					_close_camp_modals()
					get_viewport().set_input_as_handled()

func _embody_warrior_at_campfire() -> void:
	if is_instance_valid(current_instance):
		current_instance.queue_free()
		current_instance = null

	current_selected = "Warrior"
	if StatBus:
		StatBus.selected_character = "Warrior"

	# Hide static standby campfire placeholder sprite/button
	if warrior_btn:
		warrior_btn.visible = false
		warrior_btn.disabled = true
	if warrior_sprite:
		warrior_sprite.visible = false
		warrior_sprite.stop()
	if warrior_label:
		warrior_label.visible = false

	var anchor_node: Node2D = warrior_pos if warrior_pos != null else self
	var inst: PlayerBase = warrior_scene.instantiate() as PlayerBase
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
		SaveManager.apply_save("Warrior", inst)

	inst.speed_scale = 4.0
	# Crisp 4x integer scale on 32x32 modular WarriorAvatar matches campfire & portal scale!
	inst.scale = Vector2(4.0, 4.0)
	inst.position = Vector2.ZERO if warrior_pos != null else Vector2(680.0, 529.0)

	if inst.avatar != null and inst.inventory != null:
		inst.avatar.apply_equipment(inst.inventory)

	if _camp_equip_modal:
		_camp_equip_modal.bind_player(inst)
	if _camp_talent_modal:
		_camp_talent_modal.bind_player(inst)
	_refresh_camp_banner()

func _build_camp_equipment_ui() -> void:
	if ui_root == null:
		return

	# Top-center campfire status & controls banner
	var banner_panel := PanelContainer.new()
	banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner_panel.offset_left = -250.0
	banner_panel.offset_top = 34.0
	banner_panel.offset_right = 250.0
	banner_panel.offset_bottom = 76.0
	banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_panel.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_HUD_CARD, SoulTheme.GOLD_BORDER, 2, 6, 8))
	ui_root.add_child(banner_panel)

	_camp_banner_lbl = Label.new()
	_camp_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_camp_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SoulTheme.style_label(_camp_banner_lbl, 15, SoulTheme.GOLD_BRIGHT, 2)
	banner_panel.add_child(_camp_banner_lbl)

	# Bottom buttons side-by-side: Back | Gear [I] | Talents [T]
	if back_btn:
		back_btn.offset_left = -320.0
		back_btn.offset_right = -120.0
		var gear_btn := Button.new()
		gear_btn.name = "CampGearBtn"
		gear_btn.text = "GEAR [I]"
		gear_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		gear_btn.offset_left = -100.0
		gear_btn.offset_top = -136.0
		gear_btn.offset_right = 100.0
		gear_btn.offset_bottom = -86.0
		gear_btn.focus_mode = Control.FOCUS_NONE
		gear_btn.add_theme_font_size_override("font_size", 20)
		gear_btn.pressed.connect(_toggle_camp_equipment)
		ui_root.add_child(gear_btn)

		var talent_btn := Button.new()
		talent_btn.name = "CampTalentBtn"
		talent_btn.text = "TALENTS [T]"
		talent_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		talent_btn.offset_left = 120.0
		talent_btn.offset_top = -136.0
		talent_btn.offset_right = 320.0
		talent_btn.offset_bottom = -86.0
		talent_btn.focus_mode = Control.FOCUS_NONE
		talent_btn.add_theme_font_size_override("font_size", 20)
		talent_btn.pressed.connect(_toggle_camp_talents)
		ui_root.add_child(talent_btn)

	# Modal backdrop & Equipment / Talent modals for inspecting by the campfire!
	_camp_backdrop = ColorRect.new()
	_camp_backdrop.visible = false
	_camp_backdrop.color = Color(0.01, 0.02, 0.05, 0.65)
	_camp_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(_camp_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(center)

	_camp_equip_modal = EquipmentModal.new()
	_camp_equip_modal.visible = false
	_camp_equip_modal.closed.connect(_close_camp_modals)
	center.add_child(_camp_equip_modal)

	_camp_talent_modal = TalentTreeModal.new()
	_camp_talent_modal.visible = false
	_camp_talent_modal.closed.connect(_close_camp_modals)
	center.add_child(_camp_talent_modal)

	# Ensure ConfirmationUI & FadeOverlay remain on top in draw order
	if confirmation_ui:
		ui_root.move_child(confirmation_ui, ui_root.get_child_count() - 1)
	if fade_overlay:
		ui_root.move_child(fade_overlay, ui_root.get_child_count() - 1)

func _refresh_camp_banner() -> void:
	if _camp_banner_lbl == null:
		return
	var lvl: int = current_instance.level if is_instance_valid(current_instance) else 1
	var pts: int = 0
	if is_instance_valid(current_instance) and current_instance.talents:
		pts = current_instance.talents.get_unspent_points()
	if pts > 0:
		_camp_banner_lbl.text = "Lv.%d Warrior  ·  WASD Walk to Portal  ·  [I] Gear  ·  [T] Talents (%d pts)" % [lvl, pts]
	else:
		_camp_banner_lbl.text = "Lv.%d Warrior  ·  WASD Walk to Portal  ·  [I] Gear  ·  [T] Talents" % lvl

func _toggle_camp_equipment() -> void:
	if _camp_equip_modal == null:
		return
	if _camp_equip_modal.visible:
		_close_camp_modals()
	else:
		if _camp_talent_modal:
			_camp_talent_modal.visible = false
		_camp_equip_modal.visible = true
		if _camp_backdrop:
			_camp_backdrop.visible = true
		if is_instance_valid(current_instance):
			current_instance.velocity = Vector2.ZERO
			current_instance.set_physics_process(false)
			if current_instance.avatar:
				current_instance.avatar.set_anim_state("idle")
			_camp_equip_modal.bind_player(current_instance)
			_camp_equip_modal.refresh_all()

func _toggle_camp_talents() -> void:
	if _camp_talent_modal == null:
		return
	if _camp_talent_modal.visible:
		_close_camp_modals()
	else:
		if _camp_equip_modal:
			_camp_equip_modal.visible = false
		_camp_talent_modal.visible = true
		if _camp_backdrop:
			_camp_backdrop.visible = true
		if is_instance_valid(current_instance):
			current_instance.velocity = Vector2.ZERO
			current_instance.set_physics_process(false)
			if current_instance.avatar:
				current_instance.avatar.set_anim_state("idle")
			_camp_talent_modal.bind_player(current_instance)
			_camp_talent_modal.refresh_all()

func _close_camp_modals() -> void:
	if _camp_equip_modal:
		_camp_equip_modal.visible = false
	if _camp_talent_modal:
		_camp_talent_modal.visible = false
	if _camp_backdrop:
		_camp_backdrop.visible = false
	if is_instance_valid(current_instance):
		if not (confirmation_ui and confirmation_ui.visible):
			current_instance.set_physics_process(true)
		# Persist gear/talent changes if an existing Warrior save is active
		if SaveManager and not SaveManager.load_character("Warrior").is_empty():
			SaveManager.save_character("Warrior", current_instance)
	_refresh_camp_banner()

# Preserved scene signal handlers from CharacterSelect.tscn
func _on_knight_pressed() -> void:
	pass

func _on_warrior_pressed() -> void:
	pass

func _on_back_pressed() -> void:
	if Input.is_action_pressed("ui_accept"):
		return
	if (_camp_equip_modal and _camp_equip_modal.visible) or (_camp_talent_modal and _camp_talent_modal.visible):
		_close_camp_modals()
		return
	if fade_overlay:
		fade_overlay.visible = true
		fade_overlay.color.a = 0.0
		var tween: Tween = create_tween()
		tween.tween_property(fade_overlay, "color:a", 1.0, 0.3)
		tween.finished.connect(func(): get_tree().change_scene_to_file("res://src/UI/StartScreen.tscn"))
	else:
		get_tree().change_scene_to_file("res://src/UI/StartScreen.tscn")

func _on_portal_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if (_camp_equip_modal and _camp_equip_modal.visible) or (_camp_talent_modal and _camp_talent_modal.visible):
			_close_camp_modals()
		_portal_body = body as PlayerBase
		confirmation_ui.visible = true
		body.set_physics_process(false)
		if _portal_body and _portal_body.avatar:
			_portal_body.avatar.set_anim_state("idle")

func _on_yes_pressed() -> void:
	if SaveManager and is_instance_valid(_portal_body):
		SaveManager.save_character("Warrior", _portal_body)

	if StatBus:
		StatBus.selected_character = "Warrior"
	if WorldManager:
		WorldManager.current_biome = load("res://src/World/Biomes/DungeonBiome.tres")

	if fade_overlay:
		fade_overlay.visible = true
		fade_overlay.color.a = 0.0
		var tween: Tween = create_tween()
		tween.tween_property(fade_overlay, "color:a", 1.0, 0.5)
		tween.finished.connect(func(): get_tree().change_scene_to_file(main_scene))
	else:
		get_tree().change_scene_to_file(main_scene)

func _on_no_pressed() -> void:
	confirmation_ui.visible = false
	if is_instance_valid(_portal_body):
		_portal_body.set_physics_process(true)
		_portal_body.global_position.y += 50.0
	_portal_body = null
