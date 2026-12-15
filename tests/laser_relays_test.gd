extends Node2D
## Tests of the mirrors and of the tinted glass, started by tests/smoke_test_steps.gd: the way of
## the laser, what it paints, and who goes through them.
##
## Each test builds a room: a floor of paint tiles, the relays the test adds, and a player that
## does not move and that has the lasers the test gives it.

const PLAYER_SCENE := preload("res://player/player.tscn")
const SLIME_SCENE := preload("res://enemies/slime/slime.tscn")
const MIRROR_SCENE := preload("res://level_objects/mirror/mirror.tscn")
const GLASS_SCENE := preload("res://level_objects/glass/tinted_glass.tscn")
const TILE_SET := preload("res://assets/tilesets/cave_tile_set.tres")
const TILE := 16.0
## Columns of the floor, from -FLOOR to FLOOR - 1.
const FLOOR := 24
const RANGE := 300.0

const NEUTRAL := PaintTiles.PaintColor.NEUTRAL
const BLUE := PaintTiles.PaintColor.BLUE
const GREEN := PaintTiles.PaintColor.GREEN
const RED := PaintTiles.PaintColor.RED

var _test: Node
var _room: Node2D
var _layer: PaintLayer
var _player: Player
var _weapon: LaserWeapon


## Runs the tests. [param test] is the smoke test: its [code]check()[/code] reports each one.
func run(test: Node) -> void:
	_test = test
	await _check_mirror()
	await _check_tilted_mirror()
	await _check_range()
	await _check_facing_mirrors()
	await _check_glass()
	await _check_aim_line()
	await _check_targets()
	await _check_solid()


## The laser leaves a mirror with the angle it came with, on both sides, and paints beyond it.
func _check_mirror() -> void:
	_build([BLUE])
	_add_mirror(Vector2(0.0, -120.0), 0.0, 200.0)
	_player.position = Vector2(-60.0, -40.0)
	await _aim(Vector2(0.0, -120.0))
	var gun := _weapon.global_position
	var legs := _legs()
	var slope := (gun.y + 120.0) / -gun.x
	var lands := Vector2(120.0 / slope, 0.0)
	_test.check(
		(
			legs.size() == 2
			and legs[0][1].distance_to(Vector2(0.0, -120.0)) < 0.5
			and legs[1][1].distance_to(lands) < 0.5
			and _painted() == [Vector2i(floori(lands.x / TILE), 0)]
		),
		"mirror: the laser leaves with the angle it came with %s" % [legs]
	)
	# From above: the other side.
	_player.position = Vector2(-60.0, -200.0)
	await _aim(Vector2(0.0, -120.0))
	legs = _legs()
	_test.check(
		legs.size() == 2 and legs[1][1].y < -120.0 and legs[1][1].x > 0.0,
		"mirror: reflects on both sides"
	)
	_clear()


func _check_tilted_mirror() -> void:
	_build([BLUE])
	_add_mirror(Vector2(100.0, -60.0), -45.0, 40.0)
	_player.position = Vector2(-20.0, 0.0)
	_player.position.y = -60.0 - _weapon.position.y
	await _aim(Vector2(100.0, -60.0))
	var legs := _legs()
	_test.check(
		legs.size() == 2 and absf(legs[1][1].x - 100.0) < 0.1 and legs[1][1].y < -300.0,
		"mirror tilted by 45 degrees: the laser goes up %s" % [legs]
	)
	_clear()


## A mirror gives the laser its whole range again, a glass does not.
func _check_range() -> void:
	_build([BLUE])
	_player.position = Vector2(0.0, -400.0)
	await _aim(Vector2(200.0, _weapon.global_position.y))
	var plain := _length(_legs())
	_add_glass(Vector2(100.0, _weapon.global_position.y), RED)
	await _frames(2)
	var through := _length(_legs())
	_add_mirror(Vector2(200.0, _weapon.global_position.y), 90.0)
	await _frames(2)
	var legs := _legs()
	var gun := _weapon.global_position.x
	_test.check(
		(
			absf(plain - RANGE) < 0.1
			and absf(through - RANGE) < 0.1
			and legs.size() == 4
			and absf(_length(legs) - (200.0 - gun + RANGE)) < 0.1
		),
		"range: %.0f px, %.0f after a glass, %.0f after a mirror" % [plain, through, _length(legs)]
	)
	_clear()


## Between two mirrors, the laser stops at its fifth leg.
func _check_facing_mirrors() -> void:
	_build([BLUE])
	_player.position = Vector2(0.0, -100.0)
	_add_mirror(Vector2(60.0, -100.0), 90.0)
	_add_mirror(Vector2(-60.0, -100.0), 90.0)
	await _aim(Vector2(60.0, _weapon.global_position.y))
	var legs := _legs()
	_test.check(
		legs.size() == LaserWeapon.MAX_RELAYS + 1 and _painted().is_empty(),
		"mirrors facing each other: the laser stops after %d relays" % (legs.size() - 1)
	)
	_clear()


## Through a glass, the laser paints with the color of the glass, even one whose laser the player
## does not have.
func _check_glass() -> void:
	_build([BLUE])
	_add_glass(Vector2(0.0, -24.0), RED)
	_player.position = Vector2(-60.0, -40.0)
	await _aim(Vector2(40.0, 0.0))
	var red := PaintPalette.get_type(RED)
	var blue := PaintPalette.get_type(BLUE)
	var beams := (
		_weapon
		. _legs
		. filter(func(leg: LaserLeg) -> bool: return leg.visible)
		. map(func(leg: LaserLeg) -> Color: return leg.get_node(^"Beam").default_color)
	)
	var impact: Glow = _weapon.get_node(^"ImpactLight")
	_test.check(
		(
			_painted(RED).size() == 1
			and _painted(BLUE).is_empty()
			and beams == [blue.beam_color, red.beam_color]
			and impact.color == red.glow_color
			and not GameState.is_laser_unlocked(RED)
		),
		"red glass: the blue laser paints in red"
	)
	_add_glass(Vector2(20.0, -24.0), GREEN)
	await _frames(5)
	_test.check(_painted(GREEN).size() == 1, "two panes of glass: the last one gives its color")
	_clear()


## The aim line follows the relays while the laser is off, in the color of each leg.
func _check_aim_line() -> void:
	_build([])
	_add_mirror(Vector2(0.0, -120.0), 0.0, 200.0)
	_player.position = Vector2(-60.0, -40.0)
	await _aim(Vector2(0.0, -120.0), false)
	var line: Line2D = _weapon._legs[0].get_node(^"AimLine")
	var bare := line.default_color
	var legs := _legs()
	GameState.unlock_laser(GREEN)
	GameState.select_laser(GREEN)
	await _frames(2)
	var beam: Line2D = _weapon._legs[0].get_node(^"Beam")
	_test.check(
		(
			legs.size() == 2
			and bare.r == 1.0
			and bare.g == 0.0
			and line.default_color.g > line.default_color.r
			and beam.width == 0.0
			and _painted().is_empty()
		),
		"aim line: follows the mirror, red without a laser, then in the color of the laser"
	)
	_clear()


## The laser still hits its targets after a mirror and stops at the first one.
func _check_targets() -> void:
	_build([BLUE])
	var slime: Slime = SLIME_SCENE.instantiate()
	slime.position = Vector2(60.0, -8.0)
	_room.add_child(slime)
	slime.set_physics_process(false)
	_add_mirror(Vector2(0.0, -100.0), 0.0, 200.0)
	_player.position = Vector2(-60.0, -8.0)
	_player.position.x -= _weapon.position.x
	_player.position.y -= _weapon.position.y
	await _aim(Vector2(0.0, -100.0))
	_test.check(
		slime.health.life < 300 and _painted().is_empty(),
		"mirror: the laser hurts the slime it is sent to"
	)
	_clear()


## The player and the slimes go through a mirror, but not through a glass.
func _check_solid() -> void:
	for with_glass: bool in [false, true]:
		_build([BLUE])
		if with_glass:
			_add_glass(Vector2(0.0, -24.0), RED)
		else:
			_add_mirror(Vector2(0.0, -24.0), 90.0)
		var slime: Slime = SLIME_SCENE.instantiate()
		slime.position = Vector2(120.0, -8.0)
		# It goes left: its contact area finds its own body, as if it met another slime.
		slime.direction = Vector2.RIGHT
		_room.add_child(slime)
		var furthest := INF
		for i in 300:
			await _frames(1)
			furthest = minf(furthest, slime.position.x)
		slime.queue_free()
		_player.position = Vector2(-60.0, -16.0)
		_player.set_physics_process(true)
		await _frames(5)
		Input.action_press(InputActions.RIGHT)
		Input.action_press(InputActions.JUMP)
		await _frames(60)
		Input.action_release(InputActions.RIGHT)
		Input.action_release(InputActions.JUMP)
		if with_glass:
			_test.check(
				furthest > 10.0 and furthest < 60.0 and _player.position.x < -8.0,
				(
					"glass: stops the player (x %.0f), the slime turns back (x %.0f)"
					% [_player.position.x, furthest]
				)
			)
		else:
			_test.check(
				furthest < -30.0 and _player.position.x > 20.0,
				"mirror: the player and the slimes walk through it"
			)
		_clear()


## Builds a room with a neutral floor. The player has the lasers of [param lasers] and the first
## one is selected.
func _build(lasers: Array) -> void:
	GameState.reset()
	for color: PaintTiles.PaintColor in lasers:
		GameState.unlock_laser(color)
	if not lasers.is_empty():
		GameState.select_laser(lasers[0])
	_room = Node2D.new()
	_layer = PaintLayer.new()
	_layer.tile_set = TILE_SET
	_layer.add_to_group(PaintTiles.GROUP)
	_room.add_child(_layer)
	for x in range(-FLOOR, FLOOR):
		_layer.set_cell(Vector2i(x, 0), PaintTiles.SOURCE_ID, Vector2i(1, 1))
	add_child(_room)
	_player = PLAYER_SCENE.instantiate()
	_room.add_child(_player)
	_player.set_physics_process(false)
	_weapon = _player.weapon


func _add_mirror(where: Vector2, degrees: float, length := 48.0) -> Mirror:
	var mirror: Mirror = MIRROR_SCENE.instantiate()
	mirror.position = where
	mirror.rotation_degrees = degrees
	mirror.length = length
	_room.add_child(mirror)
	return mirror


## Adds a vertical pane.
func _add_glass(where: Vector2, color: PaintTiles.PaintColor) -> TintedGlass:
	var glass: TintedGlass = GLASS_SCENE.instantiate()
	glass.position = where
	glass.rotation_degrees = 90.0
	glass.color = color
	_room.add_child(glass)
	return glass


## Aims at [param point], with the laser on if [param fire]. There is no mouse in headless mode.
func _aim(point: Vector2, fire := true) -> void:
	await _frames(1)
	_weapon.rotation = _weapon.global_position.angle_to_point(point)
	_weapon.toggle_casting(fire)
	await _frames(4)


## The ends of each leg of the laser.
func _legs() -> Array:
	var legs := []
	for leg in _weapon._legs:
		if leg.visible:
			var line: Line2D = leg.get_node(^"AimLine")
			legs.append([line.to_global(line.points[0]), line.to_global(line.points[1])])
	return legs


func _length(legs: Array) -> float:
	return legs.reduce(
		func(sum: float, leg: Array) -> float: return sum + leg[0].distance_to(leg[1]), 0.0
	)


## The tiles painted with [param color], or with any paint.
func _painted(color := -1) -> Array[Vector2i]:
	return _layer.get_used_cells().filter(
		func(cell: Vector2i) -> bool:
			var paint := PaintTiles.get_color(_layer, cell)
			return paint == color if color >= 0 else paint != NEUTRAL
	)


func _clear() -> void:
	_weapon.toggle_casting(false)
	# Out of the group at once: the next room looks its paint layer up by its group.
	_layer.remove_from_group(PaintTiles.GROUP)
	_room.queue_free()
	GameState.reset()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
