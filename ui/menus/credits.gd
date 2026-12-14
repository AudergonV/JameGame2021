extends Control


func _on_back_button_pressed() -> void:
	SceneRouter.load_menu(SceneRouter.TITLE_MENU)
