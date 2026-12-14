extends SceneTree
## Makes a level scene from a level file (docs/LEVEL_FORMAT.md), to change the level in the Godot
## editor.
##
## Run it headless from the project folder, with pairs of a level file and of the scene to write:
## [codeblock]
## godot --headless --path . --script tools/import_level.gd -- \
##     levels/data/level_1.json levels/editing/level_1.tscn
## [/codeblock]
## Once the level is changed, tools/export_level.gd writes its level file again. The scene is
## only a way to edit the level: the game reads the level file, and git ignores levels/editing/.
## Started alone with F6, the scene plays the level, then the next ones.
##
## The scene holds a copy of the nodes of the base scene rather than inheriting it:
## [method PackedScene.pack] does not write inherited scenes outside the editor. The exporter only
## reads the spawn point, the camera settings and the tile layers of these nodes.
##
## Godot compiles this script before the names of the autoloads exist, so it loads the classes of
## the game, which use them, once they do.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args.size() % 2 != 0:
		printerr("Give pairs of a level file and of a level scene.")
		quit(1)
		return
	var builder: Object = load("res://levels/level_builder.gd").new()
	for i in range(0, args.size(), 2):
		var file_path := ProjectSettings.localize_path(args[i])
		var scene_path := ProjectSettings.localize_path(args[i + 1])
		var data: Dictionary = builder.load_file(file_path)
		if data.is_empty():
			quit(1)
			return
		var level: Node = builder.build(data, true)
		var scene := PackedScene.new()
		var error := scene.pack(level)
		level.free()
		if error == OK:
			error = DirAccess.make_dir_recursive_absolute(scene_path.get_base_dir())
		if error == OK:
			error = ResourceSaver.save(scene, scene_path)
		if error != OK:
			printerr("Cannot write %s: %s" % [scene_path, error_string(error)])
			quit(1)
			return
		print("%s -> %s" % [file_path, scene_path])
	quit()
