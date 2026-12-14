extends Control


func _ready() -> void:
	SceneRouter.back_menu = SceneRouter.PAUSE_MENU


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed(InputActions.PAUSE):
		SceneRouter.set_paused(false)


func _on_resume_button_pressed() -> void:
	SceneRouter.set_paused(false)


func _on_settings_button_pressed() -> void:
	SceneRouter.load_menu("Settings")


func _on_exit_button_pressed() -> void:
	SceneRouter.restart()
