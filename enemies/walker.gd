class_name Walker
extends CharacterBody2D
## Something that walks on the floor, and that the paint it walks on changes, see
## [method PaintEffect.on_walker]: a [Slime] or a [Facet].
##
## Its position is the middle of the tile-sized space in front of its floor. At each physics
## frame, it calls [method _steer] then [method _walk], and it decides for itself where to turn
## back.

## Seconds of fall after which the walker is lost: with its gravity reversed, it can leave the
## level by the top, where there is no out-of-zone area.
const _MAX_FALL_TIME := 3.0
## From the position of the walker to a point inside the tile it walks on, in pixels.
const _FLOOR_REACH := 12.0

@export var direction := Vector2.RIGHT

## Walking speed, times the normal one: the blue paint raises it.
var speed_factor := 1.0
## Stuck to the red paint: the walker stops in the middle of its tile, until it is repainted.
var stuck := false
## Direction of the gravity: 1 down, -1 up, after the purple paint.
var gravity := 1.0

## Bouncing on the spot, on the green paint.
var _bouncing := false
var _fall_time := 0.0
## Middle of the tile the walker is on, where it stops when it is stuck.
var _tile_x := 0.0

@onready var _platforms: TileMapLayer = get_tree().get_first_node_in_group(PaintTiles.GROUP)


## Leaves the floor at [param speed] and stays above its tile, until it lands on another paint.
func bounce(speed: float) -> void:
	_bouncing = true
	velocity.y = -speed * gravity


## Reverses the gravity: the walker falls to the ceiling and walks there, upside down.
func reverse_gravity() -> void:
	gravity = -gravity
	up_direction = -up_direction
	velocity.y = 0.0
	_turn_over()


## Called when the gravity is reversed: turns the nodes of the scene upside down.
func _turn_over() -> void:
	pass


## Whether the paint keeps the walker on its tile.
func _is_held() -> bool:
	return stuck or _bouncing


## Sets the velocity to walk at [param speed], in px/s, as the paint allows it.
func _steer(speed: float, delta: float) -> void:
	speed *= speed_factor
	velocity.y += gravity * GamePhysics.GRAVITY * delta
	if stuck:
		velocity.x = clampf((_tile_x - global_position.x) / delta, -speed, speed)
	elif _bouncing:
		velocity.x = 0.0
	else:
		velocity.x = direction.x * speed


## Moves, then applies the effect of the paint it walks on.
func _walk(delta: float) -> void:
	move_and_slide()
	if is_on_floor():
		_fall_time = 0.0
		_apply_paint()
	else:
		_fall_time += delta
		if _fall_time > _MAX_FALL_TIME:
			queue_free()


func _apply_paint() -> void:
	_bouncing = false
	var paint := _floor_paint()
	_tile_x = _platforms.to_global(_platforms.map_to_local(_floor_cell())).x
	for other in PaintPalette.get_types():
		if other != paint:
			other.effect.reset_walker(self)
	if paint:
		paint.effect.on_walker(self)


## Returns the paint of the floor [param offset] pixels to the right of the walker, or
## [code]null[/code].
func _floor_paint(offset := 0.0) -> PaintType:
	var color := PaintTiles.get_color(_platforms, _floor_cell(offset))
	return PaintPalette.get_type(color as PaintTiles.PaintColor)


func _floor_cell(offset := 0.0) -> Vector2i:
	var point := global_position - up_direction * _FLOOR_REACH + Vector2(offset, 0.0)
	return _platforms.local_to_map(_platforms.to_local(point))
