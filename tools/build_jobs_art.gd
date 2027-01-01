extends SceneTree
## Draws the paperdoll layers of every job but the Warrior (tools/build_retro_art.gd):
##   godot --headless --path . -s tools/build_jobs_art.gd
## The side views are the sprites of the "2D Characters" pack at one pixel per art pixel, with the
## held weapon taken out. The front and back views are drawn to match: only the left half with the
## middle column is written down, the rest is its mirror image. K is always black.

const OUT := "res://src/Assets/Characters/%s_RETRO/"
const RETRO := preload("res://tools/build_retro_art.gd")
const CANVAS := 32
const GROUND := 27 # The row below the soles
const BROW := 12   # Above it a helmet hides the head

## at: canvas column of the side view's first column. rows: how many belong to the head and the torso
## (the last two are the feet). cloth: colours that armor replaces, light to dark. shoes: same for boots.
## ramp: light to dark, for the rolled up ball.
const JOBS := {
	"DRUID": {"at": 3, "head": 14, "torso": 7,
		"cloth": {"g": "L", "j": "M", "u": "M", "q": "D"}, "shoes": {"A": "O", "B": "o"},
		"ramp": {"1": "b72a2a", "2": "a02424", "3": "7a1c1c", "4": "6b1818", "L": "6d9900", "M": "5b7f00", "D": "456000", "P": "60402a", "O": "545454", "o": "808080"},
		"col": {"a": "7a1c1c", "b": "a02424", "c": "b72a2a", "d": "442d1e", "e": "6b1818", "f": "e29c71", "g": "6d9900", "h": "dbdbdb", "i": "ffb27f", "j": "5b7f00", "k": "bc805e", "l": "ffffff", "m": "5e4d42", "n": "c42d2d", "o": "ce8e67", "p": "3d322b", "q": "456000", "r": "c68763", "s": "60402a", "t": "a56f52", "u": "557700", "v": "5b412f", "w": "918444", "z": "7c5840", "A": "545454", "B": "808080"},
		"side": [
			"............KKKK.......",
			"..........KKaabbK.KK...",
			"......KK.KaaabbbbKccK.K",
			"......KdKaabbbbbbbbccKdK",
			".......KKKabbbbbbbbbcKK",
			"......KaaabbbbbbbbbbbcK",
			"......KaabbeeeebbbbeecK",
			"..K.K.KabbeKKKKeffeKKcK",
			".KgKgKKaffKhhhKKiiKhKKK",
			"KgjKjKKafkblllKiiiKlKcK",
			".KKKKKKaafblllKiiiKlKK.",
			"KgjKmmKKaablllniionlK..",
			".KKKpKKabbbfiiiiiiifK..",
			"...KpKKaabbbffllfffKbK.",
			"....KKabKKKqqjrrrrggKbK",
			"....KaKbbssqjjjjtjjgK..",
			".....KddbsiqqjjjujjjK..",
			".....KdddiiviqqqiqqqKiK",
			".....KddsffvsiiifisKKK.",
			".....KdsssvsssssssK....",
			".....KdssssssssssKzK...",
			"....KdsKKsszKKKKKKszK..",
			"....KAK..KBK......KBK..",
		],
		"walk_a": ["....KdKKKsszKKKKKKsK...", "...KAK...KBK.....KBK..."],
		"walk_b": ["....KsdKKKszKKKKKsszK..", ".....KAK..KBK......KBK."],
		"down": [
			"........KKK",
			".KK...KKbbc",
			".KcKKKbbbcc",
			"..KdKbbbbcb",
			"...Kabbbbbb",
			"...Kabbbbbb",
			"..Kabbebbeb",
			"..KabKhhKbe",
			"..KabKllKbi",
			"..KaKillKii",
			"..KaKillKii",
			"..KaKillkii",
			"..KabKiiiff",
			"..KabKfiinn",
			"..KabbKffff",
			"...KabKjggj",
			"..KiKaqjjjj",
			"..KfiKqqjjj",
			"..KiKKsiiii",
			"...KKdssfff",
			"....Kdsssss",
			"....KdsKKss",
			"....KAK.KBK",
		],
		"up": [
			"........KKK",
			".KK...KKbbb",
			".KcKKKbbbbc",
			"..KdKbbbbcb",
			"...Kabbbbbb",
			"...Kabbbbbb",
			"..Kabbbbbab",
			"..Kabbbbabb",
			"..Kabbababb",
			"..Kaababbba",
			"..Kaabbbabb",
			"..Kaabbabba",
			"..Kaaababba",
			"..Keaabaaab",
			"..KeaabKgKg",
			"...KeaKjKjK",
			"..KiKaKmmmm",
			"..KfKqKpmmm",
			"..KiKdKpmmp",
			"...KKdsKKKK",
			"....Kdsssvs",
			"....KdsKKdd",
			"....KAK.KdK",
		]},
	"ASSASSIN": {"at": 4, "head": 13, "torso": 6,
		"cloth": {"c": "L", "b": "M", "a": "D"}, "shoes": {"v": "O", "w": "o"},
		"ramp": {"1": "497ca0", "2": "39607c", "3": "2d4d63", "4": "1c2f3d", "G": "5bad80", "H": "4f966f", "L": "497ca0", "M": "39607c", "D": "2d4d63", "P": "543d2f", "O": "7c6453", "o": "bc977e"},
		"col": {"a": "2d4d63", "b": "39607c", "c": "497ca0", "d": "1c2f3d", "e": "192b38", "f": "afafaf", "g": "ffffff", "h": "4f966f", "i": "5bad80", "j": "78e2a8", "l": "b20f00", "n": "b50000", "o": "770000", "p": "543d2f", "q": "33241c", "r": "386b4f", "s": "997f00", "t": "b79500", "u": "705b00", "v": "7c6453", "w": "bc977e"},
		"side": [
			"..........KKKK...........",
			"......KKKKaabcKK.........",
			".....KaaaaabbbccK........",
			"....KaaaaabbbbbccKK......",
			"....KaaaabbbbbbbbccK.....",
			"....KadaabeebbbbbbecK....",
			".....KaabeffeeeeeefeK....",
			".....KaabeggfKhhhKgeK....",
			".....KaaehgggKiiiKghK....",
			"....KddaeigggjiiijgiK....",
			"....KaaaeliiiiiiiiilK....",
			"....KaaaaellinoiiiihK....",
			".....KpppaehhhhhhhhKK....",
			"......KpqppaaarrraaK.....",
			"......KiipqpstbrrbbKiK...",
			".....KiiaappsptbbbKKiiK..",
			".....KhhaabbsusppbKKhhK..",
			"......KKaaabbsspppKKKK...",
			".......KaaaabbbbpK.......",
			"......KvvKKKKKvvvvK......",
			".....KvvwwK...KvvwwK.....",
		],
		"walk_a": [".....KvvKKKKKKKvvvK......", "....KvvwwK.....KvvwwK...."],
		"walk_b": [".......KKvvKvvvKKK.......", "........KvvwKvvwwK......."],
		"down": [
			"........KKK",
			"......KKabc",
			".....Kaabbc",
			"....Kaabbbb",
			"...Kaaabbbb",
			"...Kaabebbb",
			"...KaeKffKe",
			"...KaeKggKi",
			"...KaKggKii",
			"...KaKggKii",
			"...Kaelijii",
			"....Kaelino",
			".....Kaehhh",
			".....KKaaer",
			"...KiKapqab",
			"...KiiKabpb",
			"...KhhKabst",
			"....KKKaabb",
			"......Kaaab",
			"......KvvKK",
			"......KwwK.",
		],
		"up": [
			"........KKK",
			"......KKabb",
			".....Kaabbb",
			"....Kaabbbc",
			"...Kaaabbbb",
			"...Kaabbbab",
			"...Kaabbaab",
			"...Kaababbb",
			"...Kaaabbba",
			"...Kdaabbab",
			"...Kdaababa",
			"....Kdaaaba",
			".....Kddaaa",
			".....KKaabb",
			"...KiKpaabp",
			"...KiiKpapa",
			"...KhhKaapq",
			"....KKKaabb",
			"......Kaaab",
			"......KvvKK",
			"......KvvK.",
		]},
	"BARBARIAN": {"at": 7, "head": 12, "torso": 7,
		"cloth": {"d": "L", "c": "M", "k": "D"}, "shoes": {"y": "O", "C": "o"},
		"ramp": {"1": "ffcbad", "2": "ffb27f", "3": "e29c71", "4": "262626", "L": "ffb27f", "M": "e29c71", "D": "74503a", "B": "161826", "P": "2a2f49", "O": "5b402d", "o": "7c593f"},
		"col": {"a": "383838", "b": "262626", "c": "e29c71", "d": "ffb27f", "e": "ffcbad", "f": "282828", "g": "dbdbdb", "h": "bc805e", "i": "ffffff", "j": "835b41", "k": "74503a", "l": "3f3f3f", "m": "ce8e67", "p": "b50000", "q": "770000", "r": "9e9e9e", "s": "6b6b6b", "t": "808080", "y": "5b402d", "z": "161826", "A": "2a2f49", "B": "353b5b", "C": "7c593f"},
		"side": [
			".KK...............",
			"KaaK..KKKKKKK.....",
			"KbaaKKcdddddeK....",
			"KbbaKcffdddedeK...",
			".KKKcffffdddeefK..",
			"...KcfKKffdddfKK..",
			"..KccKggKKdddKgK..",
			"..KchKiiiKdddKiK..",
			"...KcciiiKdddKijK.",
			"...KkkiiilddmlijK.",
			"...KkkkddddddddjK.",
			"..KKKkkkdpqdddjjK.",
			".KstrKkkkkkkkkkKrK",
			"..KsttKcdddkdkdKK.",
			"..KKKKcddcddkkcdKK",
			"..KKKccddddkddkdK.",
			"..KyKcdddddddcddK.",
			"...KcKzzzzAAAAABK.",
			"....KKzzzAzAAAABK.",
			".....KyyKKKyyyyK..",
			"....KyyCCK.KyyCCK.",
		],
		"walk_a": ["....KyyKKKKKyyyyK.", "...KyyCCK...KyyCCK"],
		"walk_b": [".......KyyKyyyKK..", "......KyyCKyyCCK.."],
		"down": [
			".........KK",
			"........Kab",
			"......KKKbb",
			".....Kcdddd",
			"....Kcddded",
			"....Kcdddde",
			"...KcfKKfdd",
			"...KcKggKdd",
			"...KcKiiKdd",
			"...KkKiiKdd",
			"...KkkkKkdm",
			"....Kkkkkpq",
			"..KsKkkkkkk",
			".KsttKckkkk",
			".KtrKcdddkd",
			".KcdKcdddkd",
			".KcdKccddkd",
			"..KyKzzzzAA",
			"...KKzAAAAB",
			".....KyyyKK",
			".....KCCCK.",
		],
		"up": [
			".........KK",
			"........Kab",
			"......KKKba",
			".....Kcddba",
			"....Kcddcba",
			"....Kcdddba",
			"...Kccdddcb",
			"...Kccddddc",
			"...Kcccdddd",
			"...Kccccddd",
			"...Kkccccdd",
			"....Kkkcccc",
			"..KsKkkkccc",
			".KsttKcddkd",
			".KtrKcdddkd",
			".KcdKcdcdkd",
			".KcdKccddkd",
			"..KyKzzzzzA",
			"...KKzzzAAA",
			".....KyyyKK",
			".....KyyyK.",
		]},
	"NECROMANCER": {"at": 6, "head": 11, "torso": 7,
		"cloth": {"A": "L", "w": "M", "j": "D"}, "shoes": {"C": "O", "D": "o"},
		"ramp": {"1": "ffb27f", "2": "545454", "3": "3d3d3d", "4": "2d1d1d", "L": "563838", "M": "442c2c", "D": "2d1d1d", "B": "493324", "P": "442c2c", "O": "5b402d", "o": "7f593f"},
		"col": {"a": "545454", "b": "ffb27f", "c": "ffcbad", "d": "727272", "e": "353535", "f": "e29c71", "g": "dbdbdb", "h": "bc805e", "i": "ffffff", "j": "2d1d1d", "k": "3d3d3d", "l": "6b6b6b", "m": "0a0606", "n": "b5b5b5", "o": "ce8e67", "p": "211515", "q": "4c4c4c", "r": "770000", "u": "b50000", "w": "442c2c", "A": "563838", "B": "493324", "C": "5b402d", "D": "7f593f"},
		"side": [
			".......KKKKKKKK.........",
			".....KKaaabbacdK........",
			"....KaaaeebbbbcdK.......",
			"....KaeeeeebfffcdK......",
			"...KaeaeKKeebbbeKK......",
			"..KaeffKggKKbbbKgK......",
			"..KaefhKiiiKbbbKiK......",
			"..KjjkffiiiKbbbKilK.....",
			".KjmkkaaiiinbbonifK.....",
			".KmpkkkaafqqrrqqfK......",
			".KpppkkkkaaaurqalK......",
			"..KKpjkkkkaaaaaalK......",
			"..KbjjjjkkkaaaalKjK.....",
			"..KffjjwwkwaaaalKjfK....",
			"..KKKKjjwwwwaaaAKjjK....",
			".....KBjwwwwwwwwCKK.....",
			"....KjjBBBCBCCCCAK......",
			"....KjjwwwwwwwwwAK......",
			".....KKCCKKKCCCCK.......",
			".....KDDCCK.KCCDDK......",
		],
		"walk_a": [".....KCCKKKKKCCCCK......", "....KDDCCK...KCCDDK....."],
		"walk_b": ["......KKCCKCCCKK........", ".......KDCCKCCDDK......."],
		"down": [
			".......KKKK",
			".....KKabbb",
			"....Kaabbbc",
			"....Kaebbbb",
			"...Kaeeebbb",
			"...KaKggKeb",
			"...KaKiiKbb",
			"..KjkKiiKbb",
			"..KjkKiinbb",
			"..Kmkkaafqq",
			"..Kpkkkaqru",
			"..KKkkkaaaa",
			"..KjKkkaaaa",
			"..KjjKkkaaa",
			"..KjjKwkkaa",
			"..KbfKjwwka",
			"...KKjjBBBC",
			"....Kjjwwww",
			"....KKCCKKK",
			".....KDDK..",
		],
		"up": [
			".......KKKK",
			".....KKabbb",
			"....Kaabbbb",
			"....Kaabbbb",
			"...Kaaeabbb",
			"...Kaeeaabb",
			"...Kaeaeaab",
			"..Kjkeaeeae",
			"..Kjjkeekke",
			"..Kmjjjkkkk",
			"..Kpmjjjjjj",
			"..KKpjjjwjj",
			"..KjKjjwwjw",
			"..KjjKjwwww",
			"..KjjKjwwww",
			"..KbfKjwwww",
			"...KKjjBBBB",
			"....Kjjwwww",
			"....KKCCKKK",
			".....KDDK..",
		]},
	"SORCERESS": {"at": 5, "head": 13, "torso": 7,
		"cloth": {"G": "L", "F": "M", "C": "D", "L": "D"}, "shoes": {"I": "O", "M": "o"},
		"ramp": {"1": "6f4782", "2": "553663", "3": "3a2544", "4": "2d1d35", "L": "6d6191", "M": "5d527c", "D": "4f466b", "P": "332e44", "O": "7c5840", "o": "91674b"},
		"col": {"a": "2d1d35", "b": "878787", "c": "636363", "d": "d3d3d3", "e": "553663", "f": "b5b5b5", "g": "6f4782", "h": "3a2544", "i": "1c1221", "j": "482e54", "o": "e29c71", "q": "dbdbdb", "r": "ffb27f", "s": "bc805e", "t": "ffffff", "v": "8958a0", "w": "ce8e67", "x": "770000", "y": "b50000", "z": "221f2d", "A": "332e44", "B": "c68763", "C": "4f466b", "D": "ad9000", "E": "a56f52", "F": "5d527c", "G": "6d6191", "H": "5b412f", "I": "7c5840", "J": "b59600", "L": "4a4263", "M": "91674b"},
		"side": [
			"...KKKK..K.KK.K......",
			"..KaaaaKKbKccKdKK....",
			".KaaaaaKebffffdggKK..",
			".KaahhijeebffdeeeggK.",
			"KaahhijjjeeeeeeeeeegK",
			"KahhhijjjaaaaeeeeaaK.",
			"KahhihojjKKKKaooaKKK.",
			"KahKhhooKqqqKKrrKqK..",
			"KaKKhhosjtttKrrrKtK..",
			".K..KhaojtttKrrrKteK.",
			"...KhhhajtttvrrwvteK.",
			"....KKhhjorrxxrrroeK.",
			"......KKjjooyxoooKeK.",
			".....KzzAjAABBBBACK..",
			".....KzAjAAAADEDFCGK.",
			"....KzAAAAAAFFCFFCK..",
			"....KzAAAACCCCFCCFrK.",
			"....KAAAAFFFFFFGGKoK.",
			"...KzAAKHHIHIIJJIKK..",
			"...KzAKLLLFLFFFGGGK..",
			"....KK.KIIKKKKKIIK...",
			"......KIIMMK.KIIMMK..",
		],
		"walk_a": ["....KKKIIKKKKKKIIK...", ".....KIIMMK...KIIMMK."],
		"walk_b": ["....KK.KKIIKIIKKK....", "........KIIMKIIMMK..."],
		"down": [
			"........K.K",
			"......KKcKd",
			".....Kebfff",
			"....Kegebff",
			"...Kegeeeee",
			"...Kgeeaeee",
			"..KaeeKKKae",
			"..KaeKqqKao",
			"..KajKttKrr",
			"..KajottKrr",
			"..Kajottwrr",
			"..KahKorrrr",
			"...KhjKorxy",
			"...KKzzAoBB",
			"...KzAAAADE",
			"...KzAAAFCC",
			"..KzAAAFFFC",
			"..KzAKrCCFF",
			"..KzAKoKHIJ",
			"..KzAAKLFFG",
			"...KKKKIIKK",
			".....KMMIK.",
		],
		"up": [
			"........KKK",
			"......KKcfd",
			".....Keebfe",
			"....Kegeeae",
			"...Kegeeaee",
			"...Kgeeaeea",
			"..Kaeeaeeaa",
			"..Kaeaeeaeh",
			"..Kaaeeaahh",
			"..Kahaeahhh",
			"..Kahhaahha",
			"..Kahhhahai",
			"...Khhhihhi",
			"...KKhhihii",
			"...KzAKhhih",
			"...KzAAKhhi",
			"..KzAAAAKhh",
			"..KzAAAAAKK",
			"..KzAAAAAAA",
			"..KzzAAAzAA",
			"...KKKKIIKK",
			".....KIIIK.",
		]},
}

func _init() -> void:
	for job: String in JOBS:
		_build(job)
	quit()


func _build(job: String) -> void:
	var spec: Dictionary = JOBS[job]
	var dir := OUT % job
	DirAccess.make_dir_recursive_absolute(dir)
	var all: Image
	for view: String in ["side", "down", "up"]:
		var tag := "" if view == "side" else "_" + view
		var rows: Array = spec[view]
		if view != "side":
			rows = rows.map(func(half: String) -> String: return half + half.left(-1).reverse())
		var left: int = spec["at"] if view == "side" else 6
		var top := GROUND - rows.size()
		var h: int = spec["head"]
		var t: int = spec["torso"]
		assert(h + t + 2 == rows.size(), job + " " + view)
		var head := _paint(rows.slice(0, h), Vector2i(left, top), spec["col"])
		_save(head, dir + "head_hair%s.png" % tag)
		_save(_paint(rows.slice(h, h + t), Vector2i(left, top + h), spec["col"]), dir + "body%s.png" % tag)

		var feet := {"stand": rows.slice(h + t)}
		if view == "side":
			feet["walk_a"] = spec["walk_a"]
			feet["walk_b"] = spec["walk_b"]
		else:
			feet["walk_a"] = _lift_right(feet["stand"])
			feet["walk_b"] = feet["walk_a"].map(func(row: String) -> String: return row.reverse())
		for frame: String in feet:
			_save(_paint(feet[frame], Vector2i(left, GROUND - 2), spec["col"]), dir + "feet_%s%s.png" % [frame, tag])
			for tier: String in RETRO.BOOT_TIERS:
				var colors: Dictionary = spec["col"].duplicate()
				for ch: String in spec["shoes"]:
					colors[ch] = RETRO.BOOT_TIERS[tier][spec["shoes"][ch]]
				_save(_paint(feet[frame], Vector2i(left, GROUND - 2), colors), dir + "boots_%s_%s%s.png" % [tier, frame, tag])

		for tier: String in RETRO.ARMOR_TIERS:
			var colors := {}
			for ch: String in spec["cloth"]:
				colors[ch] = RETRO.ARMOR_TIERS[tier][spec["cloth"][ch]]
			var armor := _paint(rows.slice(h, h + t), Vector2i(left, top + h), colors)
			if tier == "scale":
				for y in CANVAS:
					for x in CANVAS:
						if armor.get_pixel(x, y).a > 0.0 and (x + y) % 2 == 0:
							armor.set_pixel(x, y, armor.get_pixel(x, y).darkened(0.22))
			_save(armor, dir + "armor_%s%s.png" % [tier, tag])

		# Under an open helmet his own face and hair show below the brim
		var warrior := "res://src/Assets/Characters/WARRIOR_RETRO/"
		for tier: String in ["barbute", "horned", "greathelm"]:
			var helm := Image.load_from_file(warrior + "helm_%s%s.png" % [tier, tag])
			if tier != "greathelm" and view != "up":
				var shell := RETRO._helm_shell(tag, tier)
				helm = Image.create(CANVAS, CANVAS, false, Image.FORMAT_RGBA8)
				helm.blit_rect(head, Rect2i(0, BROW, CANVAS, CANVAS - BROW), Vector2i(0, BROW))
				helm.blend_rect(shell, Rect2i(0, 0, CANVAS, CANVAS), Vector2i.ZERO)
			_save(helm, dir + "helm_%s%s.png" % [tier, tag])
		if view == "side":
			all = _paint(rows, Vector2i(left, top), spec["col"])

	_save(all, dir + "silhouette.png")
	_save(RETRO._roll(spec["ramp"], true), dir + "roll_head_hair.png")
	_save(RETRO._roll(spec["ramp"], false), dir + "roll_body.png")
	for tier: String in RETRO.ARMOR_TIERS:
		_save(RETRO._roll(_with(spec["ramp"], RETRO.ARMOR_TIERS[tier]), false), dir + "roll_armor_%s.png" % tier)


func _with(base: Dictionary, over: Dictionary) -> Dictionary:
	var both := base.duplicate()
	both.merge(over, true)
	return both


## Seen from the front, a step is one side's foot off the ground.
func _lift_right(stand: Array) -> Array:
	var upper: String = stand[0]
	var lower: String = stand[1]
	var mid := upper.length() / 2
	for x in range(mid + 1, upper.length()):
		if upper[x] != ".":
			upper[x] = "K"
		lower[x] = "."
	return [upper, lower]


func _paint(rows: Array, at: Vector2i, colors: Dictionary) -> Image:
	var img := Image.create(CANVAS, CANVAS, false, Image.FORMAT_RGBA8)
	var keeps_outline := colors.size() > 8
	for y in rows.size():
		for x in (rows[y] as String).length():
			var ch: String = rows[y][x]
			if ch == "K" and keeps_outline:
				img.set_pixelv(at + Vector2i(x, y), Color.BLACK)
			elif colors.has(ch):
				img.set_pixelv(at + Vector2i(x, y), Color.html(colors[ch]))
			elif ch != "." and keeps_outline:
				push_error("No colour for " + ch)
	return img


func _save(img: Image, path: String) -> void:
	var err := img.save_png(path)
	assert(err == OK, "Could not write " + path)
