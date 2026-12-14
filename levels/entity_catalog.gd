class_name EntityCatalog
extends Resource
## Everything a level file names by an identifier: the types of entities, the tile sets, the
## backgrounds and the environments. See docs/LEVEL_FORMAT.md.
##
## The level builder, the level converter and a level editor share this description. A new
## type of object needs its scene and an [EntityType] here.

const PATH := "res://levels/entity_catalog.tres"

@export var types: Array[EntityType] = []
@export var tilesets: Dictionary[StringName, TileSet] = {}
## Scenes of the backgrounds: a [ParallaxBackground] each.
@export var backgrounds: Dictionary[StringName, PackedScene] = {}
@export var environments: Dictionary[StringName, Environment] = {}


## The type [param id], or null if the catalog has no such type.
func get_type(id: StringName) -> EntityType:
	for type in types:
		if type and type.id == id:
			return type
	return null


## The type whose scene is the file [param path], or null.
func find_scene_type(path: String) -> EntityType:
	for type in types:
		if type and type.scene and type.scene.resource_path == path:
			return type
	return null


## Describes what is wrong in the catalog: empty or repeated types, missing scenes, properties
## that their scene does not have or whose default value is out of bounds, wrong links.
func get_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	var seen := {}
	for i in types.size():
		var type := types[i]
		if type == null or type.id.is_empty():
			problems.append("type %d is empty or has no identifier" % i)
			continue
		if seen.has(type.id):
			problems.append("type %s is repeated" % type.id)
		seen[type.id] = true
		if type.scene == null:
			problems.append("%s has no scene" % type.id)
			continue
		problems.append_array(_get_type_problems(type))
	return problems


func _get_type_problems(type: EntityType) -> PackedStringArray:
	var problems := PackedStringArray()
	var instance := type.scene.instantiate()
	for property in type.properties:
		if property == null or not property.name in instance:
			problems.append("%s: %s is not a property of its scene" % [type.id, property])
			continue
		var default: Variant = type.get_default(property.name)
		var data: Variant = property.to_data(default)
		if data == null:
			problems.append("%s.%s: its default is not a choice" % [type.id, property.name])
		elif not property.is_in_bounds(data):
			problems.append("%s.%s: its default is out of bounds" % [type.id, property.name])
	if not type.link_property.is_empty():
		if not instance.get(type.link_property) is Array:
			problems.append("%s: %s is not a list of its scene" % [type.id, type.link_property])
		for link_type in type.link_types:
			if get_type(link_type) == null:
				problems.append("%s: links to an unknown type %s" % [type.id, link_type])
	instance.free()
	return problems
