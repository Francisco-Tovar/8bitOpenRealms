extends SceneTree
## Makes every sound effect in src/Assets/sound/retro. Run from the project folder:
##   godot --headless --path . -s tools/build_sfx.gd
##
## A sound is a stack of layers: something you hear first (a crack, a clang), its body, and weight
## below. Variants ("n" in AudioManager.SFX) are the same stack struck anew: every layer a little higher or
## lower, louder or softer, earlier or later, as no two blows or shots are ever quite the same.
## Layers, with v = volume, at = start, d = length in seconds:
##   air    a whoosh: noise through a moving band     f, to = band; q = how narrow; a = rise; flut = beats per second of something that spins
##   string a bowstring let go: a slack, dull pluck   f; bright = how much of the snap is left (0 to 1)
##   thump  weight: a sine that drops                 f, to
##   metal  a struck blade, plate or bell             f = lowest ring; soft = fewer high rings
##   wood   a struck board                            f
##   bits   splinters, shards, coins                  f, to = range; n = how many; tone = ring of each
##   crack  a hard, short burst                       f = low-pass
##   growl  a throat                                  f, to; vib
##   tone   a clean, warm note                        f, to
##   rec    a bought recording, if it is on this computer (else the layers do without)   file, p = pitch, lp

const OUT := "res://src/Assets/sound/retro/"
const REC := "D:/GameAssets/_3dstuff/Modern_Survival DLC Pack/Modern-Day-Music-Mega-Pack/MP3/SFX_mp3/SFX_%s.mp3"
const RATE := 44100

const SOUNDS := {
	# --- Hero ---
	"swing_light": [{"w": "air", "f": 1500, "to": 3800, "d": 0.11, "v": 0.8, "q": 2.2, "a": 0.035}, {"w": "air", "f": 5200, "to": 3000, "d": 0.07, "at": 0.03, "v": 0.25, "q": 3.0, "a": 0.01}],
	"swing": [{"w": "air", "f": 700, "to": 2100, "d": 0.19, "v": 0.9, "q": 1.8, "a": 0.07}, {"w": "air", "f": 3200, "to": 1500, "d": 0.13, "at": 0.05, "v": 0.3, "q": 3.0, "a": 0.02}, {"w": "thump", "f": 150, "to": 70, "d": 0.16, "at": 0.03, "v": 0.2}],
	"swing_heavy": [{"w": "air", "f": 260, "to": 900, "d": 0.36, "v": 1.0, "q": 1.5, "a": 0.16}, {"w": "air", "f": 1400, "to": 500, "d": 0.22, "at": 0.12, "v": 0.4, "q": 2.4, "a": 0.04}, {"w": "thump", "f": 95, "to": 45, "d": 0.3, "at": 0.08, "v": 0.5}],
	"whirlwind": [{"w": "air", "f": 400, "to": 1500, "d": 0.24, "v": 0.8, "q": 1.8, "a": 0.1}, {"w": "air", "f": 500, "to": 1900, "d": 0.26, "at": 0.16, "v": 0.9, "q": 1.8, "a": 0.09}, {"w": "air", "f": 1700, "to": 400, "d": 0.24, "at": 0.34, "v": 0.6, "q": 1.8, "a": 0.03}, {"w": "thump", "f": 80, "to": 50, "d": 0.5, "v": 0.4}],
	"throw": [{"w": "air", "f": 900, "to": 3400, "d": 0.16, "v": 0.9, "q": 1.9, "a": 0.03, "flut": 26}, {"w": "crack", "f": 2400, "d": 0.012, "v": 0.35}, {"w": "air", "f": 380, "to": 700, "d": 0.09, "v": 0.5, "q": 1.3, "a": 0.02}, {"w": "metal", "f": 2900, "d": 0.07, "v": 0.05, "soft": 1.0}],
	"bow": [{"w": "string", "f": 92, "d": 0.17, "v": 1.1, "bright": 0.26}, {"w": "string", "f": 184, "d": 0.1, "v": 0.6, "bright": 0.3}, {"w": "crack", "f": 1700, "d": 0.014, "v": 0.5}, {"w": "wood", "f": 265, "d": 0.07, "v": 0.3}, {"w": "thump", "f": 160, "to": 70, "d": 0.08, "v": 0.45}, {"w": "air", "f": 1900, "to": 560, "d": 0.2, "at": 0.012, "v": 0.55, "q": 2.0, "a": 0.014}],
	"bow_heavy": [{"w": "string", "f": 68, "d": 0.3, "v": 1.1, "bright": 0.32}, {"w": "string", "f": 136, "d": 0.18, "v": 0.7, "bright": 0.4}, {"w": "crack", "f": 2600, "d": 0.02, "v": 0.7}, {"w": "wood", "f": 190, "d": 0.12, "v": 0.5}, {"w": "thump", "f": 130, "to": 44, "d": 0.24, "v": 0.7}, {"w": "air", "f": 2600, "to": 420, "d": 0.42, "at": 0.012, "v": 0.9, "q": 1.7, "a": 0.02}],
	"cast": [{"w": "thump", "f": 190, "to": 75, "d": 0.14, "v": 0.38}, {"w": "air", "f": 420, "to": 1700, "d": 0.24, "v": 1.1, "q": 2.4, "a": 0.03}, {"w": "air", "f": 2600, "to": 1100, "d": 0.2, "at": 0.03, "v": 0.4, "q": 2.6, "a": 0.03, "flut": 34}, {"w": "crack", "f": 1500, "d": 0.03, "v": 0.45}, {"w": "tone", "f": 262, "to": 165, "d": 0.18, "v": 0.14}],
	"roll": [{"w": "air", "f": 380, "to": 800, "d": 0.3, "v": 0.7, "q": 1.2, "a": 0.1}, {"w": "thump", "f": 110, "to": 60, "d": 0.12, "at": 0.1, "v": 0.7}, {"w": "crack", "f": 700, "d": 0.05, "at": 0.1, "v": 0.5}, {"w": "thump", "f": 95, "to": 55, "d": 0.12, "at": 0.25, "v": 0.5}],
	"leap": [{"w": "thump", "f": 130, "to": 60, "d": 0.1, "v": 0.7}, {"w": "crack", "f": 900, "d": 0.04, "v": 0.5}, {"w": "air", "f": 450, "to": 1500, "d": 0.34, "v": 0.7, "q": 1.4, "a": 0.12}, {"w": "thump", "f": 105, "to": 55, "d": 0.12, "at": 0.4, "v": 0.7}, {"w": "bits", "f": 700, "to": 1700, "d": 0.1, "at": 0.4, "v": 0.15, "n": 6, "tone": 0.1}],
	"vanish": [{"w": "air", "f": 2400, "to": 260, "d": 0.42, "v": 0.8, "q": 1.2, "a": 0.02}, {"w": "thump", "f": 90, "to": 40, "d": 0.2, "v": 0.6}, {"w": "air", "f": 5200, "to": 2600, "d": 0.5, "at": 0.06, "v": 0.14, "q": 2.0, "a": 0.15, "flut": 11}],
	"tackle": [{"w": "growl", "f": 150, "to": 100, "d": 0.34, "v": 1.5, "vib": 9}, {"w": "air", "f": 320, "to": 1100, "d": 0.36, "v": 1.3, "q": 1.2, "a": 0.08}, {"w": "thump", "f": 120, "to": 60, "d": 0.1, "at": 0.02, "v": 0.5}, {"w": "crack", "f": 800, "d": 0.04, "at": 0.16, "v": 0.5}, {"w": "thump", "f": 115, "to": 58, "d": 0.1, "at": 0.16, "v": 0.5}, {"w": "crack", "f": 800, "d": 0.04, "at": 0.3, "v": 0.5}, {"w": "thump", "f": 110, "to": 56, "d": 0.12, "at": 0.3, "v": 0.5}],
	"lich": [{"w": "air", "f": 300, "to": 1100, "d": 0.9, "v": 0.6, "q": 4.0, "a": 0.35, "flut": 7}, {"w": "tone", "f": 110, "to": 82, "d": 1.1, "v": 0.45}, {"w": "tone", "f": 131, "to": 98, "d": 1.1, "at": 0.06, "v": 0.3}, {"w": "growl", "f": 70, "to": 52, "d": 0.8, "v": 0.3, "vib": 12}, {"w": "metal", "f": 340, "d": 0.9, "v": 0.08, "soft": 1.0}],
	"raise": [{"w": "bits", "f": 500, "to": 1500, "d": 0.5, "v": 0.7, "n": 16, "tone": 0.25}, {"w": "air", "f": 220, "to": 620, "d": 0.5, "v": 0.7, "q": 1.1, "a": 0.2}, {"w": "thump", "f": 95, "to": 48, "d": 0.25, "v": 0.6}, {"w": "growl", "f": 88, "to": 120, "d": 0.45, "at": 0.05, "v": 0.5, "vib": 14}],
	"interrupt": [{"w": "crack", "f": 3000, "d": 0.03, "v": 0.9}, {"w": "bits", "f": 1800, "to": 4200, "d": 0.3, "v": 0.5, "n": 16, "tone": 0.7}, {"w": "air", "f": 2600, "to": 500, "d": 0.32, "v": 0.7, "q": 3.0, "a": 0.004}, {"w": "thump", "f": 200, "to": 70, "d": 0.16, "v": 0.7}],
	"curl": [{"w": "crack", "f": 2600, "d": 0.02, "v": 0.5}, {"w": "crack", "f": 2100, "d": 0.02, "at": 0.06, "v": 0.5}, {"w": "crack", "f": 1700, "d": 0.03, "at": 0.12, "v": 0.6}, {"w": "wood", "f": 300, "d": 0.09, "at": 0.13, "v": 0.5}],
	"rumble": [{"w": "growl", "f": 78, "to": 62, "d": 0.8, "v": 0.7, "vib": 26}, {"w": "air", "f": 260, "to": 420, "d": 0.8, "v": 0.9, "q": 1.0, "a": 0.08, "flut": 17}, {"w": "bits", "f": 250, "to": 800, "d": 0.75, "v": 0.4, "n": 26, "tone": 0.1}],
	"thud": [{"w": "crack", "f": 900, "d": 0.04, "v": 0.7}, {"w": "thump", "f": 130, "to": 45, "d": 0.22, "v": 1.0}, {"w": "bits", "f": 400, "to": 1300, "d": 0.25, "at": 0.03, "v": 0.4, "n": 12, "tone": 0.1}],
	"screech": [{"w": "air", "f": 5200, "to": 6900, "d": 0.07, "v": 0.7, "q": 7.0, "a": 0.01}, {"w": "air", "f": 6900, "to": 3900, "d": 0.16, "at": 0.07, "v": 0.8, "q": 7.0, "a": 0.01, "flut": 38}],
	"bones": [{"w": "crack", "f": 3200, "d": 0.02, "v": 0.6}, {"w": "wood", "f": 410, "d": 0.08, "v": 0.5}, {"w": "bits", "f": 600, "to": 1900, "d": 0.4, "v": 0.8, "n": 18, "tone": 0.3}, {"w": "thump", "f": 120, "to": 60, "d": 0.1, "v": 0.4}],
	"blink": [{"w": "air", "f": 500, "to": 5200, "d": 0.09, "v": 0.7, "q": 2.4, "a": 0.06}, {"w": "crack", "f": 7000, "d": 0.02, "at": 0.08, "v": 0.8}, {"w": "thump", "f": 210, "to": 60, "d": 0.16, "at": 0.08, "v": 0.7}, {"w": "air", "f": 4200, "to": 900, "d": 0.22, "at": 0.08, "v": 0.4, "q": 1.8, "a": 0.005, "flut": 42}],
	"slam": [{"w": "crack", "f": 2600, "d": 0.03, "v": 0.8}, {"w": "thump", "f": 130, "to": 30, "d": 0.6, "v": 1.2}, {"w": "air", "f": 700, "to": 140, "d": 0.5, "v": 0.7, "q": 0.8, "a": 0.004}, {"w": "bits", "f": 300, "to": 1200, "d": 0.55, "at": 0.06, "v": 0.3, "n": 18, "tone": 0.2}],
	"step": [{"w": "crack", "f": 620, "d": 0.035, "v": 0.7}, {"w": "thump", "f": 85, "to": 50, "d": 0.07, "v": 0.7}, {"w": "bits", "f": 700, "to": 1600, "d": 0.05, "v": 0.12, "n": 4, "tone": 0.1}],
	"guard": [{"w": "wood", "f": 240, "d": 0.12, "v": 0.6}, {"w": "metal", "f": 760, "d": 0.16, "v": 0.25, "soft": 1.0}, {"w": "crack", "f": 1800, "d": 0.02, "v": 0.3}],
	"block": [{"w": "crack", "f": 3800, "d": 0.02, "v": 0.8}, {"w": "metal", "f": 410, "d": 0.32, "v": 0.6}, {"w": "wood", "f": 150, "d": 0.18, "v": 0.8}, {"w": "thump", "f": 120, "to": 50, "d": 0.2, "v": 0.9}, {"w": "rec", "file": "hit_metal_01", "d": 0.4, "v": 0.45, "p": 0.85}],
	"parry": [{"w": "crack", "f": 9000, "d": 0.015, "v": 0.8}, {"w": "metal", "f": 1180, "d": 0.9, "v": 0.8}, {"w": "metal", "f": 1770, "d": 0.7, "v": 0.4}, {"w": "thump", "f": 170, "to": 60, "d": 0.18, "v": 0.7}, {"w": "air", "f": 3000, "to": 7000, "d": 0.3, "v": 0.2, "q": 2.5, "a": 0.01}, {"w": "rec", "file": "hit_metal_01", "d": 0.6, "v": 0.35, "p": 1.5}],
	"hurt": [{"w": "crack", "f": 1500, "d": 0.03, "v": 0.8}, {"w": "thump", "f": 160, "to": 48, "d": 0.24, "v": 1.0}, {"w": "growl", "f": 175, "to": 105, "d": 0.2, "at": 0.01, "v": 0.4, "vib": 0}, {"w": "air", "f": 900, "to": 300, "d": 0.12, "v": 0.5, "q": 1.0, "a": 0.003}],
	"death": [{"w": "thump", "f": 110, "to": 26, "d": 1.4, "v": 1.1}, {"w": "crack", "f": 1200, "d": 0.06, "v": 0.7}, {"w": "metal", "f": 98, "d": 2.6, "at": 0.12, "v": 0.7, "soft": 1.0}, {"w": "tone", "f": 146.8, "to": 146.8, "d": 1.9, "at": 0.35, "v": 0.22}, {"w": "tone", "f": 155.6, "to": 138.6, "d": 2.0, "at": 0.35, "v": 0.18}],
	"level_up": [{"w": "thump", "f": 98, "to": 49, "d": 0.5, "v": 0.7}, {"w": "metal", "f": 294, "d": 1.8, "v": 0.35, "soft": 1.0}, {"w": "tone", "f": 146.8, "to": 146.8, "d": 1.3, "v": 0.4}, {"w": "tone", "f": 220, "to": 220, "d": 1.2, "at": 0.12, "v": 0.35}, {"w": "tone", "f": 293.7, "to": 293.7, "d": 1.4, "at": 0.24, "v": 0.35}, {"w": "tone", "f": 440, "to": 440, "d": 1.3, "at": 0.36, "v": 0.22}],
	"talent": [{"w": "metal", "f": 440, "d": 0.9, "v": 0.35, "soft": 1.0}, {"w": "tone", "f": 220, "to": 220, "d": 0.6, "v": 0.4}, {"w": "tone", "f": 330, "to": 330, "d": 0.7, "at": 0.09, "v": 0.35}, {"w": "thump", "f": 120, "to": 60, "d": 0.2, "v": 0.4}],
	"low_health": [{"w": "thump", "f": 72, "to": 40, "d": 0.18, "v": 1.0}, {"w": "thump", "f": 62, "to": 36, "d": 0.22, "at": 0.2, "v": 0.75}],

	# --- Enemies ---
	"hit": [{"w": "crack", "f": 2400, "d": 0.018, "v": 0.9}, {"w": "thump", "f": 190, "to": 62, "d": 0.13, "v": 1.0}, {"w": "air", "f": 1300, "to": 420, "d": 0.1, "v": 0.7, "q": 1.1, "a": 0.002}, {"w": "bits", "f": 500, "to": 1300, "d": 0.07, "at": 0.01, "v": 0.25, "n": 7, "tone": 0.1}],
	"hit_heavy": [{"w": "crack", "f": 3200, "d": 0.03, "v": 1.0}, {"w": "thump", "f": 150, "to": 36, "d": 0.38, "v": 1.3}, {"w": "air", "f": 1000, "to": 220, "d": 0.2, "v": 0.8, "q": 0.9, "a": 0.002}, {"w": "wood", "f": 120, "d": 0.12, "at": 0.01, "v": 0.5}, {"w": "bits", "f": 400, "to": 1500, "d": 0.16, "at": 0.02, "v": 0.35, "n": 14, "tone": 0.1}],
	"die": [{"w": "crack", "f": 1700, "d": 0.03, "v": 0.7}, {"w": "thump", "f": 140, "to": 40, "d": 0.3, "v": 0.9}, {"w": "growl", "f": 260, "to": 80, "d": 0.3, "v": 0.35, "vib": 24}, {"w": "bits", "f": 350, "to": 1100, "d": 0.3, "at": 0.05, "v": 0.4, "n": 20, "tone": 0.1}],
	"die_big": [{"w": "growl", "f": 120, "to": 42, "d": 1.3, "v": 0.7, "vib": 15}, {"w": "thump", "f": 90, "to": 26, "d": 0.7, "at": 0.75, "v": 1.3}, {"w": "crack", "f": 1400, "d": 0.05, "at": 0.75, "v": 0.7}, {"w": "bits", "f": 200, "to": 900, "d": 0.7, "at": 0.8, "v": 0.4, "n": 30, "tone": 0.15}],
	"enemy_shoot": [{"w": "thump", "f": 260, "to": 95, "d": 0.12, "v": 0.7}, {"w": "air", "f": 900, "to": 1800, "d": 0.13, "v": 0.5, "q": 2.5, "a": 0.02}],
	"elite_shoot": [{"w": "thump", "f": 180, "to": 55, "d": 0.24, "v": 0.9}, {"w": "air", "f": 600, "to": 1500, "d": 0.24, "v": 0.6, "q": 2.0, "a": 0.03}, {"w": "growl", "f": 130, "to": 80, "d": 0.2, "v": 0.3, "vib": 30}],
	"charge": [{"w": "air", "f": 300, "to": 1500, "d": 0.32, "v": 0.6, "q": 4.0, "a": 0.24}, {"w": "tone", "f": 110, "to": 220, "d": 0.32, "v": 0.3}],
	"claw": [{"w": "crack", "f": 4200, "d": 0.012, "v": 0.7}, {"w": "wood", "f": 520, "d": 0.05, "v": 0.6}, {"w": "crack", "f": 3600, "d": 0.012, "at": 0.045, "v": 0.6}, {"w": "wood", "f": 430, "d": 0.06, "at": 0.045, "v": 0.6}],
	"roar": [{"w": "growl", "f": 88, "to": 62, "d": 1.5, "v": 1.0, "vib": 17}, {"w": "growl", "f": 133, "to": 86, "d": 1.4, "v": 0.5, "vib": 23}, {"w": "air", "f": 500, "to": 260, "d": 1.4, "v": 0.4, "q": 1.0, "a": 0.15}, {"w": "thump", "f": 48, "to": 34, "d": 1.4, "v": 0.6}],

	# --- World ---
	"box_break": [{"w": "crack", "f": 3000, "d": 0.03, "v": 0.7}, {"w": "wood", "f": 180, "d": 0.16, "v": 0.9}, {"w": "thump", "f": 120, "to": 50, "d": 0.16, "v": 0.7}, {"w": "bits", "f": 500, "to": 1900, "d": 0.35, "at": 0.03, "v": 0.45, "n": 16, "tone": 0.4}, {"w": "rec", "file": "breaking_wood_01", "d": 0.7, "v": 0.7, "p": 1.05}],
	"pot_break": [{"w": "crack", "f": 7000, "d": 0.015, "v": 0.6}, {"w": "wood", "f": 420, "d": 0.08, "v": 0.6}, {"w": "bits", "f": 1300, "to": 4200, "d": 0.4, "at": 0.01, "v": 0.5, "n": 20, "tone": 0.8}, {"w": "rec", "file": "breaking_glass_02", "d": 0.5, "v": 0.25, "p": 0.7, "lp": 4500}],
	"gate": [{"w": "bits", "f": 180, "to": 500, "d": 0.7, "v": 0.5, "n": 26, "tone": 0.3}, {"w": "thump", "f": 85, "to": 30, "d": 0.8, "at": 0.6, "v": 1.3}, {"w": "crack", "f": 1500, "d": 0.05, "at": 0.6, "v": 0.7}, {"w": "metal", "f": 130, "d": 1.0, "at": 0.6, "v": 0.4, "soft": 1.0}, {"w": "rec", "file": "door_01", "d": 1.0, "v": 0.5, "p": 0.6, "lp": 2500}],
	"coffer_open": [{"w": "metal", "f": 900, "d": 0.12, "v": 0.3, "soft": 1.0}, {"w": "crack", "f": 2500, "d": 0.015, "v": 0.5}, {"w": "growl", "f": 46, "to": 74, "d": 0.42, "at": 0.06, "v": 0.22, "vib": 0}, {"w": "air", "f": 260, "to": 700, "d": 0.45, "at": 0.05, "v": 0.3, "q": 1.5, "a": 0.3}, {"w": "wood", "f": 95, "d": 0.26, "at": 0.46, "v": 1.0}, {"w": "thump", "f": 90, "to": 42, "d": 0.3, "at": 0.46, "v": 0.9}, {"w": "metal", "f": 1400, "d": 0.7, "at": 0.4, "v": 0.08, "soft": 1.0}],
	"coffer_close": [{"w": "air", "f": 600, "to": 250, "d": 0.26, "v": 0.25, "q": 1.5, "a": 0.2}, {"w": "wood", "f": 105, "d": 0.28, "at": 0.27, "v": 1.1}, {"w": "thump", "f": 95, "to": 34, "d": 0.42, "at": 0.27, "v": 1.2}, {"w": "crack", "f": 1600, "d": 0.03, "at": 0.27, "v": 0.7}, {"w": "metal", "f": 520, "d": 0.3, "at": 0.28, "v": 0.25, "soft": 1.0}],
	"ember": [{"w": "air", "f": 500, "to": 1600, "d": 0.4, "v": 0.5, "q": 1.4, "a": 0.08}, {"w": "bits", "f": 1200, "to": 3200, "d": 0.4, "v": 0.3, "n": 12, "tone": 0.1}, {"w": "tone", "f": 220, "to": 220, "d": 0.8, "at": 0.05, "v": 0.35}, {"w": "tone", "f": 329.6, "to": 329.6, "d": 0.9, "at": 0.14, "v": 0.3}],
	"portal": [{"w": "thump", "f": 62, "to": 40, "d": 1.3, "v": 0.8}, {"w": "air", "f": 200, "to": 1400, "d": 1.1, "v": 0.6, "q": 3.0, "a": 0.6}, {"w": "metal", "f": 220, "d": 1.6, "v": 0.3, "soft": 1.0}, {"w": "tone", "f": 110, "to": 165, "d": 1.2, "v": 0.3}],
	"extract": [{"w": "air", "f": 1500, "to": 200, "d": 1.0, "v": 0.6, "q": 2.5, "a": 0.1}, {"w": "thump", "f": 90, "to": 36, "d": 0.9, "v": 0.9}, {"w": "tone", "f": 146.8, "to": 146.8, "d": 1.5, "at": 0.15, "v": 0.35}, {"w": "tone", "f": 220, "to": 220, "d": 1.6, "at": 0.3, "v": 0.3}, {"w": "metal", "f": 293.7, "d": 1.8, "at": 0.3, "v": 0.2, "soft": 1.0}],

	# --- Things ---
	"coin": [{"w": "metal", "f": 2350, "d": 0.24, "v": 0.6, "soft": 1.0}, {"w": "metal", "f": 2980, "d": 0.3, "at": 0.05, "v": 0.5, "soft": 1.0}, {"w": "crack", "f": 6000, "d": 0.006, "v": 0.2}],
	"drop": [{"w": "wood", "f": 200, "d": 0.1, "v": 0.6}, {"w": "thump", "f": 130, "to": 60, "d": 0.1, "v": 0.7}, {"w": "metal", "f": 900, "d": 0.1, "v": 0.12, "soft": 1.0}],
	"drop_rare": [{"w": "thump", "f": 100, "to": 45, "d": 0.4, "v": 0.9}, {"w": "metal", "f": 392, "d": 1.5, "v": 0.45, "soft": 1.0}, {"w": "tone", "f": 196, "to": 196, "d": 1.0, "v": 0.3}, {"w": "tone", "f": 293.7, "to": 293.7, "d": 1.1, "at": 0.1, "v": 0.25}],
	"pickup": [{"w": "air", "f": 900, "to": 1900, "d": 0.08, "v": 0.4, "q": 1.5, "a": 0.02}, {"w": "wood", "f": 330, "d": 0.08, "at": 0.03, "v": 0.6}, {"w": "metal", "f": 1500, "d": 0.12, "at": 0.03, "v": 0.12, "soft": 1.0}],
	"loot": [{"w": "wood", "f": 300, "d": 0.08, "v": 0.5}, {"w": "metal", "f": 880, "d": 0.4, "v": 0.3, "soft": 1.0}, {"w": "tone", "f": 440, "to": 440, "d": 0.25, "v": 0.2}],
	"loot_rare": [{"w": "thump", "f": 110, "to": 55, "d": 0.25, "v": 0.6}, {"w": "metal", "f": 587, "d": 1.2, "v": 0.4, "soft": 1.0}, {"w": "tone", "f": 293.7, "to": 293.7, "d": 0.8, "v": 0.3}, {"w": "tone", "f": 440, "to": 440, "d": 0.9, "at": 0.1, "v": 0.28}],
	"equip": [{"w": "air", "f": 700, "to": 1500, "d": 0.12, "v": 0.4, "q": 1.5, "a": 0.05}, {"w": "metal", "f": 640, "d": 0.28, "at": 0.08, "v": 0.45}, {"w": "wood", "f": 210, "d": 0.12, "at": 0.08, "v": 0.6}, {"w": "thump", "f": 130, "to": 70, "d": 0.12, "at": 0.08, "v": 0.5}],
	"potion": [{"w": "wood", "f": 620, "d": 0.05, "v": 0.6}, {"w": "tone", "f": 240, "to": 420, "d": 0.09, "at": 0.1, "v": 0.5}, {"w": "tone", "f": 220, "to": 390, "d": 0.09, "at": 0.21, "v": 0.5}, {"w": "tone", "f": 200, "to": 360, "d": 0.1, "at": 0.32, "v": 0.45}, {"w": "air", "f": 500, "to": 900, "d": 0.3, "at": 0.1, "v": 0.15, "q": 2.0, "a": 0.1}],
	"buy": [{"w": "bits", "f": 2100, "to": 3400, "d": 0.3, "v": 0.6, "n": 7, "tone": 1.6}, {"w": "wood", "f": 190, "d": 0.1, "v": 0.5}],
	"sell": [{"w": "bits", "f": 1900, "to": 3200, "d": 0.45, "v": 0.6, "n": 12, "tone": 1.6}, {"w": "thump", "f": 120, "to": 60, "d": 0.12, "v": 0.4}],

	# --- Interface ---
	"ui_click": [{"w": "wood", "f": 260, "d": 0.07, "v": 0.8}, {"w": "crack", "f": 1800, "d": 0.01, "v": 0.5}, {"w": "thump", "f": 130, "to": 80, "d": 0.05, "v": 0.5}],
	"ui_hover": [{"w": "wood", "f": 420, "d": 0.04, "v": 0.6}],
	"ui_open": [{"w": "bits", "f": 250, "to": 600, "d": 0.16, "v": 0.4, "n": 9, "tone": 0.2}, {"w": "air", "f": 300, "to": 800, "d": 0.18, "v": 0.4, "q": 1.2, "a": 0.08}, {"w": "wood", "f": 150, "d": 0.12, "at": 0.12, "v": 0.7}],
	"ui_close": [{"w": "air", "f": 700, "to": 280, "d": 0.13, "v": 0.35, "q": 1.2, "a": 0.03}, {"w": "wood", "f": 130, "d": 0.13, "at": 0.06, "v": 0.7}, {"w": "thump", "f": 100, "to": 55, "d": 0.12, "at": 0.06, "v": 0.5}],
	"denied": [{"w": "wood", "f": 115, "d": 0.12, "v": 0.8}, {"w": "wood", "f": 105, "d": 0.14, "at": 0.11, "v": 0.7}, {"w": "thump", "f": 85, "to": 55, "d": 0.14, "v": 0.5}],
}

var _rng := RandomNumberGenerator.new()
var _recordings := {}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var wanted: Dictionary = load("res://src/Autoloads/AudioManager.gd").get_script_constant_map()["SFX"]
	var written := 0
	for sound: String in wanted:
		var variants := int(wanted[sound].get("n", 1))
		for i in variants:
			_rng.seed = hash(sound) + i
			_write("%s_%d" % [sound, i + 1], _mix(_struck_anew(SOUNDS[sound]) if variants > 1 else SOUNDS[sound], 1.0 + minf(0.09, 0.2 / variants) * (i - (variants - 1) * 0.5)))
			written += 1
	print("Sounds written: ", written)
	quit()


func _struck_anew(layers: Array) -> Array:
	var out := []
	for l: Dictionary in layers:
		var other := l.duplicate()
		var shift := _rng.randf_range(0.92, 1.08)
		for key: String in ["f", "to"]:
			if other.has(key):
				other[key] = float(other[key]) * shift * (_rng.randf_range(0.9, 1.1) if l["w"] == "air" else 1.0)
		other["v"] = float(other["v"]) * _rng.randf_range(0.75, 1.25)
		other["d"] = float(other["d"]) * _rng.randf_range(0.85, 1.18)
		if other.has("at"):
			other["at"] = float(other["at"]) * _rng.randf_range(0.8, 1.25)
		if other.has("flut"):
			other["flut"] = float(other["flut"]) * _rng.randf_range(0.75, 1.3)
		out.append(other)
	return out


func _mix(layers: Array, pitch: float) -> PackedFloat32Array:
	var length := 0.0
	for l: Dictionary in layers:
		length = maxf(length, float(l.get("at", 0.0)) + float(l["d"]))
	var out := PackedFloat32Array()
	out.resize(int((length + 0.03) * RATE))
	for l: Dictionary in layers:
		_add_layer(out, l, pitch)
	var peak := 0.0001
	for s in out:
		peak = maxf(peak, absf(s))
	# Driven a little into the red: that is what makes a blow sound close and heavy
	for i in out.size():
		out[i] = tanh(out[i] / peak * 1.7) / tanh(1.7) * 0.89
	return out


func _add_layer(out: PackedFloat32Array, l: Dictionary, pitch: float) -> void:
	var start := int(float(l.get("at", 0.0)) * RATE)
	var volume := float(l["v"])
	var dur := float(l["d"])
	var count := mini(int(dur * RATE), out.size() - start)
	var f0 := float(l.get("f", 100.0)) * pitch
	var f1 := float(l.get("to", l.get("f", 100.0))) * pitch
	match l["w"]:
		"air":
			var q := 1.0 / float(l["q"])
			var attack := float(l["a"])
			var low := 0.0
			var band := 0.0
			var flut := float(l.get("flut", 0.0))
			var beat := _rng.randf() * TAU
			for i in count:
				var p := float(i) / count
				var f := 2.0 * sin(PI * minf(f0 * pow(f1 / f0, p), RATE / 7.0) / RATE)
				low += f * band
				band += f * (_rng.randf_range(-1.0, 1.0) - low - q * band)
				var t := p * dur
				var env := t / attack if t < attack else pow(1.0 - (t - attack) / (dur - attack), 2.0)
				if flut > 0.0:
					env *= 0.55 + 0.45 * sin(beat + TAU * flut * t)
				out[start + i] += band * env * volume * 0.8
		"thump":
			var phase := 0.0
			for i in count:
				var p := float(i) / count
				phase += (f1 + (f0 - f1) * exp(-p * 7.0)) / RATE
				out[start + i] += sin(phase * TAU) * minf(1.0, i / 60.0) * pow(1.0 - p, 1.8) * volume
		"string":
			# A burst of noise that runs around in a loop as long as one swing of the string, and grows duller each time
			var loop := PackedFloat32Array()
			loop.resize(maxi(2, int(RATE / f0)))
			var low := 0.0
			var lower := 0.0
			var bright := float(l["bright"])
			for i in loop.size() * 2: # Once around first, so that its ends meet
				low += (_rng.randf_range(-1.0, 1.0) - low) * bright
				lower += (low - lower) * bright
				loop[i % loop.size()] = lower / bright
			for i in count:
				var at := i % loop.size()
				var now := loop[at]
				loop[at] = (now * (0.35 + 0.3 * bright) + loop[(at + 1) % loop.size()] * (0.65 - 0.3 * bright)) * 0.90
				out[start + i] += now * minf(1.0, i / 20.0) * pow(1.0 - float(i) / count, 1.5) * volume * 1.3
		"crack":
			var smooth := 1.0 - exp(-TAU * f0 / RATE)
			var low := 0.0
			for i in count:
				low += (_rng.randf_range(-1.0, 1.0) - low) * smooth
				out[start + i] += low * pow(1.0 - float(i) / count, 2.5) * volume * 1.6
		"metal":
			# The overtones of a struck bar do not line up, which is what makes it ring like metal
			var soft := float(l.get("soft", 0.0))
			var rings := [[1.0, 1.0, 1.0], [1.004, 0.6, 0.9], [2.76, 0.55, 0.55], [2.78, 0.3, 0.5], [5.40, 0.4, 0.3], [8.93, 0.25, 0.16], [13.3, 0.14, 0.09]]
			for r: Array in rings:
				var f := f0 * float(r[0])
				if f > RATE * 0.42:
					continue
				_ring(out, start, count, f, float(r[1]) * volume * 0.45 / (1.0 + soft * (float(r[0]) - 1.0) * 0.5), 5.5 / float(r[2]))
		"wood":
			for r: Array in [[1.0, 1.0, 7.0], [1.62, 0.6, 9.0], [2.41, 0.45, 13.0], [3.9, 0.2, 18.0]]:
				_ring(out, start, count, f0 * float(r[0]), float(r[1]) * volume * 0.5, float(r[2]))
		"bits":
			for n in int(l["n"]):
				var at := pow(_rng.randf(), 1.6) # Most of them at once, a few stragglers
				var tone := float(l["tone"])
				var from := int(at * count)
				var size := mini(int((0.012 + 0.04 * tone) * RATE), count - from)
				if size > 8:
					var loud := volume * _rng.randf_range(0.3, 1.0) * (1.0 - 0.7 * at)
					_ring(out, start + from, size, f0 + (f1 - f0) * _rng.randf(), loud * minf(1.0, 0.4 + tone), 5.0)
					var low := 0.0
					for i in mini(size, 400):
						low += (_rng.randf_range(-1.0, 1.0) - low) * 0.35
						out[start + from + i] += low * loud * pow(1.0 - float(i) / mini(size, 400), 2.0) * maxf(0.0, 1.0 - tone * 0.6)
		"growl":
			# A rough voice through two throat resonances
			var phase := 0.0
			var vib := float(l["vib"])
			var a_low := 0.0
			var a_band := 0.0
			var b_low := 0.0
			var b_band := 0.0
			var jitter := 0.0
			var fa := 2.0 * sin(PI * 420.0 * pitch / RATE)
			var fb := 2.0 * sin(PI * 1050.0 * pitch / RATE)
			for i in count:
				var p := float(i) / count
				jitter += (_rng.randf_range(-1.0, 1.0) - jitter) * 0.01
				phase = fposmod(phase + f0 * pow(f1 / f0, p) * (1.0 + jitter * 1.4) / RATE, 1.0)
				var s := 2.0 * phase - 1.0 + _rng.randf_range(-0.25, 0.25)
				a_low += fa * a_band
				a_band += fa * (s - a_low - 0.35 * a_band)
				b_low += fb * b_band
				b_band += fb * (s - b_low - 0.3 * b_band)
				var flutter := 1.0 if vib == 0.0 else 0.65 + 0.35 * sin(TAU * vib * p * dur)
				out[start + i] += (a_band + b_band * 0.5 + a_low * 0.5) * flutter * minf(1.0, p * 12.0) * pow(1.0 - p, 1.3) * volume * 0.8
		"tone":
			var phase := 0.0
			for i in count:
				var p := float(i) / count
				phase += f0 * pow(f1 / f0, p) / RATE
				var x := phase * TAU
				out[start + i] += (sin(x) + 0.35 * sin(x * 2.0) * (1.0 - p) + 0.12 * sin(x * 3.0) * (1.0 - p) + 0.3 * sin(x * 1.003)) * minf(1.0, i / 500.0) * pow(1.0 - p, 2.2) * volume * 0.6
		"rec":
			var samples := _recording(l["file"])
			var step := float(l["p"]) * pitch
			var smooth := 1.0 - exp(-TAU * float(l.get("lp", 14000.0)) / RATE)
			var low := 0.0
			for i in mini(count, int((samples.size() - 1) / step)):
				low += (samples[int(i * step)] - low) * smooth
				out[start + i] += low * minf(1.0, (count - i) / 4000.0) * volume


## One decaying overtone.
func _ring(out: PackedFloat32Array, start: int, count: int, freq: float, volume: float, decay: float) -> void:
	var step := TAU * freq / RATE
	var at := _rng.randf() * TAU
	for i in count:
		out[start + i] += sin(at + step * i) * exp(-decay * i / count) * (1.0 - float(i) / count) * minf(1.0, i / 25.0) * volume


## A recording in mono, from its first real sound on, as loud as it goes.
func _recording(file: String) -> PackedFloat32Array:
	if _recordings.has(file):
		return _recordings[file]
	var out := PackedFloat32Array()
	var stream: AudioStreamMP3 = AudioStreamMP3.load_from_file(REC % file) if FileAccess.file_exists(REC % file) else null
	if stream == null:
		push_warning("No recording %s, the sound is made without it" % file)
	else:
		var playback := stream.instantiate_playback()
		playback.start(0.0)
		var frames := playback.mix_audio(RATE / AudioServer.get_mix_rate(), int(minf(stream.get_length(), 4.0) * RATE))
		var peak := 0.0001
		for f in frames:
			peak = maxf(peak, absf(f.x + f.y) * 0.5)
		var from := 0
		while from < frames.size() and absf(frames[from].x + frames[from].y) * 0.5 < peak * 0.12:
			from += 1
		for i in range(maxi(0, from - 100), frames.size()):
			out.append((frames[i].x + frames[i].y) * 0.5 / peak)
	_recordings[file] = out
	return out


func _write(sound: String, samples: PackedFloat32Array) -> void:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	var err := wav.save_to_wav(ProjectSettings.globalize_path(OUT + sound + ".wav"))
	assert(err == OK, "Could not write " + sound)
