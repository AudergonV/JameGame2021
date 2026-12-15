class_name Mural
extends Switch
## Mural: a switch that is on while the paint tiles under it have the colors of its
## [member pattern], neutral ones included.
##
## Its position is the middle of the cell of its first color. It watches the first row of paint
## tiles below that cell, one tile for each color, and lights a lamp above each tile that is
## right. Each color has its own sign too, to read the mural without the colors.

## Size of a color in the atlas, and width of the edges of the mural around them.
const _CELL := Vector2i(16, 27)
const _EDGE := 4
const _ATLAS := preload("res://assets/sprites/obj/Mural.png")
## How far down the mural looks for its tiles, in cells.
const _MAX_DROP := 10
const _TILE := 16.0
## A lamp of the mural, from the middle of its color.
const _LAMP := Rect2(-3.0, 7.0, 6.0, 3.0)
const _LAMP_COLOR := {false: Color(0.3, 0.17, 0.33), true: Color(0.75, 1.5, 0.8)}
## Line from a lamp to its tile.
const _THREAD_TOP := 15.0
const _THREAD_COLOR := {false: Color(1.0, 0.94, 0.8, 0.14), true: Color(0.65, 1.0, 0.69, 0.5)}

## Colors that the tiles must have, from left to right.
@export var pattern: Array[PaintTiles.PaintColor] = [PaintTiles.PaintColor.BLUE]

## The tile of the first color.
var _first := Vector2i.ZERO
## Whether each tile is right.
var _right: Array[bool] = []

@onready var _layer: PaintLayer = get_tree().get_first_node_in_group(PaintTiles.GROUP)


func _ready() -> void:
	super()
	_sprite.texture = _make_picture()
	_sprite.position.x = (pattern.size() - 1) * _TILE / 2.0
	_light.position.x = _sprite.position.x
	_right.resize(pattern.size())
	if not _find_tiles():
		push_error("%s: no row of %d paint tiles below it" % [get_path(), pattern.size()])
		return
	_layer.cells_changed.connect(_look)
	# The barriers may not be ready yet.
	_look.call_deferred()


## The lamps, and the lines that go down to the tiles.
func _draw() -> void:
	var bottom := (_first.y - _cell().y) * _TILE - _TILE / 2.0 - 4.0
	for i in _right.size():
		var middle := Vector2(i * _TILE, 0.0)
		draw_rect(Rect2(_LAMP.position + middle, _LAMP.size), _LAMP_COLOR[_right[i]])
		draw_line(
			middle + Vector2(0.0, _THREAD_TOP),
			middle + Vector2(0.0, bottom),
			_THREAD_COLOR[_right[i]]
		)


## The colors of the pattern side by side, between the edges.
func _make_picture() -> Texture2D:
	var atlas := _ATLAS.get_image()
	var width := pattern.size() * _CELL.x
	var picture := Image.create_empty(width + 2 * _EDGE, _CELL.y, false, atlas.get_format())
	var edge := Vector2i(_EDGE, _CELL.y)
	picture.blit_rect(atlas, Rect2i(Vector2i.ZERO, edge), Vector2i.ZERO)
	for i in pattern.size():
		var color := Rect2i(Vector2i(_EDGE + pattern[i] * _CELL.x, 0), _CELL)
		picture.blit_rect(atlas, color, Vector2i(_EDGE + i * _CELL.x, 0))
	var right_edge := Vector2i(atlas.get_width() - _EDGE, 0)
	picture.blit_rect(atlas, Rect2i(right_edge, edge), Vector2i(_EDGE + width, 0))
	return ImageTexture.create_from_image(picture)


## Finds the row of tiles it watches. Returns [code]false[/code] if there is none, or if it is too
## short.
func _find_tiles() -> bool:
	for drop in range(1, _MAX_DROP + 1):
		_first = _cell() + Vector2i(0, drop)
		if PaintTiles.get_color(_layer, _first) == PaintTiles.NO_PAINT:
			continue
		return PaintTiles.get_color(_layer, _tile(pattern.size() - 1)) != PaintTiles.NO_PAINT
	return false


## Compares the tiles with the pattern, and turns on or off.
func _look() -> void:
	for i in pattern.size():
		_right[i] = PaintTiles.get_color(_layer, _tile(i)) == pattern[i]
	queue_redraw()
	var done := not false in _right
	if done:
		_timer.stop()
		if not _status:
			_turn_on()
	elif _status and _timer.is_stopped():
		_timer.start(time)


## The tile of the color number [param index].
func _tile(index: int) -> Vector2i:
	return _first + Vector2i(index, 0)


func _cell() -> Vector2i:
	return _layer.local_to_map(_layer.to_local(global_position))
