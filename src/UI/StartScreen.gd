extends Control

var main_scene = "res://src/UI/CharacterSelect.tscn"

func _ready():
	# Focus the first button automatically
	if has_node("VBoxContainer/NewGameBtn"):
		$VBoxContainer/NewGameBtn.grab_focus()
	
	# Handle Ambience Sound
	if has_node("FireAmbience"):
		var fire = $FireAmbience
		fire.finished.connect(func(): fire.play())
		fire.play()
	# Handle Video Background
	if has_node("VideoBackground"):
		var video = $VideoBackground
		# Ensure it loops
		video.finished.connect(func(): video.play())
		video.play()
		
		# Hide static background once video is likely ready
		# We do this behind the fade for a seamless transition
		get_tree().create_timer(0.5).timeout.connect(func():
			if video.is_playing() and has_node("Background"):
				$Background.visible = false
			elif not video.is_playing():
				print("Note: Video is not playing. Ensure the .ogv is imported in the Godot Editor.")
		)
	
	# Fade in from black
	if has_node("FadeOverlay"):
		var tween = create_tween()
		tween.tween_property($FadeOverlay, "color:a", 0.0, 1.0).set_delay(0.5)
		tween.finished.connect(func(): $FadeOverlay.visible = false)
	
	# Start floating animation for the title
	_start_floating_animation()

func _start_floating_animation():
	if has_node("Title"):
		var title = $Title
		var original_y = title.position.y
		var tween = create_tween().set_loops()
		tween.tween_property(title, "position:y", original_y + 15.0, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(title, "position:y", original_y, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_new_game_pressed():
	get_tree().change_scene_to_file(main_scene)

func _on_load_game_pressed():
	print("Load Game not implemented yet!")

func _on_options_pressed():
	print("Options not implemented yet!")

func _on_quit_pressed():
	get_tree().quit()
