class_name PaintGlow
extends Node2D
## Lights the cave with its paint: a light on each stretch of painted tiles, in the color of the
## paint. The lights follow the layer when the player paints it.

const _GLOW_SCENE := preload("res://lighting/glow.tscn")
const TILE := 16.0
## Tiles of a row that share a light. Fixed groups: a light keeps its place while the player
## paints the tiles around it.
const GROUP := 4
## How far the light goes beyond the tiles, in pixels.
const RADIUS := 52.0
const STRENGTH := 1.5
const HALO := 0.12
## Share of the gap to its target that a light makes up in 1/60 s.
const FADE := 0.12

var _layer: PaintLayer
## The lights, by row, group of columns and color.
var _glows: Dictionary[Vector3i, Glow] = {}
## Strength each light goes to.
var _targets: Dictionary[Vector3i, float] = {}


## Follows the paint of [param layer].
func follow(layer: PaintLayer) -> void:
	_layer = layer
	_layer.cells_changed.connect(_refresh)
	_refresh()
	for key in _glows:
		_glows[key].strength = _targets[key]


func _process(delta: float) -> void:
	var weight := GamePhysics.lerp_weight(FADE, delta)
	for key: Vector3i in _glows.keys():
		var glow := _glows[key]
		glow.strength = lerpf(glow.strength, _targets[key], weight)
		if _targets[key] == 0.0 and glow.strength < 0.01:
			glow.queue_free()
			_glows.erase(key)
			_targets.erase(key)


## Finds the painted tiles again and gives each light its place and the strength to go to.
func _refresh() -> void:
	var groups: Dictionary[Vector3i, Array] = {}
	for cell in _layer.get_used_cells():
		var color := PaintTiles.get_color(_layer, cell)
		if color == PaintTiles.NO_PAINT or color == PaintTiles.PaintColor.NEUTRAL:
			continue
		var key := Vector3i(floori(cell.x / float(GROUP)), cell.y, color)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(cell)
	for key in _targets:
		_targets[key] = 0.0
	for key in groups:
		var cells: Array = groups[key]
		if not _glows.has(key):
			_glows[key] = _add_glow(key.z as PaintTiles.PaintColor)
		_place(_glows[key], cells)
		_targets[key] = STRENGTH * sqrt(cells.size() / float(GROUP))


func _add_glow(color: PaintTiles.PaintColor) -> Glow:
	var glow: Glow = _GLOW_SCENE.instantiate()
	glow.color = PaintPalette.get_type(color).glow_color
	glow.radius = RADIUS
	glow.halo = HALO
	glow.pulse = 0.2
	glow.strength = 0.0
	add_child(glow)
	return glow


## Puts [param glow] on the surface of its [param cells], which are on the same row.
func _place(glow: Glow, cells: Array) -> void:
	var left := INF
	var right := -INF
	var surface := 0
	for cell: Vector2i in cells:
		left = minf(left, cell.x * TILE)
		right = maxf(right, (cell.x + 1) * TILE)
		surface += _surface(cell)
	var row: int = cells[0].y
	var y := (row + 0.5) * TILE + signi(surface) * TILE / 2.0
	glow.stretch(Vector2(left, y), Vector2(right, y))


## The side of the paint on [param cell]: 1 for a ceiling, painted on its bottom by the first row
## of the atlas, -1 for a floor, painted on its top.
func _surface(cell: Vector2i) -> int:
	return 1 if _layer.get_cell_atlas_coords(cell).y == 0 else -1
