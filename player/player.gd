class_name Player
extends CharacterBody2D
## The player: runs, jumps and paints the platforms with its laser.
##
## The paint under the player, or above it while it is in the air, changes how it moves: the
## [PaintEffect] of each [PaintType] acts through the properties and methods below.

## Normal running speed, times [member speed].
const MIN_SPEED := 75.0
## Normal jump strength.
const MIN_JUMP_FORCE := 170.0
## Share of the horizontal speed lost at each physics frame, unless the paint changes it.
const FRICTION := 0.3

const JUMP_PARTICLES := preload("res://effects/jump_particles.tscn")
const DEATH_PARTICLES := preload("res://effects/death_particles.tscn")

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

## Running speed. The blue paint raises it.
var run_speed := MIN_SPEED
## Strength of the next jump. The green paint raises it.
var jump_strength := MIN_JUMP_FORCE
## Share of the horizontal speed lost at the end of this physics frame. Set back to
## [constant FRICTION] at each frame, before the paint effects.
var friction := FRICTION
## While stuck to the ceiling, the gravity does not pull the player.
var sticky := false
## Pixels fallen since the player left the floor, or 0 while it goes up.
var fall_energy := 0.0

var _running := false
var _invincibility := false
var _facing_left := false
var _life := 100
var _floor_direction := Vector2.UP
## Paint of the last floor the player stood on, until it jumps from it.
var _floor_paint: PaintType

@onready var weapon: LaserWeapon = $Weapon
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _audio: AudioStreamPlayer2D = $Audio
@onready var _gravity_audio: AudioStreamPlayer2D = $Gravity
@onready var _invincibility_timer: Timer = $InvincibilityTimer
@onready var _platforms: TileMapLayer = get_tree().get_first_node_in_group(PaintTiles.GROUP)


func _ready() -> void:
	floor_stop_on_slope = false
	Input.set_custom_mouse_cursor(pointer, Input.CURSOR_ARROW, Vector2(16, 16))
	_update_life()


func _physics_process(delta: float) -> void:
	weapon.rotation = weapon.global_position.angle_to_point(get_global_mouse_position())
	_running = false
	if Input.is_action_pressed(InputActions.LEFT):
		velocity.x = -run_speed
		_facing_left = true
		_running = true
	if Input.is_action_pressed(InputActions.RIGHT):
		velocity.x = run_speed
		_facing_left = false
		_running = true
	weapon.toggle_casting(Input.is_action_pressed(InputActions.FIRE))
	if Input.is_action_just_pressed(InputActions.SECONDARY):
		weapon.next_weapon()
	if Input.is_action_just_pressed(InputActions.DOWN):
		if gravity > 0:
			sticky = false
		else:
			jump()
	if Input.is_action_pressed(InputActions.JUMP):
		if gravity > 0:
			jump()
		else:
			sticky = false
	if not sticky:
		velocity.y += gravity * GamePhysics.GRAVITY
	_animate()
	up_direction = _floor_direction
	move_and_slide()
	velocity.x = lerpf(velocity.x, 0.0, 0.1)
	_apply_paint(delta)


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
	spawn_effect(DEATH_PARTICLES, get_parent())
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
	sticky = false
	_floor_paint = null
	_running = false
	_floor_direction = Vector2.UP
	_life = 100
	_update_life()
	set_physics_process(true)


## Whether the player runs, left or right, at this physics frame.
func is_running() -> bool:
	return _running


## Jumps with [member jump_strength], if the player is on the floor. The paint it jumps from
## gets [method PaintEffect.on_jump].
func jump() -> void:
	if not is_on_floor():
		return
	spawn_effect(JUMP_PARTICLES, get_parent())
	velocity.y = -jump_strength * jump_force * gravity
	var paint := _floor_paint
	_floor_paint = null
	if paint:
		paint.effect.on_jump(self)


## Reverses the gravity: the floor becomes the ceiling.
func reverse_gravity() -> void:
	gravity = -gravity
	_floor_direction = -_floor_direction
	_gravity_audio.play()


## Adds an effect (particles, sound) to [param parent], at the player's position.
func spawn_effect(scene: PackedScene, parent: Node) -> void:
	var effect: Node2D = scene.instantiate()
	parent.add_child(effect)
	effect.global_position = global_position


## Applies the paint effects after the player moved, then the friction, and measures the fall.
func _apply_paint(delta: float) -> void:
	var paint := _touched_paint()
	friction = FRICTION
	if paint:
		if is_on_floor():
			paint.effect.on_floor(self)
		else:
			paint.effect.on_ceiling(self)
	for other in PaintPalette.TYPES:
		if other != paint:
			other.effect.reset(self)
	velocity.x = lerpf(velocity.x, 0.0, friction)
	if is_on_floor():
		_floor_paint = paint
		fall_energy = 0.0
	elif gravity > 0 and velocity.y > 0:
		fall_energy += velocity.y * delta
	elif gravity < 0 and velocity.y < 0:
		fall_energy -= velocity.y * delta
	else:
		fall_energy = 0.0


## Returns the paint the player stands on, or the paint above it while it is in the air (below
## it when the gravity is reversed), or [code]null[/code].
func _touched_paint() -> PaintType:
	var cell := _platforms.local_to_map(_platforms.to_local(global_position))
	var floor_offset := Vector2i(_floor_direction)
	var paint_cell := cell - floor_offset if is_on_floor() else cell + floor_offset
	var color := PaintTiles.get_color(_platforms, paint_cell)
	return PaintPalette.get_type(color as PaintTiles.PaintColor)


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
	GameState.set_player_life(_life)


func _on_invincibility_timer_timeout() -> void:
	_invincibility = false
