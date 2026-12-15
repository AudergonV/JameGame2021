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
	CHOICES,  ## A list of names of the [member choices], as many as its bounds tell.
}

## Name of the property, in the level file and on the root node of the scene.
@export var name: StringName
@export var kind := Kind.NUMBER
@export_multiline var description := ""
## Bounds of a number or an integer, or of the number of items of a list.
@export var minimum := -INF
@export var maximum := INF
## For a choice or a list of choices: the names of the level file, each with its value on the
## node.
@export var choices: Dictionary = {}


## The value of the level file for [param value], a value of the node. A choice without a name
## gives null, and so does a list that has one.
func to_data(value: Variant) -> Variant:
	match kind:
		Kind.NUMBER:
			return float(value)
		Kind.INTEGER:
			return int(value)
		Kind.CHOICE:
			return choices.find_key(value)
		Kind.CHOICES:
			var names: Array = value.map(
				func(item: Variant) -> Variant: return choices.find_key(item)
			)
			return names if not null in names else null
		_:
			return String(value)


## Whether [param data], a value of the level file, is within the bounds of a number or an
## integer, or of the number of items of a list. Other values have no bounds.
func is_in_bounds(data: Variant) -> bool:
	if data is Array:
		return minimum <= data.size() and data.size() <= maximum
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
		Kind.CHOICES:
			# The node has an array of the type of its values.
			var values: Array = data.map(func(item: Variant) -> Variant: return choices.get(item))
			return Array(values, typeof(choices.values()[0]), &"", null)
		_:
			return StringName(data)
