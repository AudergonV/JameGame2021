class_name SceneLoader
extends Node2D
## Holds the current level.


## Replaces the current level with [code]res://levels/level_<id>.tscn[/code], where
## [param id] is in snake_case: [code]"End"[/code] loads [code]level_end.tscn[/code].
func load_level(id: String) -> void:
	clear()
	var level: PackedScene = load("res://levels/level_%s.tscn" % id.to_snake_case())
	add_child(level.instantiate())


func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
