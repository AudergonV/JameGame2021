class_name LevelEntry
extends Resource
## A level of the [LevelSequence]: its identifier, and its level file or its scene.

## Identifier of the level, which a teleporter can name in its [code]target_level[/code].
@export var id: StringName
## Level file the level is built from, see docs/LEVEL_FORMAT.md.
@export_file("*.json") var data_file: String
## Scene of a level that is not built from a level file, such as the end screen.
@export var scene: PackedScene
## Lasers the player has from the start of the level, on top of the ones picked up before.
@export var lasers: Array[PaintTiles.PaintColor] = []


## A new instance of the level: built from its [member data_file], or from its [member scene].
## Null if neither can give one.
func instantiate() -> Node:
	if not data_file.is_empty():
		return LevelBuilder.new().build_file(data_file)
	return scene.instantiate() if scene else null
