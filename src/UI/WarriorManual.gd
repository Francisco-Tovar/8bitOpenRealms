extends CanvasLayer

@onready var backdrop = $Backdrop
#@onready var book_container = $BookContainer

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide() # Start hidden

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_M:
			toggle()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_ESCAPE and visible:
			hide_manual()
			get_viewport().set_input_as_handled()

func toggle():
	if visible:
		hide_manual()
	else:
		show_manual()

func show_manual():
	show()
	get_tree().paused = true
	# Optional: play paper sound if AudioManager exists
	# if AudioManager: AudioManager.play_paper_sound()

func hide_manual():
	hide()
	# Only unpause if we don't have other pause menus open
	# For simplicity in this retro game, we'll just unpause
	get_tree().paused = false
