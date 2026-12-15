class_name TerrainShadows
extends Node2D
## Makes the rock of the level stop the light: casts the shadows of its tiles.
##
## An occluder runs along each straight side of the rock, [constant DEPTH] pixels inside it: the
## rim of the rock is lit, and what is behind stays dark.

const TILE := 16.0
## How deep the light enters the rock, in pixels: the width of its rim.
const DEPTH := 9.0


## Builds the occluders of the solid tiles of [param layers], which share the same grid.
func build(layers: Array[TileMapLayer]) -> void:
	var solid: Dictionary[Vector2i, bool] = {}
	for layer in layers:
		for cell in layer.get_used_cells():
			if _is_solid(layer.get_cell_tile_data(cell)):
				solid[cell] = true
	for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		_add_side(solid, side)


## Adds the occluders of the sides of the rock that face [param side].
func _add_side(solid: Dictionary[Vector2i, bool], side: Vector2i) -> void:
	# The direction to follow the side: right for a horizontal side, down for a vertical one.
	var along := Vector2i(absi(side.y), absi(side.x))
	for cell in solid:
		if not _is_exposed(solid, cell, side) or _is_exposed(solid, cell - along, side):
			continue
		# This cell is the first one of the side.
		var last := cell
		while _is_exposed(solid, last + along, side):
			last += along
		var edge := Vector2(side) * (TILE / 2.0 - DEPTH)
		var start := _center(cell) + edge - Vector2(along) * _reach(solid, cell - along)
		var end := _center(last) + edge + Vector2(along) * _reach(solid, last + along)
		if (end - start).dot(Vector2(along)) > 0.0:
			_add_occluder(start, end)


## How far the occluder goes from the center of the cell at its end: less at a corner of the
## rock, as [param next] is empty, and more where the rock goes on.
func _reach(solid: Dictionary[Vector2i, bool], next: Vector2i) -> float:
	return TILE / 2.0 + (DEPTH if solid.has(next) else -DEPTH)


func _add_occluder(start: Vector2, end: Vector2) -> void:
	var polygon := OccluderPolygon2D.new()
	polygon.closed = false
	polygon.polygon = PackedVector2Array([start, end])
	var occluder := LightOccluder2D.new()
	occluder.occluder = polygon
	add_child(occluder)


static func _is_exposed(solid: Dictionary[Vector2i, bool], cell: Vector2i, side: Vector2i) -> bool:
	return solid.has(cell) and not solid.has(cell + side)


static func _is_solid(tile: TileData) -> bool:
	return tile.get_collision_polygons_count(0) + tile.get_collision_polygons_count(1) > 0


static func _center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * TILE
