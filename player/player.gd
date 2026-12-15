class_name Player
extends CharacterBody2D
## The player: runs, jumps and paints the platforms with its laser.
##
## Its [PlayerControls] read the input, its [PlayerAnimator] animates it and its [Health] keeps
## its life. The paint under the player, or above it while it is in the air, changes how it
## moves: the [PaintEffect] of each [PaintType] acts through the properties and methods below.

## Normal running speed, times [member speed].
const MIN_SPEED := 75.0
## Normal jump strength.
const MIN_JUMP_FORCE := 170.0
## Share of the horizontal speed lost in 1/60 s, after the [constant DRAG], unless the paint
## changes it.
const FRICTION := 0.3
## Share of the horizontal speed lost in 1/60 s, before the friction.
const DRAG := 0.1
## Seconds the player takes to vanish in a teleporter.
const TELEPORT_TIME := 0.75
## Seconds the player takes to slide over the teleporter, at the start.
const TELEPORT_SLIDE_TIME := 0.2

const JUMP_PARTICLES := preload("res://effects/jump_particles.tscn")
const DEATH_PARTICLES := preload("res://effects/death_particles.tscn")

@export var speed := 1.0
@export var jump_force := 1.0
## Gravity multiplier, negative while the gravity is reversed.
@export var gravity := 1.0

## Where the player comes back after its death. The [Level] sets it from its Spawn marker.
var respawn_point := Vector2.ZERO
## Running speed. The blue paint raises it.
var run_speed := MIN_SPEED
## Strength of the next jump. The green paint raises it.
var jump_strength := MIN_JUMP_FORCE
## Share of the horizontal speed lost in 1/60 s, at the end of this physics frame. Set back to
## [constant FRICTION] at each frame, before the paint effects.
var friction := FRICTION
## While stuck to the ceiling, the gravity does not pull the player.
var sticky := false
## Pixels fallen since the player left the floor, or 0 while it goes up.
var fall_energy := 0.0
var facing_left := false

var _running := false
var _teleporting := false
var _floor_direction := Vector2.UP
## Paint of the last floor the player stood on, until it jumps from it.
var _floor_paint: PaintType

@onready var weapon: LaserWeapon = $Weapon
@onready var health: Health = $Health
@onready var _controls: PlayerControls = $Controls
@onready var _animator: PlayerAnimator = $Sprite
@onready var _audio: AudioStreamPlayer2D = $Audio
@onready var _gravity_audio: AudioStreamPlayer2D = $Gravity
@onready var _platforms: TileMapLayer = get_tree().get_first_node_in_group(PaintTiles.GROUP)


func _ready() -> void:
	floor_stop_on_slope = false
	health.changed.connect(GameState.set_player_life)
	GameState.set_player_life(health.life)


func _physics_process(delta: float) -> void:
	_controls.drive(self)
	if not sticky:
		velocity.y += gravity * GamePhysics.GRAVITY * delta
	_animator.animate(self)
	up_direction = _floor_direction
	move_and_slide()
	velocity.x = lerpf(velocity.x, 0.0, GamePhysics.lerp_weight(DRAG, delta))
	_apply_paint(delta)


## Runs left for a negative [param direction], right for a positive one, or stops running.
func run(direction: int) -> void:
	_running = direction != 0
	if _running:
		velocity.x = signf(direction) * run_speed
		facing_left = direction < 0


## Whether the player runs, left or right, at this physics frame.
func is_running() -> bool:
	return _running


## Jumps with [member jump_strength], if the player is on the floor. The paint it jumps from
## gets [method PaintEffect.on_jump].
func jump() -> void:
	if not is_on_floor():
		return
	OneShotEffect.spawn(JUMP_PARTICLES, global_position)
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


## Takes [param damage] life points, unless the player is invincible or teleporting.
func take_damage(damage: int) -> void:
	if not _teleporting:
		health.take_damage(damage)


## Leaves the level through the teleporter at [param point]: the player stops, slides over it
## and vanishes in [constant TELEPORT_TIME] seconds. Meanwhile, the controls do nothing and the
## player takes no damage. The teleporter loads the next level.
func teleport_from(point: Vector2) -> void:
	if _teleporting:
		return
	_teleporting = true
	set_physics_process(false)
	velocity = Vector2.ZERO
	_running = false
	weapon.toggle_casting(false)
	_animator.stand(Vector2.LEFT if facing_left else Vector2.RIGHT)
	var slide := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	slide.tween_property(self, "global_position:x", point.x, TELEPORT_SLIDE_TIME)
	_animator.vanish(TELEPORT_TIME, up_direction)


## Whether the player is leaving the level through a teleporter.
func is_teleporting() -> bool:
	return _teleporting


## Connected to [signal Health.died]: the player flashes, then comes back at its respawn point.
## The death stops if the player leaves the tree, with its level.
func die() -> void:
	OneShotEffect.spawn(DEATH_PARTICLES, global_position)
	_animator.stand(velocity)
	set_physics_process(false)
	await _animator.flash()
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.3).timeout
	if not is_inside_tree():
		return
	position = respawn_point
	gravity = 1.0
	velocity = Vector2.ZERO
	sticky = false
	_floor_paint = null
	_running = false
	_floor_direction = Vector2.UP
	health.reset()
	set_physics_process(true)


## Applies the paint effects after the player moved, then the friction, and measures the fall.
func _apply_paint(delta: float) -> void:
	var paint := _touched_paint()
	friction = FRICTION
	# Before the effects: a bounce on green is a jump from green, not from the previous floor.
	if is_on_floor():
		_floor_paint = paint
	if paint:
		if is_on_floor():
			paint.effect.on_floor(self)
		else:
			paint.effect.on_ceiling(self)
	for other in PaintPalette.get_types():
		if other != paint:
			other.effect.reset(self)
	velocity.x = lerpf(velocity.x, 0.0, GamePhysics.lerp_weight(friction, delta))
	if is_on_floor():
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


func _on_health_damaged(_amount: int) -> void:
	_audio.play()
	if not health.is_dead():
		_animator.flash()
