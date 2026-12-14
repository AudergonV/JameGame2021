extends Node
## Tests of the level format (docs/LEVEL_FORMAT.md), started by tests/smoke_test_steps.gd.

## The types of entities of the format, version 1.
const TYPES: Array[StringName] = [
	&"slime", &"spike", &"stand", &"floor_switch", &"wall_switch", &"laser_barrier", &"teleporter"
]
## A level that uses every part of the format.
const FIXTURE_PATH := "res://tests/fixtures/test_level.json"
## The entities of the fixture, in order.
const FIXTURE_ENTITIES: Array[StringName] = [
	&"Stand",
	&"Button",
	&"Barrier",
	&"TiltedBarrier",
	&"WallButton",
	&"Spike",
	&"Slime",
	&"Teleporter"
]

var _test: Node


## Runs the tests. [param test] is the smoke test: its [code]check()[/code] reports each one.
func run(test: Node) -> void:
	_test = test
	var catalog: EntityCatalog = load(EntityCatalog.PATH)
	_check_catalog(catalog)
	for entry in SceneRouter.level_sequence.levels:
		if not entry.data_file.is_empty():
			_check_level_file(entry)
	await _check_builder()
	_check_editing_scene()
	_check_sequence()


## The catalog is valid, has the types of the format, and converts their values both ways.
func _check_catalog(catalog: EntityCatalog) -> void:
	var problems := catalog.get_problems()
	_test.check(problems.is_empty(), "entity catalog valid %s" % [problems])
	var ids := catalog.types.map(func(type: EntityType) -> StringName: return type.id)
	_test.check(ids == TYPES, "entity types %s" % [ids])
	for id in [&"cave"]:
		_test.check(
			(
				catalog.tilesets.get(id) is TileSet
				and catalog.backgrounds.get(id) is PackedScene
				and catalog.environments.get(id) is Environment
			),
			"tileset, background and environment %s" % id
		)

	var wrong := []
	for type in catalog.types:
		for property in type.properties:
			var default: Variant = type.get_default(property.name)
			if property.from_data(property.to_data(default)) != default:
				wrong.append("%s.%s" % [type.id, property.name])
	_test.check(wrong.is_empty(), "catalog converts the defaults both ways %s" % [wrong])
	var stand := catalog.get_type(&"stand").get_property(&"color")
	var slime := catalog.get_type(&"slime").get_property(&"direction")
	_test.check(
		(
			stand.from_data("green") == PaintTiles.PaintColor.GREEN
			and stand.to_data(PaintTiles.PaintColor.RED) == "red"
			and slime.from_data("left") == Vector2.LEFT
			and catalog.get_type(&"slime").get_default(&"patrol_speed") == 40.0
		),
		"catalog choices and defaults"
	)


## The level file of [param entry] is the one the converter writes for the level built from it:
## the builder and the converter keep everything the file holds.
func _check_level_file(entry: LevelEntry) -> void:
	var level := LevelBuilder.new().build_file(entry.data_file)
	var exporter := LevelExporter.new()
	var text := LevelFile.to_text(exporter.describe(level, entry.id, String(entry.id).capitalize()))
	level.free()
	_test.check(
		exporter.problems.is_empty() and text == FileAccess.get_file_as_string(entry.data_file),
		"%s: level file written back the same %s" % [entry.id, exporter.problems]
	)


## A level scene made for the Godot editor holds the same level, and plays alone: it knows its
## identifier in the sequence.
func _check_editing_scene() -> void:
	var level := LevelBuilder.new().build(LevelFile.read(FIXTURE_PATH), true)
	var scene := PackedScene.new()
	var packed := scene.pack(level) == OK
	level.free()
	var copy: Level = scene.instantiate()
	var text := LevelFile.to_text(LevelExporter.new().describe(copy, &"test_level", "Test level"))
	_test.check(
		(
			packed
			and text == FileAccess.get_file_as_string(FIXTURE_PATH)
			and copy.get_meta(LevelSequence.LEVEL_ID_META) == &"test_level"
		),
		"level scene for the editor: same level, with its identifier"
	)
	copy.free()


## The builder makes the level of the fixture, which then plays.
func _check_builder() -> void:
	var level := LevelBuilder.new().build_file(FIXTURE_PATH)
	_test.check(level is Level and level.name == &"TestLevel", "level built from a file")
	_test.check(
		(
			level.get_node("Spawn").position == Vector2(32, -16)
			and level.camera_offset == Vector2(100, -20)
			and level.camera_limit_top == -300
			and level.camera_limit_bottom == 120
			and is_equal_approx(level.camera_drag_left_margin, 0.25)
		),
		"built level: spawn and camera settings"
	)
	var platforms: TileMapLayer = level.get_node("Platforms")
	var landscape: TileMapLayer = level.get_node("Landscape")
	var back: TileMapLayer = level.get_node("BackLandscape")
	_test.check(
		(
			platforms.get_used_cells().size() == 3
			and landscape.get_used_cells().size() == 45
			and back.get_used_cells().size() == 2
			and PaintTiles.get_color(platforms, Vector2i(12, 0)) == PaintTiles.PaintColor.BLUE
			and landscape.get_cell_atlas_coords(Vector2i(23, 1)) == Vector2i(1, 6)
			and (
				landscape.get_cell_alternative_tile(Vector2i(23, 1))
				== TileSetAtlasSource.TRANSFORM_FLIP_H
			)
			and back.get_cell_alternative_tile(Vector2i(3, -3)) == 12288
		),
		"built level: tile layers"
	)

	var entities := level.get_children().slice(-FIXTURE_ENTITIES.size())
	var names := entities.map(func(node: Node) -> StringName: return node.name)
	_test.check(names == FIXTURE_ENTITIES, "built level: entities in order %s" % [names])
	var button: FloorSwitch = level.get_node("Button")
	var wall_button: WallSwitch = level.get_node("WallButton")
	var barrier: LaserBarrier = level.get_node("Barrier")
	var tilted: LaserBarrier = level.get_node("TiltedBarrier")
	var slime: Slime = level.get_node("Slime")
	_test.check(
		(
			level.get_node("Stand").color == PaintTiles.PaintColor.GREEN
			and button.time == 2.5
			and button.scale == Vector2(-1, 1)
			and wall_button.time == 1.0
			and barrier.direction == LaserBarrier.Direction.VERTICAL
			and barrier.length == 64.0
			and tilted.direction == LaserBarrier.Direction.HORIZONTAL
			and tilted.length == 48.0
			and is_equal_approx(tilted.rotation_degrees, 7.5)
			and is_equal_approx(level.get_node("Spike").rotation, PI)
			and slime.direction == Vector2.LEFT
			and slime.patrol_speed == 25.5
			and slime.chase_speed == 60.0
			and level.get_node("Teleporter").target_level == &"level_3"
			and entities.all(func(node: Node) -> bool: return node.owner == level)
		),
		"built level: entity properties, others left at their default"
	)
	_test.check(
		button.targets == [barrier, tilted] and wall_button.targets == [barrier],
		"built level: switches linked to their barriers"
	)

	add_child(level)
	await _test.frames(30)
	var player: Player = level.get_node("Player")
	var camera: Camera2D = level.get_node("Player/Camera2D")
	_test.check(
		(
			player.respawn_point == Vector2(32, -16)
			and player.is_on_floor()
			and camera.position == Vector2(100, -20)
			and camera.limit_top == -300
			and camera.drag_left_margin == level.camera_drag_left_margin
		),
		"built level plays: player on the ground at the spawn point, camera set"
	)
	_test.check(
		(
			button.status_changed.is_connected(barrier.on_switch_changed)
			and button.status_changed.is_connected(tilted.on_switch_changed)
			and barrier.get_node("Laser").points[1] == Vector2(0, 64)
		),
		"built level plays: barriers commanded by their switch"
	)
	level.queue_free()
	await get_tree().process_frame


## A sequence entry can name a level file, and the sequence finds what is wrong in its entries.
func _check_sequence() -> void:
	var entry := LevelEntry.new()
	entry.id = &"test_level"
	entry.data_file = FIXTURE_PATH
	var empty := LevelEntry.new()
	empty.id = &"empty"
	var missing := LevelEntry.new()
	missing.id = &"missing"
	missing.data_file = "res://tests/fixtures/missing.json"
	var sequence := LevelSequence.new()
	sequence.levels.assign([entry, empty, missing])
	var problems := sequence.get_problems()
	(
		_test
		. check(
			(
				problems
				== PackedStringArray(
					[
						"entry 1 needs a level file or a scene",
						"entry 2: no level file res://tests/fixtures/missing.json",
					]
				)
			),
			"sequence problems %s" % [problems]
		)
	)
	var level := sequence.instantiate(&"test_level")
	_test.check(level is Level and level.name == &"TestLevel", "sequence entry built from its file")
	level.free()
