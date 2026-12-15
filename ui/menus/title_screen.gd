extends Control

@export var levels_menu: PackedScene
@export var settings_menu: PackedScene
@export var credits_menu: PackedScene


func _on_play_button_pressed() -> void:
	SceneRouter.start_game()


func _on_levels_button_pressed() -> void:
	SceneRouter.load_menu(levels_menu)


func _on_settings_button_pressed() -> void:
	SceneRouter.load_menu(settings_menu)


func _on_credits_button_pressed() -> void:
	SceneRouter.load_menu(credits_menu)


func _on_exit_button_pressed() -> void:
	get_tree().quit()
