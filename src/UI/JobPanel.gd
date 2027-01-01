extends PanelContainer
class_name JobPanel
## The Old Master's offer: every job with its plain figure, what it fights with and what it does best.

signal closed
signal chosen(job: String)

var hero: PlayerBase = null
var _price_lbl: Label
var _cards: Dictionary = {} # job -> {"avatar", "level", "btn", "card"}

func _init() -> void:
	add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_WINDOW, SoulTheme.GOLD_BORDER, 2, 6, 18))

func _ready() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	add_child(col)
	var title := Label.new()
	title.text = "The Old Master"
	SoulTheme.style_label(title, 24, SoulTheme.GOLD_BRIGHT)
	col.add_child(title)
	_price_lbl = Label.new()
	SoulTheme.style_label(_price_lbl, 15, SoulTheme.TEXT_MUTED)
	col.add_child(_price_lbl)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	col.add_child(grid)
	for job: String in Job.ALL:
		grid.add_child(_make_card(job))

	var leave := Button.new()
	leave.text = "Back to the Camp"
	leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	SoulTheme.style_button(leave, false, 15)
	leave.pressed.connect(func(): closed.emit())
	col.add_child(leave)

## Every card is laid out the same, line for line, whatever the words.
func _make_card(job: String) -> PanelContainer:
	var info: Dictionary = Job.ALL[job]
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(404, 306)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	card.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)

	var stand := Control.new()
	stand.custom_minimum_size = Vector2(96, 104)
	top.add_child(stand)
	var avatar := WarriorAvatar.new()
	avatar.job = job
	avatar.position = Vector2(48, 60)
	avatar.scale = Vector2(4, 4)
	stand.add_child(avatar)
	var bare := InventoryComponent.new() # As the job looks by itself, without anything he owns
	avatar.apply_equipment(bare)
	bare.free()

	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(words)
	var title := _line(words, 19, SoulTheme.TEXT_CREAM, job)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var level := _line(words, 14, SoulTheme.GOLD_BRIGHT)
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var emblem := TextureRect.new()
	emblem.texture = Job.emblem(job)
	emblem.custom_minimum_size = Vector2(104, 104)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	top.add_child(emblem)

	_line(col, 14, SoulTheme.TEXT_MUTED, info["text"]).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var facts := GridContainer.new()
	facts.columns = 2
	facts.add_theme_constant_override("h_separation", 12)
	facts.add_theme_constant_override("v_separation", 2)
	col.add_child(facts)
	for fact: Array in [["Weapons", info["arms"]], ["Armor", Job.ARMOR_TEXT[info["armor"]]], ["Main stat", Attributes.LABELS[Attributes.main_of(job)]], ["Escape", Escape.of(job)["name"]]]:
		_line(facts, 13, SoulTheme.GOLD_DIM.lightened(0.3), fact[0])
		_line(facts, 13, SoulTheme.TEXT_CREAM, fact[1])

	_line(col, 14, SoulTheme.GOLD_BRIGHT, info["special"]["name"])
	var special := _line(col, 13, SoulTheme.TEXT_CREAM, info["special"]["text"])
	special.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	special.max_lines_visible = 2
	special.custom_minimum_size = Vector2(300, 40)
	special.size_flags_vertical = Control.SIZE_EXPAND_FILL
	special.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var btn := Button.new()
	SoulTheme.style_button(btn, true, 14)
	btn.pressed.connect(_on_pressed.bind(job))
	col.add_child(btn)
	_cards[job] = {"avatar": avatar, "emblem": emblem, "level": level, "special": special, "btn": btn, "card": card}
	return card

static func _line(parent: Control, font_size: int, color: Color, words := "") -> Label:
	var label := Label.new()
	label.text = words
	SoulTheme.style_label(label, font_size, color)
	parent.add_child(label)
	return label

func refresh_all() -> void:
	var gems := Job.gems(hero)
	_price_lbl.text = "\"I can wake what sleeps in you.\"   A new job costs %dg and one LifeGem.   You have %dg and %d LifeGem%s." % [Job.price(), hero.gold, gems, "" if gems == 1 else "s"]
	if Camp.jobs().size() == Job.ALL.size():
		_price_lbl.text = "\"There is nothing left to wake in you. Choose who you are.\""
	for job: String in _cards:
		var known := job in Camp.jobs()
		var playing := job == Job.now()
		var card: Dictionary = _cards[job]
		var saved := {"level": hero.level} if playing else SaveManager.load_character(job)
		card["avatar"].modulate = Color.WHITE if known else Color(0.28, 0.28, 0.32)
		card["emblem"].modulate = Color.WHITE if known else Color(0.4, 0.4, 0.45)
		card["level"].text = "Level %d" % int(saved.get("level", Camp.starter_level())) if known else "Not learned"
		card["card"].add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_INSET, SoulTheme.GOLD_BRIGHT if playing else SoulTheme.SLATE_BORDER, 2 if playing else 1, 4, 12))
		var btn: Button = card["btn"]
		btn.text = "Your job now" if playing else ("Become %s %s" % ["an" if job[0] in "AEIOU" else "a", job] if known else "Learn (%dg + LifeGem)" % Job.price())
		btn.disabled = playing or not (known or Job.can_learn(job, hero))

func _on_pressed(job: String) -> void:
	if job in Camp.jobs():
		chosen.emit(job)
	elif Job.learn(job, hero):
		AudioManager.play("level_up")
		refresh_all()
