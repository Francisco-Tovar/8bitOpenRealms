extends VBoxContainer
class_name MessageFeed
## What was picked up and what just happened, in one fixed place above the action bar.
## The newest line is at the bottom. Lines stand still until they fade, so they can be read.

const MAX_LINES := 5
const HOLD := 2.6

func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_END
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 5)

func add_loot(item: ItemData, count: int) -> void:
	_add(item.name, ItemData.get_rarity_color(item.rarity), count, item.icon,
		"%s %s" % [ItemData.get_rarity_name(item.rarity), ArmorWeight.label(item)])

func add_message(text: String, color: Color) -> void:
	_add(text, color, 1)

func _add(text: String, color: Color, count: int, icon: Texture2D = null, detail: String = "") -> void:
	# The same thing again only counts up
	for line: Control in get_children():
		if line.get_meta("text") == text:
			if icon:
				count += int(line.get_meta("count"))
			remove_child(line)
			line.queue_free()
	while get_child_count() >= MAX_LINES:
		var oldest := get_child(0)
		remove_child(oldest)
		oldest.queue_free()

	var line := PanelContainer.new()
	line.set_meta("text", text)
	line.set_meta("count", count)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(Color(0.07, 0.065, 0.07, 0.92), color, 2, 5, 7))
	add_child(line)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(row)
	if icon:
		var pic := TextureRect.new()
		pic.custom_minimum_size = Vector2(32, 32)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.texture = icon
		row.add_child(pic)
	var title := Label.new()
	title.text = text + (" x%d" % count if count > 1 else "")
	SoulTheme.style_label(title, 20, color, 4)
	row.add_child(title)
	if detail != "":
		var sub := Label.new()
		sub.text = detail
		SoulTheme.style_label(sub, 14, SoulTheme.TEXT_MUTED, 3)
		row.add_child(sub)

	var tween := line.create_tween()
	tween.tween_property(line, "modulate", Color.WHITE, 0.25).from(Color(2.2, 2.2, 2.2, 1.0))
	tween.tween_interval(HOLD)
	tween.tween_property(line, "modulate:a", 0.0, 0.5)
	tween.tween_callback(line.queue_free)
