extends PanelContainer
class_name FirePanel
## What the embers can build at the camp.

signal closed

var _embers_lbl: Label
var _stage_lbl: Label
var _bar: ProgressBar
var _fed_lbl: Label
var _rows: Dictionary = {} # work -> {"name", "text", "buy"}

func _init() -> void:
	custom_minimum_size = Vector2(700, 0)
	add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_WINDOW, SoulTheme.GOLD_BORDER, 2, 6, 18))

func _ready() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	add_child(col)

	var top := HBoxContainer.new()
	col.add_child(top)
	_stage_lbl = Label.new()
	_stage_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SoulTheme.style_label(_stage_lbl, 24, SoulTheme.GOLD_BRIGHT)
	top.add_child(_stage_lbl)
	_embers_lbl = Label.new()
	SoulTheme.style_label(_embers_lbl, 20, SoulTheme.EMBER)
	top.add_child(_embers_lbl)

	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(0, 14)
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", SoulTheme.make_bar_bg(0))
	_bar.add_theme_stylebox_override("fill", SoulTheme.make_bar_fill(SoulTheme.EMBER, 0))
	col.add_child(_bar)

	_fed_lbl = Label.new()
	SoulTheme.style_label(_fed_lbl, 15, SoulTheme.EMBER)
	col.add_child(_fed_lbl)

	var story := Label.new()
	story.text = "While it burns, the dark stays out, and all you build here feeds it. Every boss in the wilds hoards embers: bring them back alive."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SoulTheme.style_label(story, 15, SoulTheme.TEXT_MUTED)
	col.add_child(story)

	for id: String in Camp.WORKS:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_INSET, SoulTheme.SLATE_BORDER, 1, 4, 10))
		col.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		var icon := TextureRect.new()
		icon.texture = load("res://src/Assets/INVENTORY ICONS/%s.png" % Camp.WORKS[id]["icon"])
		icon.custom_minimum_size = Vector2(44, 44)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(icon)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", 2)
		row.add_child(words)
		var title := Label.new()
		SoulTheme.style_label(title, 17, SoulTheme.TEXT_CREAM)
		words.add_child(title)
		var text := Label.new()
		SoulTheme.style_label(text, 14, SoulTheme.TEXT_MUTED)
		words.add_child(text)
		var buy := Button.new()
		buy.custom_minimum_size = Vector2(150, 40)
		SoulTheme.style_button(buy, true, 15)
		buy.pressed.connect(_on_build.bind(id))
		row.add_child(buy)
		_rows[id] = {"name": title, "text": text, "buy": buy}

	var leave := Button.new()
	leave.text = "Back to the Camp"
	leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	SoulTheme.style_button(leave, false, 15)
	leave.pressed.connect(func(): closed.emit())
	col.add_child(leave)
	refresh_all()

func refresh_all() -> void:
	var at := Camp.stage()
	_stage_lbl.text = Camp.STAGES[at]["name"]
	_embers_lbl.text = "%d embers" % Camp.embers()
	var last := at == Camp.STAGES.size() - 1
	_bar.min_value = 0 if last else Camp.STAGES[at]["at"]
	_bar.max_value = 1 if last else Camp.STAGES[at + 1]["at"]
	_bar.value = 1 if last else Camp.fed()
	_fed_lbl.text = "Nothing will ever put it out again" if last else "%d of %d embers fed until it grows" % [Camp.fed(), Camp.STAGES[at + 1]["at"]]
	for id: String in _rows:
		var work: Dictionary = Camp.WORKS[id]
		var have := Camp.rank(id)
		var cost := Camp.price(id)
		_rows[id]["name"].text = work["name"] + ("  %d/%d" % [have, work["costs"].size()] if have > 0 else "")
		_rows[id]["text"].text = work["text"][mini(have, work["costs"].size() - 1)]
		_rows[id]["buy"].text = "Done" if cost < 0 else "%d embers" % cost
		_rows[id]["buy"].disabled = cost < 0 or Camp.embers() < cost

func _on_build(id: String) -> void:
	if Camp.build(id):
		AudioManager.play("talent")
		refresh_all()
		StatBus.camp_changed.emit()
