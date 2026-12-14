class_name LevelBuilder
## Builds a level from the data of a level file (docs/LEVEL_FORMAT.md).
##
## The level starts as an instance of [code]level_base.tscn[/code]. The builder fills its tile
## layers, adds the entities with their properties, links the switches to their barriers, and
## sets the spawn point, the camera, the background and the environment. The level is not in
## the tree yet: its nodes get ready when it is added.

const BASE_SCENE_PATH := "res://levels/level_base.tscn"
## Node of the base scene for each role of tile layer.
const LAYERS := {
	"paint": ^"Platforms",
	"terrain": ^"Landscape",
	"decor": ^"BackLandscape",
}

var catalog: EntityCatalog


func _init(entity_catalog: EntityCatalog = load(EntityCatalog.PATH)) -> void:
	catalog = entity_catalog


## The level of the file at [param path], or null if the file cannot be read or is not valid.
func build_file(path: String) -> Level:
	var data := load_file(path)
	return build(data) if not data.is_empty() else null


## The data of the level file at [param path], brought to the current version of the format and
## validated. Empty, with an error for each problem, if it cannot be read or is not valid.
func load_file(path: String) -> Dictionary:
	var data := LevelFile.read(path)
	if data.is_empty():
		return {}
	data = LevelMigrations.new().migrate(data)
	var problems := LevelValidator.new(catalog).validate(data)
	for problem in problems:
		push_error("%s: %s" % [path, problem])
	return data if problems.is_empty() else {}


## Names of the nodes of the base scene, which the entities cannot take.
static func get_base_names() -> Array[StringName]:
	var base: Node = load(BASE_SCENE_PATH).instantiate()
	var names: Array[StringName] = []
	for child in base.get_children():
		names.append(child.name)
	base.free()
	return names


## The level described by [param data], the content of a valid level file (see
## [method load_file]). With
## [param for_editor], the level can be saved as a scene that inherits the base scene, to be
## changed in the Godot editor.
func build(data: Dictionary, for_editor := false) -> Level:
	var edit_state := PackedScene.GEN_EDIT_STATE_DISABLED
	if for_editor:
		edit_state = PackedScene.GEN_EDIT_STATE_MAIN_INHERITED
	var level: Level = load(BASE_SCENE_PATH).instantiate(edit_state)
	level.name = String(data.id).to_pascal_case()
	level.set_meta(LevelSequence.LEVEL_ID_META, StringName(data.id))
	_apply_settings(level, data.settings)
	for layer in data.get("layers", []):
		_fill_layer(level.get_node(LAYERS[layer.role]), layer)
	var entities := {}
	for entity in data.get("entities", []):
		var node := _create_entity(entity)
		level.add_child(node)
		node.owner = level
		entities[entity.id] = node
	for link in data.get("links", []):
		var source: Node = entities[link.from]
		var type := catalog.find_scene_type(source.scene_file_path)
		var targets: Array = source.get(type.link_property)
		targets.append(entities[link.to])
	return level


func _apply_settings(level: Level, settings: Dictionary) -> void:
	var spawn: Marker2D = level.get_node(^"Spawn")
	spawn.position = _vector(settings.spawn)
	var camera: Dictionary = settings.get("camera", {})
	if camera.has("offset"):
		level.camera_offset = _vector(camera.offset)
	if camera.has("limit_top"):
		level.camera_limit_top = int(camera.limit_top)
	if camera.has("limit_bottom"):
		level.camera_limit_bottom = int(camera.limit_bottom)
	if camera.has("drag_left_margin"):
		level.camera_drag_left_margin = camera.drag_left_margin
	var environment: WorldEnvironment = level.get_node(^"WorldEnvironment")
	environment.environment = catalog.environments[settings.environment]
	_set_background(level, catalog.backgrounds[settings.background])


## Replaces the background of the base scene with [param background], unless it is the same.
func _set_background(level: Level, background: PackedScene) -> void:
	var current := level.get_node(^"ParallaxBackground")
	if current.scene_file_path == background.resource_path:
		return
	var replacement := background.instantiate()
	replacement.name = current.name
	current.add_sibling(replacement)
	replacement.owner = level
	level.remove_child(current)
	current.free()


func _fill_layer(layer: TileMapLayer, data: Dictionary) -> void:
	layer.tile_set = catalog.tilesets[data.tileset]
	for cell in data.cells:
		layer.set_cell(
			Vector2i(int(cell[0]), int(cell[1])),
			int(cell[2]),
			Vector2i(int(cell[3]), int(cell[4])),
			int(cell[5])
		)


func _create_entity(data: Dictionary) -> Node2D:
	var type := catalog.get_type(data.type)
	var node: Node2D = type.scene.instantiate()
	node.name = data.id
	node.position = _vector(data.position)
	node.rotation = deg_to_rad(data.get("rotation", 0.0))
	node.scale = _vector(data.get("scale", [1, 1]))
	var properties: Dictionary = data.get("properties", {})
	for property_name in properties:
		var property := type.get_property(property_name)
		node.set(property.name, property.from_data(properties[property_name]))
	return node


static func _vector(data: Array) -> Vector2:
	return Vector2(data[0], data[1])
