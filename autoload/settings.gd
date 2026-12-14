extends Node
## Player settings: sound volumes and full screen.

## Linear volume of the music bus, from 0 to 1.
var music_volume := 0.3
## Linear volume of the sound effects bus, from 0 to 1.
var sfx_volume := 1.0
## Linear volume of the master bus, from 0 to 1.
var global_volume := 0.7
var fullscreen := true


func _ready() -> void:
	_update_volumes()
	set_fullscreen(fullscreen)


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
