extends Node2D
## Tests of the paint effects on the slimes, and of the slimes with the traps and the floor
## switches, started by tests/smoke_test_steps.gd.
##
## Each test builds a room: a platform of paint tiles, sometimes a ceiling, and a slime walking
## right in the middle of the platform. The player is added only when a test needs it.

const SLIME_SCENE := preload("res://enemies/slime/slime.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const SWITCH_SCENE := preload("res://level_objects/switches/floor_switch.tscn")
const BARRIER_SCENE := preload("res://level_objects/laser_barrier/laser_barrier.tscn")
const TILE_SET := preload("res://assets/tilesets/cave_tile_set.tres")
const TILE := 16.0
## Columns of the platform, from -PLATFORM to PLATFORM - 1.
const PLATFORM := 12
const CEILING_ROW := -6
## Height of the player, which must fit under a slime that bounces.
const PLAYER_HEIGHT := 30.0
## Walking speed of a slime that patrols.
const PATROL_SPEED := 40.0
const CHASE_SPEED := 60.0

const NEUTRAL := PaintTiles.PaintColor.NEUTRAL

var _test: Node
var _room: Node2D
var _layer: TileMapLayer
var _slime: Slime


## Runs the tests. [param test] is the smoke test: its [code]check()[/code] reports each one.
func run(test: Node) -> void:
	_test = test
	await _check_blue()
	await _check_green()
	await _check_red()
	await _check_purple()
	await _check_purple_avoided()
	await _check_lost()
	await _check_traps()
	await _check_switch()
	await _check_level_change()


## Blue: the slime walks faster, and falls from the edge where it would turn back.
func _check_blue() -> void:
	_build(NEUTRAL)
	await _frames(60)
	var speed := _slime.velocity.x
	await _frames(400)
	_test.check(
		absf(speed) == PATROL_SPEED and _slime.is_on_floor(),
		"slime on a neutral floor: patrols and turns back at the edge (%.0f px/s)" % speed
	)
	_clear()
	_build(PaintTiles.PaintColor.BLUE)
	await _frames(60)
	speed = _slime.velocity.x
	await _frames(120)
	_test.check(
		speed > 2.5 * PATROL_SPEED and _slime.position.y > TILE,
		"slime on blue: faster, and falls from the edge (%.0f px/s)" % speed
	)
	_clear()


## Green: the slime bounces on the spot, higher than the player, and walks again once the paint
## is gone.
func _check_green() -> void:
	_build(PaintTiles.PaintColor.GREEN)
	await _frames(20)
	var x := _slime.position.x
	var top := INF
	for i in 120:
		await _frames(1)
		top = minf(top, _slime.position.y)
	# The feet of the slime are 8 px under its position, the floor is at 0.
	var height := -(top + 8.0)
	_test.check(
		is_equal_approx(_slime.position.x, x) and height > PLAYER_HEIGHT + 8.0,
		"slime on green: bounces on the spot (%.1f px)" % height
	)
	_paint_floor(NEUTRAL)
	await _frames(90)
	_test.check(
		_slime.is_on_floor() and absf(_slime.velocity.x) == PATROL_SPEED,
		"green gone: the slime walks again"
	)
	_clear()


## Red: the slime stops in the middle of its tile, even to chase the player, and still hurts it.
func _check_red() -> void:
	_build(PaintTiles.PaintColor.RED)
	await _frames(60)
	var x := _slime.position.x
	var player := _add_player(x + 40.0)
	await _frames(60)
	_test.check(
		(
			_slime.stuck
			and is_equal_approx(_slime.position.x, x)
			and absf(fposmod(x, TILE) - TILE / 2.0) < 0.1
		),
		"slime on red: stuck in the middle of its tile (x %.2f)" % x
	)
	player.set_physics_process(false)
	player.global_position = _slime.global_position
	await _frames(5)
	_test.check(player.health.life == 80, "slime stuck on red: still hurts the player")
	player.global_position = Vector2(x + 40.0, -16.0)
	_paint_floor(NEUTRAL)
	await _frames(10)
	_test.check(
		not _slime.stuck and _slime.velocity.x == CHASE_SPEED,
		"red gone: the slime chases the player again"
	)
	_clear()


## Purple: the slime falls to the ceiling and walks there, upside down, then comes back.
func _check_purple() -> void:
	_build(NEUTRAL, NEUTRAL)
	await _frames(20)
	_paint_floor(PaintTiles.PaintColor.PURPLE)
	await _frames(2)
	_paint_floor(NEUTRAL)
	await _frames(60)
	var sprite: AnimatedSprite2D = _slime.get_node("Sprite")
	var y := _slime.position.y
	_test.check(
		_slime.gravity < 0 and _slime.is_on_floor() and sprite.flip_v and sprite.position.y > 0,
		"slime on purple: upside down on the ceiling (y %.1f)" % y
	)
	var x := _slime.position.x
	await _frames(400)
	_test.check(
		(
			_slime.is_on_floor()
			and is_equal_approx(_slime.position.y, y)
			and _slime.position.x != x
			and absf(_slime.velocity.x) == PATROL_SPEED
		),
		"slime on the ceiling: patrols and turns back at the edge"
	)
	_paint_row(CEILING_ROW, PaintTiles.PaintColor.PURPLE)
	await _frames(2)
	_paint_row(CEILING_ROW, NEUTRAL)
	await _frames(60)
	_test.check(
		(
			_slime.gravity > 0
			and _slime.is_on_floor()
			and _slime.position.y > -TILE
			and not sprite.flip_v
			and sprite.position.y < 0
		),
		"slime on a purple ceiling: back on the floor"
	)
	_clear()


## A slime that patrols turns back at purple, a slime that chases the player steps on it.
func _check_purple_avoided() -> void:
	_build(NEUTRAL, NEUTRAL)
	_set_tile(Vector2i(4, 0), PaintTiles.PaintColor.PURPLE)
	var right := -INF
	for i in 400:
		await _frames(1)
		right = maxf(right, _slime.position.x)
	_test.check(
		_slime.gravity > 0 and right > 2.0 * TILE and right < 4.0 * TILE,
		"slime that patrols: turns back at purple (x %.1f)" % right
	)
	_slime.position.x = 2.5 * TILE
	var player := _add_player(6.0 * TILE)
	player.set_physics_process(false)
	for i in 120:
		await _frames(1)
		if _slime.gravity < 0:
			break
	_test.check(_slime.gravity < 0, "slime that chases the player: steps on purple")
	_clear()


## With its gravity reversed and no ceiling, the slime is freed after a while.
func _check_lost() -> void:
	_build(PaintTiles.PaintColor.PURPLE)
	await _frames(120)
	var alive := is_instance_valid(_slime)
	await _frames(120)
	_test.check(alive and not is_instance_valid(_slime), "slime lost above the level: freed")
	_clear()


## The spikes, the laser barriers and the out-of-zone area kill the slimes.
func _check_traps() -> void:
	for path: String in [
		"res://level_objects/spike/spike.tscn",
		"res://level_objects/laser_barrier/laser_barrier.tscn",
		"res://level_objects/out_of_zone/out_of_zone.tscn",
	]:
		_build(NEUTRAL)
		var trap: Node2D = load(path).instantiate()
		trap.position = Vector2(3.5 * TILE, -8.0)
		if trap is LaserBarrier:
			trap.direction = LaserBarrier.Direction.VERTICAL
			trap.length = 8.0
		elif trap.name == &"OutOfZone":
			# The area is 192 px under its position. The slime falls next to the platform.
			trap.position = Vector2(-520.0, -56.0)
			_slime.position.x = (PLATFORM + 3) * TILE
		_room.add_child(trap)
		var health := _slime.health
		for i in 180:
			await _frames(1)
			if not is_instance_valid(health) or health.is_dead():
				break
		_test.check(is_instance_valid(health) and health.is_dead(), "%s: kills a slime" % trap.name)
		await _frames(80)
		_test.check(not is_instance_valid(_slime), "%s: dead slime freed" % trap.name)
		_clear()


## A slime presses a floor switch, and holds it once it is stuck there: the barrier stays off.
## The switch lies across two tiles, as in the levels: either tile will do.
func _check_switch() -> void:
	for column in [2, 3]:
		_build(NEUTRAL)
		_set_tile(Vector2i(column, 0), PaintTiles.PaintColor.RED)
		if column == 2:
			_slime.position.x = 0.5 * TILE
		var button := _add_switch(3.0 * TILE)
		var barrier: LaserBarrier = button.targets[0]
		var shape: CollisionShape2D = barrier.get_node("Area2D/CollisionShape2D")
		await _frames(150)
		_test.check(
			_slime.stuck and button._status and shape.disabled,
			"slime stuck on a switch, tile %d: the barrier stays off" % column
		)
		if column == 2:
			_clear()
			continue
		# The player steps on the switch and leaves: the slime still holds it.
		var player := _add_player(3.0 * TILE)
		player.set_physics_process(false)
		player.global_position.y = -15.0
		await _frames(5)
		player.global_position.y = -200.0
		await _frames(30)
		_test.check(shape.disabled, "the player leaves the switch: the slime still holds it")
		_slime.on_trap_hit()
		await _frames(100)
		_test.check(
			not is_instance_valid(_slime) and not button._status and not shape.disabled,
			"slime of the switch killed: the barrier is back"
		)
		_clear()


## The level goes away while a slime holds a switch: no error of the timer.
func _check_level_change() -> void:
	_build(PaintTiles.PaintColor.RED)
	var button := _add_switch(0.5 * TILE)
	await _frames(30)
	var pressed := button._status
	remove_child(_room)
	_test.check(pressed and button._timer.is_stopped(), "level removed with a slime on a switch")
	add_child(_room)
	_clear()


## Builds a room: a platform on row 0 and, if [param ceiling_color] is a color, a ceiling.
func _build(floor_color: PaintTiles.PaintColor, ceiling_color := -1) -> void:
	_room = Node2D.new()
	_layer = TileMapLayer.new()
	_layer.tile_set = TILE_SET
	_layer.add_to_group(PaintTiles.GROUP)
	_room.add_child(_layer)
	_paint_floor(floor_color)
	if ceiling_color >= 0:
		_paint_row(CEILING_ROW, ceiling_color)
	add_child(_room)
	_slime = SLIME_SCENE.instantiate()
	_slime.position = Vector2(0.5 * TILE, -8.0)
	# It starts the other way: its contact area finds its own body, as if it met another slime.
	_slime.direction = Vector2.LEFT
	_room.add_child(_slime)


func _paint_floor(color: PaintTiles.PaintColor) -> void:
	_paint_row(0, color)


func _paint_row(row: int, color: int) -> void:
	for x in range(-PLATFORM, PLATFORM):
		_set_tile(Vector2i(x, row), color)


func _set_tile(cell: Vector2i, color: int) -> void:
	var coords := Vector2i(color * PaintTiles.BLOCK_SIZE.x + 1, 0)
	_layer.set_cell(cell, PaintTiles.SOURCE_ID, coords)


func _add_player(x: float) -> Player:
	var player: Player = PLAYER_SCENE.instantiate()
	player.position = Vector2(x, -16.0)
	_room.add_child(player)
	return player


## Adds a floor switch at [param x], commanding a barrier far from the platform.
func _add_switch(x: float) -> FloorSwitch:
	var barrier: LaserBarrier = BARRIER_SCENE.instantiate()
	barrier.position = Vector2(0.0, -1000.0)
	_room.add_child(barrier)
	var button: FloorSwitch = SWITCH_SCENE.instantiate()
	button.position = Vector2(x, -8.0)
	button.time = 0.25
	button.targets = [barrier]
	_room.add_child(button)
	return button


func _clear() -> void:
	# Out of the group at once: the next room's slime looks the paint layer up by its group.
	_layer.remove_from_group(PaintTiles.GROUP)
	_room.queue_free()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
