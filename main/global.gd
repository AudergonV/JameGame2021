class_name Global
extends Node
## Main scene: holds the game state shared by every level and menu.
##
## Other nodes reach it with [code]get_node("/root/Global")[/code].

var sfx_volume := 1.0
var global_volume := 1.0
var music_volume := 1.0
## Added to the vertical velocity of the player and the slimes every physics frame.
var gravity_scale := 10

var _weapons: Array[bool] = [false, false, false, false]
var _weapon_unlocked := false

@onready var ui: UI = $UI
@onready var scene_loader: SceneLoader = $SceneLoader
@onready var menu: Menu = $Menu


func _ready() -> void:
	menu.load_menu("TitleScreen")
	set_fullscreen(true)
	set_music_volume(0.3)
	set_global_volume(0.7)
	set_sfx_volume(1.0)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed(InputActions.PAUSE) and menu.get_child_count() == 0:
		toggle_pause(true)


func set_music_volume(volume: float) -> void:
	music_volume = volume
	_update_volume()


func set_global_volume(volume: float) -> void:
	global_volume = volume
	_update_volume()


func set_sfx_volume(volume: float) -> void:
	sfx_volume = volume
	_update_volume()


## Gives (or takes back) the laser [param weapon], from 1 to 4.
func toggle_weapon(weapon: int, status := true) -> void:
	if status:
		_weapon_unlocked = true
	_weapons[weapon - 1] = status


func is_weapon_enabled(weapon: int) -> bool:
	return _weapons[weapon - 1]


func is_weapon_unlocked() -> bool:
	return _weapon_unlocked


func set_fullscreen(fullscreen: bool) -> void:
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func toggle_pause(pause: bool) -> void:
	get_tree().paused = pause
	if pause:
		menu.load_menu("Pause")
	else:
		menu.clear()


## Goes back to the title screen. The lasers picked up are lost.
func restart() -> void:
	# Leaving from the pause menu: the next game must not start paused.
	get_tree().paused = false
	scene_loader.clear()
	menu.load_menu("TitleScreen")
	_weapons = [false, false, false, false]
	_weapon_unlocked = false


func _update_volume() -> void:
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("Master", global_volume)
	_set_bus_volume("SFX", sfx_volume)


static func _set_bus_volume(bus: String, linear: float) -> void:
	var db := linear_to_db(linear) if linear > 0.0 else -144.0
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), db)
