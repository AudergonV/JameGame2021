extends Control

@onready var _global: Global = get_node("/root/Global")


func _ready() -> void:
	_global.menu.back_menu = "TitleScreen"


func _on_play_button_pressed() -> void:
	_global.menu.clear()
	_global.ui.show()
	_global.scene_loader.load_level("1")


func _on_settings_button_pressed() -> void:
	_global.menu.load_menu("Settings")


func _on_credits_button_pressed() -> void:
	_global.menu.load_menu("Credits")


func _on_exit_button_pressed() -> void:
	get_tree().quit()
