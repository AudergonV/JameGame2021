extends Node
## Player settings: sound volumes and full screen, saved between two launches.

## Linear volume of the music bus, from 0 to 1.
var music_volume := 0.3
## Linear volume of the sound effects bus, from 0 to 1.
var sfx_volume := 1.0
## Linear volume of the master bus, from 0 to 1.
var global_volume := 0.7
var fullscreen := true
## File of the saved settings. The tests and the tools empty it before this autoload is ready,
## so they neither read nor change the player's settings.
var save_path := "user://settings.cfg"


func _ready() -> void:
	load_from_file()
	_update_volumes()
	set_fullscreen(fullscreen)


## Reads the settings from [member save_path]. Missing values keep their current value.
func load_from_file() -> void:
	var file := ConfigFile.new()
	if save_path.is_empty() or file.load(save_path) != OK:
		return
	music_volume = file.get_value("audio", "music_volume", music_volume)
	sfx_volume = file.get_value("audio", "sfx_volume", sfx_volume)
	global_volume = file.get_value("audio", "global_volume", global_volume)
	fullscreen = file.get_value("display", "fullscreen", fullscreen)


func save_to_file() -> void:
	if save_path.is_empty():
		return
	var file := ConfigFile.new()
	file.set_value("audio", "music_volume", music_volume)
	file.set_value("audio", "sfx_volume", sfx_volume)
	file.set_value("audio", "global_volume", global_volume)
	file.set_value("display", "fullscreen", fullscreen)
	if file.save(save_path) != OK:
		push_warning("Could not save the settings to %s." % save_path)


func set_music_volume(volume: float) -> void:
	music_volume = volume
	_update_volumes()


func set_sfx_volume(volume: float) -> void:
	sfx_volume = volume
	_update_volumes()


func set_global_volume(volume: float) -> void:
	global_volume = volume
	_update_volumes()


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func _update_volumes() -> void:
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("Master", global_volume)
	_set_bus_volume("SFX", sfx_volume)


static func _set_bus_volume(bus: String, linear: float) -> void:
	var db := linear_to_db(linear) if linear > 0.0 else -144.0
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), db)
