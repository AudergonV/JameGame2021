extends Control

@onready var _global: Global = get_node("/root/Global")


func _ready() -> void:
	_global.menu.back_menu = "Pause"


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed(InputActions.PAUSE):
		_global.toggle_pause(false)


func _on_resume_button_pressed() -> void:
	_global.toggle_pause(false)


func _on_settings_button_pressed() -> void:
	_global.menu.load_menu("Settings")


func _on_exit_button_pressed() -> void:
	_global.restart()
