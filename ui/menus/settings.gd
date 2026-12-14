extends Control

const _FULLSCREEN_MODES := [
	DisplayServer.WINDOW_MODE_FULLSCREEN,
	DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
]

@onready var _music_slider: Slider = %MusicSlider
@onready var _sfx_slider: Slider = %SFXSlider
@onready var _global_slider: Slider = %GlobalSlider
@onready var _fullscreen: CheckBox = %Fullscreen


func _ready() -> void:
	_music_slider.value = Settings.music_volume
	_sfx_slider.value = Settings.sfx_volume
	_global_slider.value = Settings.global_volume
	_fullscreen.set_pressed_no_signal(DisplayServer.window_get_mode() in _FULLSCREEN_MODES)


## Saves the settings when the menu closes, whatever closes it.
func _exit_tree() -> void:
	Settings.save_to_file()


func _on_back_button_pressed() -> void:
	SceneRouter.load_menu(SceneRouter.back_menu)


func _on_fullscreen_toggled(toggled_on: bool) -> void:
	Settings.set_fullscreen(toggled_on)


func _on_music_slider_value_changed(value: float) -> void:
	Settings.set_music_volume(value)


func _on_sfx_slider_value_changed(value: float) -> void:
	Settings.set_sfx_volume(value)


func _on_global_slider_value_changed(value: float) -> void:
	Settings.set_global_volume(value)
