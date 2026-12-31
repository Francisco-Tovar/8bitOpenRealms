extends RefCounted
class_name SoulTheme
## Shared dark-navy & antique-gold RPG UI palette and StyleBox builders inspired by SOUL.

const BG_WINDOW := Color(0.051, 0.075, 0.145, 0.96)
const BG_INSET := Color(0.078, 0.112, 0.208, 0.96)
const BG_SLOT := Color(0.038, 0.056, 0.110, 0.95)
const BG_SLOT_HOVER := Color(0.115, 0.165, 0.295, 0.98)
const BG_HUD_CARD := Color(0.045, 0.065, 0.125, 0.88)

const GOLD_BRIGHT := Color(0.92, 0.76, 0.36, 1.0)
const GOLD_BORDER := Color(0.79, 0.63, 0.29, 1.0)
const GOLD_DIM := Color(0.48, 0.38, 0.18, 0.95)
const SLATE_BORDER := Color(0.22, 0.30, 0.48, 0.95)

const CRIMSON_BTN := Color(0.54, 0.14, 0.18, 0.98)
const CRIMSON_BTN_HOVER := Color(0.68, 0.18, 0.22, 1.0)
const NAVY_BTN := Color(0.11, 0.16, 0.30, 0.96)
const NAVY_BTN_HOVER := Color(0.17, 0.24, 0.42, 1.0)

const TEXT_CREAM := Color(0.96, 0.93, 0.84, 1.0)
const TEXT_MUTED := Color(0.66, 0.72, 0.84, 1.0)
const HP_RED := Color(0.78, 0.16, 0.20, 1.0)
const STAM_GREEN := Color(0.22, 0.70, 0.38, 1.0)
const XP_BLUE := Color(0.26, 0.56, 0.96, 1.0)

static func make_panel_style(bg: Color = BG_WINDOW, border: Color = GOLD_BORDER, border_w: int = 2, radius: int = 5, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(border_w)
	sb.border_color = border
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 6
	return sb

static func make_slot_style(border: Color = SLATE_BORDER, bg: Color = BG_SLOT, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(border_w)
	sb.border_color = border
	sb.set_corner_radius_all(4)
	return sb

static func make_bar_fill(col: Color, radius: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.border_width_top = 1
	sb.border_color = col.lightened(0.28)
	return sb

static func make_bar_bg(radius: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.10, 0.95)
	sb.set_border_width_all(1)
	sb.border_color = GOLD_DIM
	sb.set_corner_radius_all(radius)
	return sb

static func style_button(btn: Button, is_primary: bool = false, font_size: int = 14) -> void:
	var bg = CRIMSON_BTN if is_primary else NAVY_BTN
	var bg_h = CRIMSON_BTN_HOVER if is_primary else NAVY_BTN_HOVER
	var brd = GOLD_BRIGHT if is_primary else SLATE_BORDER

	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.set_border_width_all(2 if is_primary else 1)
	normal.border_color = brd
	normal.set_corner_radius_all(4)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_h
	hover.border_color = GOLD_BRIGHT

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.2)

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.08, 0.10, 0.16, 0.7)
	disabled.border_color = Color(0.20, 0.24, 0.34, 0.6)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", TEXT_CREAM)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", GOLD_BRIGHT)
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.48, 0.56))
	btn.add_theme_font_size_override("font_size", font_size)

static func style_label(lbl: Label, size: int = 14, col: Color = TEXT_CREAM, outline: int = 2) -> void:
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	if outline > 0:
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.95))
		lbl.add_theme_constant_override("outline_size", outline)
