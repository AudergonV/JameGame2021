extends Control
## "Thank you for playing" screen, shown after the last level.


## Called at the end of the "default" animation.
func end() -> void:
	SceneRouter.restart()
