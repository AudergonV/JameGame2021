extends Node
## Tests of the level format (docs/LEVEL_FORMAT.md), started by tests/smoke_test_steps.gd.

## The types of entities of the format, version 4.
const TYPES: Array[StringName] = [
	&"slime",
	&"blotter",
	&"spike",
	&"stand",
	&"floor_switch",
	&"wall_switch",
	&"laser_barrier",
	&"teleporter",
	&"mirror",
	&"glass",
	&"mural",
	&"facet"
]
## The puzzle rooms, which are not in the levels of the game.
const ROOMS := preload("res://levels/room_sequence.tres")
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
	&"Teleporter",
	&"Blotter",
	&"Mirror",
	&"Glass",
	&"Mural",
	&"Facet"
]

var _test: Node


## Runs the tests. [param test] is the smoke test: its [code]check()[/code] reports each one.
func run(test: Node) -> void:
	_test = test
	var catalog: EntityCatalog = load(EntityCatalog.PATH)
	_check_catalog(catalog)
	for entry: LevelEntry in SceneRouter.level_sequence.levels + ROOMS.levels:
		if not entry.data_file.is_empty():
			_check_level_file(entry.data_file, entry.id)
	_check_level_file(FIXTURE_PATH, &"test_level")
	_check_validator()
	_check_migrations()
	_check_invalid_file()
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


## The level file at [param path], of the level [param id], is valid. Read then written again,
## it gives the same text, which reads as the same data. And it is the file the converter writes
## for the level built from it: the builder and the converter keep everything it holds.
func _check_level_file(path: String, id: StringName) -> void:
	var text := FileAccess.get_file_as_string(path)
	var data := LevelFile.read(path)
	var problems := LevelValidator.new().validate(data)
	_test.check(problems.is_empty(), "%s: level file valid %s" % [id, problems])
	var written := LevelFile.to_text(data)
	_test.check(
		written == text and JSON.parse_string(written) == data,
		"%s: level file read, written and read again the same" % id
	)
	var level := LevelBuilder.new().build(data)
	var exporter := LevelExporter.new()
	var described := exporter.describe(level, id, data.name)
	level.free()
	var exported_problems := exporter.problems + LevelValidator.new().validate(described)
	_test.check(
		exported_problems.is_empty() and LevelFile.to_text(described) == text,
		"%s: level built then converted back to the same file %s" % [id, exported_problems]
	)


## The validator gives a clear message for each problem of a level file.
func _check_validator() -> void:
	var validator := LevelValidator.new()
	var cases := [
		[
			func(data: Dictionary) -> void: data.entities[0].type = "lever",
			[
				(
					'entities[0] (Stand).type: unknown type "lever" (known: slime, blotter, spike, '
					+ "stand, floor_switch, wall_switch, laser_barrier, teleporter, mirror, glass, "
					+ "mural, facet)"
				)
			]
		],
		[func(data: Dictionary) -> void: data.settings.erase("spawn"), ["settings.spawn: missing"]],
		[
			func(data: Dictionary) -> void: data.entities[1].properties.time = 0,
			["entities[1] (Button).properties.time: 0 is out of bounds: at least 0.05"]
		],
		[
			func(data: Dictionary) -> void: data.entities[1].properties.colour = 1,
			[
				(
					"entities[1] (Button).properties.colour: unknown property of floor_switch "
					+ "(known: time, hold)"
				)
			]
		],
		[
			func(data: Dictionary) -> void: data.entities[0].properties.color = "pink",
			[
				(
					'entities[0] (Stand).properties.color: "pink" is not one of the choices '
					+ "(blue, green, purple, red)"
				)
			]
		],
		[
			func(data: Dictionary) -> void: data.entities[7].properties.target_level = "level_9",
			[
				(
					'entities[7] (Teleporter).properties.target_level: unknown level "level_9", '
					+ "see res://levels/level_sequence.tres"
				)
			]
		],
		[
			func(data: Dictionary) -> void: data.links[2].to = "Nowhere",
			['links[2].to: no entity "Nowhere"']
		],
		[
			func(data: Dictionary) -> void: data.links.append({"from": "Slime", "to": "Barrier"}),
			["links[4]: a slime cannot command a laser_barrier"]
		],
		[
			func(data: Dictionary) -> void: data.links.append({"from": "Button", "to": "Barrier"}),
			["links[4]: the link from Button to Barrier is repeated"]
		],
		[
			func(data: Dictionary) -> void: data.format_version = 5,
			["format_version: version 5 is newer than this game, which reads up to version 4"]
		],
		[
			func(data: Dictionary) -> void: data.id = "Level 1",
			['id: "Level 1": expected lowercase letters, digits and _']
		],
		[func(data: Dictionary) -> void: data.settings.zoom = 2, ["settings.zoom: unknown field"]],
		[
			func(data: Dictionary) -> void: data.layers[2].role = "paint",
			["layers[2].role: a second paint layer"]
		],
		[
			func(data: Dictionary) -> void: data.layers[0].cells[0][3] = 99,
			["layers[0].cells[0]: the source 0 has no tile (99, 0)"]
		],
		[
			func(data: Dictionary) -> void: data.layers[1].cells.append([0, 0, 0, 2, 3, 0]),
			["layers[1].cells[45]: the cell (0, 0) is already used"]
		],
		[
			func(data: Dictionary) -> void: data.entities[5].id = "Stand",
			['entities[5] (Stand).id: "Stand" is repeated']
		],
		[
			func(data: Dictionary) -> void: data.entities[5].id = "Player",
			['entities[5] (Player).id: "Player" is the name of a node of the base scene']
		],
		[
			func(data: Dictionary) -> void: data.entities[6].position = ["a", 0],
			['entities[6] (Slime).position: ["a", 0]: expected [x, y]']
		],
		[
			func(data: Dictionary) -> void: data.entities[11].properties.pattern = [],
			["entities[11] (Mural).properties.pattern: 0 items is out of bounds: at least 1"]
		],
		[
			func(data: Dictionary) -> void: data.entities[11].properties.pattern = "red",
			['entities[11] (Mural).properties.pattern: "red": expected a list']
		],
		[
			func(data: Dictionary) -> void: data.entities[11].properties.pattern[1] = "pink",
			[
				(
					'entities[11] (Mural).properties.pattern[1]: "pink" is not one of the choices '
					+ "(neutral, blue, green, purple, red)"
				)
			]
		],
	]
	var fixture := LevelFile.read(FIXTURE_PATH)
	var wrong := []
	for case in cases:
		var data := fixture.duplicate(true)
		case[0].call(data)
		var problems := validator.validate(data)
		if problems != PackedStringArray(case[1]):
			wrong.append(problems)
	_test.check(wrong.is_empty(), "validator messages %s" % [wrong])


## Migrations bring a level file to the current version, one version after the other.
func _check_migrations() -> void:
	var fixture := LevelFile.read(FIXTURE_PATH)
	var migrations := LevelMigrations.new()
	_test.check(
		(
			migrations.steps.size() == LevelFile.FORMAT_VERSION - 1
			and migrations.migrate(fixture) == fixture
		),
		"no migration of a file of the current version"
	)
	# Versions 2 to 4 added objects: an older file only changes its version.
	var version_1 := fixture.duplicate(true)
	version_1.format_version = 1
	_test.check(
		(
			LevelValidator.new().validate(version_1).size() == 1
			and LevelFile.to_text(migrations.migrate(version_1)) == LevelFile.to_text(fixture)
			and version_1.format_version == 1
		),
		"migration from version 1: same level, in the current version"
	)
	# A format at version 3, whose version 2 renamed "name" to "title" and whose version 3 added
	# "meta".
	migrations.version = 3
	migrations.steps.assign([_rename_name, _add_meta])
	var from_1 := migrations.migrate(version_1)
	var from_2 := migrations.migrate({"format_version": 2, "title": "T"})
	var newer := {"format_version": 4}
	_test.check(
		(
			from_1.format_version == 3
			and from_1.title == "Test level"
			and not from_1.has("name")
			and from_1.meta == {"migrated_from": 2}
			and version_1.name == "Test level"
			and from_2 == {"format_version": 3, "title": "T", "meta": {"migrated_from": 2}}
			and migrations.migrate(newer) == newer
		),
		"migrations from versions 1 and 2 to version 3"
	)


func _rename_name(data: Dictionary) -> Dictionary:
	data.title = data.name
	data.erase("name")
	return data


func _add_meta(data: Dictionary) -> Dictionary:
	data.meta = {"migrated_from": data.format_version}
	return data


## The builder refuses a file that is not valid.
func _check_invalid_file() -> void:
	var path := "user://invalid_level.json"
	var data := LevelFile.read(FIXTURE_PATH)
	data.entities[0].type = "lever"
	LevelFile.write(data, path)
	print("The next ERROR is expected: the test builds a level file that is not valid.")
	var level := LevelBuilder.new().build_file(path)
	DirAccess.remove_absolute(path)
	_test.check(level == null, "invalid level file not built")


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
	var blotter: Blotter = level.get_node("Blotter")
	var mirror: Mirror = level.get_node("Mirror")
	var glass: TintedGlass = level.get_node("Glass")
	var mural: Mural = level.get_node("Mural")
	var facet: Facet = level.get_node("Facet")
	_test.check(
		(
			level.get_node("Stand").color == PaintTiles.PaintColor.GREEN
			and button.time == 2.5
			and button.hold == 0.5
			and wall_button.time == 1.0
			and button.scale == Vector2(-1, 1)
			and barrier.direction == LaserBarrier.Direction.VERTICAL
			and barrier.length == 64.0
			and tilted.direction == LaserBarrier.Direction.HORIZONTAL
			and tilted.length == 48.0
			and is_equal_approx(tilted.rotation_degrees, 7.5)
			and is_equal_approx(level.get_node("Spike").rotation, PI)
			and slime.direction == Vector2.LEFT
			and slime.patrol_speed == 25.5
			and slime.chase_speed == 60.0
			and blotter.drink_time == 1.5
			and blotter.capacity == 2
			and blotter.digest_time == 4.0
			and is_equal_approx(blotter.rotation, PI)
			and mirror.length == 80.0
			and is_equal_approx(mirror.rotation_degrees, 45.0)
			and glass.color == PaintTiles.PaintColor.PURPLE
			and glass.length == 48.0
			and mural.pattern == [0, 4, 1]
			and facet.direction == Vector2.LEFT
			and facet.speed == 24.0
			and facet.dazzle_time == 0.75
			and level.get_node("Teleporter").target_level == &"level_3"
			and entities.all(func(node: Node) -> bool: return node.owner == level)
		),
		"built level: entity properties, others left at their default"
	)
	_test.check(
		(
			button.targets == [barrier, tilted]
			and wall_button.targets == [barrier]
			and mural.targets == [tilted]
		),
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
