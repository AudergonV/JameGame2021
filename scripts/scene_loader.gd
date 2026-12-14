class_name SceneLoader
extends Node2D
## Holds the current level.


## Replaces the current level with [code]res://scenes/levels/Level<id>.tscn[/code].
func load_level(id: String) -> void:
	clear()
	var level: PackedScene = load("res://scenes/levels/Level%s.tscn" % id)
	add_child(level.instantiate())


func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
