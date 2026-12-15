extends Node2D
## Tests of the [Facet], started by tests/smoke_test_steps.gd: where it sends the laser, what stops
## it, what the paint does to it and where it turns back.
##
## Each test builds a room: a floor of paint tiles, sometimes a ceiling, a Facet that walks right in
## the middle of the floor, and a player that does not move and that has every laser.

const PLAYER_SCENE := preload("res://player/player.tscn")
const FACET_SCENE := preload("res://enemies/facet/facet.tscn")
const SLIME_SCENE := preload("res://enemies/slime/slime.tscn")
const GLASS_SCENE := preload("res://level_objects/glass/tinted_glass.tscn")
const SPIKE_SCENE := preload("res://level_objects/spike/spike.tscn")
const BARRIER_SCENE := preload("res://level_objects/laser_barrier/laser_barrier.tscn")
const TILE_SET := preload("res://assets/tilesets/cave_tile_set.tres")
const TILE := 16.0
## Columns of the floor, from -FLOOR to FLOOR - 1.
const FLOOR := 12
const CEILING_ROW := -9
const RANGE := 300.0
const SPEED := 24.0
## Half of the body of a Facet.
const BODY := 9.0

const NEUTRAL := PaintTiles.PaintColor.NEUTRAL
const BLUE := PaintTiles.PaintColor.BLUE
const GREEN := PaintTiles.PaintColor.GREEN
const PURPLE := PaintTiles.PaintColor.PURPLE
const RED := PaintTiles.PaintColor.RED
## Angles of the quills of a Facet that walks right on the floor, above the horizontal.
const ANGLES := {BLUE: 20.0, GREEN: 65.0, PURPLE: 115.0, RED: 160.0}

var _test: Node
var _room: Node2D
var _layer: PaintLayer
var _facet: Facet
var _player: Player
var _weapon: LaserWeapon


## Runs the tests. [param test] is the smoke test: its [code]check()[/code] reports each one.
func run(test: Node) -> void:
	_test = test
	await _check_quills()
	await _check_dazzle()
	await _check_light()
	await _check_notes()
	await _check_glass()
	await _check_two_facets()
	await _check_paint()
	await _check_ceiling()
	await _check_edges()
	await _check_traps()
	await _check_crowd()


## The laser goes out through the quill of its color, wherever it comes from, for a Facet that
## walks right or left, on the floor or on the ceiling. It can go as far as from the gun again.
func _check_quills() -> void:
	_build()
	_facet.set_physics_process(false)
	_facet.position = Vector2(0.0, -400.0)
	var wrong := []
	for upside_down: bool in [false, true]:
		for right: bool in [true, false]:
			for color: PaintTiles.PaintColor in ANGLES:
				GameState.select_laser(color)
				var angle := deg_to_rad(ANGLES[color])
				var way := Vector2(cos(angle), -sin(angle))
				if not right:
					way.x = -way.x
				if upside_down:
					way.y = -way.y
				for from: Vector2 in [
					Vector2(-120, 10), Vector2(90, 60), Vector2(20, -80), Vector2(-60, -60)
				]:
					_player.position = _facet.position + from
					await _aim(_facet.position + Vector2(3, 2))
					var legs := _legs()
					if (
						legs.size() != 2
						or legs[0][1] != _facet.position
						or legs[1][0] != _facet.position
						or legs[1][1].distance_to(_facet.position + way * RANGE) > 0.1
					):
						wrong.append([color, right, upside_down, from, legs])
			_facet.on_trap_hit()
		_facet.reverse_gravity()
	_test.check(
		wrong.is_empty(), "Facet: the laser leaves through the quill of its color %s" % [wrong]
	)
	_clear()


## Only a shot dazzles it, not the aim line. It walks again half a second after.
func _check_dazzle() -> void:
	_build()
	_player.position = Vector2(-100.0, -16.0)
	await _frames(20)
	var x := _facet.position.x
	for i in 20:
		await _aim_at_facet(false)
	var walked := _facet.position.x - x
	_test.check(
		walked > 0.9 * SPEED * 20 / 60.0 and not _facet.is_dazzled() and _legs().size() == 2,
		"Facet: the aim line goes through it and does not stop it (%.1f px)" % walked
	)
	for i in 30:
		await _aim_at_facet(true)
	x = _facet.position.x
	for i in 30:
		await _aim_at_facet(true)
	var sprite: AnimatedSprite2D = _facet.get_node(^"Sprite")
	var quills: Sprite2D = _facet.get_node(^"Quills")
	_test.check(
		(
			_facet.position.x == x
			and _facet.dazzled_by == BLUE
			and sprite.animation == &"dazzled"
			and quills.frame == BLUE
		),
		"Facet: a shot stops it and lights its quill"
	)
	_weapon.toggle_casting(false)
	await _frames(27)
	var after := _facet.position.x
	await _frames(30)
	_test.check(
		after == x and _facet.position.x > x + 5.0 and quills.frame == NEUTRAL,
		"Facet: walks again half a second after the shot"
	)
	_clear()


## Its light takes the color of the laser that goes through it.
func _check_light() -> void:
	_build()
	_player.position = Vector2(-100.0, -16.0)
	var light: Glow = _facet.get_node(^"Light")
	await _frames(20)
	var calm := light.strength
	GameState.select_laser(RED)
	for i in 20:
		await _aim_at_facet(true)
	_test.check(
		light.color == PaintPalette.get_type(RED).glow_color and light.strength > calm,
		"Facet: its light takes the color of the laser"
	)
	_clear()


## A shot makes it ring once, with the note of its color. The aim line does not.
func _check_notes() -> void:
	_build()
	_player.position = Vector2(-100.0, -16.0)
	var audio: AudioStreamPlayer2D = _facet.get_node(^"Audio")
	await _frames(20)
	await _aim_at_facet(false)
	var silent := not audio.playing
	var pitches := []
	for color: PaintTiles.PaintColor in ANGLES:
		GameState.select_laser(color)
		for i in 3:
			await _aim_at_facet(true)
		if audio.playing and audio.pitch_scale not in pitches:
			pitches.append(audio.pitch_scale)
		# The same shot goes on: no other note.
		audio.stop()
		for i in 3:
			await _aim_at_facet(true)
		silent = silent and not audio.playing
	_test.check(
		silent and pitches.size() == ANGLES.size() and audio.bus == &"SFX",
		"Facet: one note for each color %s, and only one for each shot" % [pitches]
	)
	_clear()


## A glass before it chooses the way out, a glass after it chooses the paint.
func _check_glass() -> void:
	for before: bool in [true, false]:
		_build()
		_facet.set_physics_process(false)
		_facet.position = Vector2(0.0, -8.0)
		for x in range(-FLOOR, FLOOR):
			_layer.set_cell(Vector2i(x, CEILING_ROW), PaintTiles.SOURCE_ID, Vector2i(1, 1))
		var glass: TintedGlass = GLASS_SCENE.instantiate()
		glass.color = GREEN if before else PURPLE
		glass.length = 64.0
		if before:
			glass.rotation_degrees = 90.0
			glass.position = Vector2(-40.0, -20.0)
		else:
			GameState.select_laser(GREEN)
			glass.position = Vector2(30.0, -90.0)
		_room.add_child(glass)
		_player.position = Vector2(-100.0, -16.0)
		await _aim_at_facet(true)
		await _frames(5)
		# The underside of the ceiling is 128 px above the floor: 120 px above its heart.
		var expected := Vector2i(floori(120.0 / tan(deg_to_rad(65.0)) / TILE), CEILING_ROW)
		_test.check(
			_painted() == [expected] and PaintTiles.get_color(_layer, expected) == glass.color,
			(
				"Facet: a glass %s it chooses the %s"
				% (["before", "way out"] if before else ["after", "paint"])
			)
		)
		_clear()


## Two Facets that send the laser to each other: it stops after four relays.
func _check_two_facets() -> void:
	_build()
	_facet.set_physics_process(false)
	_facet.position = Vector2(0.0, -300.0)
	var other: Facet = FACET_SCENE.instantiate()
	other.direction = Vector2.LEFT
	_room.add_child(other)
	other.set_physics_process(false)
	# Blue goes up to the other one, which is upside down and sends it back down.
	other.position = _facet.position + Vector2.from_angle(deg_to_rad(-20.0)) * 80.0
	other.reverse_gravity()
	_player.position = Vector2(-100.0, -300.0)
	await _aim(_facet.position)
	_test.check(
		_legs().size() == LaserWeapon.MAX_RELAYS + 1,
		"two Facets facing each other: the laser stops after %d relays" % (_legs().size() - 1)
	)
	_clear()


## The paint does to it what it does to a slime.
func _check_paint() -> void:
	_build(BLUE)
	await _frames(60)
	var speed := _facet.velocity.x
	await _frames(500)
	_test.check(
		speed > 2.9 * SPEED and _facet.is_on_floor() and _facet.position.y < 0.0,
		"Facet on blue: three times faster, and still turns back at the edge (%.0f px/s)" % speed
	)
	_clear()

	_build(GREEN)
	await _frames(20)
	var x := _facet.position.x
	var top := INF
	for i in 120:
		await _frames(1)
		top = minf(top, _facet.position.y)
	_test.check(
		_facet.position.x == x and top < -50.0,
		"Facet on green: bounces on the spot (%.0f px)" % (-8.0 - top)
	)
	_clear()

	_build(RED)
	await _frames(90)
	x = _facet.position.x
	var held := _facet.stuck
	var sprite: AnimatedSprite2D = _facet.get_node(^"Sprite")
	var animation := sprite.animation
	_paint_floor(NEUTRAL)
	await _frames(60)
	_test.check(
		(
			held
			and absf(fposmod(x, TILE) - TILE / 2.0) < 0.1
			and animation == &"stuck"
			and _facet.position.x > x + 10.0
		),
		"Facet on red: stuck in the middle of its tile, until the paint changes (x %.2f)" % x
	)
	_clear()


## Purple sends it to the ceiling, upside down. It walks there, and purple brings it back.
func _check_ceiling() -> void:
	_build(NEUTRAL, NEUTRAL)
	await _frames(20)
	var x := _facet.position.x
	_paint_floor(PURPLE)
	await _frames(2)
	_paint_floor(NEUTRAL)
	for i in 60:
		await _frames(1)
		if _facet.velocity.y < -100.0:
			break
	while _facet.velocity.y < -100.0:
		await _frames(1)
	var fell := _facet.position.x - x
	await _frames(2)
	var landed := _facet.is_on_floor()
	var y := _facet.position.y
	await _frames(60)
	var quills: Sprite2D = _facet.get_node(^"Quills")
	var ceiling_y := (CEILING_ROW + 1) * TILE
	_test.check(
		(
			landed
			and fell >= 0.0
			and fell < 2.0
			and absf(y - (ceiling_y + 8.0)) < 0.2
			and quills.flip_v
			and quills.position.y == 2.0
			and _facet.get_way_out(GREEN).y > 0.0
			and _facet.position.x > x + 15.0
		),
		"Facet on purple: walks on the ceiling, its quills down (y %.1f, %.1f px aside)" % [y, fell]
	)
	var turns := await _count_turns(1200)
	_test.check(
		turns >= 1 and _facet.is_on_floor() and _facet.gravity < 0.0,
		"Facet on the ceiling: turns back at the edges (%d times)" % turns
	)
	for column in range(-FLOOR, FLOOR):
		PaintTiles.set_color(_layer, Vector2i(column, CEILING_ROW), PURPLE)
	await _frames(2)
	for column in range(-FLOOR, FLOOR):
		PaintTiles.set_color(_layer, Vector2i(column, CEILING_ROW), NEUTRAL)
	await _frames(60)
	_test.check(
		_facet.gravity > 0.0 and absf(_facet.position.y + 8.0) < 0.2 and not quills.flip_v,
		"Facet on a purple ceiling: comes back to the floor"
	)
	_clear()


## It turns back at the edge of its floor, at a wall and at a pane of glass.
func _check_edges() -> void:
	_build()
	var furthest := -INF
	for i in 700:
		await _frames(1)
		furthest = maxf(furthest, _facet.position.x)
	var edge := FLOOR * TILE
	_test.check(
		furthest < edge and furthest > edge - 10.0 and _facet.is_on_floor(),
		"Facet: turns back at the edge of its floor (%.1f of %.0f)" % [furthest, edge]
	)
	_clear()
	for with_glass: bool in [false, true]:
		_build()
		var side := 2 * TILE
		if with_glass:
			var glass: TintedGlass = GLASS_SCENE.instantiate()
			glass.rotation_degrees = 90.0
			glass.position = Vector2(side + 4.0, -24.0)
			_room.add_child(glass)
		else:
			_layer.set_cell(Vector2i(2, -1), PaintTiles.SOURCE_ID, Vector2i(1, 1))
		furthest = -INF
		for i in 120:
			await _frames(1)
			furthest = maxf(furthest, _facet.position.x)
		_test.check(
			absf(furthest - (side - BODY)) < 1.0 and _facet.direction == Vector2.LEFT,
			"Facet: turns back at a %s (x %.1f)" % ["glass" if with_glass else "wall", furthest]
		)
		_clear()


## It turns back at a spike and at a barrier, which do not kill it, and walks past a barrier that
## is off.
func _check_traps() -> void:
	_build()
	var spike: Node2D = SPIKE_SCENE.instantiate()
	spike.position = Vector2(40.0, -8.0)
	_room.add_child(spike)
	var furthest := -INF
	for i in 180:
		await _frames(1)
		furthest = maxf(furthest, _facet.position.x)
	_test.check(
		furthest < 40.0 and _facet.direction == Vector2.LEFT,
		"Facet: turns back at a spike (x %.1f)" % furthest
	)
	_clear()
	for on: bool in [true, false]:
		_build()
		var barrier: LaserBarrier = BARRIER_SCENE.instantiate()
		barrier.direction = LaserBarrier.Direction.VERTICAL
		barrier.position = Vector2(40.0, -48.0)
		_room.add_child(barrier)
		if not on:
			barrier.on_switch_changed(true)
		furthest = -INF
		for i in 180:
			await _frames(1)
			furthest = maxf(furthest, _facet.position.x)
		_test.check(
			furthest < 34.0 if on else furthest > 60.0,
			(
				"Facet: %s a barrier that is %s (x %.1f)"
				% ["turns back at" if on else "walks past", "on" if on else "off", furthest]
			)
		)
		_clear()


## The player and the slimes walk through it, and nobody is hurt.
func _check_crowd() -> void:
	_build()
	var slime: Slime = SLIME_SCENE.instantiate()
	slime.position = Vector2(60.0, -8.0)
	# It goes left: its contact area finds its own body, as if it met another slime.
	slime.direction = Vector2.RIGHT
	_room.add_child(slime)
	var furthest := INF
	var turns := 0
	var way := _facet.direction
	for i in 180:
		await _frames(1)
		furthest = minf(furthest, slime.position.x)
		turns += int(_facet.direction != way)
	_test.check(
		furthest < -20.0 and turns == 0 and slime.health.life == 300,
		"Facet: a slime walks through it (x %.0f)" % furthest
	)
	slime.queue_free()
	_player.position = _facet.position + Vector2(-60.0, -8.0)
	_player.set_physics_process(true)
	await _frames(5)
	Input.action_press(InputActions.RIGHT)
	await _frames(50)
	Input.action_release(InputActions.RIGHT)
	_test.check(
		(
			_player.position.x > _facet.position.x + 10.0
			and _player.health.life == 100
			and _facet.direction == way
		),
		"Facet: the player walks through it, unhurt"
	)
	_clear()


## Times the Facet turns back in [param count] frames.
func _count_turns(count: int) -> int:
	var turns := 0
	var way := _facet.direction
	for i in count:
		await _frames(1)
		if _facet.direction != way:
			way = _facet.direction
			turns += 1
	return turns


## Builds a room with a floor and, if it is given a color, a ceiling.
func _build(floor_color := NEUTRAL, ceiling_color := -1) -> void:
	GameState.reset()
	for color: PaintTiles.PaintColor in ANGLES:
		GameState.unlock_laser(color)
	GameState.select_laser(BLUE)
	_room = Node2D.new()
	_layer = PaintLayer.new()
	_layer.tile_set = TILE_SET
	_layer.add_to_group(PaintTiles.GROUP)
	_room.add_child(_layer)
	for x in range(-FLOOR, FLOOR):
		_layer.set_cell(Vector2i(x, 0), PaintTiles.SOURCE_ID, Vector2i(1, 1))
		if ceiling_color >= 0:
			_layer.set_cell(Vector2i(x, CEILING_ROW), PaintTiles.SOURCE_ID, Vector2i(1, 1))
			PaintTiles.set_color(_layer, Vector2i(x, CEILING_ROW), ceiling_color)
	_paint_floor(floor_color)
	add_child(_room)
	_facet = FACET_SCENE.instantiate()
	_facet.position = Vector2(0.0, -8.0)
	_room.add_child(_facet)
	_player = PLAYER_SCENE.instantiate()
	_player.position = Vector2(-150.0, -16.0)
	_room.add_child(_player)
	_player.set_physics_process(false)
	_weapon = _player.weapon


func _paint_floor(color: int) -> void:
	for x in range(-FLOOR, FLOOR):
		PaintTiles.set_color(_layer, Vector2i(x, 0), color)


## Aims at the heart of the Facet for a frame, with the laser on if [param fire]. There is no
## mouse in headless mode.
func _aim_at_facet(fire: bool) -> void:
	_weapon.rotation = _weapon.global_position.angle_to_point(_facet.global_position)
	_weapon.toggle_casting(fire)
	await _frames(1)


func _aim(point: Vector2) -> void:
	await _frames(1)
	_weapon.rotation = _weapon.global_position.angle_to_point(point)
	await _frames(2)


## The ends of each leg of the laser.
func _legs() -> Array:
	var legs := []
	for leg in _weapon._legs:
		if leg.visible:
			var line: Line2D = leg.get_node(^"AimLine")
			legs.append(
				[
					line.to_global(line.points[0]).snappedf(0.01),
					line.to_global(line.points[1]).snappedf(0.01)
				]
			)
	return legs


func _painted() -> Array[Vector2i]:
	return _layer.get_used_cells().filter(
		func(cell: Vector2i) -> bool: return PaintTiles.get_color(_layer, cell) != NEUTRAL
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
