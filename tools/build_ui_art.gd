extends SceneTree
## Draws the stone and iron the whole interface is made of, the headline font and the theme:
##   godot --headless --path . -s tools/build_ui_art.gd
## One art pixel is three screen pixels. SoulTheme.gd hands the pieces out.

const DIR := "res://src/Assets/ui/"
const ZOOM := 3

# Capitals of the headline font. Small letters are the same without rows 2 and 5.
const GLYPHS := {
	"A": ".####. ##..## ##..## ##..## ###### ##..## ##..## ##..##",
	"B": "#####. ##..## ##..## #####. ##..## ##..## ##..## #####.",
	"C": ".####. ##..## ##.... ##.... ##.... ##.... ##..## .####.",
	"D": "#####. ##..## ##..## ##..## ##..## ##..## ##..## #####.",
	"E": "###### ##.... ##.... ####.. ##.... ##.... ##.... ######",
	"F": "###### ##.... ##.... ####.. ##.... ##.... ##.... ##....",
	"G": ".####. ##..## ##.... ##.... ##.### ##..## ##..## .#####",
	"H": "##..## ##..## ##..## ###### ##..## ##..## ##..## ##..##",
	"I": "#### .##. .##. .##. .##. .##. .##. ####",
	"J": "..#### ...##. ...##. ...##. ...##. ...##. ##.##. .###..",
	"K": "##..## ##.##. ##.##. ####.. ####.. ##.##. ##..## ##..##",
	"L": "##.... ##.... ##.... ##.... ##.... ##.... ##.... ######",
	"M": "##...## ###.### ###.### ####### ##.#.## ##...## ##...## ##...##",
	"N": "##..## ###.## ###.## ###### ##.### ##.### ##..## ##..##",
	"O": ".####. ##..## ##..## ##..## ##..## ##..## ##..## .####.",
	"P": "#####. ##..## ##..## ##..## #####. ##.... ##.... ##....",
	"Q": ".####. ##..## ##..## ##..## ##..## ##..## ##.##. .###.#",
	"R": "#####. ##..## ##..## ##..## #####. ##.##. ##..## ##..##",
	"S": ".####. ##..## ##.... .###.. ..###. ....## ##..## .####.",
	"T": "###### ..##.. ..##.. ..##.. ..##.. ..##.. ..##.. ..##..",
	"U": "##..## ##..## ##..## ##..## ##..## ##..## ##..## .####.",
	"V": "##..## ##..## ##..## ##..## ##..## ##..## .####. ..##..",
	"W": "##...## ##...## ##...## ##...## ##.#.## ####### ###.### ##...##",
	"X": "##..## ##..## ##..## .####. .####. ##..## ##..## ##..##",
	"Y": "##..## ##..## ##..## .####. ..##.. ..##.. ..##.. ..##..",
	"Z": "###### ....## ....## ...##. ..##.. .##... ##.... ######",
}
const SIGNS := {
	"0": ".####. ##..## ##..## ##.### ###.## ##..## ##..## .####.",
	"1": ".##. ###. .##. .##. .##. .##. .##. ####",
	"2": ".####. ##..## ....## ...##. ..##.. .##... ##.... ######",
	"3": ".####. ##..## ....## ..###. ....## ....## ##..## .####.",
	"4": "...##. ..###. .####. ##.##. ##.##. ###### ...##. ...##.",
	"5": "###### ##.... ##.... #####. ....## ....## ##..## .####.",
	"6": ".####. ##..## ##.... #####. ##..## ##..## ##..## .####.",
	"7": "###### ....## ....## ...##. ...##. ..##.. ..##.. ..##..",
	"8": ".####. ##..## ##..## .####. ##..## ##..## ##..## .####.",
	"9": ".####. ##..## ##..## ##..## .##### ....## ##..## .####.",
	".": ".. .. .. .. .. .. ## ##", ",": ".. .. .. .. .. .. ## ## .#",
	"'": "## ## .# .. .. .. .. ..", "\"": "##.## ##.## .#..# ..... ..... ..... ..... .....",
	"!": "## ## ## ## ## .. ## ##", "?": ".####. ##..## ....## ...##. ..##.. ...... ..##.. ..##..",
	"-": ".... .... .... .... #### .... .... ....", "+": "...... ...... ..##.. ..##.. ###### ..##.. ..##.. ......",
	":": ".. .. ## ## .. .. ## ##", "/": "...## ...## ..##. ..##. .##.. .##.. ##... ##...",
	"(": ".## ##. ##. ##. ##. ##. ##. .##", ")": "##. .## .## .## .## .## .## ##.",
	"[": "### ##. ##. ##. ##. ##. ##. ###", "]": "### .## .## .## .## .## .## ###",
	"&": ".###.. ##.##. ##.##. .###.. ##.### ##.##. ##.##. .###.#", "%": "##..## ##..## ...##. ...##. ..##.. .##... ##..## ##..##",
	"|": "## ## ## ## ## ## ## ##", "=": "..... ..... ##### ..... ..... ##### ..... .....",
}

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	_rng.seed = 7
	_window()
	_plate("card", Color("211f22"), Color("6a6152"))
	_plate("inset", Color("18171a"), Color("3b383c"), true)
	for main: bool in [false, true]:
		var stone := Color("4a2320") if main else Color("37343a")
		var rim := Color("a2834b") if main else Color("716c70")
		var n := "main" if main else "button"
		_button(n + "_normal", stone, rim, false)
		_button(n + "_hover", stone.lightened(0.10), Color("ffb35c"), false)
		_button(n + "_pressed", stone.darkened(0.25), Color("c98a45"), true)
		_button(n + "_disabled", Color("232226"), Color("3a383c"), false)
	_slot("slot", 1)
	_slot("slot_on", 2)
	_grabber()
	_switch("switch_off", false)
	_switch("switch_on", true)
	_font()
	_theme()
	quit()


func _save(img: Image, file: String, zoom: int = ZOOM) -> void:
	img.resize(img.get_width() * zoom, img.get_height() * zoom, Image.INTERPOLATE_NEAREST)
	img.save_png(DIR + file + ".png")


func _new(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGBA8)


func _ring(img: Image, inset: int, light: Color, dark: Color) -> void:
	var w := img.get_width() - 1 - inset
	var h := img.get_height() - 1 - inset
	for x in range(inset, w + 1):
		img.set_pixel(x, inset, light)
		img.set_pixel(x, h, dark)
	for y in range(inset + 1, h):
		img.set_pixel(inset, y, light)
		img.set_pixel(w, y, dark)


## Rough stone: mostly even, with specks and a few short cracks.
func _stone(img: Image, rect: Rect2i, base: Color, rough: float) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			img.set_pixel(x, y, base)
	for i in int(rect.get_area() * 0.10):
		var p := rect.position + Vector2i(_rng.randi_range(0, rect.size.x - 1), _rng.randi_range(0, rect.size.y - 1))
		var tone := base.lightened(rough * _rng.randf()) if _rng.randf() < 0.5 else base.darkened(rough * 2.5 * _rng.randf())
		for step in _rng.randi_range(1, 3):
			if rect.has_point(p):
				img.set_pixelv(p, tone)
			p += Vector2i(1, _rng.randi_range(0, 1))


## The big windows: a stone slab in an iron frame, with riveted corners.
func _window() -> void:
	var img := _new(48, 48)
	_stone(img, Rect2i(0, 0, 48, 48), Color("1d1b1f"), 0.05)
	_ring(img, 0, Color.BLACK, Color.BLACK)
	_ring(img, 1, Color("6f6a6b"), Color("3a373a"))
	_ring(img, 2, Color("4c484b"), Color("2a282b"))
	_ring(img, 3, Color.BLACK, Color("0d0c0e"))
	_ring(img, 4, Color("131215"), Color("29262b"))
	for corner in 4:
		var at := Vector2i(1 if corner % 2 == 0 else 39, 1 if corner < 2 else 39)
		img.fill_rect(Rect2i(at, Vector2i(8, 8)), Color("4f4a4b"))
		for i in 8:
			img.set_pixel(at.x + i, at.y, Color("8b8480"))
			img.set_pixel(at.x, at.y + i, Color("7c7573"))
			img.set_pixel(at.x + i, at.y + 7, Color("262427"))
			img.set_pixel(at.x + 7, at.y + i, Color("2c292c"))
		img.fill_rect(Rect2i(at + Vector2i(3, 3), Vector2i(3, 3)), Color("241f1c"))
		img.fill_rect(Rect2i(at + Vector2i(2, 2), Vector2i(3, 3)), Color("8d713f"))
		img.set_pixelv(at + Vector2i(2, 2), Color("d6b36a"))
	for p: Vector2i in [Vector2i(0, 0), Vector2i(47, 0), Vector2i(0, 47), Vector2i(47, 47)]:
		img.set_pixelv(p, Color.TRANSPARENT)
	_save(img, "window")


func _plate(file: String, base: Color, rim: Color, sunk: bool = false) -> void:
	var img := _new(24, 24)
	_stone(img, Rect2i(0, 0, 24, 24), base, 0.04)
	_ring(img, 0, Color.BLACK, Color.BLACK)
	if sunk:
		_ring(img, 1, Color("0e0d10"), rim)
	else:
		_ring(img, 1, rim, rim.darkened(0.45))
		for p: Vector2i in [Vector2i(1, 1), Vector2i(22, 1), Vector2i(1, 22), Vector2i(22, 22)]:
			img.set_pixelv(p, Color.BLACK)
	for p: Vector2i in [Vector2i(0, 0), Vector2i(23, 0), Vector2i(0, 23), Vector2i(23, 23)]:
		img.set_pixelv(p, Color.TRANSPARENT)
	_save(img, file)


func _button(file: String, base: Color, rim: Color, down: bool) -> void:
	var img := _new(24, 16)
	_stone(img, Rect2i(0, 0, 24, 16), base, 0.05)
	_ring(img, 0, Color.BLACK, Color.BLACK)
	_ring(img, 1, rim, rim.darkened(0.4))
	_ring(img, 2, base.darkened(0.35) if down else base.lightened(0.14), base.lightened(0.05) if down else base.darkened(0.4))
	for x in range(2, 22):
		if not down:
			img.set_pixel(x, 12, base.darkened(0.25))
	for p: Vector2i in [Vector2i(0, 0), Vector2i(23, 0), Vector2i(0, 15), Vector2i(23, 15)]:
		img.set_pixelv(p, Color.TRANSPARENT)
	for p: Vector2i in [Vector2i(1, 1), Vector2i(22, 1), Vector2i(1, 14), Vector2i(22, 14)]:
		img.set_pixelv(p, Color.BLACK)
	_save(img, file)


## Drawn in grey: takes on the colour of what lies in it.
func _slot(file: String, rim: int) -> void:
	var img := _new(16, 16)
	img.fill(Color(0.17, 0.17, 0.18))
	for y in 16:
		for x in 16:
			img.set_pixel(x, y, Color(0.10, 0.10, 0.11).lerp(Color(0.24, 0.24, 0.25), y / 15.0))
	_ring(img, 0, Color.BLACK, Color.BLACK)
	for i in rim:
		_ring(img, 1 + i, Color(0.78, 0.78, 0.78), Color.WHITE)
	_ring(img, 1 + rim, Color(0.02, 0.02, 0.02), Color(0.12, 0.12, 0.12))
	for p: Vector2i in [Vector2i(0, 0), Vector2i(15, 0), Vector2i(0, 15), Vector2i(15, 15)]:
		img.set_pixelv(p, Color.TRANSPARENT)
	_save(img, file)


func _grabber() -> void:
	var img := _new(7, 9)
	img.fill(Color("8b8480"))
	_ring(img, 1, Color("c3bab2"), Color("4c484b"))
	_ring(img, 0, Color.BLACK, Color.BLACK)
	img.fill_rect(Rect2i(3, 3, 1, 3), Color("d6903f"))
	_save(img, "grabber")


func _switch(file: String, on: bool) -> void:
	var img := _new(18, 9)
	img.fill(Color("5b2a18") if on else Color("141316"))
	_ring(img, 0, Color.BLACK, Color.BLACK)
	_ring(img, 1, Color("d6903f") if on else Color("3b383c"), Color("8a5626") if on else Color("4c484b"))
	var x := 10 if on else 1
	img.fill_rect(Rect2i(x, 1, 7, 7), Color("c3bab2") if on else Color("716c70"))
	img.fill_rect(Rect2i(x + 1, 6, 6, 1), Color("4c484b"))
	_save(img, file)


func _font() -> void:
	var all := {}
	for c: String in GLYPHS:
		var rows: PackedStringArray = GLYPHS[c].split(" ")
		all[c] = [rows, 0]
		var small := rows.duplicate()
		small.remove_at(5)
		small.remove_at(2)
		all[c.to_lower()] = [small, 2]
	for c: String in SIGNS:
		all[c] = [SIGNS[c].split(" "), 0]
	var img := _new(256, 128)
	var lines := PackedStringArray()
	var at := Vector2i(1, 1)
	for c: String in all:
		var rows: PackedStringArray = all[c][0]
		var w := rows[0].length()
		if at.x + w + 1 > 256:
			at = Vector2i(1, at.y + 11)
		for y in rows.size():
			assert(rows[y].length() == w, "Bad glyph " + c)
			for x in w:
				if rows[y][x] == "#":
					img.set_pixel(at.x + x, at.y + y, Color.WHITE)
		lines.append("char id=%d x=%d y=%d width=%d height=%d xoffset=0 yoffset=%d xadvance=%d page=0 chnl=15" % [c.unicode_at(0), at.x, at.y, w, rows.size(), 1 + int(all[c][1]), w + 1])
		at.x += w + 2
	lines.append("char id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance=4 page=0 chnl=15")
	img.save_png(DIR + "grim.png")
	var file := FileAccess.open(DIR + "grim.fnt", FileAccess.WRITE)
	file.store_string("info face=\"Grim\" size=10 bold=0 italic=0 charset=\"\" unicode=1 stretchH=100 smooth=0 aa=0 padding=0,0,0,0 spacing=1,1 outline=0\n")
	file.store_string("common lineHeight=11 base=9 scaleW=256 scaleH=128 pages=1 packed=0 alphaChnl=0 redChnl=4 greenChnl=4 blueChnl=4\n")
	file.store_string("page id=0 file=\"grim.png\"\nchars count=%d\n%s\n" % [lines.size(), "\n".join(lines)])


## What everything falls back to that SoulTheme does not dress itself.
func _theme() -> void:
	var boxes := {
		"Button/styles/normal": ["button_normal", 9], "Button/styles/hover": ["button_hover", 9], "Button/styles/pressed": ["button_pressed", 9],
		"Button/styles/disabled": ["button_disabled", 9], "Button/styles/focus": ["button_hover", 9],
		"Panel/styles/panel": ["window", 27], "PanelContainer/styles/panel": ["window", 27],
		"TooltipPanel/styles/panel": ["card", 9], "HSlider/styles/slider": ["inset", 6],
	}
	var out := PackedStringArray(["[gd_resource type=\"Theme\" format=3]", ""])
	var textures := {}
	for key: String in boxes:
		textures[boxes[key][0]] = true
	for extra: String in ["grabber", "switch_on", "switch_off"]:
		textures[extra] = true
	for t: String in textures:
		out.append("[ext_resource type=\"Texture2D\" path=\"%s%s.png\" id=\"%s\"]" % [DIR, t, t])
	for key: String in boxes:
		var m: float = boxes[key][1]
		out.append("\n[sub_resource type=\"StyleBoxTexture\" id=\"%s\"]\ntexture = ExtResource(\"%s\")" % [key.replace("/", "_"), boxes[key][0]])
		for side: String in ["left", "top", "right", "bottom"]:
			out.append("texture_margin_%s = %.1f" % [side, m])
		if "slider" in key:
			out.append("content_margin_top = 7.0\ncontent_margin_bottom = 7.0")
		out.append("axis_stretch_horizontal = 1\naxis_stretch_vertical = 1")
	for lit: Array in [["fill", "b8662a"], ["fill_lit", "e08a3c"]]:
		var c := Color(lit[1])
		out.append("\n[sub_resource type=\"StyleBoxFlat\" id=\"%s\"]\nbg_color = Color(%f, %f, %f, 1)\nborder_width_left = 3\nborder_width_top = 3\nborder_width_right = 3\nborder_width_bottom = 3\nborder_color = Color(0, 0, 0, 1)\ncontent_margin_top = 7.0\ncontent_margin_bottom = 7.0" % [lit[0], c.r, c.g, c.b])
	out.append("\n[sub_resource type=\"StyleBoxEmpty\" id=\"none\"]\n\n[resource]")
	out.append("Button/colors/font_color = Color(0.89, 0.85, 0.77, 1)\nButton/colors/font_hover_color = Color(1, 0.94, 0.8, 1)\nButton/colors/font_focus_color = Color(1, 0.94, 0.8, 1)\nButton/colors/font_pressed_color = Color(1, 0.7, 0.36, 1)\nButton/colors/font_disabled_color = Color(0.42, 0.4, 0.4, 1)")
	for key: String in boxes:
		out.append("%s = SubResource(\"%s\")" % [key, key.replace("/", "_")])
	out.append("HSlider/styles/grabber_area = SubResource(\"fill\")\nHSlider/styles/grabber_area_highlight = SubResource(\"fill_lit\")")
	for icon: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		out.append("HSlider/icons/%s = ExtResource(\"grabber\")" % icon)
	out.append("CheckButton/icons/checked = ExtResource(\"switch_on\")\nCheckButton/icons/unchecked = ExtResource(\"switch_off\")")
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		out.append("CheckButton/styles/%s = SubResource(\"none\")" % state)
	var file := FileAccess.open("res://src/UI/default_theme.tres", FileAccess.WRITE)
	file.store_string("\n".join(out) + "\n")
