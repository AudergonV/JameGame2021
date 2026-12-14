extends Control

@onready var _global: Global = get_node("/root/Global")


func _on_back_button_pressed() -> void:
	_global.menu.load_menu("TitleScreen")
