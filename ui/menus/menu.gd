class_name Menu
extends CanvasLayer
## Shows one menu at a time. Keeps running while the game is paused.

## Menu the settings screen goes back to.
var back_menu := ""


## Replaces the current menu with [code]res://ui/menus/<menu_name>.tscn[/code], where
## [param menu_name] is in snake_case: [code]"TitleScreen"[/code] loads
## [code]title_screen.tscn[/code].
func load_menu(menu_name: String) -> void:
	clear()
	var menu_scene: PackedScene = load("res://ui/menus/%s.tscn" % menu_name.to_snake_case())
	add_child(menu_scene.instantiate())


func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
