extends Node2D
## Tests of the Blotter, started by tests/smoke_test_steps.gd: what it drinks, what hurts it and
## what it gives back.
##
## Each test builds a room: a platform of paint tiles, a Blotter on it or, for a ceiling, under
## it, and a player that does not move and that has the lasers the test gives it.

const BLOTTER_SCENE := preload("res://enemies/blotter/blotter.tscn")
const SLIME_SCENE := preload("res://enemies/slime/slime.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const TILE_SET := preload("res://assets/tilesets/cave_tile_set.tres")
const TILE := 16.0
## Columns of the platform, from -PLATFORM to PLATFORM - 1.
const PLATFORM := 6
## Where the player waits: far enough from the Blotter not to touch it, close enough to wake it.
const PLAYER_POSITION := Vector2(0.0, -100.0)
## Physics frames that the Blotter takes to drink a tile.
const DRINK_FRAMES := 36
const DIGEST_FRAMES := 240

const NEUTRAL := PaintTiles.PaintColor.NEUTRAL
const BLUE := PaintTiles.PaintColor.BLUE
const GREEN := PaintTiles.PaintColor.GREEN
const PURPLE := PaintTiles.PaintColor.PURPLE
const RED := PaintTiles.PaintColor.RED

var _test: Node
var _room: Node2D
var _layer: PaintLayer
var _blotter: Blotter
var _player: Player


## Runs the tests. [param test] is the smoke test: its [code]check()[/code] reports each one.
func run(test: Node) -> void:
	_test = test
	await _check_sleep()
	for ceiling: bool in [false, true]:
		await _check_drink(ceiling)
		await _check_burst(ceiling)
	await _check_colors()
	await _check_patrol()
	await _check_laser()
	await _check_real_laser()
	await _check_contact()
	await _check_traps()
	await _check_released()
	for entry: LevelEntry in SceneRouter.level_sequence.levels:
		await _check_level(entry)


## It sleeps while the player is far, and wakes up when the player comes close.
func _check_sleep() -> void:
	_build([BLUE])
	_paint_row(BLUE)
	_player.position = Vector2(220.0, -8.0)
	await _frames(60)
	var asleep := _blotter._state == Blotter.State.SLEEP and _painted().size() == 2 * PLATFORM
	_player.position.x = 150.0
	await _frames(10)
	var audio: AudioStreamPlayer2D = _blotter.get_node("Audio")
	var heard := audio.playing
	await _frames(DRINK_FRAMES - 5)
	var awake := _blotter.drunk == 1
	_player.position.x = 220.0
	await _frames(DRINK_FRAMES + 60)
	_test.check(
		(
			asleep
			and heard
			and awake
			and _blotter._state == Blotter.State.SLEEP
			and _blotter.drunk <= 2
		),
		"blotter: sleeps while the player is far"
	)
	_clear()


## It drinks three tiles, the closest first, then digests for 4 s and starts again.
func _check_drink(ceiling: bool) -> void:
	_build([RED], ceiling)
	_paint_row(RED)
	var paint_glow := PaintGlow.new()
	_room.add_child(paint_glow)
	paint_glow.follow(_layer)
	var start := _blotter.position
	var most := 0
	var full_after := 0
	for i in 300:
		await _frames(1)
		most = maxi(most, _blotter.drunk)
		if _blotter._state == Blotter.State.FULL:
			full_after = i
			break
	var empty := _painted(NEUTRAL)
	_test.check(
		(
			_blotter.color == RED
			and empty.size() == 3
			and _row_ends(empty).y - _row_ends(empty).x == 2
			and Vector2i(0, 0) in empty
			and absi(full_after - 190) <= 5
			and _blotter.position.y == start.y
		),
		"blotter %s: drinks three tiles in %d frames" % [_place(ceiling), full_after]
	)
	await _frames(DIGEST_FRAMES - 5)
	var still_full := _blotter._state == Blotter.State.FULL and _blotter.drunk == 3
	await _frames(10)
	var digested := _blotter.drunk == 0 and _blotter.color == NEUTRAL
	for i in 2400:
		await _frames(1)
		most = maxi(most, _blotter.drunk)
		if _painted().is_empty():
			break
	_test.check(
		still_full and digested and most == 3 and _painted().is_empty(),
		"blotter %s: digests for 4 s, then drinks the rest of the row" % _place(ceiling)
	)
	await _frames(90)
	_test.check(
		paint_glow.get_child_count() == 0,
		"blotter %s: the light of the paint goes out" % _place(ceiling)
	)
	_clear()


## It gives back as many tiles as it drank, in the last color, on its row only.
func _check_burst(ceiling: bool) -> void:
	var wrong := []
	for column: int in [-PLATFORM, 0, PLATFORM - 1]:
		for count in [0, 1, 2, 3]:
			_build([BLUE, GREEN], ceiling, column)
			await _frames(5)
			_blotter.drunk = count
			_blotter.color = GREEN if count > 0 else NEUTRAL
			_blotter.on_trap_hit()
			await _frames(2)
			var painted := _painted()
			var ends := _row_ends(painted)
			if (
				is_instance_valid(_blotter)
				or painted.size() != count
				or _painted(GREEN).size() != count
				or (count > 0 and (ends.y - ends.x != count - 1 or column < ends.x))
				or (count > 0 and column > ends.y)
			):
				wrong.append([column, count, painted])
			_clear()
	_test.check(
		wrong.is_empty(), "blotter %s: gives back what it drank %s" % [_place(ceiling), wrong]
	)
	# The tiles that already have its color do not count.
	_build([BLUE], ceiling)
	_paint_row(BLUE)
	await _until(func() -> bool: return _blotter.drunk == 2)
	var empty := _painted(NEUTRAL).size()
	_blotter.on_trap_hit()
	await _frames(2)
	_test.check(
		empty == 2 and _painted(BLUE).size() == 2 * PLATFORM,
		"blotter %s: gives back the two tiles it drank in a painted row" % _place(ceiling)
	)
	_clear()


## It leaves the colors whose laser the player does not have. Of two colors, it keeps the last.
func _check_colors() -> void:
	_build([BLUE, GREEN])
	_paint(Vector2i(-1, 0), PURPLE)
	_paint(Vector2i(1, 0), BLUE)
	_paint(Vector2i(3, 0), GREEN)
	await _until(func() -> bool: return _blotter.drunk == 2)
	await _frames(DRINK_FRAMES + 120)
	var left := _painted()
	_test.check(
		left == [Vector2i(-1, 0)] and _blotter.drunk == 2 and _blotter.color == GREEN,
		"blotter: leaves the paint whose laser the player does not have %s" % [left]
	)
	_blotter.on_trap_hit()
	await _frames(2)
	_test.check(
		_painted(GREEN).size() == 2 and _painted(BLUE).is_empty(),
		"blotter: gives back the last color it drank"
	)
	_clear()


## Without paint, it goes from one end of its row to the other, and a wall shortens the row.
func _check_patrol() -> void:
	_build([BLUE])
	var wall := TileMapLayer.new()
	wall.tile_set = TILE_SET
	wall.set_cell(Vector2i(3, -1), 0, Vector2i(2, 3))
	_room.add_child(wall)
	var ends := Vector2(INF, -INF)
	for i in 900:
		await _frames(1)
		ends = Vector2(minf(ends.x, _blotter.position.x), maxf(ends.y, _blotter.position.x))
	var expected := Vector2(-PLATFORM + 0.5, 2.5) * TILE
	_test.check(
		ends.is_equal_approx(expected),
		"blotter: rolls to the end of its row and to the wall (%.0f to %.0f)" % [ends.x, ends.y]
	)
	_clear()


## The laser of its color slides off it, the others kill it in 18 physics frames.
func _check_laser() -> void:
	_build([BLUE, GREEN])
	await _frames(2)
	_blotter.drunk = 1
	_blotter.color = BLUE
	for i in 60:
		_hit(BLUE)
	var bar: Range = _blotter.get_node("LifeBar")
	var slides := _blotter.health.life == 180 and not bar.visible
	await _frames(1)
	var slip: GPUParticles2D = _blotter.get_node("Slip")
	var sparks := slip.emitting
	await _frames(1)
	var hits := 0
	while not _blotter.health.is_dead():
		_hit(GREEN)
		hits += 1
	_test.check(
		slides and sparks and not slip.emitting and hits == 18 and bar.visible,
		"blotter: its color slides off it, another color kills it in %d hits" % hits
	)
	_clear()
	_build([BLUE])
	await _frames(2)
	_hit(BLUE)
	_test.check(_blotter.health.life == 170, "blotter: every color hurts it while it is dry")
	_clear()


## The laser of the player reaches it, on a layer that the player walks through.
func _check_real_laser() -> void:
	_build([BLUE, GREEN])
	_player.position = Vector2(-60.0, -24.0)
	GameState.select_laser(BLUE)
	await _frames(3)
	_player.weapon.rotation = _player.weapon.global_position.angle_to_point(
		_blotter.global_position
	)
	_player.weapon.toggle_casting(true)
	await _frames(10)
	var hurt := _blotter.health.life
	await _frames(15)
	_test.check(
		hurt < 180 and hurt > 0 and not is_instance_valid(_blotter),
		"blotter: killed by the laser of the player"
	)
	_player.weapon.toggle_casting(false)
	_clear()


## It hurts the player, who walks through it.
func _check_contact() -> void:
	_build([BLUE])
	_player.position = Vector2(-40.0, -16.0)
	_player.set_physics_process(true)
	_player.velocity = Vector2.ZERO
	await _frames(10)
	Input.action_press(InputActions.RIGHT)
	await _frames(90)
	Input.action_release(InputActions.RIGHT)
	_test.check(
		_player.health.life == 90 and _player.position.x > _blotter.position.x + TILE,
		"blotter: takes 10 of life from the player, who walks through it"
	)
	_clear()


## The spikes and the laser barriers kill it.
func _check_traps() -> void:
	for path: String in [
		"res://level_objects/spike/spike.tscn",
		"res://level_objects/laser_barrier/laser_barrier.tscn",
	]:
		_build([BLUE])
		var trap: Node2D = load(path).instantiate()
		trap.position = Vector2(-3.5 * TILE, -8.0)
		if trap is LaserBarrier:
			trap.position.y = -40.0
			trap.direction = LaserBarrier.Direction.VERTICAL
			trap.length = 40.0
		_room.add_child(trap)
		_paint(Vector2i(1, 0), BLUE)
		var drank := await _until(func() -> bool: return _blotter.drunk == 1)
		var empty := _painted().is_empty()
		await _until(func() -> bool: return not is_instance_valid(_blotter))
		_test.check(
			drank and empty and not is_instance_valid(_blotter) and _painted(BLUE).size() == 1,
			"%s: kills a blotter, which gives back its paint" % trap.name
		)
		_clear()


## It lets go of what the red paint holds: the player on the ceiling, a slime on the floor.
func _check_released() -> void:
	_build([RED], true)
	_paint(Vector2i(2, 0), RED)
	_paint(Vector2i(3, 0), RED)
	_player.position = Vector2(3.0 * TILE, 40.0)
	_player.set_physics_process(true)
	_player.velocity = Vector2(0.0, -120.0)
	await _frames(20)
	var held := _player.sticky
	await _until(func() -> bool: return _painted().is_empty())
	await _frames(30)
	_test.check(
		held and not _player.sticky and _player.position.y > 40.0,
		"blotter: the player falls from the red ceiling it drank"
	)
	_clear()
	_build([RED])
	_paint_row(RED)
	var slime: Slime = SLIME_SCENE.instantiate()
	slime.position = Vector2(-0.5 * TILE, -8.0)
	_room.add_child(slime)
	_player.position = Vector2(-4.0 * TILE, -100.0)
	await _frames(20)
	var stuck := slime.stuck
	var x := slime.position.x
	await _until(func() -> bool: return _blotter.drunk == 3)
	await _frames(10)
	_test.check(
		stuck and not slime.stuck and slime.position.x != x,
		"blotter: a slime stuck on the red it drank walks again"
	)
	_clear()


## Each Blotter of a level is on a row of paint tiles, and has something to drink there or some
## room to roll.
func _check_level(entry: LevelEntry) -> void:
	var level := entry.instantiate()
	var blotters := level.find_children("*", "Blotter", false)
	if blotters.is_empty():
		level.free()
		return
	add_child(level)
	await _frames(3)
	var rows := []
	for blotter: Blotter in blotters:
		var x := blotter.position.x
		var on_row := blotter._measure_row()
		rows.append([blotter._first, blotter._last])
		on_row = on_row and blotter._last.x - blotter._first.x >= 4
		if not on_row or not is_equal_approx(x, blotter._tile_x(blotter._cell())):
			rows.append("%s is misplaced" % blotter.name)
	_test.check(
		rows.size() == blotters.size(),
		"%s: %d blotters, on the rows %s" % [entry.id, blotters.size(), rows]
	)
	# Out of the group at once, as in _clear().
	level.get_node(^"Platforms").remove_from_group(PaintTiles.GROUP)
	level.queue_free()


## Hits the Blotter once with the laser of [param color], from the front.
func _hit(color: PaintTiles.PaintColor) -> void:
	_blotter.on_laser_hit(PaintPalette.get_type(color), _blotter.position, Vector2.UP)


## Builds a room whose platform is neutral, with a Blotter over the tile at [param column]. The
## player has the lasers of [param lasers].
func _build(lasers: Array, ceiling := false, column := 0) -> void:
	GameState.reset()
	for color: PaintTiles.PaintColor in lasers:
		GameState.unlock_laser(color)
	_room = Node2D.new()
	_layer = PaintLayer.new()
	_layer.tile_set = TILE_SET
	_layer.add_to_group(PaintTiles.GROUP)
	_room.add_child(_layer)
	var atlas_row := 0 if ceiling else 1
	for x in range(-PLATFORM, PLATFORM):
		_layer.set_cell(Vector2i(x, 0), PaintTiles.SOURCE_ID, Vector2i(1, atlas_row))
	add_child(_room)
	_player = PLAYER_SCENE.instantiate()
	_player.position = PLAYER_POSITION
	_player.set_physics_process(false)
	_room.add_child(_player)
	_player.set_physics_process(false)
	_blotter = BLOTTER_SCENE.instantiate()
	_blotter.position = Vector2((column + 0.5) * TILE, 1.5 * TILE if ceiling else -0.5 * TILE)
	_blotter.rotation = PI if ceiling else 0.0
	_room.add_child(_blotter)


func _paint(cell: Vector2i, color: PaintTiles.PaintColor) -> void:
	PaintTiles.set_color(_layer, cell, color)


func _paint_row(color: PaintTiles.PaintColor) -> void:
	for x in range(-PLATFORM, PLATFORM):
		_paint(Vector2i(x, 0), color)


## The tiles painted with [param color], or with any paint.
func _painted(color := -1) -> Array[Vector2i]:
	return _layer.get_used_cells().filter(
		func(cell: Vector2i) -> bool:
			var paint := PaintTiles.get_color(_layer, cell)
			return paint == color if color >= 0 else paint != NEUTRAL
	)


## First and last columns of [param cells].
func _row_ends(cells: Array[Vector2i]) -> Vector2i:
	var columns := cells.map(func(cell: Vector2i) -> int: return cell.x)
	return Vector2i(columns.min(), columns.max()) if not columns.is_empty() else Vector2i.ZERO


func _place(ceiling: bool) -> String:
	return "on a ceiling" if ceiling else "on a floor"


func _clear() -> void:
	# Out of the group at once: the next room's Blotter looks the paint layer up by its group.
	_layer.remove_from_group(PaintTiles.GROUP)
	_room.queue_free()
	GameState.reset()


## Waits until [param condition] is true, 20 s at most. Returns whether it is.
func _until(condition: Callable) -> bool:
	for i in 1200:
		if condition.call():
			return true
		await _frames(1)
	return false


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
