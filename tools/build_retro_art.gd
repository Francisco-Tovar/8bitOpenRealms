extends SceneTree
## Regenerates the chunky retro art:
##   godot --headless --path . -s tools/build_retro_art.gd
## 1. Warrior paperdoll layers (32x32, 1 art pixel = 1 world pixel), drawn from the grids below,
##    modelled on the original WARRIOR sprite.
## 2. Crates, barrels and urns.
## 3. Item icons, copied from the 16x16 "rpgitems_retropack" in the local asset library.

const PACK := "D:/GameAssets/rpgitems_retropack/Assets/"
const AVATAR_DIR := "res://src/Assets/Characters/WARRIOR_RETRO/"
const ICON_DIR := "res://src/Assets/INVENTORY ICONS/"
const ICON_SCALE := 3
const CANVAS := 32

const COL := {
	"K": "000000",
	"1": "e2bd00", "2": "ceac00", "3": "b59600", "4": "917900", # hair
	"F": "e29c71", "G": "ffb27f", "H": "c68663", "q": "ce8e67", "p": "544600", # skin
	"W": "ffffff", "E": "dbdbdb", "R": "b50000", "r": "770000",
	# recolourable tunic (L light, M mid, D dark), belt, legs, boots
	"L": "919191", "M": "808080", "D": "636363",
	"B": "5b412f", "b": "c9a23a", "P": "494949", "O": "7c5840", "o": "9a7250",
	# metals and wood for weapons / shields
	"h": "dbdbdb", "v": "afafaf", "g": "878787", "w": "727272", "x": "57b9a6", "X": "d2fff2",
	"t": "351818", "u": "7a2c2c", "n": "542100", "y": "c9a23a",
}

# Original head: 17 x 14, placed at (8, 5). Hair is the 1-4 ramp, so helmets are recolours of it.
const HEAD := [
	"......KKK.K......",
	"...KKK111K1K.KK..",
	"..K222222111K11K.",
	".K32222221211111K",
	"K333244222121KK1K",
	".K334444222224KK.",
	"K3334KK44FFF4KK..",
	"33KFKEEK4GHGKEK..",
	"K33KKWWWKHGGKWK..",
	"K33KGWWWKHGGKWHK.",
	".K3KGWWWpGGqpWFK.",
	".K3KGGHHrrGGGGFK.",
	"..K3FFGGRrGGGGFK.",
	"...KKFFFF21FFK...",
]
const HEAD_AT := Vector2i(8, 5)

# Torso and legs, placed at (9, 19).
const TORSO := [
	"...KDMLLLMDK....",
	"..KDDMLLLMMDKK..",
	"..KGKMMLLMMKGGK.",
	"..KKKDMMMMDKKK..",
	"....KBBBbBBK....",
	"....KPPPKPPPK...",
]
const FEET := {
	"stand": ["....KOoK.KOoK...", "....KKKK.KKKKK.."],
	"walk_a": ["...KOoK...KOoK..", "...KKKK...KKKKK."],
	"walk_b": [".....KOoKOoK....", ".....KKKKKKKK..."],
}

# The same hero seen from the front ("_down") and from behind ("_up").
const HEAD_DOWN := [
	".....KKK.KKK.....",
	"...KK111K111KK...",
	"..K22211111112K..",
	".K3222111111222K.",
	".K3222211112223K.",
	"K333224212242233K",
	"K334K4422244K433K",
	"K33KEEK444KEEK33K",
	"K33KWWK4G4KWWK33K",
	"K3KGWWKGGGKWWGK3K",
	"K3KGWWpGGGpWWGK3K",
	".KKGGGGHHHGGGGKK.",
	"..KFGGGRrRGGGFK..",
	"...KKFFFFFFFKK...",
]
const HEAD_UP := [
	".....KKK.KKK.....",
	"...KK111K111KK...",
	"..K22111111122K..",
	".K3222111111222K.",
	".K3222211112223K.",
	"K332222111222233K",
	"K332222212222233K",
	"K333222222222333K",
	"K333322222223333K",
	"K334332222233433K",
	"K334433222334433K",
	".K3444333334443K.",
	"..K44344344344K..",
	"...KKKFFFFFKKK...",
]
const TORSO_DOWN := [
	"...KDMLLLMDK....",
	"..KDDMLLLMDDK...",
	".KGKDMLLLMDKGK..",
	".KGKDMMMMMDKGK..",
	"..K.KBBbBBK.K...",
	"....KPPKPPK.....",
]
const TORSO_UP := [
	"...KDDMMMDDK....",
	"..KDDMLLLMDDK...",
	".KGKDMLLLMDKGK..",
	".KGKDMMMMMDKGK..",
	"..K.KBBBBBK.K...",
	"....KPPKPPK.....",
]
const FEET_FRONT := {
	"stand": ["....KOoKOoK.....", "....KKKKKKK....."],
	"walk_a": ["....KOoKKKK.....", "....KKKK........"],
	"walk_b": ["....KKKKOoK.....", ".......KKKK....."],
}
const HELM_DOWN := [
	"....KKKKKKKKK....",
	"...K211111112K...",
	"..K22111111122K..",
	".K3222111111222K.",
	".K3222211112223K.",
	"K332222211222233K",
	"K444444444444444K",
	"K33KKKKK2KKKKK33K",
	"K33K....2....K33K",
	"K3K.....2.....K3K",
	"K3K...........K3K",
	".KK...........KK.",
]
const HELM_UP := [
	"....KKKKKKKKK....",
	"...K211111112K...",
	"..K22111111122K..",
	".K3222111111222K.",
	".K3222211112223K.",
	"K332222211222233K",
	"K332222222222233K",
	"K333222222222333K",
	"K333222222222333K",
	"K444444444444444K",
	"K334333333333433K",
	".K3433333333343K.",
	"..K44444444444K..",
	"...KKKKKKKKKKK...",
]

const BODY_AT := Vector2i(9, 19)
const FEET_AT := Vector2i(9, 25)

const ARMOR_TIERS := {
	"leather": {"L": "a8713f", "M": "8a5a30", "D": "5e3b1f"},
	"scale": {"L": "a9c4c4", "M": "6f9296", "D": "44626a"},
	"plate": {"L": "f4f6fa", "M": "c3cad6", "D": "808aa0"},
}
const BOOT_TIERS := {
	"leather": {"O": "6b4424", "o": "8f5f33"},
	"greaves": {"O": "8a93a3", "o": "d5dbe5"},
	"winged": {"O": "c29320", "o": "f7d25a"},
}
const HELM_RAMPS := {
	"barbute": {"1": "e0a35c", "2": "c4853f", "3": "9c6329", "4": "6e431b"},
	"horned": {"1": "8d94a3", "2": "6d7383", "3": "525764", "4": "3a3e48"},
	"greathelm": {"1": "e6eaf0", "2": "c3cad6", "3": "969fb0", "4": "6c7488"},
}

# Open-faced helm over the 17 x 14 head: dome, brim, nose and cheek guards.
const HELM_OPEN := [
	".....KKKKKK......",
	"...KK111111KK....",
	"..K2221111111K...",
	".K322222111111K..",
	"K33222222221111K.",
	"K3332222222222K..",
	"K44444444444444K.",
	"K33KKKKKKK2KKKKK.",
	"K33K......2......",
	"K33K......2......",
	"K333K............",
	".K33K............",
	"..K3K............",
	"...KK............",
]

const SHIELDS := {
	"buckler": [
		"..KKKK..",
		".KvvvvK.",
		"KvOOOOvK",
		"KvOhhOvK",
		"KvOhgOvK",
		"KvOOOOvK",
		".KggggK.",
		"..KKKK..",
	],
	"kite": [
		".KKKKKKK.",
		"KvvvgggwK",
		"KvvugugwK",
		"KvvvuuwwK",
		"KvvvuuwwK",
		"KvvugugwK",
		"KgvvgggwK",
		".KggggwK.",
		"..KggwK..",
		"...KwK...",
		"....K....",
	],
	"tower": [
		".KKKKKKKK.",
		"KyyyyyyyyK",
		"KyvvvggwyK",
		"KyvvuugwyK",
		"KyvvuugwyK",
		"KyuuuuuuyK",
		"KyuuuuuuyK",
		"KyvvuugwyK",
		"KyvvuugwyK",
		"KyvvuugwyK",
		"KyvvvggwyK",
		"KyyyyyyyyK",
		".KKKKKKKK.",
	],
}

# Weapons point right; the grip pixel is recorded in WarriorAvatar.WEAPON_GRIP.
const WEAPONS := {
	"dagger": [
		"..K......",
		".KyKKKKK.",
		"KnnyhhhhK",
		".KyKvvvK.",
		"..K.KKK..",
	],
	"sword": [
		"..KK.........",
		".KyKKKKKKKKK.",
		"KnnyhhhhhhhhK",
		"KnnyvvvvvvvK.",
		".KyKvvvvvvK..",
		"..KKKKKKKK...",
	],
	"greatsword": [
		"...KK.............",
		"..KyyKKKKKKKKKKK..",
		"KKKyyhhhhhhhhhhhK.",
		"KnnyyhhhhhhhhhhhhK",
		"KnnyyvvvvvvvvvvvK.",
		"KKKyyvvvvvvvvvvK..",
		"..KyyKKKKKKKKKK...",
		"...KK.............",
	],
	"axe": [
		"........KKK..",
		".......KhhvK.",
		"......KhhhvvK",
		"KKKKKKKhhvvvK",
		"KnnnnnnnnvvvK",
		"KKKKKKKKgvvvK",
		".......KggvK.",
		"........KKK..",
	],
	"greataxe": [
		"........KKKKK..",
		".......KhhhhvK.",
		"......KhhhhvvK.",
		".......KhhvvK..",
		"KKKKKKKKgvvKKK.",
		"KnnnnnnnnnnnvvK",
		"KKKKKKKKgvvKKK.",
		".......KggvvK..",
		"......KggggwwK.",
		".......KggggwK.",
		"........KKKKK..",
	],
	"hammer": [
		"............KKKKKKKK..",
		"...........KhhhhhhvvK.",
		"...........KhhhvvvvgK.",
		"...........KyyyyyyyyK.",
		"............KhhvvvgK..",
		"KKKKKKKKKKKKKhhvvvgK..",
		"KuunnnnnnnnnnvvvvggK..",
		"KKKKKKKKKKKKKhvvvggK..",
		"............KvvvgggK..",
		"...........KyyyyyyyyK.",
		"...........KvvvvgggwK.",
		"...........KvggggwwwK.",
		"............KKKKKKKK..",
	],
}

# Bow and staff are held by the middle and point the same way; the arrow is what the bow looses.
const RANGED := {
	"bow": [
		"KKK....",
		"KnnKK..",
		".gKnnK.",
		".g.KnK.",
		".g..KnK",
		".g..KuK",
		".g..KnK",
		".g.KnK.",
		".gKnnK.",
		"KnnKK..",
		"KKK....",
	],
	"staff": [
		"............KKK..",
		"...........KxxxK.",
		"KKKKKKKKKKKyxXxxK",
		"KnnnnnnnnnnyXXxxK",
		"KKKKKKKKKKKyxxxxK",
		"...........KxxxK.",
		"............KKK..",
	],
	"arrow": [
		"KgK.....KK..",
		"KKnnnnnnnhhK",
		"KgK.....KK..",
	],
}

# The merchant, left half; the last column is the middle and is not doubled.
const MERCHANT_COL := {
	"K": "000000", "r": "56515e", "h": "3b3743", "H": "2a2731", "d": "1c1a21", "S": "0e0c11", "s": "3d2c27",
	"c": "4d2626", "C": "341a1c", "y": "7d6229", "w": "75644f",
	"a": "4b3a29", "b": "382b1f", "B": "261d15", "g": "3c4534", "G": "2a3126",
}
const MERCHANT := [
	"........KKKK",
	"......KKrrhh",
	".....KrrhhhH",
	".KKKKKrhhhHH",
	"KgggKrhhhHHH",
	"KgGGKrhhHHdd",
	"KGGGKrhHdSSS",
	".KKKKrhdSSSS",
	".KaaKrhdSSSS",
	".KabKhHdSSSS",
	".KabKhHdSSSS",
	".KabKhHdSsss",
	".KabKhHHdsSs",
	".KabKhHHcccc",
	".KabKHHcccCc",
	".KbbKHHCcccC",
	".KbBKhHdCCCC",
	".KKKhhHHdCCd",
	"..KrhHHHHddd",
	".KrhHKHHHHdd",
	".KwwKKyyyyyy",
	".KwwKHHHHHyK",
	"..KKKHHHdHdd",
	"...KhHHHdHdd",
	"...KhHHdHHdd",
	"..KKHKHHdKHd",
	"..K.KK.KKKKK",
]

const WOOD := {"K": "1c0f0a", "a": "d99a52", "b": "b87a3c", "c": "8f5a2c", "d": "643a1c", "e": "44260f",
	"i": "4a5266", "j": "7e889c", "k": "c3cad6", "u": "d9814f", "v": "b8593a", "w": "84382a", "x": "5a2420"}
const PROPS := {
	"crate": [
		"KKKKKKKKKKKKKKKKKK",
		"KjaaaaKaaaaKaaaajK",
		"KabbbbKbbbbKbbbbaK",
		"KabbbbKbbbbKbbbbaK",
		"KccccccccccccccccK",
		"KKKKKKKKKKKKKKKKKK",
		"KkjbbbbbbbbbbbbjkK",
		"KjibbbbbbbbbbbbijK",
		"KbbKKKKKKKKKKKKbbK",
		"KbbKcdKccdKcabKbbK",
		"KbbKcdKccdKabcKbbK",
		"KbbKcdKccdabcdKbbK",
		"KbbKcdKcdabcKdKbbK",
		"KbbKcdKdabcdKdKbbK",
		"KbbKcdKabcdKcdKbbK",
		"KbbKcdabcdKccdKbbK",
		"KbbKKKKKKKKKKKKbbK",
		"KjiccccccccccccijK",
		"KkjccccccccccccjkK",
		"KKKKKKKKKKKKKKKKKK",
	],
	"crate_braced": [
		"KKKKKKKKKKKKKKKKKK",
		"KaaaaaKaaaaKaaaaaK",
		"KbbbbbKbbbbKbbbbbK",
		"KijjjjjjjjjjjjjjiK",
		"KccccccccccccccccK",
		"KKKKKKKKKKKKKKKKKK",
		"KbbbbbKbbbbKbbbbbK",
		"KbcccdKcccdKcccddK",
		"KjjjjjjjjjjjjjjjjK",
		"KikiiiiikkiiiiikiK",
		"KKKKKKKKKKKKKKKKKK",
		"KbcccdKcccdKcccddK",
		"KbcccdKcccdKcccddK",
		"KbcccdKcccdKcccddK",
		"KjjjjjjjjjjjjjjjjK",
		"KikiiiiikkiiiiikiK",
		"KKKKKKKKKKKKKKKKKK",
		"KccddeKcddeKcddeeK",
		"KcdddeKdddeKdddeeK",
		"KKKKKKKKKKKKKKKKKK",
	],
	"barrel": [
		"....KKKKKKKK....",
		"..KKaabaabaaKK..",
		".KabbdbbdbbdbbK.",
		".KcbbdbbdbbdbcK.",
		".KKccccccccccKK.",
		".KjKKKKKKKKKKiK.",
		".KkkjjjjjjjiiiK.",
		"KabKbbbKccKddeeK",
		"KabKbbbKccKddeeK",
		"KabKbbbKccKddeeK",
		"KabKbbbKccKddeeK",
		"KjkkjjjjjjjiiiiK",
		"KKKKKKKKKKKKKKKK",
		"KabKbbbKccKddeeK",
		"KabKbbbKccKddeeK",
		"KabKbbbKccKddeeK",
		".KkkjjjjjjjiiiK.",
		".KKKKKKKKKKKKKK.",
		".KbKbbKccKddeeK.",
		"..KKcccKcddeKK..",
		"....KKKKKKKK....",
	],
	"barrel_iron": [
		"....KKKKKKKK....",
		"..KKiiiiiiiiKK..",
		".KijKKKKKKKKjiK.",
		".KjKddeddeddKjK.",
		".KkjKKKKKKKKjiK.",
		".KjkkjjjjjjiiiK.",
		".KKKKKKKKKKKKKK.",
		"KbcKcccKcdKdeeeK",
		"KkkjkjjjjjjjiiiK",
		"KjjjjjjjjjiiiiiK",
		"KKKKKKKKKKKKKKKK",
		"KbcKcccKcdKdeeeK",
		"KbcKcccKcdKdeeeK",
		"KkkjkjjjjjjjiiiK",
		"KjjjjjjjjjiiiiiK",
		"KKKKKKKKKKKKKKKK",
		".KcKccKcdKdeeeK.",
		".KkkjjjjjjjiiiK.",
		"..KKjjjjjiiiKK..",
		"....KKKKKKKK....",
	],
	"urn": [
		"...KKKKKKKK...",
		"..KuuuvvvvwK..",
		"..KuKKKKKKwK..",
		"...KvvvwwxK...",
		"....KuvwxK....",
		"..KKuuvvwxKK..",
		".KuuuvvvvwwxK.",
		"KuuuvvvvvwwwxK",
		"KyyyyyyyyyyyxK",
		"KuKuKuKvKwKxxK",
		"KyyyyyyyyyyyxK",
		"KuuuvvvvvwwwxK",
		"KuuuvvvvvwwxxK",
		".KuuvvvvwwwxK.",
		".KvuvvvvwwxxK.",
		"..KvvvvwwxxK..",
		"...KvvwwxxK...",
		"...KKKKKKKK...",
	],
	"chip_plank": ["KKKKKK", "KaaabK", "KKKKKK"],
	"chip_shard": [".a.", "aab", ".b."],
}

const ORB := [".K.", "KWK", ".K."]

# File number N in the project's icon folder -> tile number in the pack.
const ICONS := {
	"SWORDS/SWORD": ["Weapons", [3, 5, 6, 4, 11, 9, 2, 60, 61, 10]],
	"AXES/AXE": ["Weapons", [28, 31, 32, 33, 34, 52, 29, 36, 35, 73]],
	"HAMMERS/HAMMER": ["Weapons", [25, 26, 46, 47, 48, 30, 49, 50, 37, 45]],
	"DAGGERS/DAGGER": ["Weapons", [76, 75, 2, 1, 5, 6, 11, 8, 10, 74]],
	"BOWS/BOW": ["Weapons", [64, 65, 66, 67, 68, 69, 70, 64, 68, 70]],
	"MAGIC STAFFS/MAGIC STAFF": ["Weapons", [12, 14, 15, 16, 17, 18, 20, 23, 62, 63]],
	"SHIELDS/SHIELD": ["Shields", [1, 3, 15, 17, 21, 12, 19, 23, 24, 27]],
	"HELMETS/HELMET": ["Armor", [26, 31, 38, 32, 24, 23, 37, 30, 109, 110]],
	"ARMORS/ARMOR": ["Armor", [12, 5, 10, 17, 19, 11, 18, 16, 9, 8]],
	"FOOTWEARS/FOOTWEAR": ["Armor", [54, 46, 52, 53, 51, 55, 56, 50, 49, 45]],
	"RINGS/RING": ["Accessory", [6, 1, 9, 3, 8, 2, 4, 7, 5, 10]],
	"POTIONS/POTION": ["Potions", [2, 3, 21, 5, 8, 18, 19, 26, 42, 43]],
	"SCROLLS/SCROLL": ["Misc", [61, 62, 53, 54, 55, 56, 63, 64, 45, 47]],
	"STONES/STONE": ["Misc", [29, 27, 33, 34, 41, 26, 40, 25, 24, 30]],
	"MAGIC BOOKS/MAGIC BOOK": ["Misc", [49, 50, 51, 52, 57, 58, 59, 60, 51, 49]],
}
# Consumables point at these 16x16 Kenney files; swapping the pixels keeps old saves valid.
const KENNEY := "res://src/Assets/kenney_tiny-dungeon/Tiles/"
const CONSUMABLES := {"tile_0115": 2, "tile_0127": 42, "tile_0116": 21, "tile_0128": 45}


func _init() -> void:
	_build_avatar()
	_build_props()
	_build_icons()
	_build_merchant()
	quit()


static func _canvas() -> Image:
	return Image.create(CANVAS, CANVAS, false, Image.FORMAT_RGBA8)


static func _paint(img: Image, grid: Array, at: Vector2i, swap: Dictionary = {}, only: String = "") -> Image:
	for y in grid.size():
		var row: String = grid[y]
		for x in row.length():
			var ch := row[x]
			if ch == "." or (only != "" and not only.contains(ch)):
				continue
			img.set_pixelv(at + Vector2i(x, y), Color.html(swap[ch] if swap.has(ch) else COL[ch]))
	return img


func _sized(grid: Array, swap: Dictionary = {}) -> Image:
	var img := Image.create(str(grid[0]).length(), grid.size(), false, Image.FORMAT_RGBA8)
	return _paint(img, grid, Vector2i.ZERO, swap)


func _save(img: Image, path: String) -> void:
	var err := img.save_png(path)
	assert(err == OK, "Could not write " + path)


func _build_avatar() -> void:
	DirAccess.make_dir_recursive_absolute(AVATAR_DIR)
	for view: Array in [["", HEAD, TORSO, FEET], ["_down", HEAD_DOWN, TORSO_DOWN, FEET_FRONT], ["_up", HEAD_UP, TORSO_UP, FEET_FRONT]]:
		var tag: String = view[0]
		_save(_paint(_canvas(), view[1], HEAD_AT), AVATAR_DIR + "head_hair%s.png" % tag)
		_save(_paint(_canvas(), view[2], BODY_AT), AVATAR_DIR + "body%s.png" % tag)
		for frame: String in view[3]:
			_save(_paint(_canvas(), view[3][frame], FEET_AT), AVATAR_DIR + "feet_%s%s.png" % [frame, tag])
			for tier: String in BOOT_TIERS:
				_save(_paint(_canvas(), view[3][frame], FEET_AT, BOOT_TIERS[tier]), AVATAR_DIR + "boots_%s_%s%s.png" % [tier, frame, tag])
		for tier: String in ARMOR_TIERS:
			_save(_armor(view[2], tier, tag), AVATAR_DIR + "armor_%s%s.png" % [tier, tag])
		for tier: String in HELM_RAMPS:
			var helm := _greathelm(view[1], tag) if tier == "greathelm" else _open_helm(tag, HELM_RAMPS[tier])
			if tier == "horned":
				_horns(helm)
			_save(helm, AVATAR_DIR + "helm_%s%s.png" % [tier, tag])

	for tier: String in HELM_RAMPS:
		var ramp: Dictionary = HELM_RAMPS[tier].duplicate()
		if tier == "greathelm":
			ramp.merge({"G": "000000", "H": ramp["3"]})
		_save(_roll(ramp, true), AVATAR_DIR + "roll_helm_%s.png" % tier)
	_save(_roll({}, true), AVATAR_DIR + "roll_head_hair.png")
	for tier: String in ARMOR_TIERS:
		_save(_roll(ARMOR_TIERS[tier], false), AVATAR_DIR + "roll_armor_%s.png" % tier)
	_save(_roll({}, false), AVATAR_DIR + "roll_body.png")

	for kind: String in SHIELDS:
		_save(_sized(SHIELDS[kind]), AVATAR_DIR + "shield_%s.png" % kind)
	for kind: String in RANGED:
		_save(_sized(RANGED[kind]), AVATAR_DIR + "weapon_%s.png" % kind)
	for kind: String in WEAPONS:
		_save(_sized(WEAPONS[kind]), AVATAR_DIR + "weapon_%s.png" % kind)
	_save(_sized(ORB), AVATAR_DIR + "trinket_orb.png")

	var ghost := _paint(_canvas(), HEAD, HEAD_AT)
	_paint(ghost, TORSO, BODY_AT)
	_paint(ghost, FEET["stand"], FEET_AT)
	_save(ghost, AVATAR_DIR + "silhouette.png")


func _armor(torso: Array, tier: String, tag: String) -> Image:
	var armor := _paint(_canvas(), torso, BODY_AT, ARMOR_TIERS[tier], "LMD")
	if tier == "scale":
		for y in CANVAS:
			for x in CANVAS:
				if armor.get_pixel(x, y).a > 0.0 and (x + y) % 2 == 0:
					armor.set_pixel(x, y, armor.get_pixel(x, y).darkened(0.22))
	if tier == "plate":
		# Gold collar, shoulder rivets and buckle.
		var gold := {
			"": [Vector2i(16, 19), Vector2i(17, 19), Vector2i(18, 19), Vector2i(13, 20), Vector2i(20, 20), Vector2i(17, 22)],
			"_down": [Vector2i(15, 19), Vector2i(16, 19), Vector2i(17, 19), Vector2i(12, 20), Vector2i(20, 20), Vector2i(16, 22)],
			"_up": [Vector2i(14, 19), Vector2i(15, 19), Vector2i(16, 19), Vector2i(17, 19), Vector2i(18, 19), Vector2i(12, 20), Vector2i(20, 20)],
		}
		for p: Vector2i in gold[tag]:
			armor.set_pixelv(p, Color.html("e8bd3c"))
	return armor


## The face from the head grid with the hair replaced by the helm.
static func _open_helm(tag: String, ramp: Dictionary) -> Image:
	var img := _canvas()
	if tag == "_up":
		return _paint(img, HELM_UP, HEAD_AT, ramp)
	var head := HEAD if tag == "" else HEAD_DOWN
	for y in range(7, head.size()):
		_paint(img, [head[y]], HEAD_AT + Vector2i(0, y))
	return _paint(img, HELM_OPEN if tag == "" else HELM_DOWN, HEAD_AT, ramp)


## The helm alone, for the jobs that bring their own face.
static func _helm_shell(tag: String, tier: String) -> Image:
	var img := _paint(_canvas(), HELM_OPEN if tag == "" else HELM_DOWN, HEAD_AT, HELM_RAMPS[tier])
	return _horns(img) if tier == "horned" else img


static func _horns(helm: Image) -> Image:
	_paint(helm, ["KK....", "KWK...", "KWEK..", ".KWEK.", "..KEEK", "...KK."], Vector2i(5, 4))
	return _paint(helm, ["....KK", "...KWK", "..KEWK", ".KEWK.", "KEEK..", ".KK..."], Vector2i(21, 4))


func _greathelm(head: Array, tag: String) -> Image:
	var ramp: Dictionary = HELM_RAMPS["greathelm"]
	if tag == "_up":
		var back := _paint(_canvas(), HELM_UP, HEAD_AT, ramp)
		return _paint(back, [".KKK.", "KRRRK", "KRrRK", "KRrRK", "KRrRK", "KRrRK", ".KrK.", "..K.."], Vector2i(14, 3))
	var img := _paint(_canvas(), head, HEAD_AT, ramp)
	# Close the face: every skin and eye pixel becomes steel, shaded left to right.
	for y in head.size():
		var row: String = head[y]
		for x in row.length():
			var ch := row[x]
			if ch == "." or ch == "1" or ch == "2" or ch == "3" or ch == "4":
				continue
			if ch == "K" and (x == 0 or x == row.length() - 1 or row[x - 1] == "." or row[x + 1] == "."):
				continue
			var tone := "3" if x < 6 else ("2" if x < 10 else "1")
			img.set_pixelv(HEAD_AT + Vector2i(x, y), Color.html(ramp[tone]))
	# Visor slit, gold spine, breathing holes and red plume.
	var spine := 18 if tag == "" else 16
	for x in (range(14, 23) if tag == "" else range(11, 22)):
		img.set_pixel(x, 13, Color.BLACK)
		img.set_pixel(x, 14, Color.BLACK)
	for y in range(11, 18):
		img.set_pixel(spine, y, Color.html("c9a23a"))
	for dx: int in ([-2, 3] if tag == "" else [-3, 3]):
		img.set_pixel(spine + dx, 16, Color.BLACK)
		img.set_pixel(spine + dx, 18, Color.BLACK)
	if tag == "":
		return _paint(img, ["..KKKK....", ".KRRRRKK..", "KRRrrRRRK.", "KrrK.KrrRK", "KK....KKK."], Vector2i(9, 2))
	return _paint(img, [".KKK.", "KRRRK", "KRrRK", "KRRRK", "KRrRK", ".KRK.", "..K.."], Vector2i(14, 2))


## Tucked-in ball for the combat roll: head half and body half, turned in 90 degree steps.
static func _roll(swap: Dictionary, head: bool) -> Image:
	var img := Image.create(18, 18, false, Image.FORMAT_RGBA8)
	for y in 18:
		for x in 18:
			var d := Vector2(x - 8.5, y - 8.5)
			var r := d.length()
			if r > 8.9 or head != (y < 9):
				continue
			var ch := "K"
			if r < 7.9:
				var light := d.dot(Vector2(-0.4, -0.9)) - r * 0.25
				if head:
					ch = "1" if light > 3.4 else ("2" if light > 1.2 else ("3" if light > -1.0 else "4"))
					if y == 8:
						ch = "K"
					elif x > 11 and y > 5:
						ch = "G" if x < 14 else "H" # Tucked face
				else:
					ch = "L" if x < 6 else ("M" if x < 10 else "D")
					if y >= 13:
						ch = "P" if x < 9 else "O"
					elif y == 12:
						ch = "B"
			img.set_pixel(x, y, Color.html(swap[ch] if swap.has(ch) else COL[ch]))
	return img


func _build_props() -> void:
	var dir := "res://src/Assets/World/props/"
	DirAccess.make_dir_recursive_absolute(dir)
	var pal := WOOD.duplicate()
	pal["y"] = "e8bd3c"
	for prop: String in PROPS:
		_save(_sized(PROPS[prop], pal if not prop.begins_with("chip") else {"K": "3a3a3a", "a": "ffffff", "b": "c8c8c8"}), dir + prop + ".png")


func _build_merchant() -> void:
	var dir := "res://src/Assets/World/npc/"
	DirAccess.make_dir_recursive_absolute(dir)
	var img := Image.create(23, MERCHANT.size(), false, Image.FORMAT_RGBA8)
	for y in MERCHANT.size():
		var row: String = MERCHANT[y]
		assert(row.length() == 12, "Bad merchant row: " + row)
		for x in 12:
			if row[x] != ".":
				var color := Color.html(MERCHANT_COL[row[x]])
				img.set_pixel(x, y, color)
				# Light comes from the left
				img.set_pixel(22 - x, y, color.darkened(0.14) if x < 9 else color)
	_save(img, dir + "merchant.png")

	var eyes := Image.create(23, MERCHANT.size(), false, Image.FORMAT_RGBA8)
	for ex: int in [8, 13]:
		eyes.set_pixel(ex, 10, Color.html("e8a838"))
		eyes.set_pixel(ex + 1, 10, Color.html("a8641c"))
	_save(eyes, dir + "merchant_eyes.png")

	# Rotten planks with a filthy rag thrown over them, and two bottles best not asked about
	var stall := Image.create(42, 28, false, Image.FORMAT_RGBA8)
	var x := 0 # Left and right of him, so that his face stays free
	for icon: String in ["POTIONS/POTION 1", "POTIONS/POTION 3"]:
		var ware := Image.load_from_file(ICON_DIR + icon + ".png")
		ware.convert(Image.FORMAT_RGBA8)
		ware.resize(ware.get_width() / ICON_SCALE, ware.get_height() / ICON_SCALE, Image.INTERPOLATE_NEAREST)
		for py in ware.get_height():
			for px in ware.get_width():
				var c := ware.get_pixel(px, py)
				var dull := c.lerp(Color(c.get_luminance(), c.get_luminance(), c.get_luminance()), 0.35).darkened(0.42)
				ware.set_pixel(px, py, Color(dull, c.a))
		var used := ware.get_used_rect()
		stall.blend_rect(ware, used, Vector2i(1 + x + (12 - used.size.x) / 2, 13 - used.size.y))
		x += 28
	stall.fill_rect(Rect2i(0, 12, 42, 13), Color.BLACK)
	stall.fill_rect(Rect2i(3, 25, 4, 3), Color.BLACK)
	stall.fill_rect(Rect2i(35, 25, 4, 2), Color.BLACK)
	stall.fill_rect(Rect2i(1, 13, 40, 3), Color.html("4e3d2a"))
	for i in 5:
		var plank := Color.html(["3a2d1f", "33271b", "3f3122", "2e2419", "382b1e"][i])
		stall.fill_rect(Rect2i(1 + i * 8, 17, 7, 7), plank)
		stall.fill_rect(Rect2i(1 + i * 8, 17, 7, 1), plank.lightened(0.12))
		stall.fill_rect(Rect2i(3 + i * 7, 20, 3, 1), plank.darkened(0.35)) # Grain
	for rx in 22:
		# The rag hangs down unevenly
		var drop: int = [5, 6, 6, 7, 8, 8, 7, 5, 4, 6, 7, 9, 9, 8, 6, 6, 7, 5, 4, 5, 6, 4][rx]
		for ry in drop + 1:
			var rag := Color.html("4a2224").darkened(0.18 if (rx / 3) % 2 else 0.0)
			stall.set_pixel(9 + rx, 13 + ry, Color.BLACK if ry == drop else (rag.lightened(0.1) if ry < 2 else rag))
	for spot: Vector2i in [Vector2i(13, 16), Vector2i(14, 16), Vector2i(20, 18), Vector2i(26, 15), Vector2i(26, 16)]:
		stall.set_pixelv(spot, Color.html("2b1415"))
	for coin: Vector2i in [Vector2i(18, 12), Vector2i(19, 12), Vector2i(22, 12)]:
		stall.set_pixelv(coin, Color.html("9a7a30"))
	_save(stall, dir + "stall.png")


func _tile(folder: String, number: int) -> Image:
	var path := PACK + folder + "/" + folder.trim_suffix("s") + "_%02d.png" % number
	if not FileAccess.file_exists(path):
		path = PACK + folder + "/" + folder + "_%02d.png" % number
	var img := Image.load_from_file(path)
	assert(img != null, "Missing pack tile " + path)
	img.convert(Image.FORMAT_RGBA8)
	return img


func _build_icons() -> void:
	if not DirAccess.dir_exists_absolute(PACK):
		print("Asset pack not found, icons left unchanged: ", PACK)
		return
	for prefix: String in ICONS:
		var folder: String = ICONS[prefix][0]
		var numbers: Array = ICONS[prefix][1]
		for i in numbers.size():
			var img := _tile(folder, numbers[i])
			img.resize(img.get_width() * ICON_SCALE, img.get_height() * ICON_SCALE, Image.INTERPOLATE_NEAREST)
			_save(img, ICON_DIR + prefix + " %d.png" % (i + 1))
	for tile: String in CONSUMABLES:
		_save(_tile("Potions", CONSUMABLES[tile]), KENNEY + tile + ".png")
	print("Icons written.")
