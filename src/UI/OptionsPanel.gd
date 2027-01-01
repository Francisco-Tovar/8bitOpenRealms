extends PanelContainer
class_name OptionsPanel
## Volume, fullscreen, mobile mode, and starting all over (from the start screen only).

signal closed
signal erased

const MOBILE := {
	"auto": ["Automatic", "Touch buttons appear with the first touch"],
	"on": ["On", "Touch buttons always, with the mouse too"],
	"off": ["Off", "Never any touch buttons"],
}

var can_erase := false
var _mobile_btn: Button
var _mobile_hint: Label
var _erase_btn: Button
var _sure := false

func _init() -> void:
	custom_minimum_size = Vector2(440, 0)
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_WINDOW, SoulTheme.GOLD_BORDER, 2, 6, 24))

func _ready() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	add_child(col)
	var title := Label.new()
	title.text = "Options"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SoulTheme.style_label(title, 26, SoulTheme.GOLD_BRIGHT)
	col.add_child(title)
	_add_volume(col, "Music", "music")
	_add_volume(col, "Sounds", "sounds")
	var full := CheckButton.new()
	full.text = "Fullscreen"
	full.button_pressed = Settings.read("fullscreen")
	full.add_theme_font_size_override("font_size", 17)
	full.add_theme_color_override("font_color", SoulTheme.TEXT_CREAM)
	full.toggled.connect(func(on: bool): Settings.write("fullscreen", on))
	col.add_child(full)
	_add_mobile(col)
	if can_erase:
		col.add_child(HSeparator.new())
		_erase_btn = Button.new()
		SoulTheme.style_button(_erase_btn, false, 15)
		_erase_btn.pressed.connect(_on_erase)
		col.add_child(_erase_btn)
		_set_sure(false)
	var back := Button.new()
	back.text = "Back"
	SoulTheme.style_button(back, true, 17)
	back.pressed.connect(func(): closed.emit())
	col.add_child(back)

func _add_mobile(col: VBoxContainer) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	col.add_child(box)
	var row := HBoxContainer.new()
	box.add_child(row)
	var lbl := Label.new()
	lbl.text = "Mobile mode"
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SoulTheme.style_label(lbl, 17, SoulTheme.TEXT_CREAM)
	row.add_child(lbl)
	_mobile_btn = Button.new()
	_mobile_btn.custom_minimum_size.x = 150
	SoulTheme.style_button(_mobile_btn, false, 16)
	_mobile_btn.pressed.connect(_next_mobile)
	row.add_child(_mobile_btn)
	_mobile_hint = Label.new()
	SoulTheme.style_hint(_mobile_hint, 13)
	box.add_child(_mobile_hint)
	_show_mobile(Settings.read("mobile"))

func _next_mobile() -> void:
	var modes := MOBILE.keys()
	var next: String = modes[(modes.find(Settings.read("mobile")) + 1) % modes.size()]
	Settings.write("mobile", next)
	_show_mobile(next)

func _show_mobile(mode: String) -> void:
	_mobile_btn.text = MOBILE[mode][0]
	_mobile_hint.text = MOBILE[mode][1]

func _add_volume(col: VBoxContainer, text: String, key: String) -> void:
	var row := HBoxContainer.new()
	col.add_child(row)
	var lbl := Label.new()
	lbl.text = text
	lbl.custom_minimum_size.x = 110
	SoulTheme.style_label(lbl, 17, SoulTheme.TEXT_CREAM)
	row.add_child(lbl)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = Settings.read(key)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var shown := Label.new()
	shown.custom_minimum_size.x = 60
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	shown.text = "%d%%" % roundi(slider.value * 100.0)
	SoulTheme.style_label(shown, 16, SoulTheme.TEXT_MUTED)
	row.add_child(shown)
	slider.value_changed.connect(func(value: float):
		shown.text = "%d%%" % roundi(value * 100.0)
		Settings.write(key, value)
		if key == "sounds":
			AudioManager.play("coin"))

func _set_sure(sure: bool) -> void:
	_sure = sure
	_erase_btn.text = TouchControls.say("Sure? Click again: every hero and the camp are gone") if sure else "Erase all progress"

func _on_erase() -> void:
	if not _sure:
		_set_sure(true)
		get_tree().create_timer(4.0).timeout.connect(func():
			if is_instance_valid(self) and _sure:
				_set_sure(false))
		return
	Settings.erase_progress()
	_erase_btn.text = "All progress erased"
	_erase_btn.disabled = true
	_sure = false
	erased.emit()
