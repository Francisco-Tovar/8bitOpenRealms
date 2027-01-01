extends RefCounted
class_name Settings
## Player settings, kept in user://settings.cfg (the action bar layout lives there too).

const FILE := "user://settings.cfg"
const DEFAULTS := {"music": 0.7, "sounds": 0.9, "fullscreen": false, "mobile": "auto"} # mobile: auto, on or off

static func read(key: String) -> Variant:
	var file := ConfigFile.new()
	file.load(FILE)
	return file.get_value("options", key, DEFAULTS[key])

static func write(key: String, value: Variant) -> void:
	var file := ConfigFile.new()
	file.load(FILE)
	file.set_value("options", key, value)
	file.save(FILE)
	apply(key, value)

static func apply_all() -> void:
	for key: String in DEFAULTS:
		if key != "fullscreen" or read(key): # Leave the window alone unless he asked for fullscreen
			apply(key, read(key))

static func apply(key: String, value: Variant) -> void:
	match key:
		"music", "sounds":
			var bus := AudioServer.get_bus_index("Music" if key == "music" else "SFX")
			if bus >= 0:
				# 1.0 is a little louder than the mix was made for, 0 is silence
				AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.0001, float(value) / 0.8)))
				AudioServer.set_bus_mute(bus, float(value) <= 0.001)
		"mobile":
			TouchControls.set_mode(str(value))
		"fullscreen":
			if DisplayServer.get_name() != "headless":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if value else DisplayServer.WINDOW_MODE_WINDOWED)

## Every hero, the camp, the coffer and the run are gone. Settings stay.
static func erase_progress() -> void:
	WorldManager.clear_session_state()
	SaveManager.erase_all()
	Camp.forget()
	Stash.forget()
	StatBus.selected_character = Job.FIRST
