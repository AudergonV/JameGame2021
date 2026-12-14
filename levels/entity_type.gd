class_name EntityType
extends Resource
## A type of entity of the level format, such as [code]slime[/code]: the scene that an entity
## of this type instantiates, and the properties that a level file can set on it.

## Identifier of the type, in the level file.
@export var id: StringName
@export var scene: PackedScene
@export_multiline var description := ""
@export var properties: Array[EntityProperty] = []
## Property of the scene that receives the nodes this entity is linked to, such as the
## [member Switch.targets] of a switch. Empty: the type has no links.
@export var link_property: StringName
## Types of the entities this one can be linked to.
@export var link_types: Array[StringName] = []

## Values of the properties on a new instance of the scene, by name.
var _defaults := {}


func get_property(property_name: StringName) -> EntityProperty:
	for property in properties:
		if property and property.name == property_name:
			return property
	return null


## Value of the property [param property_name] on a new instance of the scene: the value an
## entity has when its level file does not set it.
func get_default(property_name: StringName) -> Variant:
	if _defaults.is_empty() and scene:
		var instance := scene.instantiate()
		for property in properties:
			if property and property.name in instance:
				_defaults[property.name] = instance.get(property.name)
		instance.free()
	return _defaults.get(property_name)
