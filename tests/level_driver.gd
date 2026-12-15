extends Node
## Plays the levels with the keys of the game, for the tests that go through them.

const LightingTest := preload("res://tests/lighting_test.gd")
const TILE := 16.0
## Frames after which a step gives up.
const PATIENCE := 1200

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
## Most lights on a square of tiles while the laser was on.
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
		if is_instance_valid(prey):
			point = prey.global_position
		player.weapon.rotation = player.weapon.global_position.angle_to_point(point)


## Waits for the level loaded last, and takes the controls of its player.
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


## Waits until [param done]. False if it takes too long.
func _wait(done: Callable) -> bool:
	for i in PATIENCE:
		if done.call():
			return true
		await _frames(1)
	return false


## Whether the laser barrier [param barrier] is off.
func _is_open(barrier := ^"Barrier") -> bool:
	var area: Node = _level.get_node(barrier).get_node(^"Area2D")
	return (area.get_node(^"CollisionShape2D") as CollisionShape2D).disabled


func _paint_layer() -> PaintLayer:
	return _level.get_node("Platforms")


## Presses the key of [param action] at the start of a frame, before SceneRouter reads it.
func _press(action: StringName) -> void:
	await get_tree().process_frame
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(action)
	await get_tree().process_frame


func _release() -> void:
	for key in [
		InputActions.LEFT,
		InputActions.RIGHT,
		InputActions.JUMP,
		InputActions.DOWN,
		InputActions.FIRE,
	]:
		Input.action_release(key)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
