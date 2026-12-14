class_name LevelExporter
## Describes a level as the data of a level file (docs/LEVEL_FORMAT.md): the converse of
## [LevelBuilder].
##
## The level is an instance of a scene that inherits [code]level_base.tscn[/code], such as a
## level made in the Godot editor, or a level built by [LevelBuilder]. Its entities are the
## nodes added to the base. A plain [Node2D] without transform can group some of them: the
## format has no groups, so they become entities named after their path, such as
## [code]Spikes_Spike2[/code].
##
## [member problems] lists what the level holds that the format cannot describe.

## Properties of an entity's node that are not properties of its type.
const _ENTITY_NODE_PROPERTIES: Array[StringName] = [&"position", &"rotation", &"scale"]

var catalog: EntityCatalog
## What the last exported level holds that the format cannot describe.
var problems := PackedStringArray()


func _init(entity_catalog: EntityCatalog = load(EntityCatalog.PATH)) -> void:
	catalog = entity_catalog


## The data of the level file of [param level], whose identifier is [param id] and whose name
## is [param level_name].
func describe(level: Level, id: StringName, level_name: String) -> Dictionary:
	problems.clear()
	var data := {
		"format_version": LevelFile.FORMAT_VERSION,
		"id": String(id),
		"name": level_name,
		"settings": _get_settings(level),
	}

	var layers := []
	for role in LevelBuilder.LAYERS:
		var layer: TileMapLayer = level.get_node(LevelBuilder.LAYERS[role])
		var cells := _get_cells(layer)
		if not cells.is_empty():
			var tileset: Variant = catalog.tilesets.find_key(layer.tile_set)
			if tileset == null:
				problems.append("%s: its tile set is not in the catalog" % layer.name)
			layers.append({"role": role, "tileset": tileset, "cells": cells})
	if not layers.is_empty():
		data.layers = layers

	var nodes: Array[Node2D] = []
	var ids := {}
	var base_names := _get_base_names()
	for child in level.get_children():
		if not child.name in base_names:
			_collect(child, "", nodes, ids)
	var entities := []
	for node in nodes:
		entities.append(_get_entity(node, ids[node]))
	if not entities.is_empty():
		data.entities = entities
	var links := _get_links(nodes, ids)
	if not links.is_empty():
		data.links = links
	return data


func _get_settings(level: Level) -> Dictionary:
	var background_path := level.get_node(^"ParallaxBackground").scene_file_path
	var background: Variant = null
	for key in catalog.backgrounds:
		if catalog.backgrounds[key].resource_path == background_path:
			background = key
	var environment: Variant = catalog.environments.find_key(
		level.get_node(^"WorldEnvironment").environment
	)
	if background == null or environment == null:
		problems.append("the background or the environment is not in the catalog")
	return {
		"spawn": _vector(level.get_node(^"Spawn").position),
		"camera":
		{
			"offset": _vector(level.camera_offset),
			"limit_top": level.camera_limit_top,
			"limit_bottom": level.camera_limit_bottom,
			"drag_left_margin": level.camera_drag_left_margin,
		},
		"background": background,
		"environment": environment,
	}


## The cells of [param layer], sorted by row then by column.
static func _get_cells(layer: TileMapLayer) -> Array:
	var used := layer.get_used_cells()
	used.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x)
	)
	var cells := []
	for cell in used:
		var atlas := layer.get_cell_atlas_coords(cell)
		(
			cells
			. append(
				[
					cell.x,
					cell.y,
					layer.get_cell_source_id(cell),
					atlas.x,
					atlas.y,
					layer.get_cell_alternative_tile(cell),
				]
			)
		)
	return cells


## Adds [param node] to [param nodes] and its identifier to [param ids], or the entities of the
## group [param node].
func _collect(node: Node, prefix: String, nodes: Array[Node2D], ids: Dictionary) -> void:
	var id := prefix + node.name
	if node.scene_file_path.is_empty():
		if node is not Node2D or (node as Node2D).transform != Transform2D.IDENTITY:
			problems.append("%s: only a Node2D without transform can group entities" % id)
			return
		for child in node.get_children():
			_collect(child, id + "_", nodes, ids)
		return
	if catalog.find_scene_type(node.scene_file_path) == null:
		problems.append("%s: %s is not in the entity catalog" % [id, node.scene_file_path])
		return
	if id in ids.values():
		problems.append("%s: two entities have this identifier" % id)
	nodes.append(node)
	ids[node] = id


func _get_entity(node: Node2D, id: String) -> Dictionary:
	var type := catalog.find_scene_type(node.scene_file_path)
	var entity := {"id": id, "type": String(type.id), "position": _vector(node.position)}
	if node.rotation != 0.0:
		entity.rotation = _degrees(node.rotation)
	if node.scale != Vector2.ONE:
		entity.scale = _vector(node.scale)
	var properties := {}
	for property in type.properties:
		var value: Variant = node.get(property.name)
		if value != type.get_default(property.name):
			properties[property.name] = property.to_data(value)
			if properties[property.name] == null:
				problems.append("%s.%s: %s is not a choice" % [id, property.name, value])
	if not properties.is_empty():
		entity.properties = properties
	_check_other_properties(node, id, type)
	return entity


## Adds to [member problems] the properties of [param node] that differ from its scene but
## that its [param type] does not describe.
func _check_other_properties(node: Node2D, id: String, type: EntityType) -> void:
	var fresh := type.scene.instantiate()
	for property in node.get_property_list():
		var property_name: StringName = property.name
		if (
			not property.usage & PROPERTY_USAGE_STORAGE
			or property_name in _ENTITY_NODE_PROPERTIES
			or property_name == &"name"
			or property_name == type.link_property
			or type.get_property(property_name) != null
		):
			continue
		if node.get(property_name) != fresh.get(property_name):
			problems.append("%s.%s: the format cannot describe it" % [id, property_name])
	fresh.free()


func _get_links(nodes: Array[Node2D], ids: Dictionary) -> Array:
	var links := []
	for node in nodes:
		var type := catalog.find_scene_type(node.scene_file_path)
		if type.link_property.is_empty():
			continue
		for target in node.get(type.link_property):
			if ids.has(target):
				links.append({"from": ids[node], "to": ids[target]})
			else:
				problems.append("%s: links to %s, which is not an entity" % [ids[node], target])
	return links


static func _get_base_names() -> Array[StringName]:
	var base: Node = load(LevelBuilder.BASE_SCENE_PATH).instantiate()
	var names: Array[StringName] = []
	for child in base.get_children():
		names.append(child.name)
	base.free()
	return names


## [param value] as the coordinates of the level file, see [method _short].
static func _vector(value: Vector2) -> Array:
	return [_short(value.x), _short(value.y)]


## The number with the fewest decimals that the game stores as [param value]. The game stores
## positions in single precision: 402.591 is stored as 402.591003417969, which is written back
## as 402.591.
static func _short(value: float) -> float:
	for decimals in 10:
		var candidate := String.num(value, decimals).to_float()
		if Vector2(candidate, 0).x == Vector2(value, 0).x:
			return candidate
	return value


## The angle in degrees with the fewest decimals that gives back the angle [param radians] of a
## node.
static func _degrees(radians: float) -> float:
	var degrees := rad_to_deg(radians)
	for decimals in 10:
		var candidate := String.num(degrees, decimals).to_float()
		if Vector2(deg_to_rad(candidate), 0).x == Vector2(radians, 0).x:
			return candidate
	return degrees
