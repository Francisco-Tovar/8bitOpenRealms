extends Control
## Play, Options, Exit. Play goes on with the saved run if there is one, and to the camp otherwise.

const CAMP := "res://src/UI/CharacterSelect.tscn"
const MAIN := "res://src/Main.tscn"

@onready var fade_overlay: ColorRect = $FadeOverlay

var _menu: VBoxContainer
var _play_btn: Button
var _run_lbl: Label
var _options: OptionsPanel
var _leaving := false

func _ready() -> void:
	WorldManager.enabled = false
	TestHeroes.stop() # Play is always for the real heroes
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 14)
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.offset_top = 40.0
	add_child(_menu)
	_play_btn = _add_button("Play", _on_play, true)
	if Job.test_all_jobs:
		_add_button("Test: all at level %d" % TestHeroes.LEVEL, _on_test)
	_add_button("Options", _on_options)
	if not OS.has_feature("web"): # A browser tab cannot be closed from inside
		_add_button("Exit", func(): get_tree().quit())
	_run_lbl = Label.new()
	_run_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SoulTheme.style_label(_run_lbl, 15, SoulTheme.TEXT_MUTED)
	_menu.add_child(_run_lbl)
	_refresh()

	_options = OptionsPanel.new()
	_options.can_erase = true
	_options.visible = false
	_options.closed.connect(_close_options)
	_options.erased.connect(_refresh)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.add_child(_options)
	add_child(TouchControls.new()) # Watches for fingers and fits the picture to a phone
	move_child(fade_overlay, -1)
	_play_btn.grab_focus()

	$FireAmbience.finished.connect($FireAmbience.play)
	$FireAmbience.play()
	var video: VideoStreamPlayer = $VideoBackground
	video.finished.connect(video.play)
	video.play()
	get_tree().create_timer(0.5).timeout.connect(func():
		if video.is_playing():
			$Background.visible = false)

	fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	create_tween().tween_property(fade_overlay, "color:a", 0.0, 0.8).set_delay(0.2)
	var title: Control = $Title
	if get_viewport_rect().size.y < 800.0: # On a phone the menu starts higher
		title.position.y -= 44.0
	var rest := title.position.y
	var drift := create_tween().set_loops()
	drift.tween_property(title, "position:y", rest + 10.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	drift.tween_property(title, "position:y", rest, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _add_button(text: String, action: Callable, primary: bool = false) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(320, 66)
	SoulTheme.style_button(btn, primary, 30)
	btn.pressed.connect(action)
	_menu.add_child(btn)
	return btn

func _refresh() -> void:
	AudioManager.play_music("menu")
	_run_lbl.text = "Your run is waiting" if WorldManager.has_saved_run() else ""

func _on_options() -> void:
	_options.visible = true
	_menu.visible = false
	$Title.visible = false

func _close_options() -> void:
	_options.visible = false
	_menu.visible = true
	$Title.visible = true
	_play_btn.grab_focus()

## Every job at full level, in a save of its own. Goes on with the test run if there is one.
func _on_test() -> void:
	if not _leaving:
		TestHeroes.start()
		_on_play()

func _on_play() -> void:
	if _leaving:
		return
	_leaving = true
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var fade := create_tween()
	fade.tween_property(fade_overlay, "color:a", 1.0, 0.45)
	await fade.finished
	get_tree().change_scene_to_file(MAIN if WorldManager.load_run() else CAMP)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _options.visible:
		_close_options()
