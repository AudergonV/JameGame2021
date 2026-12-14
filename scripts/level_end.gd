extends Control
## "Thank you for playing" screen, shown after the last level.

@onready var _global: Global = get_node("/root/Global")


## Called at the end of the "default" animation.
func end() -> void:
	_global.restart()
