extends Control


func _ready() -> void:
	SceneRouter.back_menu = SceneRouter.TITLE_MENU


func _on_play_button_pressed() -> void:
	SceneRouter.start_game()


func _on_settings_button_pressed() -> void:
	SceneRouter.load_menu("Settings")


func _on_credits_button_pressed() -> void:
	SceneRouter.load_menu("Credits")


func _on_exit_button_pressed() -> void:
	get_tree().quit()
