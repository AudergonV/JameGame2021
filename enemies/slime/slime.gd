class_name Slime
extends CharacterBody2D
## Slime: patrols, jumps over the walls and chases the player when it comes close.
##
## Its [enum State] says what it does. Whatever it does, it chases the player while the player
## is in its detection area ([code]TriggerArea[/code]), and patrols otherwise.
##
## The paint it walks on changes how it moves, see [method PaintEffect.on_slime]. The traps kill
## it, and it presses the floor switches: the player can use it.

## What the slime does.
enum State {
	WALK,  ## Walks ahead, and turns back at a high wall or at the edge of its floor.
	PREJUMP,  ## Walks on and plays its "prejump" animation, then jumps over the low wall ahead.
	DEAD,  ## Plays its death animation, then frees itself.
}

## From this [member speed_factor] on, the slime is too fast to turn back at the edge of its floor.
const CARELESS_FACTOR := 1.5

## Vertical speed of a jump, in px/s.
const _JUMP_SPEED := 200.0
## Seconds of fall after which the slime is lost: with its gravity reversed, it can leave the
## level by the top, where there is no out-of-zone area.
const _MAX_FALL_TIME := 3.0
## From the center of the slime to a point inside the tile it walks on, in pixels.
const _FLOOR_REACH := 12.0
## How far ahead the slime sees the paint it avoids, in pixels: one tile.
const _PAINT_SIGHT := 16.0
## Sprite animations, calm then chasing the player.
const _ANIM_MOVING: Array[StringName] = [&"moving", &"moving_triggered"]
const _ANIM_PREJUMP: Array[StringName] = [&"prejump", &"prejump_triggered"]
const _ANIM_FALLING: Array[StringName] = [&"falling", &"falling_triggered"]
const _ANIM_JUMPING: Array[StringName] = [&"jumping", &"jumping_triggered"]
## Animation of the [AnimationPlayer].
const _ANIM_DEATH := &"death"
## Color of its light, calm then chasing the player.
const _LIGHT_COLOR: Array[Color] = [Color(0.2, 1.0, 0.7), Color(1.0, 0.25, 0.2)]
## Share of the gap to its color that the light makes up in 1/60 s.
const _LIGHT_FADE := 0.1

## Walking speed while patrolling, in px/s.
@export var patrol_speed := 40.0
## Walking speed while chasing the player, in px/s.
@export var chase_speed := 60.0
## Life lost each physics frame the player's laser hits the slime.
@export var laser_damage := 10
@export var direction := Vector2.RIGHT

## Walking speed, times the normal one: the blue paint raises it.
var speed_factor := 1.0
## Stuck to the red paint: the slime stops in the middle of its tile, until it is repainted.
var stuck := false
## Direction of the gravity: 1 down, -1 up, after the purple paint.
var gravity := 1.0

var _state := State.WALK
## Bouncing on the spot, on the green paint.
var _bouncing := false
var _fall_time := 0.0
## Middle of the tile the slime walks on, where it stops when it is stuck.
var _tile_x := 0.0
var _hflipped := false
## Player in the detection area: the slime chases it.
var _target: Player

@onready var health: Health = $Health
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _hit_flash: HitFlash = $Sprite/HitFlash
@onready var _light: Glow = $Sprite/Light
@onready var _wall_cast: RayCast2D = $WallCast
@onready var _floor_cast: RayCast2D = $FloorCast
@onready var _jump_cast: RayCast2D = $JumpCast
@onready var _life_bar: TextureProgressBar = $LifeBar
@onready var _animation_player: AnimationPlayer = $AnimationPlayer
@onready var _audio: AudioStreamPlayer2D = $Audio
@onready var _platforms: TileMapLayer = get_tree().get_first_node_in_group(PaintTiles.GROUP)


func _ready() -> void:
	floor_stop_on_slope = false
	_life_bar.max_value = health.max_life
	_life_bar.value = health.life


func _physics_process(delta: float) -> void:
	var speed := patrol_speed
	if _target:
		var to_target := global_position.direction_to(_target.global_position)
		direction = Vector2.RIGHT if to_target.x > 0 else Vector2.LEFT
		speed = chase_speed
	speed *= speed_factor
	if not _is_held():
		_look_ahead()
	velocity.y += gravity * GamePhysics.GRAVITY * delta
	if stuck:
		velocity.x = clampf((_tile_x - global_position.x) / delta, -speed, speed)
	elif _bouncing:
		velocity.x = 0.0
	else:
		velocity.x = direction.x * speed
	_animate()
	var light_color := _LIGHT_COLOR[int(_target != null)]
	_light.color = _light.color.lerp(light_color, GamePhysics.lerp_weight(_LIGHT_FADE, delta))
	move_and_slide()
	if is_on_floor():
		_fall_time = 0.0
		_apply_paint()
	else:
		_fall_time += delta
		if _fall_time > _MAX_FALL_TIME:
			queue_free()


## Laser target: the slime loses [member laser_damage].
func on_laser_hit(_paint_type: PaintType, _point: Vector2, _normal: Vector2) -> void:
	health.take_damage(laser_damage)


## Trap target, see [constant ContactDamage.TRAP_METHOD]: the slime dies.
func on_trap_hit() -> void:
	health.take_damage(health.life)


## Leaves the floor at [param speed] and stays above its tile, until it lands on another paint.
func bounce(speed: float) -> void:
	_bouncing = true
	velocity.y = -speed * gravity


## Reverses the gravity: the slime falls to the ceiling and walks there, upside down.
func reverse_gravity() -> void:
	gravity = -gravity
	up_direction = -up_direction
	velocity.y = 0.0
	_sprite.flip_v = gravity < 0
	for node: Node2D in [
		_sprite,
		_light,
		_wall_cast,
		_floor_cast,
		_jump_cast,
		$CollisionShape2D,
		$DeathArea/CollisionShape2D,
		$TriggerArea/CollisionShape2D,
	]:
		node.position.y = -node.position.y
	for ray: RayCast2D in [_wall_cast, _floor_cast, _jump_cast]:
		ray.target_position.y = -ray.target_position.y
	_life_bar.position.y = -_life_bar.position.y - _life_bar.size.y


## Whether the paint keeps the slime on its tile.
func _is_held() -> bool:
	return stuck or _bouncing


## Turns back at a high wall and gets ready to jump over a low one. Turns back at the edge of
## the floor too, and at a paint it avoids unless it chases the player. A slime that goes too
## fast sees neither.
func _look_ahead() -> void:
	for ray: RayCast2D in [_wall_cast, _floor_cast, _jump_cast]:
		ray.force_raycast_update()
	if _wall_cast.is_colliding() and _is_wall(_wall_cast.get_collider()):
		if _jump_cast.is_colliding():
			direction = -direction
		else:
			_state = State.PREJUMP
	if not is_on_floor() or speed_factor >= CARELESS_FACTOR:
		return
	if not _floor_cast.is_colliding():
		direction = -direction
	elif _target == null and _avoids(direction) and not _avoids(-direction):
		direction = -direction


## Whether [param body], ahead, is a wall rather than someone.
static func _is_wall(body: Object) -> bool:
	return body is TileMapLayer or body is TintedGlass


## Whether the next tile of the floor, toward [param side], has a paint that the slime avoids.
func _avoids(side: Vector2) -> bool:
	var paint := _floor_paint(side.x * _PAINT_SIGHT)
	return paint != null and paint.effect.is_avoided_by_slimes()


## Applies the effect of the paint the slime walks on, after it moved.
func _apply_paint() -> void:
	_bouncing = false
	var paint := _floor_paint()
	_tile_x = _platforms.to_global(_platforms.map_to_local(_floor_cell())).x
	for other in PaintPalette.get_types():
		if other != paint:
			other.effect.reset_slime(self)
	if paint:
		paint.effect.on_slime(self)


## Returns the paint of the floor [param offset] pixels to the right of the slime, or
## [code]null[/code].
func _floor_paint(offset := 0.0) -> PaintType:
	var color := PaintTiles.get_color(_platforms, _floor_cell(offset))
	return PaintPalette.get_type(color as PaintTiles.PaintColor)


func _floor_cell(offset := 0.0) -> Vector2i:
	var point := global_position - up_direction * _FLOOR_REACH + Vector2(offset, 0.0)
	return _platforms.local_to_map(_platforms.to_local(point))


func _animate() -> void:
	if not _is_held():
		_flip(velocity.x > 0)
	_sprite.speed_scale = 0.0 if stuck else speed_factor
	var mood := int(_target != null)
	if is_on_floor():
		_sprite.play(_ANIM_PREJUMP[mood] if _state == State.PREJUMP else _ANIM_MOVING[mood])
	elif velocity.y * gravity > 0:
		_sprite.play(_ANIM_FALLING[mood])
	else:
		_sprite.play(_ANIM_JUMPING[mood])


func _flip(hflip: bool) -> void:
	if _hflipped == hflip:
		return
	_hflipped = hflip
	_sprite.flip_h = hflip
	for ray: RayCast2D in [_wall_cast, _floor_cast, _jump_cast]:
		ray.position.x = -ray.position.x
		ray.target_position.x = -ray.target_position.x


## Connected to [signal Health.damaged]: the slime flashes every 10 hits.
func _on_health_damaged(amount: int) -> void:
	if health.life % (amount * 10) == 0:
		_audio.pitch_scale = randf_range(0.7, 1.7)
		_audio.play()
		_hit_flash.flash()


func _on_health_died() -> void:
	_state = State.DEAD
	set_physics_process(false)
	_animation_player.play(_ANIM_DEATH)


## Connected to animation_finished and animation_looped: the slime jumps at the end of its
## "prejump" animation, if it is on the floor.
func _on_sprite_animation_finished() -> void:
	if _state != State.PREJUMP:
		return
	if is_on_floor() and not _is_held():
		velocity.y = -_JUMP_SPEED * gravity
	_state = State.WALK


## The [ContactDamage] of the death area hurts the player. Two slimes that meet turn back.
func _on_death_area_body_entered(body: Node2D) -> void:
	if body is Slime:
		direction = -direction


func _on_trigger_area_body_entered(body: Node2D) -> void:
	if body is Player:
		_target = body


func _on_trigger_area_body_exited(body: Node2D) -> void:
	if body == _target:
		_target = null
