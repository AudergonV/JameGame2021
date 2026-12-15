extends Node
## Plays the puzzle rooms of levels/room_sequence.tres, which are not in the levels of the game.
##
## Run the scene with F6 in the editor, or from the project folder, with the room to start from:
## [codeblock]
## godot --path . tools/play_rooms.tscn -- room_3
## [/codeblock]
## The rooms follow each other, with the HUD and the menus of the game. After the last one, the
## title screen comes back and starts the first one again.

const _ROOMS := preload("res://levels/room_sequence.tres")
const _MAIN := preload("res://main/main.tscn")

## Room to start from, unless the command line names one.
@export var first_room := &"room_1"


func _ready() -> void:
	SceneRouter.level_sequence = _ROOMS
	add_child(_MAIN.instantiate())
	var args := OS.get_cmdline_user_args()
	var room := StringName(args[0]) if not args.is_empty() else first_room
	if _ROOMS.has_level(room):
		SceneRouter.clear_menu()
		SceneRouter.load_level(room)
	else:
		push_error("No room %s in %s" % [room, _ROOMS.resource_path])
