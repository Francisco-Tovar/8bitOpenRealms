extends Node

var _sfx_pool : Array[AudioStreamPlayer] = []
var _pool_size : int = 8

func _ready():
    # Initialize basic pool of audio players for UI/overlap sounds
    for i in range(_pool_size):
        var player = AudioStreamPlayer.new()
        add_child(player)
        _sfx_pool.append(player)

func play_tactile_clack():
    # Placeholder: Look for a free player
    for player in _sfx_pool:
        if not player.playing:
            # player.stream = preload("res://assets/sfx/clack.wav") # wait for real asset
            # player.play()
            print("AudioManager: [PLAY TACTILE CLACK]")
            return
