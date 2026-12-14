extends Control

const _FULLSCREEN_MODES := [
	DisplayServer.WINDOW_MODE_FULLSCREEN,
	DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
]

@onready var _global: Global = get_node("/root/Global")
@onready var _music_slider: Slider = $GridContainer/PanelContainer/MusicSlider
@onready var _sfx_slider: Slider = $GridContainer/PanelContainer2/SFXSlider
@onready var _global_slider: Slider = $GridContainer/PanelContainer3/GlobalSlider
@onready var _fullscreen: CheckBox = $GridContainer/Fullscreen


func _ready() -> void:
	_music_slider.value = _global.music_volume
	_sfx_slider.value = _global.sfx_volume
	_global_slider.value = _global.global_volume
	_fullscreen.set_pressed_no_signal(DisplayServer.window_get_mode() in _FULLSCREEN_MODES)


func _on_back_button_pressed() -> void:
	_global.menu.load_menu(_global.menu.back_menu)


func _on_fullscreen_toggled(toggled_on: bool) -> void:
	_global.set_fullscreen(toggled_on)


func _on_music_slider_value_changed(value: float) -> void:
	_global.set_music_volume(value)


func _on_sfx_slider_value_changed(value: float) -> void:
	_global.set_sfx_volume(value)


func _on_global_slider_value_changed(value: float) -> void:
	_global.set_global_volume(value)
