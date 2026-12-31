extends Control

const CHAR_SELECT = "res://src/UI/CharacterSelect.tscn"

@onready var new_game_btn  : Button = $VBoxContainer/NewGameBtn
@onready var continue_btn  : Button = $VBoxContainer/LoadGameBtn   # repurposed
@onready var fade_overlay  : ColorRect = $FadeOverlay

var _confirm_panel: Panel = null   # built at runtime when needed

# ── Lifecycle ──────────────────────────────────────────────────────────────

func _ready():
	# Repurpose LoadGameBtn as Continue
	continue_btn.text = "CONTINUE"

	# Show Continue only if at least one character has a save
	var has_save = _any_save_exists()
	continue_btn.visible = has_save

	# Default focus
	new_game_btn.grab_focus()

	# Ambience
	if has_node("FireAmbience"):
		var fire = $FireAmbience
		fire.finished.connect(func(): fire.play())
		fire.play()

	# Music
	if has_node("MusicPlayer"):
		var music = $MusicPlayer
		music.finished.connect(func(): music.play())
		if not music.playing:
			music.play()

	# Video background
	if has_node("VideoBackground"):
		var video = $VideoBackground
		video.finished.connect(func(): video.play())
		video.play()
		get_tree().create_timer(0.5).timeout.connect(func():
			if video.is_playing() and has_node("Background"):
				$Background.visible = false
		)

	# Fade in
	if fade_overlay:
		var tween = create_tween()
		tween.tween_property(fade_overlay, "color:a", 0.0, 1.0).set_delay(0.5)
		tween.finished.connect(func(): fade_overlay.visible = false)

	_start_floating_animation()

func _start_floating_animation():
	if has_node("Title"):
		var title = $Title
		var original_y = title.position.y
		var tween = create_tween().set_loops()
		tween.tween_property(title, "position:y", original_y + 15.0, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(title, "position:y", original_y, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# ── Button Handlers ────────────────────────────────────────────────────────

func _on_new_game_pressed():
	if _any_save_exists():
		_show_confirm_panel()
	else:
		_go_to_char_select()

func _on_load_game_pressed():
	# Continue — just go to CharacterSelect with saves intact
	_go_to_char_select()

func _on_options_pressed():
	print("Options not implemented yet!")

func _on_quit_pressed():
	get_tree().quit()

# ── Save helpers ───────────────────────────────────────────────────────────

func _any_save_exists() -> bool:
	if not SaveManager:
		return false
	var slot: Dictionary = SaveManager.load_character("Warrior")
	return not slot.is_empty()

func _go_to_char_select():
	if StatBus:
		StatBus.selected_character = "Warrior"
	get_tree().change_scene_to_file(CHAR_SELECT)

# ── Confirmation Panel (built in code) ────────────────────────────────────

func _show_confirm_panel():
	if _confirm_panel:
		_confirm_panel.visible = true
		return

	# Dark overlay
	var overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.6)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	# Panel
	_confirm_panel = Panel.new()
	_confirm_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_confirm_panel.custom_minimum_size = Vector2(420, 180)
	_confirm_panel.position -= _confirm_panel.custom_minimum_size * 0.5
	add_child(_confirm_panel)

	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	_confirm_panel.add_child(vbox)

	var lbl = Label.new()
	lbl.text = "Delete Warrior save and start over?"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(0.24, 0.15, 0.08, 1))
	vbox.add_child(lbl)

	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 30)
	vbox.add_child(hbox)

	var yes_btn = Button.new()
	yes_btn.text = "YES, DELETE"
	yes_btn.custom_minimum_size = Vector2(130, 45)
	yes_btn.pressed.connect(_on_confirm_yes)
	hbox.add_child(yes_btn)

	var no_btn = Button.new()
	no_btn.text = "CANCEL"
	no_btn.custom_minimum_size = Vector2(130, 45)
	no_btn.pressed.connect(_on_confirm_no.bind(overlay))
	hbox.add_child(no_btn)

func _on_confirm_yes():
	# Wipe Warrior save (and any legacy save slot) and start fresh
	if SaveManager:
		SaveManager.clear_character("Warrior")
		SaveManager.clear_character("Knight")
	_go_to_char_select()

func _on_confirm_no(overlay: ColorRect):
	overlay.queue_free()
	if _confirm_panel:
		_confirm_panel.queue_free()
		_confirm_panel = null
