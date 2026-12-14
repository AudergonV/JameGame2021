extends Node
## Tests of the level format (docs/LEVEL_FORMAT.md), started by tests/smoke_test_steps.gd.

## The types of entities of the format, version 1.
const TYPES: Array[StringName] = [
	&"slime", &"spike", &"stand", &"floor_switch", &"wall_switch", &"laser_barrier", &"teleporter"
]
## Properties of an entity that are not properties of its type.
const TRANSFORM: Array[StringName] = [&"position", &"rotation", &"scale"]

var _test: Node


## Runs the tests. [param test] is the smoke test: its [code]check()[/code] reports each one.
func run(test: Node) -> void:
	_test = test
	var catalog: EntityCatalog = load(EntityCatalog.PATH)
	_check_catalog(catalog)
	for entry in SceneRouter.level_sequence.levels:
		if entry.scene.get_state().get_node_instance(0):
			_check_level_scene(catalog, entry)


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


## Each object of the level scene of [param entry] has a type in [param catalog], and the scene
## only sets the properties of its type.
func _check_level_scene(catalog: EntityCatalog, entry: LevelEntry) -> void:
	var state := entry.scene.get_state()
	var unknown := []
	for i in state.get_node_count():
		var scene := state.get_node_instance(i)
		if i == 0 or scene == null:
			continue
		var type := catalog.find_scene_type(scene.resource_path)
		var path := state.get_node_path(i)
		if type == null:
			unknown.append("%s (%s)" % [path, scene.resource_path])
			continue
		for j in state.get_node_property_count(i):
			var property_name := state.get_node_property_name(i, j)
			if property_name in TRANSFORM or property_name == type.link_property:
				continue
			var property := type.get_property(property_name)
			var value: Variant = state.get_node_property_value(i, j)
			var data: Variant = property.to_data(value) if property else null
			if data == null or not property.is_in_bounds(data):
				unknown.append("%s.%s = %s" % [path, property_name, value])
	_test.check(unknown.is_empty(), "%s: objects described by the catalog %s" % [entry.id, unknown])
