extends Node2D
## Targeted tests of the paint effects on the player, started by tests/smoke_test_steps.gd.
##
## Each test builds a room: a floor of paint tiles, sometimes a ceiling, and a player. The player
## is driven with the input actions, and only what can be seen is measured: position, speed,
## direction of the gravity, contact with the floor.
##
## The expected values were measured on the code of the effects before they left player.gd
## (step 5.4 of the roadmap): the effects must keep them.

const PLAYER_SCENE := preload("res://player/player.tscn")
const TILE_SET := preload("res://assets/tilesets/cave_tile_set.tres")
## Width of the rooms, in tiles.
const ROOM_WIDTH := 200
## The physics may differ in the last digits from one machine to another.
const POSITION_TOLERANCE := 0.5
const SPEED_TOLERANCE := 1.0
## Largest share by which a measure at another frame rate may differ from its value at 60.
const FRAME_RATE_TOLERANCE := 0.1

## Expected values, measured before step 5.4: speeds in pixels per second, heights in pixels.
const RUN_SPEED := 150.0
const BLUE_RUN_SPEED := 404.3791
const GREEN_BOUNCE := 130.0742
const CEILING_STAND_Y := -64.9375
const STUCK_Y := -32.8620

## Prints the measures instead of checking them, to measure the expected values again.
var measure := false

var _test: Node
var _room: Node2D
var _player: Player


## Runs the tests. [param test] is the smoke test: its [code]check()[/code] reports each one.
func run(test: Node) -> void:
	_test = test
	await _check_blue()
	await _check_green()
	await _check_purple()
	await _check_red()
	await _check_purple_then_green()
	await _check_frame_rate()


## Blue: the player runs faster.
func _check_blue() -> void:
	var speed: float = await _run_speed(PaintTiles.PaintColor.NEUTRAL)
	var blue_speed: float = await _run_speed(PaintTiles.PaintColor.BLUE)
	_expect("run speed", speed, RUN_SPEED, SPEED_TOLERANCE)
	_expect("run speed on blue", blue_speed, BLUE_RUN_SPEED, SPEED_TOLERANCE)


## Green: the player bounces, higher after a longer fall.
func _check_green() -> void:
	var bounce: float = await _bounce_height(PaintTiles.PaintColor.NEUTRAL)
	_test.check(absf(bounce) < POSITION_TOLERANCE, "no bounce on a neutral floor (%.2f)" % bounce)
	var green_bounce: float = await _bounce_height(PaintTiles.PaintColor.GREEN)
	_expect("bounce on green after a fall of 48 px", green_bounce, GREEN_BOUNCE, POSITION_TOLERANCE)


## Purple: jumping reverses the gravity, and the player lands on the ceiling.
func _check_purple() -> void:
	for color: PaintTiles.PaintColor in [
		PaintTiles.PaintColor.NEUTRAL, PaintTiles.PaintColor.PURPLE
	]:
		_build(color, PaintTiles.PaintColor.NEUTRAL, -6)
		await _frames(20)
		await _press(InputActions.JUMP, 2)
		await _frames(60)
		var reversed := _player.gravity < 0
		var y := _player.position.y
		var on_floor := _player.is_on_floor()
		_clear()
		if color == PaintTiles.PaintColor.NEUTRAL:
			_test.check(not reversed and on_floor, "jump from a neutral floor: back on the floor")
		else:
			_test.check(reversed and on_floor, "jump from purple: gravity reversed, on the ceiling")
			_expect("height on the ceiling", y, CEILING_STAND_Y, POSITION_TOLERANCE)


## Red: the player jumps and sticks to the ceiling until the down key.
func _check_red() -> void:
	for color: PaintTiles.PaintColor in [PaintTiles.PaintColor.NEUTRAL, PaintTiles.PaintColor.RED]:
		_build(PaintTiles.PaintColor.NEUTRAL, color, -4)
		await _frames(20)
		await _press(InputActions.JUMP, 3)
		await _frames(30)
		var y := _player.position.y
		var on_floor := _player.is_on_floor()
		await _frames(60)
		var still := absf(_player.position.y - y) < 0.01
		if color == PaintTiles.PaintColor.NEUTRAL:
			_test.check(on_floor, "jump under a neutral ceiling: back on the floor")
		else:
			_test.check(not on_floor and still, "jump under red: stuck to the ceiling")
			_expect("height stuck to the ceiling", y, STUCK_Y, POSITION_TOLERANCE)
			await _press(InputActions.DOWN, 1)
			await _frames(40)
			_test.check(_player.is_on_floor(), "down key: the player falls from the ceiling")
		_clear()


## Purple then green: the player walks from purple onto green, and the bounce on green reverses
## the gravity. The flag set on purple is only cleared after the effect of the next floor.
func _check_purple_then_green() -> void:
	for color: PaintTiles.PaintColor in [
		PaintTiles.PaintColor.NEUTRAL, PaintTiles.PaintColor.PURPLE
	]:
		_build(PaintTiles.PaintColor.GREEN, PaintTiles.PaintColor.NEUTRAL, -8)
		for x in range(-4, 3):
			_set_tile(Vector2i(x, 0), color)
		_player.position.x = 8.0
		await _frames(20)
		Input.action_press(InputActions.RIGHT)
		await _frames(40)
		Input.action_release(InputActions.RIGHT)
		var reversed := _player.gravity < 0
		_clear()
		if color == PaintTiles.PaintColor.NEUTRAL:
			_test.check(not reversed, "neutral then green: the bounce keeps the gravity")
		else:
			_test.check(reversed, "purple then green: the bounce reverses the gravity")


## The physics does not depend on the frame rate (step 7.3): at 30 and 120 physics frames per
## second, the run on blue and the bounce on green stay close to their values at 60.
func _check_frame_rate() -> void:
	var ticks := Engine.physics_ticks_per_second
	for rate in [30, 120]:
		Engine.physics_ticks_per_second = rate
		var blue_speed: float = await _run_speed(PaintTiles.PaintColor.BLUE)
		var bounce: float = await _bounce_height(PaintTiles.PaintColor.GREEN)
		if measure:
			print("%d physics frames per second: %.4f, %.4f" % [rate, blue_speed, bounce])
		_test.check(
			(
				absf(blue_speed / BLUE_RUN_SPEED - 1.0) < FRAME_RATE_TOLERANCE
				and absf(bounce / GREEN_BOUNCE - 1.0) < FRAME_RATE_TOLERANCE
			),
			(
				"%d physics frames per second: run on blue %.1f, bounce on green %.1f"
				% [rate, blue_speed, bounce]
			)
		)
	Engine.physics_ticks_per_second = ticks


## Speed of the player running right on a floor of [param color], from 1 s to 7/6 s after it
## starts.
func _run_speed(color: PaintTiles.PaintColor) -> float:
	_build(color)
	await _seconds(1.0 / 3.0)
	Input.action_press(InputActions.RIGHT)
	await _seconds(1.0)
	var x := _player.position.x
	await _seconds(1.0 / 6.0)
	var speed := (_player.position.x - x) * 6.0
	Input.action_release(InputActions.RIGHT)
	_clear()
	return speed


## Height of the first bounce of the player dropped from 48 px onto a floor of [param color].
func _bounce_height(color: PaintTiles.PaintColor) -> float:
	_build(color)
	_player.position.y -= 48.0
	var landing_y := NAN
	var top := INF
	for i in 2 * Engine.physics_ticks_per_second:
		await _frames(1)
		if is_nan(landing_y):
			if _player.is_on_floor():
				landing_y = _player.position.y
		else:
			top = minf(top, _player.position.y)
	_clear()
	return landing_y - top


## Builds a room with a floor of [param floor_color] on row 0 and, if [param ceiling_row] is not
## 0, a ceiling of [param ceiling_color] on that row. The player stands at the left of the floor.
func _build(
	floor_color: PaintTiles.PaintColor,
	ceiling_color := PaintTiles.PaintColor.NEUTRAL,
	ceiling_row := 0
) -> void:
	_room = Node2D.new()
	var layer := TileMapLayer.new()
	layer.tile_set = TILE_SET
	layer.add_to_group(PaintTiles.GROUP)
	_room.add_child(layer)
	for x in range(-4, ROOM_WIDTH):
		_set_tile(Vector2i(x, 0), floor_color, layer)
		if ceiling_row:
			_set_tile(Vector2i(x, ceiling_row), ceiling_color, layer)
	add_child(_room)
	_player = PLAYER_SCENE.instantiate()
	_player.position = Vector2(8, -16)
	_room.add_child(_player)


func _set_tile(cell: Vector2i, color: PaintTiles.PaintColor, layer: TileMapLayer = null) -> void:
	if layer == null:
		layer = _room.get_child(0)
	var coords := Vector2i(color * PaintTiles.BLOCK_SIZE.x + 1, 0)
	layer.set_cell(cell, PaintTiles.SOURCE_ID, coords)


func _clear() -> void:
	for action in [InputActions.LEFT, InputActions.RIGHT, InputActions.JUMP, InputActions.DOWN]:
		Input.action_release(action)
	# Out of the group at once: the next room's player looks the paint layer up by its group.
	_room.get_child(0).remove_from_group(PaintTiles.GROUP)
	_room.queue_free()


func _press(action: StringName, frame_count: int) -> void:
	Input.action_press(action)
	await _frames(frame_count)
	Input.action_release(action)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


## Waits for the physics frames of [param duration] seconds.
func _seconds(duration: float) -> void:
	await _frames(roundi(duration * Engine.physics_ticks_per_second))


func _expect(what: String, value: float, expected: float, tolerance: float) -> void:
	if measure:
		print("MEASURE %s: %.4f" % [what, value])
		return
	_test.check(
		absf(value - expected) <= tolerance, "%s: %.2f (expected %.2f)" % [what, value, expected]
	)
