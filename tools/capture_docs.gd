extends SceneTree
## Regenerates the screenshots of docs/images/ by driving the game.
##
## It needs a window, so do not pass [code]--headless[/code]:
## [codeblock]
## godot --path . --script tools/capture_docs.gd
## [/codeblock]
## The game runs windowed in 1280x720. The level maps are stitched from several captures,
## then scaled down and annotated.
##
## This script only starts the tool. Godot compiles it before the names of the autoloads
## exist, so the steps, which use them, are in capture_docs_steps.gd, loaded once they do.


func _initialize() -> void:
	# Before the autoloads are ready: the player's saved settings stay out of the captures, and
	# the game stays windowed, so every capture has the size of the window.
	var settings := root.get_node("Settings")
	settings.save_path = ""
	settings.fullscreen = false
	root.add_child(load("res://tools/capture_docs_steps.gd").new())
