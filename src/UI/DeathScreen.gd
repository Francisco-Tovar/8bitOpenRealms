extends Control

@onready var background = $Background
@onready var title = $Title
@onready var title_band = $TitleBand
@onready var stats_container = $StatsContainer
@onready var continue_button = $ContinueButton

func _ready():
	# Inicialmente invisible para el fade-in
	modulate.a = 0
	title.modulate.a = 0
	title_band.modulate.a = 0
	stats_container.modulate.a = 0
	continue_button.modulate.a = 0
	
	_setup_stats()
	
	# Secuencia de animación dramática
	var tween = create_tween()
	
	# 1. Aparece el fondo (2 segundos)
	tween.tween_property(self, "modulate:a", 1.0, 2.0).set_trans(Tween.TRANS_SINE)
	
	# 2. El título y la banda aparecen a la mitad (segundo 1.0)
	var title_tween = create_tween().set_parallel(true)
	title_tween.tween_interval(1.0)
	title_tween.tween_property(title, "modulate:a", 1.0, 1.5).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	title_tween.tween_property(title_band, "modulate:a", 1.0, 1.2).set_trans(Tween.TRANS_SINE)
	
	# 3. Aparecen las stats y el botón (un poco después del título)
	var ui_tween = create_tween()
	ui_tween.tween_interval(2.0)
	ui_tween.tween_property(stats_container, "modulate:a", 1.0, 1.0)
	ui_tween.parallel().tween_property(continue_button, "modulate:a", 1.0, 1.0)

func _setup_stats():
	if not WorldManager: return
	
	$StatsContainer/EnemiesValue.text = str(WorldManager.session_killed_enemies.size())
	$StatsContainer/RoomsValue.text = str(WorldManager.session_visited_rooms.size())
	# Aquí podríamos añadir más stats como oro recolectado si lo guardamos en el WorldManager

func _on_continue_button_pressed():
	# The character that died loses all progress — erase their save
	if SaveManager and StatBus:
		SaveManager.clear_character(StatBus.selected_character)
	if WorldManager:
		WorldManager.clear_session_state()
	get_tree().change_scene_to_file("res://src/UI/CharacterSelect.tscn")
