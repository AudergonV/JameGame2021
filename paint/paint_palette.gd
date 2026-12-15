class_name PaintPalette
## The paint types of the game, one per color of [enum PaintTiles.PaintColor] but
## [constant PaintTiles.PaintColor.NEUTRAL].
##
## A new color needs an entry in the enum, a block in the atlas, a [PaintType] in
## [code]paint/types/[/code] and a line here.

const TYPES: Array[PaintType] = [
	preload("res://paint/types/blue.tres"),
	preload("res://paint/types/green.tres"),
	preload("res://paint/types/purple.tres"),
	preload("res://paint/types/red.tres"),
]


## Returns [constant TYPES]. The player and the slimes use this method: the constant loads the
## effects, which need their classes, so reading it from these classes is a cyclic reference.
static func get_types() -> Array[PaintType]:
	return TYPES


## Returns the paint type of [param color], or [code]null[/code] for
## [constant PaintTiles.PaintColor.NEUTRAL].
static func get_type(color: PaintTiles.PaintColor) -> PaintType:
	for paint_type in TYPES:
		if paint_type.color == color:
			return paint_type
	return null
