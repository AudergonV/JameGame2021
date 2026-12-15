extends Node
## Tests of the puzzle rooms of levels/room_sequence.tres, started by tests/smoke_test_steps.gd.
##
## Each room is played to its teleporter by its solution, with the keys of the game. In the rooms
## with a mirror or a [Facet], shots in every direction, from everywhere the player can be, then
## look for a way around the solution.

const ROOMS := preload("res://levels/room_sequence.tres")
const TITLE_MENU := preload("res://ui/menus/title_screen.tscn")
const PAUSE_MENU := preload("res://ui/menus/pause.tscn")
const LightingTest := preload("res://tests/lighting_test.gd")
const TILE := 16.0
## Row of the paint tiles of the rooms, and height of their floor.
const ROW := 10
const FLOOR_Y := 160.0
## Frames after which a step of a solution gives up.
const PATIENCE := 1200
## Height of a jump, with a margin.
const JUMP_HEIGHT := 28.0
## Where the mirrors of the rooms are.
const CEILING_MIRROR_Y := 17.0
const WALL_MIRROR_X := {&"room_1": 366.0, &"room_4": 351.0}
## The cell of a shot that hits no paint tile.
const NO_CELL := Vector2i(-1, -1)

const NEUTRAL := PaintTiles.PaintColor.NEUTRAL
const BLUE := PaintTiles.PaintColor.BLUE
const GREEN := PaintTiles.PaintColor.GREEN
const PURPLE := PaintTiles.PaintColor.PURPLE
const RED := PaintTiles.PaintColor.RED

var _test: Node
var _levels: Node
var _level: Level
var _player: Player
var _aim: Aim
## Most lights on a square of tiles while the solutions were played.
var _crowd := 0


## Controls of the player with the keys of the game, but an aim given by the test: there is no
## mouse in headless mode.
class Aim:
	extends PlayerControls
	var point := Vector2.ZERO
	## Followed by the aim, if there is one.
	var prey: Node2D

	func drive(player: Player) -> void:
		super(player)
		if prey:
			point = prey.global_position
		player.weapon.rotation = player.weapon.global_position.angle_to_point(point)


## A shot that counts the mirrors it meets.
class Shot:
	extends LaserRay
	var mirrors := 0

	func reflect(normal: Vector2) -> void:
		super(normal)
		mirrors += 1


## Runs the tests. [param test] is the smoke test: its [code]check()[/code] reports each one.
func run(test: Node) -> void:
	_test = test
	_levels = Node.new()
	add_child(_levels)
	var menus := CanvasLayer.new()
	add_child(menus)
	var game_sequence := SceneRouter.level_sequence
	SceneRouter.level_sequence = ROOMS
	SceneRouter.attach(_levels, menus, TITLE_MENU, PAUSE_MENU)
	_check_sequence(game_sequence)
	await _check_solutions(menus)
	await _check_restart(menus)
	await _check_patient_slime()
	await _check_shots()
	await _check_shots_without_facet()
	await _check_walls()
	await _check_fences()
	_clear()
	SceneRouter.attach(null, null)
	SceneRouter.level_sequence = game_sequence


func _check_sequence(game_sequence: LevelSequence) -> void:
	var ids := ROOMS.levels.map(func(entry: LevelEntry) -> StringName: return entry.id)
	var placed := ids.filter(game_sequence.has_level)
	_test.check(
		ROOMS.get_problems().is_empty() and ids.size() == 7 and placed.is_empty(),
		"rooms %s, none in the levels of the game" % [ids]
	)


## Each solution leads to the next room, and the last one to the title screen.
func _check_solutions(menus: CanvasLayer) -> void:
	GameState.reset()
	SceneRouter.load_level(ROOMS.first_id())
	var solutions: Array[Callable] = [
		_solve_room_1,
		_solve_room_2,
		_solve_room_3,
		_solve_room_4,
		_solve_room_5,
		_solve_room_6,
		_solve_room_7,
	]
	for solution in solutions:
		await _enter()
		var id := SceneRouter.current_level_id()
		var lasers := PaintTiles.PaintColor.values().filter(GameState.is_laser_unlocked)
		var solved: bool = await solution.call()
		_release()
		var left := solved and await _wait(func() -> bool: return _left(id))
		_test.check(left, "%s solved, with the lasers %s" % [id, lasers])
		if not left:
			SceneRouter.next_level()
	await get_tree().process_frame
	_test.check(
		menus.get_child_count() == 1 and not GameState.has_any_laser(),
		"title screen after the last room, with the lasers given back"
	)
	_test.check(
		_crowd > 0 and _crowd <= LightingTest.MAX_LIGHTS,
		"at most %d lights on a square of tiles with the laser on" % _crowd
	)


## Under the pillar to the mirror, then back up to the button.
func _solve_room_1() -> bool:
	return (
		await _go_to(110.0)
		and await _shoot(BLUE, _behind_wall(Vector2(226.5, 60.0)), _is_open)
		and await _leave(408.0)
	)


## Red through the glass for the tile in the middle. The other ones by the ceiling.
func _solve_room_2() -> bool:
	return (
		await _go_to(124.0)
		and await _paint(17, BLUE, _tile(17), RED)
		and await _go_to(140.0)
		and await _paint(16, BLUE, _behind_ceiling(_tile(16)))
		and await _paint(18, GREEN, _behind_ceiling(_tile(18)))
		and await _wait(_is_open)
		and await _leave(40.0)
	)


## The Blotter wipes three tiles out, and the last two are painted while it digests.
func _solve_room_3() -> bool:
	var blotter: Blotter = _level.get_node("Blotter")
	return (
		await _go_to(126.0)
		and await _wait(func() -> bool: return blotter._state == Blotter.State.FULL)
		and await _paint(18, GREEN, _tile(18))
		and await _paint(17, GREEN, _tile(17))
		and await _wait(_is_open)
		and await _leave(36.0)
	)


## Red under the slime by both mirrors, while it is away: it sticks to the button.
func _solve_room_4() -> bool:
	var slime: Slime = _level.get_node("Slime")
	var target := _behind_ceiling(_behind_wall(_tile(18)))
	_aim.point = target
	return (
		await _go_to(124.0)
		and await _wait(func() -> bool: return slime.position.x < 260.0)
		and await _paint(18, RED, target)
		and await _wait(_is_open)
		and await _leave(36.0)
	)


## Green up to the button, when the Facet is under it.
func _solve_room_5() -> bool:
	return (
		await _go_to(190.0)
		and await _await_facet(Vector2.RIGHT, 268.0, 276.0)
		and await _shoot_facet(GREEN, _is_open)
		and await _leave(400.0)
	)


## Each laser through the glass of the other color: green on the right, then blue on the left.
func _solve_room_6() -> bool:
	return (
		await _go_to(120.0)
		and await _await_facet(Vector2.RIGHT, 280.0, 290.0)
		and await _paint_by_facet(Vector2i(19, 5), GREEN, BLUE)
		and await _await_facet(Vector2.RIGHT, 168.0, 178.0)
		and await _paint_by_facet(Vector2i(20, 5), BLUE, GREEN)
		and await _wait(_is_open)
		and await _leave(36.0)
	)


## Purple in front of the Facet. Once it walks on the ceiling, it shoots down behind the rock.
func _solve_room_7() -> bool:
	var facet: Facet = _level.get_node("Facet")
	return (
		await _paint(11, PURPLE, _tile(11))
		and await _wait(func() -> bool: return facet.gravity < 0.0 and facet.is_on_floor())
		and await _go_to(119.0)
		and await _await_facet(Vector2.RIGHT, 258.0, 270.0)
		and await _paint_by_facet(Vector2i(20, ROW), GREEN)
		and await _await_facet(Vector2.LEFT, 275.0, 287.0)
		and await _paint_by_facet(Vector2i(21, ROW), PURPLE)
		and await _wait(_is_open)
		and await _leave(36.0)
	)


## The restart key, or the button of the pause menu, gives back a room that cannot be solved
## anymore. The player keeps its lasers.
func _check_restart(menus: CanvasLayer) -> void:
	await _press(InputActions.RESTART)
	_test.check(
		SceneRouter.current_level() == null and menus.get_child_count() == 1,
		"no restart on the title screen"
	)
	SceneRouter.clear_menu()
	SceneRouter.load_level(&"room_3")
	GameState.unlock_laser(PURPLE)
	for by_key: bool in [true, false]:
		await _enter()
		var spoiled := _level
		_player.weapon.change_weapon(PURPLE)
		_player.health.take_damage(20)
		(_level.get_node("Blotter") as Blotter).on_trap_hit()
		PaintTiles.set_color(_paint_layer(), Vector2i(14, ROW), BLUE)
		await _go_to(130.0)
		if by_key:
			await _press(InputActions.RESTART)
		else:
			SceneRouter.set_paused(true)
			await get_tree().process_frame
			await _press(InputActions.RESTART)
			_test.check(SceneRouter.current_level() == spoiled, "no restart key in the pause menu")
			menus.get_node("Pause/VBoxContainer/RestartButton").pressed.emit()
			await get_tree().process_frame
		_level = SceneRouter.current_level()
		_player = _level.get_node("Player")
		var paint := range(14, 19).map(_get_paint)
		_test.check(
			(
				not is_instance_valid(spoiled)
				and SceneRouter.current_level_id() == &"room_3"
				and _level.has_node("Blotter")
				and paint == [RED, RED, RED, RED, RED]
				and _player.position.distance_to(_level.get_node("Spawn").position) < 1.0
				and _player.health.life == 100
				and GameState.player_life == 100
				and GameState.is_laser_unlocked(PURPLE)
				and GameState.selected_laser == PURPLE
				and menus.get_child_count() == 0
				and not get_tree().paused
			),
			"room started again by the %s, with the lasers kept" % ("key" if by_key else "menu")
		)


## Room 4 is solved wherever the slime is when the player comes. It stays closed without paint, and
## with the only color that the glass gives.
func _check_patient_slime() -> void:
	var solved := 0
	var delays := [0, 45, 90, 135, 180, 225]
	for delay: int in delays:
		SceneRouter.load_level(&"room_4")
		await _enter()
		await _frames(delay)
		solved += int(await _solve_room_4())
		_release()
	_test.check(solved == delays.size(), "room_4 solved %d times with the slime elsewhere" % solved)
	var opened := []
	for green: bool in [false, true]:
		SceneRouter.load_level(&"room_4")
		await _enter()
		if green:
			await _go_to(140.0)
			if not await _paint(18, RED, _tile(18), GREEN):
				opened.append("not painted")
		for i in 1800:
			await _frames(1)
			if _is_open():
				opened.append(green)
				break
	_test.check(
		opened.is_empty(),
		"room_4 stays closed while the slime walks or bounces on the button %s" % [opened]
	)


## Shoots in every direction from everywhere the player can be before the barrier is off.
func _check_shots() -> void:
	# The button of room 1 is behind its pillar.
	var shots := await _sweep(&"room_1", 24.0, 200.0)
	var button := shots.filter(func(shot: Dictionary) -> bool: return shot.name == "Button")
	_test.check(
		not button.is_empty() and button.all(func(shot: Dictionary) -> bool: return shot.mirrors),
		"room_1: %d shots of %d hit the button, all by the mirror" % [button.size(), shots.size()]
	)
	# The mural of room 2: no tile is in sight, and the glass gives its red, which the player
	# does not have.
	shots = await _sweep(&"room_2", 88.0, 200.0)
	var by_color := _sort_by_color(shots)
	_test.check(
		(
			by_color.direct.is_empty()
			and _has_all(by_color.glass, [17])
			and _has_all(by_color.mirrors, [16, 18])
			and by_color.glass_color == RED
		),
		"room_2: tiles in reach %s" % [by_color]
	)
	# The button of room 4: only the glass is in sight, and it turns the red into green. The red
	# needs both mirrors.
	shots = await _sweep(&"room_4", 72.0, 156.0)
	by_color = _sort_by_color(shots)
	var two_mirrors := shots.filter(
		func(shot: Dictionary) -> bool: return shot.mirrors == 2 and shot.tile == 18
	)
	_test.check(
		(
			by_color.direct.is_empty()
			and by_color.glass_color == GREEN
			and not two_mirrors.is_empty()
			and two_mirrors.size() == shots.filter(_is_clear_on_button).size()
		),
		"room_4: tiles in reach %s, %d shots on the button" % [by_color, two_mirrors.size()]
	)


## A shot that keeps its color and reaches the tile of the button of room 4.
func _is_clear_on_button(shot: Dictionary) -> bool:
	return shot.tile == 18 and not shot.glass


## Without the Facet, no shot of rooms 5 to 7 reaches the button or the tiles of the mural, with
## any laser.
func _check_shots_without_facet() -> void:
	for room: Array in [
		[&"room_5", 24.0, 202.0], [&"room_6", 80.0, 130.0], [&"room_7", 72.0, 130.0]
	]:
		var count := 0
		var hits := []
		for color: PaintTiles.PaintColor in [BLUE, GREEN, PURPLE, RED]:
			var shots := await _sweep(room[0], room[1], room[2], color)
			count += shots.size()
			var mural: Mural = _level.get_node_or_null("Mural")
			var watched := []
			if mural:
				for i in mural.pattern.size():
					watched.append(mural._first + Vector2i(i, 0))
			for shot in shots:
				if shot.name == "Button" or shot.cell in watched:
					hits.append([shot.color, shot.cell])
		_test.check(
			count > 0 and hits.is_empty(),
			"%s: none of %d shots gets there without the Facet %s" % [room[0], count, hits]
		)


## The tiles hit by [param shots] directly, by mirrors only, and through a glass, with its color.
func _sort_by_color(shots: Array[Dictionary]) -> Dictionary:
	var tiles := {"direct": [], "mirrors": [], "glass": [], "glass_color": NEUTRAL}
	for shot in shots:
		if shot.tile < 0:
			continue
		var way := "glass" if shot.glass else "mirrors" if shot.mirrors else "direct"
		if shot.tile not in tiles[way]:
			tiles[way].append(shot.tile)
		if shot.glass:
			tiles.glass_color = shot.color
	for way in ["direct", "mirrors", "glass"]:
		tiles[way].sort()
	return tiles


func _has_all(tiles: Array, expected: Array) -> bool:
	return expected.all(func(tile: int) -> bool: return tile in tiles)


## What the shots of the laser [param color] hit in the room [param id] without its enemies, from a
## player between [param from] and [param to], on the floor and in a jump, out of the rock: the name
## of what they hit, the cell of the paint tile or [constant NO_CELL], the column of the paint tile
## of the floor or -1, their color, the mirrors and whether they met a glass.
func _sweep(id: StringName, from: float, to: float, color := PURPLE) -> Array[Dictionary]:
	SceneRouter.load_level(id)
	await _enter()
	_player.set_physics_process(false)
	_player.weapon.set_physics_process(false)
	for enemy: Node2D in _level.find_children("*", "CharacterBody2D", false):
		if enemy is Walker:
			enemy.queue_free()
	await _frames(1)
	var gun := _player.weapon.global_position - _player.global_position
	var shots: Array[Dictionary] = []
	for x in range(from, to + 1.0, 8):
		for height in [0.0, JUMP_HEIGHT / 2.0, JUMP_HEIGHT]:
			# Just above the floor, which the player would touch.
			var place := Vector2(x, FLOOR_Y - 15.5 - height)
			if _player.test_move(Transform2D(0.0, place), Vector2.ZERO):
				continue
			for side: float in [-1.0, 1.0]:
				var origin := place + Vector2(gun.x * side, gun.y)
				for degrees in 360:
					shots.append(_shoot_once(origin, deg_to_rad(degrees), color))
	return shots


func _shoot_once(origin: Vector2, angle: float, laser: PaintTiles.PaintColor) -> Dictionary:
	var weapon := _player.weapon
	var way := Vector2.from_angle(angle) * weapon.target_position.length()
	var ray := Shot.new(origin, way, PaintPalette.get_type(laser))
	var hit := weapon._trace(ray)
	var color := ray.paint_type.color
	var shot := {
		"name": "",
		"cell": NO_CELL,
		"tile": -1,
		"color": color,
		"mirrors": ray.mirrors,
		"glass": color != laser
	}
	if hit.is_empty():
		return shot
	shot.name = String(hit.collider.name)
	# The cell that the laser would paint, whatever the side.
	var cell := Vector2i(((hit.position - hit.normal * 0.5) / TILE).floor())
	if PaintTiles.get_color(_paint_layer(), cell) != PaintTiles.NO_PAINT:
		shot.cell = cell
		if cell.y == ROW and hit.normal.y < -0.9:
			shot.tile = cell.x
	return shot


## The player cannot jump over the glass of rooms 2 and 4.
func _check_walls() -> void:
	var passed := []
	for id: StringName in [&"room_2", &"room_4"]:
		SceneRouter.load_level(id)
		await _enter()
		var glass: Node2D = _level.get_node("Glass")
		Input.action_press(InputActions.RIGHT)
		Input.action_press(InputActions.JUMP)
		await _frames(240)
		_release()
		if _player.position.x > glass.position.x:
			passed.append(id)
	_test.check(passed.is_empty(), "the player stays behind the glass %s" % [passed])


## The fence of rooms 6 and 7 sends the player back to its spawn, running or jumping.
func _check_fences() -> void:
	var passed := []
	for id: StringName in [&"room_6", &"room_7"]:
		SceneRouter.load_level(id)
		await _enter()
		var fence: Node2D = _level.get_node("Fence")
		Input.action_press(InputActions.RIGHT)
		Input.action_press(InputActions.JUMP)
		for i in 600:
			await _frames(1)
			if _player.position.x > fence.position.x + 4.0:
				passed.append([id, _player.position])
				break
		_release()
	_test.check(passed.is_empty(), "the player stays behind the fence %s" % [passed])


## Waits for the room loaded last, and takes the controls of its player.
func _enter() -> void:
	_level = SceneRouter.current_level() as Level
	_player = _level.get_node("Player")
	_aim = Aim.new()
	_player.add_child(_aim)
	_player._controls = _aim
	_aim.point = _player.position + Vector2(100.0, 0.0)
	await _frames(20)


## Runs to [param x] and stops there.
func _go_to(x: float) -> bool:
	var side := signf(x - _player.position.x)
	var key := InputActions.RIGHT if side > 0.0 else InputActions.LEFT
	Input.action_press(key)
	var there := await _wait(func() -> bool: return (x - _player.position.x) * side < 4.0)
	Input.action_release(key)
	await _frames(20)
	return there


## Runs to the teleporter at [param x].
func _leave(x: float) -> bool:
	var key := InputActions.RIGHT if x > _player.position.x else InputActions.LEFT
	Input.action_press(key)
	var gone := await _wait(_player.is_teleporting)
	Input.action_release(key)
	return gone and _player.health.life == _player.health.max_life


## Shoots the laser [param color] at [param point] until [param done].
func _shoot(color: PaintTiles.PaintColor, point: Vector2, done: Callable) -> bool:
	_player.weapon.change_weapon(color)
	_aim.point = point
	await _frames(5)
	Input.action_press(InputActions.FIRE)
	await _frames(1)
	_crowd = maxi(_crowd, LightingTest.measure_crowd(_level))
	var hit := await _wait(done)
	Input.action_release(InputActions.FIRE)
	return hit


## Shoots the laser [param color] at [param point] until the tile of the column [param column]
## has the color [param expected], the same one without a glass.
func _paint(column: int, color: PaintTiles.PaintColor, point: Vector2, expected := NEUTRAL) -> bool:
	var paint := expected if expected != NEUTRAL else color
	return await _shoot(color, point, func() -> bool: return _get_paint(column) == paint)


## Waits for the Facet to walk to [param side] between [param from] and [param to].
func _await_facet(side: Vector2, from: float, to: float) -> bool:
	var facet: Facet = _level.get_node("Facet")
	return await _wait(
		func() -> bool:
			return facet.direction == side and facet.position.x > from and facet.position.x < to
	)


## Shoots the laser [param color] at the Facet until [param done].
func _shoot_facet(color: PaintTiles.PaintColor, done: Callable) -> bool:
	_aim.prey = _level.get_node("Facet")
	var hit := await _shoot(color, _aim.prey.global_position, done)
	_aim.prey = null
	return hit


## Shoots the laser [param color] at the Facet until the tile [param cell] has the color
## [param expected], the same one without a glass.
func _paint_by_facet(cell: Vector2i, color: PaintTiles.PaintColor, expected := NEUTRAL) -> bool:
	var paint := expected if expected != NEUTRAL else color
	return await _shoot_facet(color, func() -> bool: return _get_paint(cell.x, cell.y) == paint)


## Waits until [param done]. False if it takes too long.
func _wait(done: Callable) -> bool:
	for i in PATIENCE:
		if done.call():
			return true
		await _frames(1)
	return false


## Where to aim to hit [param point] by the mirror of the ceiling, or of the wall of the room.
func _behind_ceiling(point: Vector2) -> Vector2:
	return Vector2(point.x, 2.0 * CEILING_MIRROR_Y - point.y)


func _behind_wall(point: Vector2) -> Vector2:
	return Vector2(2.0 * WALL_MIRROR_X[SceneRouter.current_level_id()] - point.x, point.y)


## The middle of the top of the paint tile of the column [param column].
func _tile(column: int) -> Vector2:
	return Vector2((column + 0.5) * TILE, FLOOR_Y)


func _get_paint(column: int, row := ROW) -> int:
	return PaintTiles.get_color(_paint_layer(), Vector2i(column, row))


func _paint_layer() -> PaintLayer:
	return _level.get_node("Platforms")


func _is_open() -> bool:
	return (_level.get_node("Barrier/Area2D/CollisionShape2D") as CollisionShape2D).disabled


## Whether the player left the room [param id] for the next one.
func _left(id: StringName) -> bool:
	return SceneRouter.current_level_id() == ROOMS.next_id(id)


## Presses the key of [param action] at the start of a frame, before SceneRouter reads it.
func _press(action: StringName) -> void:
	await get_tree().process_frame
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(action)
	await get_tree().process_frame


func _release() -> void:
	for key in [InputActions.LEFT, InputActions.RIGHT, InputActions.JUMP, InputActions.FIRE]:
		Input.action_release(key)


func _clear() -> void:
	_levels.free()
	GameState.reset()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
