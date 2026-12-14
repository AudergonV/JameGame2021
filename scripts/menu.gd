class_name Menu
extends CanvasLayer
## Shows one menu at a time. Keeps running while the game is paused.

## Menu the settings screen goes back to.
var back_menu := ""


## Replaces the current menu with [code]res://scenes/menu/<menu_name>.tscn[/code].
func load_menu(menu_name: String) -> void:
	clear()
	var menu_scene: PackedScene = load("res://scenes/menu/%s.tscn" % menu_name)
	add_child(menu_scene.instantiate())


func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
