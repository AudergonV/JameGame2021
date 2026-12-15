extends Node2D
## Tests of the lights, started by tests/smoke_test_steps.gd: the lights of the levels, of the
## paint and of the objects, and the shadows of the rock.

const TILE_SET := preload("res://assets/tilesets/cave_tile_set.tres")
const SLIME_SCENE := preload("res://enemies/slime/slime.tscn")
const STAND_SCENE := preload("res://level_objects/stand/stand.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const BARRIER_SCENE := preload("res://level_objects/laser_barrier/laser_barrier.tscn")
const SWITCH_SCENE := preload("res://level_objects/switches/wall_switch.tscn")
const ROOMS := preload("res://levels/room_sequence.tres")
const TILE := 16.0
## Lights that the engine draws at most on a 2D item, such as a square of tiles.
const MAX_LIGHTS := 16
## Row of the tiles painted on their bottom, then on their top, in a block of the atlas.
const CEILING := 0
const FLOOR := 1

var _test: Node
var _room: Node2D
var _layer: PaintLayer


## Runs the tests. [param test] is the smoke test: its [code]check()[/code] reports each one.
func run(test: Node) -> void:
	_test = test
	for entry: LevelEntry in SceneRouter.level_sequence.levels + ROOMS.levels:
		await _check_level(entry)
	await _check_paint()
	_check_shadows()
	await _check_slime()
	await _check_stand()
	await _check_barrier()
	_check_glow()


## Each tile that glows has its light and the others have none. No square of tiles, drawn at once,
## has more lights than the engine takes, even with the whole level painted.
func _check_level(entry: LevelEntry) -> void:
	var level := entry.instantiate()
	if not level.has_node(^"Lighting"):
		level.free()
		return
	add_child(level)
	var lighting: LevelLighting = level.get_node(^"Lighting")
	var paint := lighting.paint_layer
	for cell in paint.get_used_cells():
		if PaintTiles.get_color(paint, cell) != PaintTiles.NO_PAINT:
			var coords := paint.get_cell_atlas_coords(cell)
			coords.x %= PaintTiles.BLOCK_SIZE.x
			coords.x += PaintTiles.PaintColor.RED * PaintTiles.BLOCK_SIZE.x
			paint.set_cell(cell, PaintTiles.SOURCE_ID, coords)
	await _frames(90)
	var expected := 0
	for layer in lighting.decor_layers:
		for cell in layer.get_used_cells():
			var glow: Color = layer.get_cell_tile_data(cell).get_custom_data(
				LevelLighting.GLOW_DATA
			)
			expected += int(glow != Color.BLACK)
	var decor := lighting.find_children("*", "Glow", false, false)
	var lights := level.find_children("*", "Glow", true, false)
	var crowd := measure_crowd(level)
	_test.check(
		decor.size() == expected and expected > 0 and crowd <= MAX_LIGHTS,
		(
			"%s: %d tiles glow, %d lights, at most %d on a square of tiles"
			% [entry.id, expected, lights.size(), crowd]
		)
	)
	level.queue_free()
	await _frames(1)


## The most lights on a square of tiles of [param level], where the engine draws
## [constant MAX_LIGHTS] at most. The legs that the laser does not use have none.
static func measure_crowd(level: Node) -> int:
	var lights := level.find_children("*", "Glow", true, false).filter(
		func(glow: Glow) -> bool:
			var leg := glow.get_parent() as LaserLeg
			return leg == null or leg.visible
	)
	var lighting: LevelLighting = level.get_node(^"Lighting")
	var paint := lighting.paint_layer
	var size := paint.rendering_quadrant_size
	var area := paint.get_used_rect().merge(lighting.solid_layers[0].get_used_rect())
	var crowd := 0
	for x in range(floori(area.position.x / float(size)), ceili(area.end.x / float(size))):
		for y in range(floori(area.position.y / float(size)), ceili(area.end.y / float(size))):
			var square := Rect2(Vector2(x, y) * size * TILE, Vector2.ONE * size * TILE)
			crowd = maxi(crowd, lights.filter(_touches.bind(square)).size())
	return crowd


static func _touches(glow: Glow, square: Rect2) -> bool:
	var reach := glow.global_scale.abs() * glow.radius
	return Rect2(glow.global_position - reach, reach * 2.0).intersects(square)


## The paint brings its light, on the side it covers, and takes it away.
func _check_paint() -> void:
	_build()
	for x in 4:
		_paint(Vector2i(x, 0), FLOOR, PaintTiles.PaintColor.NEUTRAL)
		_paint(Vector2i(x, -8), CEILING, PaintTiles.PaintColor.RED)
	var paint_glow := PaintGlow.new()
	_room.add_child(paint_glow)
	paint_glow.follow(_layer)
	var lights := paint_glow.get_children()
	var red: Glow = lights[0] if lights.size() == 1 else null
	_test.check(
		red != null and red.position == Vector2(2, -7) * TILE and red.strength > 0.0,
		"paint: the red ceiling is lit under its tiles, the neutral floor is not"
	)
	await _frames(2)
	for x in 2:
		_paint(Vector2i(x, 0), FLOOR, PaintTiles.PaintColor.BLUE)
	await _frames(60)
	lights = paint_glow.get_children()
	var blue: Glow = lights[1] if lights.size() == 2 else null
	var blue_type := PaintPalette.get_type(PaintTiles.PaintColor.BLUE)
	_test.check(
		(
			blue != null
			and blue.position == Vector2(1, 0) * TILE
			and blue.color == blue_type.glow_color
			and blue.strength > 0.5
		),
		"paint: the tiles painted blue get a blue light on their top"
	)
	for x in 2:
		_paint(Vector2i(x, 0), FLOOR, PaintTiles.PaintColor.NEUTRAL)
	await _frames(90)
	_test.check(paint_glow.get_child_count() == 1, "paint: the light goes away with the paint")
	_clear()


## A block of rock has an occluder along each side, inside its rim.
func _check_shadows() -> void:
	_build()
	for x in 3:
		for y in 3:
			_paint(Vector2i(x, y), FLOOR, PaintTiles.PaintColor.NEUTRAL)
	var shadows := TerrainShadows.new()
	_room.add_child(shadows)
	shadows.build([_layer])
	var low := TerrainShadows.DEPTH
	var high := 3.0 * TILE - TerrainShadows.DEPTH
	var sides := {}
	for occluder: LightOccluder2D in shadows.get_children():
		sides[occluder.occluder.polygon] = true
	var expected := {}
	for side: Array in [
		[Vector2(low, low), Vector2(high, low)],
		[Vector2(low, high), Vector2(high, high)],
		[Vector2(low, low), Vector2(low, high)],
		[Vector2(high, low), Vector2(high, high)],
	]:
		expected[PackedVector2Array(side)] = true
	_test.check(sides == expected, "shadows: one occluder on each side of the rock")
	_clear()


## The light of a slime turns red when it chases the player, and follows it on the ceiling.
func _check_slime() -> void:
	_build()
	for x in range(-8, 8):
		_paint(Vector2i(x, 0), FLOOR, PaintTiles.PaintColor.NEUTRAL)
	var slime: Slime = SLIME_SCENE.instantiate()
	slime.position = Vector2(0.0, -8.0)
	_room.add_child(slime)
	var light: Glow = slime.get_node(^"Sprite/Light")
	await _frames(30)
	var calm := light.color
	var below := light.global_position.y - slime.global_position.y
	slime._target = PLAYER_SCENE.instantiate()
	slime._target.position = Vector2(100.0, -16.0)
	_room.add_child(slime._target)
	await _frames(60)
	var chasing := light.color
	_test.check(
		calm.g > 0.9 and calm.r < 0.3 and chasing.r > 0.9 and chasing.g < 0.3,
		"slime: green light when calm, red when chasing the player"
	)
	slime.reverse_gravity()
	_test.check(
		is_equal_approx(light.global_position.y - slime.global_position.y, -below),
		"slime: its light follows it upside down"
	)
	_clear()


## The light of a stand has the color of its laser, and goes out with it.
func _check_stand() -> void:
	_build()
	var stand: Node2D = STAND_SCENE.instantiate()
	stand.color = PaintTiles.PaintColor.GREEN
	_room.add_child(stand)
	var light: Glow = stand.get_node(^"Ball/Light")
	await _frames(5)
	var lit := light.strength > 0.0
	var color := light.color
	var player: Player = PLAYER_SCENE.instantiate()
	player.position = stand.position
	_room.add_child(player)
	await _frames(60)
	var green := PaintPalette.get_type(PaintTiles.PaintColor.GREEN)
	_test.check(
		lit and color == green.glow_color and light.strength == 0.0,
		"stand: its light goes out when the laser is picked up"
	)
	GameState.reset()
	_clear()


## The switch turns the light of the barrier off with its laser, and changes its own color.
func _check_barrier() -> void:
	_build()
	var barrier: LaserBarrier = BARRIER_SCENE.instantiate()
	barrier.length = 80.0
	barrier.position = Vector2(0.0, -500.0)
	_room.add_child(barrier)
	var button: WallSwitch = SWITCH_SCENE.instantiate()
	button.time = 0.5
	button.targets = [barrier]
	_room.add_child(button)
	await _frames(2)
	var laser: Glow = barrier.get_node(^"Light")
	var light: Glow = button.get_node(^"Light")
	var on := laser.strength
	var color := light.color
	button.activate()
	await _frames(20)
	var off := laser.strength
	var pressed := light.color
	await _frames(40)
	_test.check(
		(
			laser.position == Vector2(40.0, 0.0)
			and on > 0.0
			and off == 0.0
			and laser.strength == on
			and pressed != color
			and light.color == color
		),
		"laser barrier: lit along its laser, dark while its switch is on"
	)
	_clear()


## A light stretched on a segment reaches its radius beyond both ends.
func _check_glow() -> void:
	_build()
	var glow: Glow = load("res://lighting/glow.tscn").instantiate()
	glow.radius = 20.0
	_room.add_child(glow)
	glow.stretch(Vector2(10, 10), Vector2(10, 70))
	var end := glow.transform * Vector2(glow.radius, 0.0)
	_test.check(end.is_equal_approx(Vector2(10, 90)), "light stretched on a segment")
	_clear()


func _paint(cell: Vector2i, row: int, color: PaintTiles.PaintColor) -> void:
	var coords := Vector2i(color * PaintTiles.BLOCK_SIZE.x + 1, row)
	_layer.set_cell(cell, PaintTiles.SOURCE_ID, coords)


## Builds an empty room, with a paint layer.
func _build() -> void:
	_room = Node2D.new()
	_layer = PaintLayer.new()
	_layer.tile_set = TILE_SET
	_layer.add_to_group(PaintTiles.GROUP)
	_room.add_child(_layer)
	add_child(_room)


func _clear() -> void:
	# Out of the group at once: the next room looks its paint layer up by its group.
	_layer.remove_from_group(PaintTiles.GROUP)
	_room.queue_free()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
