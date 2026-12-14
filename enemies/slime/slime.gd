class_name Slime
extends CharacterBody2D
## Slime: patrols, jumps over the walls and chases the player when it comes close.

## Sprite animations, calm then chasing the player.
const _ANIM_MOVING: Array[StringName] = [&"moving", &"moving_triggered"]
const _ANIM_PREJUMP: Array[StringName] = [&"prejump", &"prejump_triggered"]
const _ANIM_FALLING: Array[StringName] = [&"falling", &"falling_triggered"]
const _ANIM_JUMPING: Array[StringName] = [&"jumping", &"jumping_triggered"]
## Animation of the [AnimationPlayer].
const _ANIM_DEATH := &"death"

@export var speed := 40.0
@export var damage := 20
## Life lost each physics frame the player's laser hits the slime.
@export var laser_damage := 10
@export var direction := Vector2.RIGHT

var life := 300
var _prejump := false
var _hflipped := false
var _triggered := false
var _dead := false
var _target: Node2D
## Player touching the slime: hurt every frame.
var _player: Player

@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _wall_cast: RayCast2D = $WallCast
@onready var _floor_cast: RayCast2D = $FloorCast
@onready var _jump_cast: RayCast2D = $JumpCast
@onready var _life_bar: TextureProgressBar = $LifeBar
@onready var _animation_player: AnimationPlayer = $AnimationPlayer
@onready var _audio: AudioStreamPlayer2D = $Audio


func _ready() -> void:
	floor_stop_on_slope = false
	_life_bar.max_value = life


func _process(_delta: float) -> void:
	if _player:
		_player.take_damage(damage)


func _physics_process(_delta: float) -> void:
	if _triggered:
		var to_target := global_position.direction_to(_target.global_position)
		direction = Vector2.RIGHT if to_target.x > 0 else Vector2.LEFT
		speed = 60.0
	else:
		speed = 40.0
	for ray: RayCast2D in [_wall_cast, _floor_cast, _jump_cast]:
		ray.force_raycast_update()
	if _wall_cast.is_colliding() and _wall_cast.get_collider() is TileMapLayer:
		if _jump_cast.is_colliding():
			direction = -direction
		else:
			_prejump = true
	if is_on_floor() and not _floor_cast.is_colliding():
		direction = -direction
	velocity.y += GamePhysics.GRAVITY
	velocity.x = direction.x * speed
	_animate()
	move_and_slide()


## Laser target: the slime loses [member laser_damage].
func on_laser_hit(_paint_type: PaintType, _point: Vector2, _normal: Vector2) -> void:
	lose_life(laser_damage)


func lose_life(amount: int) -> void:
	if _dead:
		return
	life -= amount
	if life % (amount * 10) == 0:
		_flash()
	_life_bar.value = life
	if life <= 0:
		_dead = true
		set_physics_process(false)
		_animation_player.play(_ANIM_DEATH)


func _jump() -> void:
	if is_on_floor():
		velocity.y = -200.0


func _animate() -> void:
	_flip(velocity.x > 0)
	var mood := int(_triggered)
	if is_on_floor():
		_sprite.play(_ANIM_PREJUMP[mood] if _prejump else _ANIM_MOVING[mood])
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


func _flash() -> void:
	_audio.pitch_scale = randf_range(0.7, 1.7)
	_audio.play()
	var flash_material := _sprite.material as ShaderMaterial
	flash_material.set_shader_parameter("hit_strength", 1.0)
	await get_tree().create_timer(0.1).timeout
	flash_material.set_shader_parameter("hit_strength", 0.0)


## Connected to animation_finished and animation_looped: the slime jumps at the end of
## its "prejump" animation.
func _on_sprite_animation_finished() -> void:
	if _prejump:
		_jump()
		_prejump = false


func _on_death_area_body_entered(body: Node2D) -> void:
	if body is Player:
		_player = body
		_player.take_damage(damage)
	elif body is Slime:
		direction = -direction


func _on_death_area_body_exited(body: Node2D) -> void:
	if body is Player:
		_player = null


func _on_trigger_area_body_entered(body: Node2D) -> void:
	if body is Player:
		_target = body
		_triggered = true


func _on_trigger_area_body_exited(body: Node2D) -> void:
	if body is Player:
		_triggered = false
