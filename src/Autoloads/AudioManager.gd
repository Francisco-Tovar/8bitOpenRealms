extends Node
## All sound goes through here. play("name") for the hero and the interface, play_at("name", pos)
## for things in the world, which get quieter with distance. Effects come from tools/build_sfx.gd.

const SFX_DIR := "res://src/Assets/sound/retro/"
const POOL_SIZE := 24
const FULL_VOLUME_RADIUS := 70.0
const HEARING_RADIUS := 330.0
const REPEAT_GAP_MS := 45 # Ten hits in one frame are one loud hit, not ten

## One mood for each place. To change one, replace its file in src/Assets/BGM. "db" evens out how
## loud the recordings are: the quiet places near -26 dB on average, the boss well above.
const TRACKS := {
	"menu": {"stream": preload("res://src/Assets/BGM/menu.ogg"), "db": -8.0},
	"camp": {"stream": preload("res://src/Assets/BGM/camp.ogg"), "db": -3.0},
	"dungeon": {"stream": preload("res://src/Assets/BGM/dungeon.ogg"), "db": 2.0},
	"fields": {"stream": preload("res://src/Assets/BGM/fields.ogg"), "db": -10.0},
	"town": {"stream": preload("res://src/Assets/BGM/town.ogg"), "db": -5.0},
	"boss": {"stream": preload("res://src/Assets/BGM/boss.ogg"), "db": -11.0},
}
const SILENCE_DB := -50.0

## name: variants, volume in dB, random pitch range
const SFX := {
	"swing": {"n": 5, "db": -11.0, "pitch": 0.1},
	"swing_light": {"n": 5, "db": -13.0, "pitch": 0.12},
	"swing_heavy": {"n": 4, "db": -8.0, "pitch": 0.08},
	"whirlwind": {"n": 2, "db": -7.0, "pitch": 0.07},
	"throw": {"n": 6, "db": -12.0, "pitch": 0.12},
	"roll": {"n": 3, "db": -7.0, "pitch": 0.08},
	"leap": {"n": 3, "db": -8.0, "pitch": 0.08},
	"vanish": {"n": 3, "db": -8.0, "pitch": 0.07},
	"tackle": {"n": 3, "db": -6.0, "pitch": 0.07},
	"lich": {"n": 2, "db": -9.0, "pitch": 0.05},
	"raise": {"n": 3, "db": -9.0, "pitch": 0.08},
	"interrupt": {"n": 3, "db": -6.0, "pitch": 0.08},
	"curl": {"n": 3, "db": -11.0, "pitch": 0.1},
	"rumble": {"n": 3, "db": -11.0, "pitch": 0.1},
	"thud": {"n": 3, "db": -8.0, "pitch": 0.1},
	"screech": {"n": 4, "db": -15.0, "pitch": 0.14},
	"bones": {"n": 3, "db": -9.0, "pitch": 0.1},
	"blink": {"n": 4, "db": -10.0, "pitch": 0.1},
	"slam": {"n": 3, "db": -4.0, "pitch": 0.08},
	"step": {"n": 5, "db": -21.0, "pitch": 0.12},
	"guard": {"db": -12.0},
	"block": {"n": 3, "db": -6.0, "pitch": 0.08},
	"parry": {"db": -5.0, "pitch": 0.02},
	"hurt": {"n": 2, "db": -6.0},
	"death": {"db": -4.0, "pitch": 0.0},
	"level_up": {"db": -5.0, "pitch": 0.0},
	"talent": {"db": -9.0, "pitch": 0.0},
	"low_health": {"db": -8.0, "pitch": 0.0},
	"hit": {"n": 5, "db": -9.0, "pitch": 0.12},
	"hit_heavy": {"n": 4, "db": -6.0, "pitch": 0.08},
	"die": {"n": 2, "db": -8.0, "pitch": 0.1},
	"die_big": {"db": -4.0},
	"enemy_shoot": {"n": 4, "db": -14.0, "pitch": 0.12},
	"elite_shoot": {"n": 3, "db": -11.0, "pitch": 0.1},
	"charge": {"db": -14.0},
	"claw": {"n": 3, "db": -8.0, "pitch": 0.1},
	"roar": {"db": -3.0, "pitch": 0.03},
	"box_break": {"n": 2, "db": -7.0, "pitch": 0.1},
	"pot_break": {"db": -10.0, "pitch": 0.08},
	"gate": {"db": -5.0},
	"coffer_open": {"db": -5.0, "pitch": 0.03},
	"coffer_close": {"db": -4.0, "pitch": 0.03},
	"bow": {"n": 7, "db": -9.0, "pitch": 0.1},
	"bow_heavy": {"n": 3, "db": -6.0, "pitch": 0.07},
	"cast": {"n": 6, "db": -9.0, "pitch": 0.1},
	"ember": {"db": -8.0, "pitch": 0.03},
	"portal": {"db": -7.0, "pitch": 0.0},
	"extract": {"db": -6.0, "pitch": 0.0},
	"coin": {"db": -14.0, "pitch": 0.04},
	"drop": {"db": -13.0, "pitch": 0.08},
	"drop_rare": {"db": -8.0, "pitch": 0.0},
	"pickup": {"db": -11.0},
	"loot": {"db": -11.0, "pitch": 0.02},
	"loot_rare": {"db": -8.0, "pitch": 0.0},
	"equip": {"db": -9.0},
	"potion": {"db": -9.0},
	"buy": {"db": -10.0, "pitch": 0.0},
	"sell": {"db": -9.0, "pitch": 0.0},
	"ui_click": {"db": -17.0, "pitch": 0.03},
	"ui_hover": {"db": -26.0, "pitch": 0.05},
	"ui_open": {"db": -13.0},
	"ui_close": {"db": -14.0},
	"denied": {"db": -12.0, "pitch": 0.0},
}

var _streams: Dictionary = {} # name -> Array[AudioStream]
var _heard: Dictionary = {} # name -> the variant played last
var _turn: Dictionary = {} # name -> variants still to come before one is heard again
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _last_played: Dictionary = {} # name -> msec
var _music_player: AudioStreamPlayer # The one that is heard; _old_player fades out below it
var _old_player: AudioStreamPlayer
var _places: Dictionary = {} # track -> where it was left, so coming back to a place goes on there
var track := ""
var _music_muted: bool = false
var _music_tween: Tween

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_add_bus("Music")
	_add_bus("SFX")
	# A small stone-room echo, and a ceiling so busy fights do not clip
	var reverb := AudioEffectReverb.new()
	reverb.room_size = 0.35
	reverb.damping = 0.7
	reverb.wet = 0.10
	reverb.dry = 1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), reverb)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())

	for sound: String in SFX:
		_streams[sound] = []
		for i in int(SFX[sound].get("n", 1)):
			_streams[sound].append(load("%s%s_%d.wav" % [SFX_DIR, sound, i + 1]))

	for t: String in TRACKS:
		(TRACKS[t]["stream"] as AudioStreamOggVorbis).loop = true
	_music_player = _new_music_player()
	_old_player = _new_music_player()
	Settings.apply_all()
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_pool.append(player)

func _new_music_player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = "Music"
	add_child(player)
	return player

func _add_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		toggle_music()

# --- Effects -------------------------------------------------------------------

func play(sound: String, extra_db: float = 0.0) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(sound, -1000)) < REPEAT_GAP_MS:
		return
	_last_played[sound] = now
	var settings: Dictionary = SFX[sound]
	var player := _free_player()
	player.stream = _next_variant(sound)
	player.volume_db = float(settings["db"]) + extra_db
	if _streams[sound].size() > 1: # Things that are heard all the time are never quite as loud twice
		player.volume_db += randf_range(-1.5, 0.5)
	var spread := float(settings.get("pitch", 0.05))
	player.pitch_scale = randf_range(1.0 - spread, 1.0 + spread)
	player.play()

## Every variant comes up once, in a new order each round, and never the same one twice in a row.
func _next_variant(sound: String) -> AudioStream:
	var all: Array = _streams[sound]
	var left: Array = _turn.get(sound, [])
	if left.is_empty():
		left = all.duplicate()
		left.shuffle()
		if all.size() > 1 and left[-1] == _heard.get(sound):
			left.push_front(left.pop_back())
	_heard[sound] = left.pop_back()
	_turn[sound] = left
	return _heard[sound]

func play_at(sound: String, pos: Vector2) -> void:
	var hero := get_tree().get_first_node_in_group("player") as Node2D
	if hero == null:
		return
	var dist := hero.global_position.distance_to(pos)
	if dist < HEARING_RADIUS:
		play(sound, -22.0 * clampf((dist - FULL_VOLUME_RADIUS) / (HEARING_RADIUS - FULL_VOLUME_RADIUS), 0.0, 1.0))

func _free_player() -> AudioStreamPlayer:
	for i in POOL_SIZE:
		var player := _pool[(_next + i) % POOL_SIZE]
		if not player.playing:
			_next = (_next + i + 1) % POOL_SIZE
			return player
	_next = (_next + 1) % POOL_SIZE
	return _pool[_next]

# --- Music ---------------------------------------------------------------------

## Fades over from one place to the next. The boss comes in at once.
func play_music(next: String = "dungeon") -> void:
	if next == track and _music_player.playing:
		return
	_leave_track()
	track = next
	if _music_tween:
		_music_tween.kill()
	var leaving := _music_player
	_music_player = _old_player
	_old_player = leaving
	var seconds := 0.4 if next == "boss" else 2.2
	_music_player.stream = TRACKS[next]["stream"]
	_music_player.volume_db = SILENCE_DB
	_music_player.play(0.0 if next == "boss" else float(_places.get(next, 0.0)))
	_music_player.stream_paused = _music_muted
	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(_music_player, "volume_db", TRACKS[next]["db"], seconds).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if leaving.playing:
		_music_tween.tween_property(leaving, "volume_db", SILENCE_DB, seconds).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		_music_tween.chain().tween_callback(leaving.stop)

func _leave_track() -> void:
	if track != "" and _music_player.playing:
		_places[track] = _music_player.get_playback_position()

func stop_music() -> void:
	_leave_track()
	track = ""
	if _music_tween:
		_music_tween.kill()
	_music_player.stop()
	_old_player.stop()

func toggle_music() -> void:
	_music_muted = not _music_muted
	_music_player.stream_paused = _music_muted
	_old_player.stream_paused = _music_muted
