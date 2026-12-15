extends Node2D
## Tests of the mural and of the floor switches that must be held, started by
## tests/smoke_test_steps.gd.
##
## Each test builds a room: a platform of paint tiles, a switch on it or above it, and a barrier
## far from it that the switch commands.

const MURAL_SCENE := preload("res://level_objects/switches/mural.tscn")
const SWITCH_SCENE := preload("res://level_objects/switches/floor_switch.tscn")
const BARRIER_SCENE := preload("res://level_objects/laser_barrier/laser_barrier.tscn")
const SLIME_SCENE := preload("res://enemies/slime/slime.tscn")
const BLOTTER_SCENE := preload("res://enemies/blotter/blotter.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const TILE_SET := preload("res://assets/tilesets/cave_tile_set.tres")
const TILE := 16.0
## Columns of the platform, from -PLATFORM to PLATFORM - 1.
const PLATFORM := 10

const NEUTRAL := PaintTiles.PaintColor.NEUTRAL
const BLUE := PaintTiles.PaintColor.BLUE
const GREEN := PaintTiles.PaintColor.GREEN
const RED := PaintTiles.PaintColor.RED

var _test: Node
var _room: Node2D
var _layer: PaintLayer
var _barrier: LaserBarrier


## Runs the tests. [param test] is the smoke test: its [code]check()[/code] reports each one.
func run(test: Node) -> void:
	_test = test
	await _check_mural()
	await _check_mural_at_start()
	await _check_mural_blotter()
	await _check_mural_picture()
	await _check_mural_misplaced()
	await _check_hold()
	await _check_hold_slime()


## The mural turns its barrier off while its tiles have its colors, whatever the other ones.
func _check_mural() -> void:
	_build()
	var mural := _add_mural([BLUE, NEUTRAL, RED], Vector2i(2, -3))
	_paint(3, GREEN)
	await _frames(5)
	var states := [[mural._right.duplicate(), _is_off()]]
	for step: Array in [[2, BLUE], [4, RED], [3, NEUTRAL], [1, GREEN], [5, GREEN], [4, GREEN]]:
		_paint(step[0], step[1])
		await _frames(10)
		states.append([mural._right.duplicate(), _is_off()])
	(
		_test
		. check(
			(
				states
				== [
					[[false, false, false], false],
					[[true, false, false], false],
					[[true, false, true], false],
					[[true, true, true], true],
					[[true, true, true], true],
					[[true, true, true], true],
					[[true, true, false], false],
				]
			),
			"mural: on while its tiles have its colors, one lamp for each tile %s" % [states]
		)
	)
	_clear()


func _check_mural_at_start() -> void:
	_build()
	_paint(0, RED)
	_add_mural([RED, NEUTRAL], Vector2i(0, -2))
	await _frames(5)
	var off := _is_off()
	await _frames(90)
	_test.check(
		off and _is_off(), "mural: on from the start when its tiles are right, and stays on"
	)
	_clear()


## The player cannot make a tile neutral again, but a Blotter can.
func _check_mural_blotter() -> void:
	_build()
	_paint(0, BLUE)
	_add_mural([NEUTRAL, NEUTRAL], Vector2i(0, -3))
	GameState.unlock_laser(BLUE)
	var player := _add_player(Vector2(0.0, -80.0))
	player.set_physics_process(false)
	var blotter: Blotter = BLOTTER_SCENE.instantiate()
	blotter.position = Vector2(1.5 * TILE, -0.5 * TILE)
	_room.add_child(blotter)
	await _frames(10)
	var before := _is_off()
	var waited := 0
	while not _is_off() and waited < 300:
		await _frames(1)
		waited += 1
	_test.check(not before and _is_off(), "mural: a Blotter makes its neutral tiles")
	blotter.on_trap_hit()
	await _frames(15)
	_test.check(not _is_off(), "mural: off when the Blotter bursts and gives the paint back")
	GameState.reset()
	_clear()


## The picture has the colors in the order of the pattern, and each mural has its own.
func _check_mural_picture() -> void:
	_build()
	var first := _add_mural([RED, NEUTRAL, GREEN, BLUE], Vector2i(-6, -3))
	var second := _add_mural([BLUE], Vector2i(4, -3))
	await _frames(2)
	var picture: Image = (first.get_node(^"Sprite") as Sprite2D).texture.get_image()
	var atlas: Image = load("res://assets/sprites/obj/Mural.png").get_image()
	var wrong := []
	for i in first.pattern.size():
		for at: Vector2i in [Vector2i(2, 5), Vector2i(8, 8), Vector2i(12, 15)]:
			var expected := atlas.get_pixelv(at + Vector2i(4 + first.pattern[i] * 16, 0))
			if picture.get_pixelv(at + Vector2i(4 + i * 16, 0)) != expected:
				wrong.append([i, at])
	var small: Texture2D = (second.get_node(^"Sprite") as Sprite2D).texture
	_test.check(
		wrong.is_empty() and picture.get_width() == 72 and small.get_width() == 24,
		"mural: its picture shows its pattern %s" % [wrong]
	)
	_clear()


## A mural over a row that is too short says so, and stays off.
func _check_mural_misplaced() -> void:
	_build()
	print("The next ERROR is expected: the test builds a misplaced mural.")
	_add_mural([NEUTRAL, NEUTRAL], Vector2i(PLATFORM - 1, -3))
	await _frames(10)
	_test.check(not _is_off(), "mural: stays off without its row of tiles")
	_clear()


## With a hold time, the switch turns on once it was held that long without a break.
func _check_hold() -> void:
	_build()
	var button := _add_switch(1.0)
	var player := _add_player(Vector2(0.5 * TILE, -15.0))
	player.set_physics_process(false)
	await _frames(45)
	var early := _is_off()
	player.position.y = -100.0
	await _frames(5)
	player.position.y = -15.0
	await _frames(45)
	var again := _is_off()
	await _frames(25)
	var held := _is_off()
	await _frames(60)
	var still := _is_off()
	player.position.y = -100.0
	await _frames(10)
	var after := _is_off()
	await _frames(15)
	_test.check(
		[early, again, held, still, after, _is_off()] == [false, false, true, true, true, false],
		"floor switch with a hold time: on after 1 s without a break, off 0.25 s after"
	)
	_test.check(not button.is_physics_processing(), "floor switch: its gauge is gone")
	_clear()


## A slime that walks over the switch does not turn it on. Stuck on it, it does.
func _check_hold_slime() -> void:
	_build()
	_add_switch(1.0)
	var slime: Slime = SLIME_SCENE.instantiate()
	slime.position = Vector2(-3.0 * TILE, -8.0)
	_room.add_child(slime)
	var passes := 0
	var opened := false
	var side := signf(slime.position.x)
	for i in 900:
		await _frames(1)
		opened = opened or _is_off()
		if signf(slime.position.x - 0.5 * TILE) != side:
			side = -side
			passes += 1
	_paint(0, RED)
	var waited := 0
	while not _is_off() and waited < 1200:
		await _frames(1)
		waited += 1
	var stuck := slime.stuck
	await _frames(300)
	_test.check(
		passes >= 2 and not opened and stuck and _is_off(),
		"floor switch with a hold time: %d passes of a slime, then one stuck on it" % passes
	)
	slime.on_trap_hit()
	await _frames(100)
	_test.check(not _is_off(), "floor switch with a hold time: off without the slime")
	_clear()


## Builds a room with a neutral platform on row 0.
func _build() -> void:
	_room = Node2D.new()
	_layer = PaintLayer.new()
	_layer.tile_set = TILE_SET
	_layer.add_to_group(PaintTiles.GROUP)
	_room.add_child(_layer)
	for x in range(-PLATFORM, PLATFORM):
		_layer.set_cell(Vector2i(x, 0), PaintTiles.SOURCE_ID, Vector2i(1, 1))
	add_child(_room)
	_barrier = BARRIER_SCENE.instantiate()
	_barrier.position = Vector2(0.0, -1000.0)


## Adds a mural at [param cell], then its barrier: as in a level, the mural can be ready first.
func _add_mural(pattern: Array, cell: Vector2i) -> Mural:
	var mural: Mural = MURAL_SCENE.instantiate()
	mural.pattern.assign(pattern)
	mural.position = (Vector2(cell) + Vector2(0.5, 0.5)) * TILE
	mural.targets = [_barrier]
	_room.add_child(mural)
	if not _barrier.is_inside_tree():
		_room.add_child(_barrier)
	return mural


## Adds a floor switch in the middle of the tile 0.
func _add_switch(hold: float) -> FloorSwitch:
	_room.add_child(_barrier)
	var button: FloorSwitch = SWITCH_SCENE.instantiate()
	button.position = Vector2(0.5 * TILE, -8.0)
	button.time = 0.25
	button.hold = hold
	button.targets = [_barrier]
	_room.add_child(button)
	return button


func _add_player(where: Vector2) -> Player:
	var player: Player = PLAYER_SCENE.instantiate()
	player.position = where
	_room.add_child(player)
	return player


## Whether the barrier is off.
func _is_off() -> bool:
	return (_barrier.get_node(^"Area2D/CollisionShape2D") as CollisionShape2D).disabled


func _paint(column: int, color: PaintTiles.PaintColor) -> void:
	PaintTiles.set_color(_layer, Vector2i(column, 0), color)


func _clear() -> void:
	# Out of the group at once: the next room looks its paint layer up by its group.
	_layer.remove_from_group(PaintTiles.GROUP)
	_room.queue_free()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
