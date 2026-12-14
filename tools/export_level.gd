extends SceneTree
## Writes the level file (docs/LEVEL_FORMAT.md) of a level scene made or changed in the Godot
## editor: a scene made by tools/import_level.gd, or a scene that inherits levels/level_base.tscn.
##
## Run it headless from the project folder, with pairs of a scene and of the level file to write:
## [codeblock]
## godot --headless --path . --script tools/export_level.gd -- \
##     levels/editing/my_level.tscn levels/data/my_level.json
## [/codeblock]
## The identifier of the level is the name of its file, here [code]my_level[/code], and its name
## is made from it. The tool stops on what the format cannot describe and on what is not valid,
## and exits with code 1.
## tools/import_level.gd makes a scene from a level file.
##
## Godot compiles this script before the names of the autoloads exist, so it loads the classes of
## the game, which use them, once they do.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args.size() % 2 != 0:
		printerr("Give pairs of a level scene and of a level file.")
		quit(1)
		return
	var exporter: Object = load("res://levels/level_exporter.gd").new()
	var validator: Object = load("res://levels/level_validator.gd").new()
	var level_file: Script = load("res://levels/level_file.gd")
	for i in range(0, args.size(), 2):
		var scene_path := ProjectSettings.localize_path(args[i])
		var file_path := ProjectSettings.localize_path(args[i + 1])
		var scene := load(scene_path) as PackedScene
		var level := scene.instantiate() if scene else null
		if level == null or level.get_script() != load("res://levels/level.gd"):
			printerr("%s is not a level scene" % scene_path)
			quit(1)
			return
		var id := file_path.get_file().get_basename()
		var data: Dictionary = exporter.describe(level, id, id.capitalize())
		level.free()
		var problems: PackedStringArray = exporter.problems + validator.validate(data)
		if not problems.is_empty():
			printerr("%s:\n  %s" % [scene_path, "\n  ".join(problems)])
			quit(1)
			return
		var error: Error = level_file.write(data, file_path)
		if error != OK:
			printerr("Cannot write %s: %s" % [file_path, error_string(error)])
			quit(1)
			return
		print("%s -> %s" % [scene_path, file_path])
	quit()
