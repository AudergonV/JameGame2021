class_name LevelEntry
extends Resource
## A level of the [LevelSequence]: its identifier and its scene.

## Identifier of the level, which a teleporter can name in its [code]target_level[/code].
@export var id: StringName
@export var scene: PackedScene
