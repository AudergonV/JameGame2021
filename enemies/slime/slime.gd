class_name Slime
extends CharacterBody2D
## Slime: patrols, jumps over the walls and chases the player when it comes close.
##
## Its [enum State] says what it does. Whatever it does, it chases the player while the player
## is in its detection area ([code]TriggerArea[/code]), and patrols otherwise.

## What the slime does.
enum State {
	WALK,  ## Walks ahead, and turns back at a high wall or at the edge of its floor.
	PREJUMP,  ## Walks on and plays its "prejump" animation, then jumps over the low wall ahead.
	DEAD,  ## Plays its death animation, then frees itself.
}

## Vertical speed of a jump, in px/s.
const _JUMP_SPEED := 200.0
## Sprite animations, calm then chasing the player.
const _ANIM_MOVING: Array[StringName] = [&"moving", &"moving_triggered"]
const _ANIM_PREJUMP: Array[StringName] = [&"prejump", &"prejump_triggered"]
const _ANIM_FALLING: Array[StringName] = [&"falling", &"falling_triggered"]
const _ANIM_JUMPING: Array[StringName] = [&"jumping", &"jumping_triggered"]
## Animation of the [AnimationPlayer].
const _ANIM_DEATH := &"death"

## Walking speed while patrolling, in px/s.
@export var patrol_speed := 40.0
## Walking speed while chasing the player, in px/s.
@export var chase_speed := 60.0
## Life lost each physics frame the player's laser hits the slime.
@export var laser_damage := 10
@export var direction := Vector2.RIGHT

var _state := State.WALK
var _hflipped := false
## Player in the detection area: the slime chases it.
var _target: Player

@onready var health: Health = $Health
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _hit_flash: HitFlash = $Sprite/HitFlash
@onready var _wall_cast: RayCast2D = $WallCast
@onready var _floor_cast: RayCast2D = $FloorCast
@onready var _jump_cast: RayCast2D = $JumpCast
@onready var _life_bar: TextureProgressBar = $LifeBar
@onready var _animation_player: AnimationPlayer = $AnimationPlayer
@onready var _audio: AudioStreamPlayer2D = $Audio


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
	for ray: RayCast2D in [_wall_cast, _floor_cast, _jump_cast]:
		ray.force_raycast_update()
	if _wall_cast.is_colliding() and _wall_cast.get_collider() is TileMapLayer:
		if _jump_cast.is_colliding():
			direction = -direction
		else:
			_state = State.PREJUMP
	if is_on_floor() and not _floor_cast.is_colliding():
		direction = -direction
	velocity.y += GamePhysics.GRAVITY * delta
	velocity.x = direction.x * speed
	_animate()
	move_and_slide()


## Laser target: the slime loses [member laser_damage].
func on_laser_hit(_paint_type: PaintType, _point: Vector2, _normal: Vector2) -> void:
	health.take_damage(laser_damage)


func _animate() -> void:
	_flip(velocity.x > 0)
	var mood := int(_target != null)
	if is_on_floor():
		_sprite.play(_ANIM_PREJUMP[mood] if _state == State.PREJUMP else _ANIM_MOVING[mood])
	elif velocity.y > 0:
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
	if is_on_floor():
		velocity.y = -_JUMP_SPEED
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
