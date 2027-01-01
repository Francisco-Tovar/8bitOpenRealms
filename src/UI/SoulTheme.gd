extends RefCounted
class_name SoulTheme
## The look of every window, button, bar and slot: worn stone in iron, lit by embers.
## The pieces are drawn by tools/build_ui_art.gd.

const ART := "res://src/Assets/ui/"
const HEADLINE := preload("res://src/Assets/ui/grim.fnt") # Pixel letters, sharp at 10, 20, 30 ...

const BG_WINDOW := Color(0.113, 0.106, 0.121)
const BG_INSET := Color(0.094, 0.090, 0.102)
const BG_SLOT := Color(0.052, 0.050, 0.058)
const BG_SLOT_HOVER := Color(0.20, 0.17, 0.15)
const BG_HUD_CARD := Color(0.129, 0.121, 0.133)
const BACKDROP := Color(0.01, 0.01, 0.012, 0.72)

const GOLD_BRIGHT := Color(0.90, 0.72, 0.40)
const GOLD_BORDER := Color(0.55, 0.45, 0.29)
const GOLD_DIM := Color(0.36, 0.30, 0.21)
const SLATE_BORDER := Color(0.33, 0.31, 0.33)

const TEXT_CREAM := Color(0.89, 0.85, 0.77)
const TEXT_MUTED := Color(0.66, 0.62, 0.57)
const HP_RED := Color(0.66, 0.12, 0.13)
const STAM_GREEN := Color(0.32, 0.55, 0.27)
const EMBER := Color(1.0, 0.55, 0.22)
const XP_BLUE := Color(0.78, 0.52, 0.22) # Experience glows like the embers

static var _slanted: FontVariation = null

static func _box(art: String, margin: int, pad: float, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(ART + art + ".png")
	sb.set_texture_margin_all(margin)
	sb.set_content_margin_all(pad)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.modulate_color = tint
	return sb

## Big windows are framed slabs, what lies inside them is sunk in, HUD pieces are thin plates.
## Any other background colour is drawn flat, with hard edges.
static func make_panel_style(bg: Color = BG_WINDOW, border: Color = GOLD_BORDER, border_w: int = 2, _radius: int = 0, pad: int = 10) -> StyleBox:
	if bg == BG_WINDOW:
		return _box("window", 27, pad + 8)
	if bg == BG_INSET and border != GOLD_BRIGHT:
		return _box("inset", 9, pad)
	if bg == BG_HUD_CARD and border != GOLD_BRIGHT:
		var plate := _box("card", 9, pad)
		plate.content_margin_left = pad + 7
		plate.content_margin_right = pad + 7
		return plate
	return make_flat(bg, border, border_w, pad)

static func make_flat(bg: Color, border: Color, border_w: int = 2, pad: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(border_w)
	sb.border_color = border
	sb.set_content_margin_all(pad)
	sb.anti_aliasing = false
	return sb

static func make_slot_style(border: Color = SLATE_BORDER, bg: Color = BG_SLOT, border_w: int = 2) -> StyleBox:
	if bg == BG_SLOT:
		return _box("slot_on" if border_w > 2 else "slot", 12, 6, border.lightened(0.1))
	return make_flat(bg, border, maxi(2, border_w), 6)

## A slot in the colour of what lies in it.
static func make_item_slot(item: ItemData, selected: bool) -> StyleBox:
	var border: Color = ItemData.get_rarity_color(item.rarity) if item else SLATE_BORDER
	return make_slot_style(GOLD_BRIGHT if selected else border, BG_SLOT, 3 if selected else 2)

static func make_bar_fill(col: Color, _radius: int = 0) -> StyleBoxFlat:
	var sb := make_flat(col, col.lightened(0.25), 0)
	sb.border_width_top = 2
	return sb

static func make_bar_bg(_radius: int = 0) -> StyleBoxFlat:
	return make_flat(Color(0.05, 0.045, 0.05), Color.BLACK, 2)

static func style_button(btn: Button, is_primary: bool = false, font_size: int = 14, pad: int = 14) -> void:
	if not btn.has_meta("clicks"):
		btn.set_meta("clicks", true)
		btn.pressed.connect(func(): AudioManager.play("ui_click"))
		btn.mouse_entered.connect(func():
			if not btn.disabled:
				AudioManager.play("ui_hover"))
	var art := "main" if is_primary else "button"
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var box := _box(art + "_" + state, 9, pad)
		box.content_margin_top = 8 if state == "pressed" else 6
		box.content_margin_bottom = 6 if state == "pressed" else 8
		btn.add_theme_stylebox_override(state, box)
	btn.add_theme_stylebox_override("focus", btn.get_theme_stylebox("hover"))
	btn.add_theme_color_override("font_color", TEXT_CREAM)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.80))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 0.94, 0.80))
	btn.add_theme_color_override("font_pressed_color", EMBER)
	btn.add_theme_color_override("font_disabled_color", Color(0.42, 0.40, 0.40))
	_set_font(btn, font_size, 17)

static func style_label(lbl: Label, size: int = 14, col: Color = TEXT_CREAM, outline: int = 2) -> void:
	lbl.add_theme_color_override("font_color", col)
	if _set_font(lbl, size, 19):
		lbl.add_theme_color_override("font_shadow_color", Color.BLACK)
		lbl.add_theme_constant_override("shadow_offset_x", 2)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
	elif outline > 0:
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.018, 0.02, 0.95))
		lbl.add_theme_constant_override("outline_size", outline)

## What to do with a thing: a line of its own under its name, small and slanted.
static func style_hint(lbl: Label, size: int = 15, col: Color = TEXT_MUTED) -> void:
	style_label(lbl, mini(size, 18), col, 3)
	if _slanted == null:
		_slanted = FontVariation.new()
		_slanted.base_font = ThemeDB.fallback_font
		_slanted.variation_transform = Transform2D(Vector2(1.0, 0.22), Vector2(0.0, 1.0), Vector2.ZERO)
		_slanted.spacing_glyph = 1
	lbl.add_theme_font_override("font", _slanted)

## Name, text and what to do, for the tooltips the engine shows. Every part has its line.
static func make_tooltip(text: String) -> Control:
	var col := VBoxContainer.new()
	var lines := text.split("\n")
	for i in lines.size():
		var lbl := Label.new()
		lbl.text = lines[i]
		if i == 0:
			style_label(lbl, 16, GOLD_BRIGHT)
		elif i == lines.size() - 1:
			style_hint(lbl, 13)
		else:
			style_label(lbl, 14, TEXT_CREAM)
		col.add_child(lbl)
	return col

## Headlines and big buttons get the pixel letters, small text stays plain and easy to read.
static func _set_font(node: Control, size: int, headline_from: int) -> bool:
	var big := size >= headline_from
	if big:
		HEADLINE.set_fixed_size_scale_mode(TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY)
		node.add_theme_font_override("font", HEADLINE)
	node.add_theme_font_size_override("font_size", maxi(20, roundi(size / 10.0) * 10) if big else size)
	return big
