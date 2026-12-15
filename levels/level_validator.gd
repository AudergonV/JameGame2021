class_name LevelValidator
## Checks the data of a level file against docs/LEVEL_FORMAT.md, the [EntityCatalog] and the
## [LevelSequence], with a clear message for each problem.
##
## [LevelBuilder] only builds valid data. A level editor can check what it writes with
## [method validate].

## Fields of the objects of the format: true for a required field.
const _LEVEL_FIELDS := {
	"format_version": true,
	"id": true,
	"name": false,
	"settings": true,
	"layers": false,
	"entities": false,
	"links": false,
	"meta": false,
}
const _SETTINGS_FIELDS := {"spawn": true, "camera": false, "background": true, "environment": true}
const _CAMERA_FIELDS := {
	"offset": false, "limit_top": false, "limit_bottom": false, "drag_left_margin": false
}
const _LAYER_FIELDS := {"role": true, "tileset": true, "cells": true}
const _ENTITY_FIELDS := {
	"id": true,
	"type": true,
	"position": true,
	"rotation": false,
	"scale": false,
	"properties": false
}
const _LINK_FIELDS := {"from": true, "to": true}
## Values of the alternative of a cell: an alternative tile, plus the flags of its transform.
const _ALTERNATIVE_LIMIT := 1 << 15
const _TRANSFORM_FLAGS := (
	TileSetAtlasSource.TRANSFORM_FLIP_H
	| TileSetAtlasSource.TRANSFORM_FLIP_V
	| TileSetAtlasSource.TRANSFORM_TRANSPOSE
)

var catalog: EntityCatalog
## Sequence whose levels a teleporter can name. Null: any level identifier is accepted.
var sequence: LevelSequence

var _problems := PackedStringArray()
var _level_id := RegEx.create_from_string("^[a-z0-9_]+$")
var _entity_id := RegEx.create_from_string("^[A-Za-z_][A-Za-z0-9_]*$")
## Names of the nodes of the base scene, which no entity can take.
var _reserved_ids: Array[StringName] = []


func _init(
	entity_catalog: EntityCatalog = load(EntityCatalog.PATH),
	level_sequence: LevelSequence = load(LevelSequence.PATH),
) -> void:
	catalog = entity_catalog
	sequence = level_sequence


## The problems of [param data], the content of a level file, each one as
## [code]where: what[/code]. Empty if the data is valid.
func validate(data: Dictionary) -> PackedStringArray:
	_problems = PackedStringArray()
	if _reserved_ids.is_empty():
		_reserved_ids = LevelBuilder.get_base_names()
	_check_fields(data, _LEVEL_FIELDS, "")
	_check_version(data.get("format_version"))
	var id: Variant = data.get("id")
	if id != null and not (id is String and _level_id.search(id)):
		_add("id", "%s: expected lowercase letters, digits and _" % _show(id))
	if data.has("name") and data.name is not String:
		_add("name", "expected a text")
	if data.has("meta") and data.meta is not Dictionary:
		_add("meta", "expected an object")
	if _is_object(data, "settings", "settings"):
		_check_settings(data.settings)

	var layers := _get_list(data, "layers")
	var roles := {}
	for i in layers.size():
		_check_layer(layers[i], "layers[%d]" % i, roles)
	var entities := _get_list(data, "entities")
	var types := {}
	for i in entities.size():
		_check_entity(entities[i], "entities[%d]" % i, types)
	var links := _get_list(data, "links")
	var seen_links := {}
	for i in links.size():
		_check_link(links[i], "links[%d]" % i, types, seen_links)
	return _problems


func _check_version(version: Variant) -> void:
	if version == null:
		return
	if not _is_integer(version) or version < 1:
		_add("format_version", "%s: expected a whole number from 1" % _show(version))
	elif version > LevelFile.FORMAT_VERSION:
		_add(
			"format_version",
			(
				"version %d is newer than this game, which reads up to version %d"
				% [version, LevelFile.FORMAT_VERSION]
			)
		)
	elif version < LevelFile.FORMAT_VERSION:
		_add("format_version", "version %d must first be migrated (LevelMigrations)" % version)


func _check_settings(settings: Dictionary) -> void:
	_check_fields(settings, _SETTINGS_FIELDS, "settings")
	if settings.has("spawn"):
		_check_vector(settings.spawn, "settings.spawn")
	if _is_object(settings, "camera", "settings.camera"):
		var camera: Dictionary = settings.camera
		_check_fields(camera, _CAMERA_FIELDS, "settings.camera")
		if camera.has("offset"):
			_check_vector(camera.offset, "settings.camera.offset")
		for limit in ["limit_top", "limit_bottom"]:
			if camera.has(limit) and not _is_integer(camera[limit]):
				_add(
					"settings.camera." + limit, "%s: expected a whole number" % _show(camera[limit])
				)
		if camera.has("drag_left_margin"):
			_check_number(camera.drag_left_margin, "settings.camera.drag_left_margin", 0.0, 1.0)
	_check_name(
		settings.get("background"), catalog.backgrounds, "settings.background", "background"
	)
	_check_name(
		settings.get("environment"), catalog.environments, "settings.environment", "environment"
	)


func _check_layer(layer: Variant, where: String, roles: Dictionary) -> void:
	if layer is not Dictionary:
		_add(where, "expected an object")
		return
	_check_fields(layer, _LAYER_FIELDS, where)
	var role: Variant = layer.get("role")
	if role != null:
		if not (role is String and LevelBuilder.LAYERS.has(role)):
			_add(
				where + ".role",
				(
					"unknown role %s (known: %s)"
					% [_show(role), ", ".join(PackedStringArray(LevelBuilder.LAYERS.keys()))]
				)
			)
		elif roles.has(role):
			_add(where + ".role", "a second %s layer" % role)
		roles[role] = true
	var tileset: Variant = layer.get("tileset")
	_check_name(tileset, catalog.tilesets, where + ".tileset", "tileset")
	var tile_set: TileSet = catalog.tilesets.get(StringName(tileset)) if tileset is String else null
	var cells: Variant = layer.get("cells")
	if cells != null and cells is not Array:
		_add(where + ".cells", "expected a list")
	elif cells != null:
		var used := {}
		for i in cells.size():
			_check_cell(cells[i], "%s.cells[%d]" % [where, i], tile_set, used)


func _check_cell(cell: Variant, where: String, tile_set: TileSet, used: Dictionary) -> void:
	if not (cell is Array and cell.size() == 6 and cell.all(_is_integer)):
		_add(
			where,
			(
				"%s: expected 6 whole numbers [x, y, source, atlas_x, atlas_y, alternative]"
				% _show(cell)
			)
		)
		return
	var position := Vector2i(int(cell[0]), int(cell[1]))
	if used.has(position):
		_add(where, "the cell (%d, %d) is already used" % [position.x, position.y])
	used[position] = true
	if tile_set == null:
		return
	var source_id := int(cell[2])
	var atlas := Vector2i(int(cell[3]), int(cell[4]))
	var alternative := int(cell[5])
	var source: TileSetAtlasSource = null
	if tile_set.has_source(source_id):
		source = tile_set.get_source(source_id) as TileSetAtlasSource
	if source == null:
		_add(where, "the tileset has no atlas source %d" % source_id)
	elif not source.has_tile(atlas):
		_add(where, "the source %d has no tile (%d, %d)" % [source_id, atlas.x, atlas.y])
	elif (
		alternative < 0
		or alternative >= _ALTERNATIVE_LIMIT
		or not source.has_alternative_tile(atlas, alternative & ~_TRANSFORM_FLAGS)
	):
		_add(where, "the tile (%d, %d) has no alternative %d" % [atlas.x, atlas.y, alternative])


func _check_entity(entity: Variant, where: String, types: Dictionary) -> void:
	if entity is not Dictionary:
		_add(where, "expected an object")
		return
	var id: Variant = entity.get("id")
	if id is String:
		where += " (%s)" % id
	_check_fields(entity, _ENTITY_FIELDS, where)
	if id != null:
		if not (id is String and _entity_id.search(id)):
			_add(where + ".id", "%s: expected a letter or _, then letters, digits or _" % _show(id))
		elif StringName(id) in _reserved_ids:
			_add(where + ".id", "%s is the name of a node of the base scene" % _show(id))
		elif types.has(id):
			_add(where + ".id", "%s is repeated" % _show(id))
	var type: EntityType = null
	var type_id: Variant = entity.get("type")
	if type_id != null:
		type = catalog.get_type(StringName(type_id)) if type_id is String else null
		if type == null:
			var known := catalog.types.map(
				func(known_type: EntityType) -> String: return String(known_type.id)
			)
			_add(
				where + ".type",
				(
					"unknown type %s (known: %s)"
					% [_show(type_id), ", ".join(PackedStringArray(known))]
				)
			)
	if id is String and not types.has(id):
		types[id] = type
	if entity.has("position"):
		_check_vector(entity.position, where + ".position")
	if entity.has("rotation"):
		_check_number(entity.rotation, where + ".rotation")
	if entity.has("scale"):
		_check_vector(entity.scale, where + ".scale")
	if _is_object(entity, "properties", where + ".properties") and type:
		for property_name in entity.properties:
			_check_property(
				type,
				property_name,
				entity.properties[property_name],
				"%s.properties.%s" % [where, property_name]
			)


func _check_property(
	type: EntityType, property_name: String, value: Variant, where: String
) -> void:
	var property := type.get_property(property_name)
	if property == null:
		var known := type.properties.map(
			func(known: EntityProperty) -> String: return String(known.name)
		)
		_add(
			where,
			(
				"unknown property of %s (known: %s)"
				% [type.id, ", ".join(PackedStringArray(known)) if known else "none"]
			)
		)
		return
	match property.kind:
		EntityProperty.Kind.NUMBER:
			_check_number(value, where, property.minimum, property.maximum)
		EntityProperty.Kind.INTEGER:
			if not _is_integer(value):
				_add(where, "%s: expected a whole number" % _show(value))
			else:
				_check_number(value, where, property.minimum, property.maximum)
		EntityProperty.Kind.CHOICE:
			_check_choice(value, property, where)
		EntityProperty.Kind.CHOICES:
			if value is not Array:
				_add(where, "%s: expected a list" % _show(value))
				return
			if not property.is_in_bounds(value):
				var bounds := _get_bounds(property.minimum, property.maximum)
				_add(where, "%d items is out of bounds: %s" % [value.size(), bounds])
			for i in value.size():
				_check_choice(value[i], property, "%s[%d]" % [where, i])
		EntityProperty.Kind.LEVEL:
			if value is not String:
				_add(where, "%s: expected a level identifier" % _show(value))
			elif not value.is_empty() and sequence and not sequence.has_level(value):
				_add(where, "unknown level %s, see %s" % [_show(value), LevelSequence.PATH])


func _check_choice(value: Variant, property: EntityProperty, where: String) -> void:
	if value is String and property.choices.has(value):
		return
	var names := ", ".join(PackedStringArray(property.choices.keys()))
	_add(where, "%s is not one of the choices (%s)" % [_show(value), names])


func _check_link(link: Variant, where: String, types: Dictionary, seen: Dictionary) -> void:
	if link is not Dictionary:
		_add(where, "expected an object")
		return
	_check_fields(link, _LINK_FIELDS, where)
	for end in ["from", "to"]:
		if link.has(end) and not types.has(link[end]):
			_add("%s.%s" % [where, end], "no entity %s" % _show(link[end]))
	var source: EntityType = types.get(link.get("from"))
	var target: EntityType = types.get(link.get("to"))
	if source == null or target == null:
		return
	if not target.id in source.link_types:
		_add(where, "a %s cannot command a %s" % [source.id, target.id])
	elif seen.has([link.from, link.to]):
		_add(where, "the link from %s to %s is repeated" % [link.from, link.to])
	seen[[link.from, link.to]] = true


## Reports the required [param fields] missing from [param object], and its unknown fields.
func _check_fields(object: Dictionary, fields: Dictionary, where: String) -> void:
	for field in fields:
		if fields[field] and not object.has(field):
			_add(_join(where, field), "missing")
	for field in object:
		if not fields.has(field):
			_add(_join(where, field), "unknown field")


func _check_name(value: Variant, known: Dictionary, where: String, what: String) -> void:
	if value != null and not (value is String and known.has(StringName(value))):
		var names := PackedStringArray(known.keys())
		_add(where, "unknown %s %s (known: %s)" % [what, _show(value), ", ".join(names)])


func _check_vector(value: Variant, where: String) -> void:
	if not (value is Array and value.size() == 2 and value.all(_is_number)):
		_add(where, "%s: expected [x, y]" % _show(value))


func _check_number(value: Variant, where: String, minimum := -INF, maximum := INF) -> void:
	if not _is_number(value):
		_add(where, "%s: expected a number" % _show(value))
	elif value < minimum or value > maximum:
		_add(where, "%s is out of bounds: %s" % [_show(value), _get_bounds(minimum, maximum)])


static func _get_bounds(minimum: float, maximum: float) -> String:
	if maximum == INF:
		return "at least %s" % _show(minimum)
	if minimum == -INF:
		return "at most %s" % _show(maximum)
	return "from %s to %s" % [_show(minimum), _show(maximum)]


func _is_object(object: Dictionary, field: String, where: String) -> bool:
	if not object.has(field):
		return false
	if object[field] is not Dictionary:
		_add(where, "expected an object")
		return false
	return true


func _get_list(object: Dictionary, field: String) -> Array:
	if not object.has(field):
		return []
	if object[field] is not Array:
		_add(field, "expected a list")
		return []
	return object[field]


func _add(where: String, what: String) -> void:
	_problems.append("%s: %s" % [where, what])


static func _join(where: String, field: String) -> String:
	return field if where.is_empty() else "%s.%s" % [where, field]


static func _is_number(value: Variant) -> bool:
	return value is float or value is int


static func _is_integer(value: Variant) -> bool:
	return value is int or (value is float and value == floorf(value) and absf(value) < 1e15)


## [param value] as in a level file.
static func _show(value: Variant) -> String:
	return LevelFile.to_json(value)
