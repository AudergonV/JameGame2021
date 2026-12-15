class_name Blotter
extends AnimatableBody2D
## Blotter: an ink blotter that crawls along a row of paint tiles and drinks their paint.
##
## It stays on the row it is placed on: a floor, or a ceiling once turned by half a turn. Its
## position is the middle of the tile-sized space in front of the row. It only drinks the colors
## whose laser the player has, so that the player can paint again all that it wiped out. Once it
## is full, it stops to digest.
##
## The laser of the last color it drank slides off it, and the others hurt it. When it bursts, it
## gives back the tiles that it did not digest.
##
## It is only on [constant CollisionLayers.LASER_TARGET]: the player and the slimes walk through
## it, and its [ContactDamage] area hurts the player.

## What the Blotter does.
enum State {
	SLEEP,  ## Waits for the player to come close.
	SEEK,  ## Rolls to the closest tile it can drink, or from one end of its row to the other.
	DRINK,  ## Drinks the tile under it.
	FULL,  ## Digests: what it drank is lost at the end.
}

const _BURST_SCENE := preload("res://effects/blotter_burst.tscn")
const _TILE := 16.0
## Returned by [method _find_paint] when there is nothing to drink.
const _NOWHERE := Vector2i.MAX
## Hits between two flashes.
const _FLASH_HITS := 6
## Sprite animations, by [enum State].
const _ANIM_STATES: Array[StringName] = [&"sleep", &"roll", &"drink", &"full"]
## Color of its light while it has drunk nothing.
const _DRY_COLOR := Color(1.0, 0.9, 0.95)
## Strength of its light asleep, awake, and for each share of its capacity it drank.
const _LIGHT_ASLEEP := 0.3
const _LIGHT_AWAKE := 0.45
const _LIGHT_PAINT := 0.5
## Seconds its light takes to change.
const _LIGHT_FADE := 0.3
## Parameters of its shader.
const _PAINT := &"paint"
const _FILL := &"fill"

## Rolling speed, in px/s.
@export var speed := 24.0
## Seconds it takes to drink a tile.
@export var drink_time := 0.6
## Tiles it drinks before it is full.
@export var capacity := 3
## Seconds it digests once it is full.
@export var digest_time := 4.0
## It sleeps while the player is farther than this, in pixels.
@export var wake_distance := 160.0
## Life lost each physics frame the player's laser hits it, unless the laser slides off it.
@export var laser_damage := 10

## Color of the last paint it drank, or neutral if it drank nothing or digested it.
var color := PaintTiles.PaintColor.NEUTRAL
## Tiles it drank and did not digest.
var drunk := 0

var _state := State.SLEEP
## Seconds left to drink the tile, or to digest.
var _time_left := 0.0
## Side it rolls to: 1 right, -1 left.
var _side := -1
## First and last tiles of its row, see [method _measure_row].
var _first := Vector2i.ZERO
var _last := Vector2i.ZERO
var _player_close := false
## A laser slid off it since the last physics frame.
var _slipping := false

@onready var health: Health = $Health
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _hit_flash: HitFlash = $Sprite/HitFlash
@onready var _light: Glow = $Light
@onready var _slip: GPUParticles2D = $Slip
@onready var _snore: GPUParticles2D = $Snore
@onready var _life_bar: TextureProgressBar = $LifeBar
@onready var _audio: AudioStreamPlayer2D = $Audio
@onready var _layer: PaintLayer = get_tree().get_first_node_in_group(PaintTiles.GROUP)


func _ready() -> void:
	_life_bar.max_value = health.max_life
	_life_bar.value = health.life
	_life_bar.hide()
	if is_equal_approx(absf(global_rotation), PI):
		_life_bar.fill_mode = TextureProgressBar.FILL_RIGHT_TO_LEFT
	var wake_shape: CollisionShape2D = $WakeArea/CollisionShape2D
	(wake_shape.shape as CircleShape2D).radius = wake_distance
	_enter(State.SLEEP)
	_show_paint()


func _physics_process(delta: float) -> void:
	_slip.emitting = _slipping
	_slipping = false
	_time_left -= delta
	match _state:
		State.SLEEP:
			if _player_close and _measure_row():
				_enter(State.SEEK)
		State.SEEK:
			if _player_close:
				_seek(delta)
			else:
				_enter(State.SLEEP)
		State.DRINK:
			if not _can_drink(_cell()):
				_enter(State.SEEK)
			elif _time_left <= 0.0:
				_swallow()
		State.FULL:
			if _time_left <= 0.0:
				drunk = 0
				color = PaintTiles.PaintColor.NEUTRAL
				_show_paint()
				_enter(State.SEEK)


## Laser target: the Blotter loses [member laser_damage], unless it just drank this color.
func on_laser_hit(paint_type: PaintType, point: Vector2, normal: Vector2) -> void:
	if paint_type.color != color:
		health.take_damage(laser_damage)
		return
	_slipping = true
	_slip.global_position = point
	_slip.global_rotation = normal.angle()


## Trap target, see [constant ContactDamage.TRAP_METHOD]: the Blotter bursts.
func on_trap_hit() -> void:
	health.take_damage(health.life)


func _enter(state: State) -> void:
	_state = state
	_sprite.play(_ANIM_STATES[state])
	_snore.emitting = state == State.SLEEP
	if state == State.DRINK:
		_time_left = drink_time
		_audio.pitch_scale = randf_range(0.85, 1.2)
		_audio.play()
	elif state == State.FULL:
		_time_left = digest_time
	_update_light()


## Rolls to the closest tile it can drink. Without any, goes to the end of its row and turns
## back.
func _seek(delta: float) -> void:
	var paint := _find_paint()
	var goal := paint
	if paint == _NOWHERE:
		goal = _last if _side > 0 else _first
	var goal_x := _tile_x(goal)
	var gap := goal_x - global_position.x
	if absf(gap) > speed * delta:
		_side = signi(roundi(signf(gap)))
		_sprite.flip_h = (_side < 0) != (_down().y < 0.0)
		global_position.x += _side * speed * delta
		return
	global_position.x = goal_x
	if paint == _NOWHERE:
		_side = -_side
	else:
		_enter(State.DRINK)


## Empties the tile under it.
func _swallow() -> void:
	color = PaintTiles.get_color(_layer, _cell()) as PaintTiles.PaintColor
	PaintTiles.set_color(_layer, _cell(), PaintTiles.PaintColor.NEUTRAL)
	drunk += 1
	_show_paint()
	_enter(State.FULL if drunk >= capacity else State.SEEK)


## The closest tile of the row that it can drink, or [constant _NOWHERE]. Of two tiles as close,
## the one on the side it rolls to.
func _find_paint() -> Vector2i:
	var closest := _NOWHERE
	var shortest := INF
	for x in range(_first.x, _last.x + 1):
		var cell := Vector2i(x, _first.y)
		if not _can_drink(cell):
			continue
		var gap := _tile_x(cell) - global_position.x
		# A little closer on its side, to choose between the two.
		var distance := absf(gap) - (0.01 if gap * _side > 0.0 else 0.0)
		if distance < shortest:
			shortest = distance
			closest = cell
	return closest


## Whether the tile at [param cell] has a paint whose laser the player has.
func _can_drink(cell: Vector2i) -> bool:
	var paint := PaintTiles.get_color(_layer, cell)
	return (
		paint > PaintTiles.PaintColor.NEUTRAL
		and GameState.is_laser_unlocked(paint as PaintTiles.PaintColor)
	)


## Finds the ends of its row: the paint tiles next to each other, up to a wall. Returns
## [code]false[/code] if it is not on a paint tile.
func _measure_row() -> bool:
	if not _is_free(_cell()):
		return false
	_first = _cell()
	_last = _first
	while _is_free(_first + Vector2i.LEFT):
		_first += Vector2i.LEFT
	while _is_free(_last + Vector2i.RIGHT):
		_last += Vector2i.RIGHT
	return true


## Whether [param cell] is a paint tile with no rock in front of it.
func _is_free(cell: Vector2i) -> bool:
	if PaintTiles.get_color(_layer, cell) == PaintTiles.NO_PAINT:
		return false
	var query := PhysicsPointQueryParameters2D.new()
	query.position = _layer.to_global(_layer.map_to_local(cell)) - _down() * _TILE
	query.collision_mask = CollisionLayers.WORLD
	for hit in get_world_2d().direct_space_state.intersect_point(query):
		if hit.collider is TileMapLayer:
			return false
	return true


## The tile under it, or above it on a ceiling.
func _cell() -> Vector2i:
	return _layer.local_to_map(_layer.to_local(global_position + _down() * _TILE))


func _tile_x(cell: Vector2i) -> float:
	return _layer.to_global(_layer.map_to_local(cell)).x


## Direction from the Blotter to its row.
func _down() -> Vector2:
	return Vector2.DOWN.rotated(global_rotation)


## Gives its paper and its light the color it drank.
func _show_paint() -> void:
	var paint_color := _paint_color()
	var material := _sprite.material as ShaderMaterial
	material.set_shader_parameter(_PAINT, paint_color)
	material.set_shader_parameter(_FILL, drunk / float(capacity))
	_slip.modulate = paint_color
	_light.color = paint_color
	_update_light()


func _update_light() -> void:
	var strength := _LIGHT_ASLEEP if _state == State.SLEEP else _LIGHT_AWAKE
	_light.fade_to(strength + _LIGHT_PAINT * drunk / capacity, _LIGHT_FADE)


func _paint_color() -> Color:
	return PaintPalette.get_type(color).glow_color if drunk > 0 else _DRY_COLOR


## Connected to [signal Health.damaged].
func _on_health_damaged(amount: int) -> void:
	_life_bar.show()
	if health.life % (amount * _FLASH_HITS) == 0:
		_hit_flash.flash()


## Connected to [signal Health.died]: bursts, and gives back the tiles that it did not digest.
func _on_health_died() -> void:
	set_physics_process(false)
	var burst := OneShotEffect.spawn(_BURST_SCENE, global_position)
	burst.rotation = global_rotation
	burst.modulate *= _paint_color()
	if drunk > 0:
		_layer.splash(PaintPalette.get_type(color), _find_dry(drunk), -_down())
	queue_free()


## The [param count] tiles of its row closest to it that do not have its color.
func _find_dry(count: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for step in _last.x - _first.x + 1:
		for side: int in [_side, -_side] if step > 0 else [0]:
			var cell := _cell() + Vector2i(side * step, 0)
			if (
				cells.size() < count
				and cell.x >= _first.x
				and cell.x <= _last.x
				and PaintTiles.get_color(_layer, cell) != color
			):
				cells.append(cell)
	return cells


func _on_wake_area_body_entered(body: Node2D) -> void:
	_player_close = _player_close or body is Player


func _on_wake_area_body_exited(body: Node2D) -> void:
	_player_close = _player_close and body is not Player
