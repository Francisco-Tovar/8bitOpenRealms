extends Node

var _sfx_pool : Array[AudioStreamPlayer] = []
var _pool_size : int = 32
var _last_player_idx : int = 0
var _music_player: AudioStreamPlayer
var _music_muted: bool = false

# Preload assets
var sfx_player_shoot = load("res://src/Assets/sound/playershoot.wav")
var sfx_enemy_shoot = load("res://src/Assets/sound/enemyshoot.wav")
var sfx_hit = load("res://src/Assets/sound/enemyHit.wav")
var sfx_box_break = load("res://src/Assets/sound/boxbreak.wav")

var sfx_potion = load("res://src/Assets/sound/potion.wav")
var sfx_pickup = load("res://src/Assets/sound/pickupCoin.wav")
var sfx_dash = load("res://src/Assets/sound/dash.wav")
var sfx_relic = load("res://src/Assets/relicpickup.wav")
var sfx_sword_swing = load("res://src/Assets/sound/swordswing.wav")
var bgm_track = load("res://src/Assets/BGM/robloxeur-pixel-245147.mp3")

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	
	# Initialize music player
	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)
	_music_player.stream = bgm_track
	_music_player.volume_db = -10.0
	_music_player.finished.connect(play_music)
	# Music playback will be triggered by WorldManager/Scenes to avoid lobby music
	
	# Initialize pool of audio players for SFX
	for i in range(_pool_size):
		var player = AudioStreamPlayer.new()
		add_child(player)
		_sfx_pool.append(player)

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			toggle_music()

func toggle_music():
	_music_muted = !_music_muted
	if _music_muted:
		_music_player.stream_paused = true
	else:
		_music_player.stream_paused = false

func play_music():
	if _music_player and not _music_player.playing:
		_music_player.play()
		_music_muted = false
		_music_player.stream_paused = false

func stop_music():
	if _music_player:
		_music_player.stop()

func _get_idle_player() -> AudioStreamPlayer:
	# 1. Search for an available player starting from last index
	for i in range(_pool_size):
		var idx = (i + _last_player_idx) % _pool_size
		var player = _sfx_pool[idx]
		if not player.playing:
			_last_player_idx = (idx + 1) % _pool_size
			player.volume_db = 0.0
			player.pitch_scale = 1.0
			return player
			
	# 2. If all are busy, force override using round-robin
	_last_player_idx = (_last_player_idx + 1) % _pool_size
	var p = _sfx_pool[_last_player_idx]
	p.stop() # Force stop current sound to restart
	p.volume_db = 0.0
	p.pitch_scale = 1.0
	return p

func play_player_shoot():
	var p = _get_idle_player()
	p.stream = sfx_player_shoot
	p.pitch_scale = randf_range(0.8, 1.25)
	p.play()

func play_enemy_shoot():
	var p = _get_idle_player()
	p.stream = sfx_enemy_shoot
	p.pitch_scale = randf_range(0.8, 1.25)
	p.play()

func play_hit():
	var p = _get_idle_player()
	p.stream = sfx_hit
	p.volume_db = -8.0 # Lower volume to avoid ear fatigue
	# Randomize pitch to make it sound "modular" and less repetitive
	p.pitch_scale = randf_range(0.85, 1.3)
	p.play()

func play_potion():
	var p = _get_idle_player()
	p.stream = sfx_potion
	p.play()

func play_pickup():
	var p = _get_idle_player()
	p.stream = sfx_pickup
	p.play()

func play_dash():
	var p = _get_idle_player()
	p.stream = sfx_dash
	p.play()

func play_relic():
	var p = _get_idle_player()
	p.stream = sfx_relic
	p.play()

func play_sword_swing():
	var p = _get_idle_player()
	p.stream = sfx_sword_swing
	p.pitch_scale = randf_range(0.8, 1.25)
	p.play()

func play_tactile_clack():
	# Keep legacy for compatibility but could use pickup sound
	play_pickup()

func play_box_break():
	var p = _get_idle_player()
	p.stream = sfx_box_break
	p.pitch_scale = randf_range(0.85, 1.15)
	p.play()
