class_name EntityProperty
extends Resource
## A property that a level file can set on an entity of an [EntityType]. It names an exported
## property of the type's scene, and converts its values to and from the level format.
##
## Its default value is the one of the scene: see [method EntityType.get_default].

## Kind of value, in the level file.
enum Kind {
	NUMBER,  ## A number, between [member minimum] and [member maximum].
	INTEGER,  ## A whole number, between [member minimum] and [member maximum].
	CHOICE,  ## The name of one of the [member choices].
	LEVEL,  ## The identifier of a level of the [LevelSequence], or an empty text.
}

## Name of the property, in the level file and on the root node of the scene.
@export var name: StringName
@export var kind := Kind.NUMBER
@export_multiline var description := ""
## Bounds of a number or an integer.
@export var minimum := -INF
@export var maximum := INF
## For a choice: the names of the level file, each with its value on the node.
@export var choices: Dictionary = {}


## The value of the level file for [param value], a value of the node. A choice without a name
## gives null.
func to_data(value: Variant) -> Variant:
	match kind:
		Kind.NUMBER:
			return float(value)
		Kind.INTEGER:
			return int(value)
		Kind.CHOICE:
			return choices.find_key(value)
		_:
			return String(value)


## Whether [param data], a value of the level file, is within the bounds of a number or an
## integer. Other values have no bounds.
func is_in_bounds(data: Variant) -> bool:
	return not (data is float or data is int) or (minimum <= data and data <= maximum)


## The value of the node for [param data], a value of the level file.
func from_data(data: Variant) -> Variant:
	match kind:
		Kind.NUMBER:
			return float(data)
		Kind.INTEGER:
			return int(data)
		Kind.CHOICE:
			return choices.get(data)
		_:
			return StringName(data)
