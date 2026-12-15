class_name PaintTiles
## Paintable platform tiles of the cave tile set.
##
## In the atlas, the paint tiles are 5 blocks of 3x2 tiles side by side, one block per
## [enum PaintColor], in that order. A repainted tile keeps its place in its block.

## Paint colors, in the order of their blocks in the atlas.
enum PaintColor {
	NEUTRAL,  ## No effect.
	BLUE,  ## Speed: run faster.
	GREEN,  ## Jump: bounce higher.
	PURPLE,  ## Gravity: jumping reverses the gravity.
	RED,  ## Sticky: sticks the player to the ceiling.
}

## Group of the paintable [TileMapLayer] of each level.
const GROUP := &"paint_platforms"
## Returned by [method get_color] for cells without a paint tile.
const NO_PAINT := -1
## Atlas source of the paint tiles in the tile set.
const SOURCE_ID := 0
const BLOCK_SIZE := Vector2i(3, 2)


## Returns the [enum PaintColor] of the tile at [param cell], or [constant NO_PAINT].
static func get_color(layer: TileMapLayer, cell: Vector2i) -> int:
	if layer.get_cell_source_id(cell) != SOURCE_ID:
		return NO_PAINT
	var coords := layer.get_cell_atlas_coords(cell)
	if coords.y >= BLOCK_SIZE.y or coords.x >= BLOCK_SIZE.x * PaintColor.size():
		return NO_PAINT
	@warning_ignore("integer_division")
	return coords.x / BLOCK_SIZE.x


## Paints with [param color] the tile hit at [param point] (global position) on a surface
## facing [param normal]. Returns [code]false[/code] if there is no paint tile there or if it
## already has this color.
static func paint_hit(layer: TileMapLayer, point: Vector2, normal: Vector2, color: int) -> bool:
	# Half a pixel into the surface is inside the tile that was hit.
	var cell := layer.local_to_map(layer.to_local(point - normal * 0.5))
	return set_color(layer, cell, color)


## Gives the paint tile at [param cell] the [param color]. Returns [code]false[/code] if there is
## no paint tile there or if it already has this color.
static func set_color(layer: TileMapLayer, cell: Vector2i, color: int) -> bool:
	var current := get_color(layer, cell)
	if current == NO_PAINT or current == color:
		return false
	var coords := layer.get_cell_atlas_coords(cell)
	coords.x = color * BLOCK_SIZE.x + coords.x % BLOCK_SIZE.x
	layer.set_cell(cell, SOURCE_ID, coords, layer.get_cell_alternative_tile(cell))
	return true
