extends "res://tests/paint_effects_test.gd"
## Tests of the run and the jump of the player, started by tests/smoke_test_steps.gd: the run-up,
## and the height of the jump, which follows how long the key is held.
##
## It builds its rooms as the tests of the paint effects do.

## Height of a jump with the key held, as before the jump followed the key: the levels need it.
const FULL_JUMP := 22.6667
## Distance to jump over a hole of 5 tiles, the widest one between two platforms of the levels at
## the same height: the player, 11 px wide, can stand half over each edge.
const WIDEST_HOLE := 5 * 16.0 - 11.0
const RUN_START_SPEED := 60.0


func run(test: Node) -> void:
	_test = test
	await _check_jump_heights()
	await _check_jump_key_again()
	await _check_jump_upside_down()
	await _check_bounce_not_shortened()
	await _check_run_up()
	await _check_reach()
	await _check_movement_frame_rate()


## The longer the key is held, the higher the jump, up to the whole one.
func _check_jump_heights() -> void:
	var heights := []
	for hold in [2, 6, 10, 20]:
		heights.append(await _jump_height(hold / 60.0))
	var text := ", ".join(heights.map(func(height: float) -> String: return "%.1f" % height))
	_test.check(
		heights[0] < heights[1] and heights[1] < heights[2] and heights[2] < heights[3],
		"jump: higher when the key is held longer (%s px)" % text
	)
	_test.check(heights[0] < FULL_JUMP / 2.0, "short jump: less than half of the whole one")
	_expect("whole jump", heights[3], FULL_JUMP, POSITION_TOLERANCE)


## Pressing the key again in the air does not give back the height lost.
func _check_jump_key_again() -> void:
	var once: float = await _jump_height(2.0 / 60.0)
	_build(PaintTiles.PaintColor.NEUTRAL)
	await _frames(20)
	var y := _player.position.y
	await _press(InputActions.JUMP, 2)
	await _frames(1)
	Input.action_press(InputActions.JUMP)
	var top := INF
	for i in 10:
		await _frames(1)
		top = minf(top, _player.position.y)
	_clear()
	_expect("key pressed again in the air", y - top, once, POSITION_TOLERANCE)


## With the gravity reversed, the down key jumps from the ceiling in the same way.
func _check_jump_upside_down() -> void:
	var heights := []
	for hold in [2, 20]:
		_build(PaintTiles.PaintColor.PURPLE, PaintTiles.PaintColor.NEUTRAL, -8)
		await _frames(20)
		await _press(InputActions.JUMP, 2)
		await _frames(60)
		var y := _player.position.y
		Input.action_press(InputActions.DOWN)
		var lowest := -INF
		for i in 30:
			await _frames(1)
			if i == hold - 1:
				Input.action_release(InputActions.DOWN)
			lowest = maxf(lowest, _player.position.y)
		heights.append(lowest - y)
		_clear()
	_test.check(
		heights[0] < FULL_JUMP / 2.0 and absf(heights[1] - FULL_JUMP) < POSITION_TOLERANCE,
		"gravity reversed: the down key jumps in the same way (%.1f, %.1f px)" % heights
	)


## The key does not shorten a bounce on green, even pressed when the player lands.
func _check_bounce_not_shortened() -> void:
	# The player of the previous room is freed: it would be in the way.
	await _frames(2)
	_build(PaintTiles.PaintColor.GREEN)
	_player.position.y -= 48.0
	Input.action_press(InputActions.JUMP)
	var landing_y := NAN
	var top := INF
	for i in 2 * Engine.physics_ticks_per_second:
		await _frames(1)
		if is_nan(landing_y):
			if _player.is_on_floor():
				landing_y = _player.position.y
		else:
			top = minf(top, _player.position.y)
			if top < landing_y - 8.0:
				Input.action_release(InputActions.JUMP)
			# The top of this bounce: the next one would be higher.
			if _player.velocity.y > 0.0:
				break
	_clear()
	_expect("bounce on green with the jump key", landing_y - top, GREEN_BOUNCE, POSITION_TOLERANCE)


## The player speeds up when it starts to run, and again when it turns back.
func _check_run_up() -> void:
	_build(PaintTiles.PaintColor.NEUTRAL)
	_player.position.x = 400.0
	await _frames(20)
	for side in [1.0, -1.0]:
		var key := InputActions.RIGHT if side > 0 else InputActions.LEFT
		var speeds: Array[float] = []
		Input.action_press(key)
		for i in 30:
			var x := _player.position.x
			await _frames(1)
			speeds.append((_player.position.x - x) * 60.0 * side)
		Input.action_release(key)
		var rising := true
		for i in range(1, speeds.size()):
			rising = rising and speeds[i] >= speeds[i - 1] - SPEED_TOLERANCE
		_test.check(
			(
				rising
				and absf(speeds[0] - RUN_START_SPEED) < 2.0 * SPEED_TOLERANCE
				and speeds[9] < RUN_SPEED - 20.0
				and absf(speeds[20] - RUN_SPEED) < SPEED_TOLERANCE
			),
			(
				"run to the %s: speeds up (%.0f, %.0f, %.0f px/s)"
				% ["right" if side > 0 else "left", speeds[0], speeds[9], speeds[20]]
			)
		)
	_clear()


## A jump from a standing start still crosses the widest hole of the levels.
func _check_reach() -> void:
	var reach: float = await _jump_reach()
	_test.check(
		reach > WIDEST_HOLE,
		"jump from a standing start: crosses 5 tiles (%.1f px > %.1f)" % [reach, WIDEST_HOLE]
	)


## The run-up and the short jump do not depend on the frame rate either.
func _check_movement_frame_rate() -> void:
	var ticks := Engine.physics_ticks_per_second
	var height: float = await _jump_height(0.1)
	var reach: float = await _jump_reach()
	for rate in [30, 120]:
		Engine.physics_ticks_per_second = rate
		var other_height: float = await _jump_height(0.1)
		var other_reach: float = await _jump_reach()
		_test.check(
			(
				absf(other_height / height - 1.0) < FRAME_RATE_TOLERANCE
				and absf(other_reach / reach - 1.0) < FRAME_RATE_TOLERANCE
			),
			(
				"%d physics frames per second: short jump %.1f px (%.1f), reach %.1f px (%.1f)"
				% [rate, other_height, height, other_reach, reach]
			)
		)
	Engine.physics_ticks_per_second = ticks


## Height of a jump with the key held for [param hold] seconds.
func _jump_height(hold: float) -> float:
	_build(PaintTiles.PaintColor.NEUTRAL)
	await _seconds(1.0 / 3.0)
	var y := _player.position.y
	var held := roundi(hold * Engine.physics_ticks_per_second)
	var top := INF
	Input.action_press(InputActions.JUMP)
	for i in roundi(0.5 * Engine.physics_ticks_per_second):
		await _frames(1)
		if i == held - 1:
			Input.action_release(InputActions.JUMP)
		top = minf(top, _player.position.y)
	_clear()
	return y - top


## Distance of a whole jump by a player that starts to run when it jumps.
func _jump_reach() -> float:
	_build(PaintTiles.PaintColor.NEUTRAL)
	await _seconds(1.0 / 3.0)
	var x := _player.position.x
	Input.action_press(InputActions.RIGHT)
	Input.action_press(InputActions.JUMP)
	await _seconds(0.1)
	for i in Engine.physics_ticks_per_second:
		await _frames(1)
		if _player.is_on_floor():
			break
	var reach := _player.position.x - x
	_clear()
	return reach
