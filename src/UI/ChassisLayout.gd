extends Control

@onready var hp_meter = $VUMeter_HP
@onready var stamina_meter = $VUMeter_Stamina
@onready var ammo_container = $AmmoBox/HBoxContainer
var artifact_tween: Tween = null

func _ready():
	if StatBus:
		StatBus.hp_changed.connect(_on_hp_changed)
		StatBus.stamina_changed.connect(_on_stamina_changed)
		StatBus.artifact_equipped.connect(_on_artifact_equipped)
		StatBus.session_fail.connect(func(): _on_artifact_equipped(false))
		StatBus.map_updated.connect(_on_map_updated)
	
	# Initial setup for ammo pips (6)
	for i in range(6):
		var pip = TextureRect.new()
		pip.texture = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0114.png")
		pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pip.custom_minimum_size = Vector2(8, 8)
		ammo_container.add_child(pip)

func _on_hp_changed(current, max_val):
	hp_meter.set_value(current, max_val)

func _on_stamina_changed(current, max_val):
	stamina_meter.set_value(current, max_val)

func _on_ammo_changed(current, max_val):
	var ammo_count = floor(current)
	for i in range(ammo_container.get_child_count()):
		ammo_container.get_child(i).visible = (i < ammo_count)

func _on_artifact_equipped(is_equipped: bool):
	if artifact_tween:
		artifact_tween.kill()
		
	if has_node("ArtifactSwitch/Glow"):
		$ArtifactSwitch/Glow.visible = is_equipped
		if is_equipped:
			artifact_tween = create_tween().set_loops()
			artifact_tween.tween_property($ArtifactSwitch/Glow, "modulate:a", 0.8, 1.0)
			artifact_tween.tween_property($ArtifactSwitch/Glow, "modulate:a", 0.2, 1.0)
		else:
			$ArtifactSwitch/Glow.modulate.a = 0.5

func _process(_delta):
	if WorldManager and has_node("CoordLabel"):
		var p = get_tree().get_nodes_in_group("player").front()
		var p_pos = Vector2.ZERO
		if p: p_pos = p.global_position
		
		var portal_status = "WAITING"
		var portal_coords = "N/A"
		
		if WorldManager.portal_spawned:
			portal_status = "SPAWNED"
			var portal = get_tree().get_nodes_in_group("portals").front()
			if portal:
				portal_coords = "(%.0f, %.0f)" % [portal.global_position.x, portal.global_position.y]
		
		$CoordLabel.text = "LOC: (%.0f, %.0f) | EXIT: %s @ %s" % [
			p_pos.x, p_pos.y,
			portal_status,
			portal_coords
		]

func _on_map_updated(_chunks):
	pass
