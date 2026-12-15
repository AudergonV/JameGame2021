extends Control
## Choice of the level to start: one button for each level of the [LevelSequence].

@export var button_scene: PackedScene

@onready var _buttons: VBoxContainer = %LevelButtons


func _ready() -> void:
	for entry in SceneRouter.level_sequence.levels:
		# The end screen is a scene, not a level file.
		if entry.data_file.is_empty():
			continue
		var button: Button = button_scene.instantiate()
		button.text = "Level %d" % (_buttons.get_child_count() + 1)
		button.pressed.connect(SceneRouter.start_game.bind(entry.id))
		_buttons.add_child(button)


func _on_back_button_pressed() -> void:
	SceneRouter.go_back()
