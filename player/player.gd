class_name Player
extends CharacterBody2D
## The player: runs, jumps and paints the platforms with its laser.
##
## The color of a platform changes how it behaves, see [enum PaintTiles.PaintColor].

const MIN_SPEED := 75.0
const MAX_SPEED := 250.0
const MIN_JUMP_FORCE := 170.0
const MAX_JUMP_FORCE := 500.0

const JUMP_PARTICLES := preload("res://effects/jump_particles.tscn")
const DEATH_PARTICLES := preload("res://effects/death_particles.tscn")
const BOUNCE_SOUND := preload("res://effects/bounce_sound.tscn")
const SPLAT_SOUND := preload("res://effects/splat_sound.tscn")

## Sprite animations, facing right then left.
const _ANIM_IDLE := &"Idle"
const _ANIM_IDLE_LEFT := &"IdleLeft"
const _ANIM_RUNNING := &"Running"
const _ANIM_RUNNING_LEFT := &"RunningLeft"
const _ANIM_FALLING := &"Falling"
const _ANIM_FALLING_LEFT := &"FallingLeft"
const _ANIM_JUMPING := &"Jumping"
const _ANIM_JUMPING_LEFT := &"JumpingLeft"

@export var speed := 1.0
@export var jump_force := 1.0
## Gravity multiplier, negative while the gravity is reversed.
@export var gravity := 1.0
@export var respawn_point := Vector2.ZERO
@export var pointer: Texture2D

var _on_gravity_cell := false
var _sticky := false
var _running := false
var _invincibility := false
var _facing_left := false
var _actual_speed := MIN_SPEED
var _actual_jump_force := MIN_JUMP_FORCE
## Grows while falling: the next bounce on a green platform goes higher.
var _energy := 0.0
var _life := 100
var _floor_direction := Vector2.UP

@onready var weapon: LaserWeapon = $Weapon
@onready var _global: Global = get_node("/root/Global")
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _audio: AudioStreamPlayer2D = $Audio
@onready var _gravity_audio: AudioStreamPlayer2D = $Gravity
@onready var _invincibility_timer: Timer = $InvincibilityTimer
@onready var _platforms: TileMapLayer = get_tree().get_first_node_in_group(PaintTiles.GROUP)


func _ready() -> void:
	floor_stop_on_slope = false
	Input.set_custom_mouse_cursor(pointer, Input.CURSOR_ARROW, Vector2(16, 16))


func _physics_process(delta: float) -> void:
	weapon.rotation = weapon.global_position.angle_to_point(get_global_mouse_position())
	_running = false
	if Input.is_action_pressed(InputActions.LEFT):
		velocity.x = -_actual_speed
		_facing_left = true
		_running = true
	if Input.is_action_pressed(InputActions.RIGHT):
		velocity.x = _actual_speed
		_facing_left = false
		_running = true
	weapon.toggle_casting(Input.is_action_pressed(InputActions.FIRE))
	if Input.is_action_just_pressed(InputActions.SECONDARY):
		weapon.change_weapon()
	if Input.is_action_just_pressed(InputActions.DOWN):
		if gravity > 0:
			_sticky = false
		else:
			_jump()
	if Input.is_action_pressed(InputActions.JUMP):
		if gravity > 0:
			_jump()
		else:
			_sticky = false
	if not _sticky:
		velocity.y += gravity * _global.gravity_scale
	_animate()
	up_direction = _floor_direction
	move_and_slide()
	velocity.x = lerpf(velocity.x, 0.0, 0.1)

	var surface := _get_surface()
	if is_on_floor():
		if surface == PaintTiles.PaintColor.BLUE:
			velocity.x = lerpf(velocity.x, 0.0, 0.05)
		else:
			_actual_speed = lerpf(_actual_speed, speed * MIN_SPEED, 0.2)
			velocity.x = lerpf(velocity.x, 0.0, 0.3)
		if surface != PaintTiles.PaintColor.GREEN:
			_actual_jump_force = MIN_JUMP_FORCE
		if surface != PaintTiles.PaintColor.PURPLE:
			_on_gravity_cell = false
		_energy = 0.0
	else:
		velocity.x = lerpf(velocity.x, 0.0, 0.3)
		if surface != PaintTiles.PaintColor.RED:
			_sticky = false
		if gravity > 0 and velocity.y > 0:
			_energy += velocity.y * delta
		elif gravity < 0 and velocity.y < 0:
			_energy -= velocity.y * delta
		else:
			_energy = 0.0


func take_damage(damage: int) -> void:
	if _invincibility:
		return
	_audio.play()
	_invincibility = true
	_invincibility_timer.start()
	_update_life(-damage)
	if _life <= 0:
		die()
	else:
		_flash(0.1)
		weapon.flash()


func die() -> void:
	_spawn(DEATH_PARTICLES, get_parent())
	_sprite.play(_ANIM_IDLE if velocity.x >= 0 else _ANIM_IDLE_LEFT)
	set_physics_process(false)
	weapon.flash()
	_set_hit_strength(1.0)
	await get_tree().create_timer(0.1).timeout
	_set_hit_strength(0.0)
	await get_tree().create_timer(0.1).timeout
	_set_hit_strength(1.0)
	await get_tree().create_timer(0.2).timeout
	_set_hit_strength(0.0)
	await get_tree().create_timer(0.3).timeout
	position = respawn_point
	gravity = 1.0
	velocity = Vector2.ZERO
	_sticky = false
	_on_gravity_cell = false
	_running = false
	_floor_direction = Vector2.UP
	_life = 100
	_update_life()
	set_physics_process(true)


## Applies the effect of the paint under (or above) the player and returns its color.
func _get_surface() -> int:
	var cell := _platforms.local_to_map(_platforms.to_local(global_position))
	var floor_offset := Vector2i(_floor_direction)
	if is_on_floor():
		match PaintTiles.get_color(_platforms, cell - floor_offset):
			PaintTiles.PaintColor.BLUE:
				_speed_cell()
				return PaintTiles.PaintColor.BLUE
			PaintTiles.PaintColor.GREEN:
				_jump_cell()
				return PaintTiles.PaintColor.GREEN
			PaintTiles.PaintColor.PURPLE:
				_on_gravity_cell = true
				return PaintTiles.PaintColor.PURPLE
	elif PaintTiles.get_color(_platforms, cell + floor_offset) == PaintTiles.PaintColor.RED:
		_sticky_cell()
		return PaintTiles.PaintColor.RED
	return PaintTiles.NO_PAINT


func _sticky_cell() -> void:
	if not _sticky:
		_spawn(SPLAT_SOUND, get_tree().root)
	_sticky = true


func _speed_cell() -> void:
	if Input.is_action_pressed(InputActions.LEFT) or Input.is_action_pressed(InputActions.RIGHT):
		_actual_speed = lerpf(_actual_speed, speed * MAX_SPEED, 0.02)
	else:
		_actual_speed = lerpf(_actual_speed, speed * MIN_SPEED, 0.2)


func _jump_cell() -> void:
	if _energy == 0.0:
		if _actual_speed >= MIN_SPEED:
			_actual_jump_force += 50.0 * absf(velocity.x) / 100.0
		else:
			_actual_jump_force += 50.0
	else:
		_actual_jump_force = minf(MIN_JUMP_FORCE + _energy * 5.0, MAX_JUMP_FORCE)
	_spawn(BOUNCE_SOUND, get_tree().root)
	_jump()


func _jump() -> void:
	if not is_on_floor():
		return
	_spawn(JUMP_PARTICLES, get_parent())
	velocity.y = -_actual_jump_force * jump_force * gravity
	if _on_gravity_cell:
		gravity = -gravity
		_floor_direction = -_floor_direction
		_on_gravity_cell = false
		_gravity_audio.play()


func _animate() -> void:
	weapon.flip(_facing_left, gravity < 0)
	_sprite.flip_h = _facing_left
	_sprite.flip_v = gravity < 0
	_sprite.speed_scale = absf(velocity.x) / 150.0 if _running else 1.0
	if is_on_floor():
		if _running:
			_sprite.play(_ANIM_RUNNING if velocity.x > 0 else _ANIM_RUNNING_LEFT)
		else:
			_sprite.play(_ANIM_IDLE if velocity.x >= 0 else _ANIM_IDLE_LEFT)
	elif velocity.y * gravity > 0:
		_sprite.play(_ANIM_FALLING if velocity.x > 0 else _ANIM_FALLING_LEFT)
	else:
		_sprite.play(_ANIM_JUMPING if velocity.x > 0 else _ANIM_JUMPING_LEFT)


func _flash(duration: float) -> void:
	_set_hit_strength(1.0)
	await get_tree().create_timer(duration).timeout
	_set_hit_strength(0.0)


func _set_hit_strength(value: float) -> void:
	(_sprite.material as ShaderMaterial).set_shader_parameter("hit_strength", value)


func _update_life(offset := 0) -> void:
	_life += offset
	_global.ui.set_life(_life)


## Adds an effect (particles, sound) at the player's position.
func _spawn(scene: PackedScene, parent: Node) -> void:
	var effect: Node2D = scene.instantiate()
	parent.add_child(effect)
	effect.global_position = global_position


func _on_invincibility_timer_timeout() -> void:
	_invincibility = false
