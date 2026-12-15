extends "res://tests/level_driver.gd"
## Test of level 5, started by tests/smoke_test_steps.gd: goes through it with the keys of the game,
## one passage after the other, from its start to its teleporter.

const LEVEL := &"level_5"
const WELL_BUTTON := Vector2(416.0, -104.0)
## How far aside the Facet sends green or purple up to the tiles of the mural.
const QUILL_REACH := 48.5
## The mirror shows the button there, behind itself.
const MIRRORED_BUTTON := Vector2(2137.5, -36.0)


## Runs the test. [param test] is the smoke test: its [code]check()[/code] reports each passage.
func run(test: Node) -> void:
	_test = test
	_levels = Node.new()
	add_child(_levels)
	SceneRouter.attach(_levels, null)
	GameState.reset()
	SceneRouter.load_level(LEVEL)
	await _enter()
	var passages: Array[Callable] = [
		_hold_the_button, _sprint, _climb, _solve_the_mural, _cross_the_spikes, _open_by_the_mirror
	]
	for passage in passages:
		var done: bool = await passage.call()
		_release()
		_test.check(
			done,
			(
				"level_5: %s (player at %s, life %d)"
				% [passage.get_method(), _player.position.round(), _player.health.life]
			)
		)
		if not done:
			break
	_test.check(
		_crowd > 0 and _crowd <= LightingTest.MAX_LIGHTS,
		"level_5: at most %d lights on a square of tiles with the laser on" % _crowd
	)
	_levels.free()
	GameState.reset()
	SceneRouter.attach(null, null)


## Red under the button. The slime follows the player, sticks there and holds it.
func _hold_the_button() -> bool:
	return (
		await _go_to(134.0)
		and await _paint(Vector2i(12, 8), RED)
		and await _go_to(100.0)
		and await _jump_at(137.0, 220.0)
		and await _wait(_is_open.bind(^"SlimeGate"))
	)


## The button in the well, then the gate before it closes: only blue is fast enough.
func _sprint() -> bool:
	if not await _go_to(440.0) or not await _kill(^"SprintBlotter", GREEN):
		return false
	if await _run_to_the_gate():
		return false
	await _go_to(440.0)
	for x in range(28, 44):
		if not await _paint(Vector2i(x, 4), BLUE):
			return false
	if not await _run_to_the_gate():
		return false
	Input.action_press(InputActions.RIGHT)
	return await _wait(func() -> bool: return _player.position.x > 780.0)


## Whether the gate is still open when the player gets there from the button.
func _run_to_the_gate() -> bool:
	await _go_to(430.0)
	await _shoot(BLUE, WELL_BUTTON, _is_open.bind(^"WellGate"))
	Input.action_press(InputActions.RIGHT)
	await _wait(func() -> bool: return _player.position.x > 716.0 or not _is_open(^"WellGate"))
	Input.action_release(InputActions.RIGHT)
	return _is_open(^"WellGate")


## Higher and higher on green, up to the ledge and its slime.
func _climb() -> bool:
	if not await _paint(Vector2i(52, 4), GREEN) or not await _go_to(836.0):
		return false
	if not await _kill(^"LedgeSlime", PURPLE):
		return false
	var above := func() -> bool: return _player.position.y < -90.0
	if not await _wait(above):
		return false
	Input.action_press(InputActions.RIGHT)
	return await _wait(func() -> bool: return _player.position.x > 930.0 and _player.is_on_floor())


## Green then purple by the Facet, which must look to the right then to the left.
func _solve_the_mural() -> bool:
	return (
		await _go_to(1046.0)
		and await _paint_by_facet(Vector2i(74, -3), GREEN, Vector2.RIGHT)
		and await _paint_by_facet(Vector2i(75, -3), PURPLE, Vector2.LEFT)
		and await _wait(_is_open.bind(^"PitBarrier"))
		and await _go_to(1280.0)
		and await _jump_at(1281.0, 1330.0)
	)


## On the ceiling above the spikes, then back to the floor.
func _cross_the_spikes() -> bool:
	if not await _go_to(1380.0) or not await _paint(Vector2i(88, 4), PURPLE):
		return false
	await _go_to(1416.0)
	await _press(InputActions.JUMP)
	if not await _wait(func() -> bool: return _player.gravity < 0.0 and _player.is_on_floor()):
		return false
	for spike: float in [1512.0, 1624.0]:
		if not await _jump_at(spike - 42.0, spike + 16.0, InputActions.DOWN):
			return false
	if not await _kill(^"CeilingBlotter", GREEN):
		return false
	if not await _paint(Vector2i(108, -5), PURPLE) or not await _go_to(1736.0):
		return false
	await _press(InputActions.DOWN)
	return await _wait(func() -> bool: return _player.gravity > 0.0 and _player.is_on_floor())


## Under the pillar to the mirror, then back up to the button.
func _open_by_the_mirror() -> bool:
	return (
		await _go_to(1742.0)
		and await _shoot(BLUE, MIRRORED_BUTTON, _is_open.bind(^"MirrorGate"))
		and await _leave(2040.0)
	)


## Runs, jumps at [param from] with [param key], and goes on to [param to].
func _jump_at(from: float, to: float, key := InputActions.JUMP) -> bool:
	Input.action_press(InputActions.RIGHT)
	if not await _wait(func() -> bool: return _player.position.x > from):
		return false
	Input.action_press(key)
	var there := await _wait(
		func() -> bool: return _player.position.x > to and _player.is_on_floor()
	)
	Input.action_release(key)
	Input.action_release(InputActions.RIGHT)
	await _frames(20)
	return there


## Shoots the laser [param color] at the enemy [param path] until it is gone.
func _kill(path: NodePath, color: PaintTiles.PaintColor) -> bool:
	_aim.prey = _level.get_node(path)
	return await _shoot(color, _aim.prey.position, func() -> bool: return not _level.has_node(path))


## Paints the tile [param cell] with [param color].
func _paint(cell: Vector2i, color: PaintTiles.PaintColor) -> bool:
	_aim.prey = null
	var side := 0.5 if cell.y < 0 else -0.5
	var point := (Vector2(cell) + Vector2(0.5, 0.5 + side)) * TILE
	return await _shoot(
		color, point, func() -> bool: return PaintTiles.get_color(_paint_layer(), cell) == color
	)


## Paints the tile [param cell] with [param color] by the Facet, once it looks to [param side] and
## its quill points to the tile.
func _paint_by_facet(cell: Vector2i, color: PaintTiles.PaintColor, side: Vector2) -> bool:
	var facet: Facet = _level.get_node("Facet")
	var x := (cell.x + 0.5) * TILE - QUILL_REACH
	var ready := func() -> bool: return facet.direction == side and absf(facet.position.x - x) < 5.0
	if not await _wait(ready):
		return false
	_aim.prey = facet
	return await _shoot(
		color,
		facet.position,
		func() -> bool: return PaintTiles.get_color(_paint_layer(), cell) == color
	)
