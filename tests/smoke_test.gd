extends SceneTree
## Smoke test of the whole game: loads every scene, then plays through the levels and menus.
##
## Run it headless from the project folder:
## [codeblock]
## godot --headless --fixed-fps 60 --path . --script tests/smoke_test.gd
## [/codeblock]
## With [code]--fixed-fps 60[/code], the frames follow each other without waiting: the test takes
## a few seconds. Without it, the test runs in real time, for more than two minutes.
## Prints one "CHECK ok" or "CHECK FAIL" line per check and exits with code 1 if any check
## fails (or if the test does not finish in time).
##
## This script only starts the test. Godot compiles it before the names of the autoloads
## exist, so the steps, which use them, are in smoke_test_steps.gd, loaded once they do.


func _initialize() -> void:
	# Before the autoloads are ready: the player's saved settings stay out of the test.
	root.get_node("Settings").save_path = ""
	root.add_child(load("res://tests/smoke_test_steps.gd").new())
