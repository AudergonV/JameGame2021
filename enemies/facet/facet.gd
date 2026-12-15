class_name Facet
extends Walker
## Facet: a small crystal hedgehog, neither friend nor foe, that sends the player's laser on its
## way.
##
## It has four quills, one for each color. The laser comes in from anywhere and goes out of its
## heart, its position, along the quill of its color, as far as from the gun again: see
## [member quill_angles]. Where the laser comes from changes nothing, so its look is enough to know
## where a shot goes. The quills turn with it when it turns back, and upside down on a ceiling.
##
## The laser dazzles it: it rings with the note of the color, and stops walking while it is lit and
## [member dazzle_time] after. The paint it walks on changes how it moves, see [Walker].
##
## Nothing hurts it, and it hurts no one. It turns back at the walls, the edges, the panes of glass
## and the traps. It is only on [constant CollisionLayers.LASER_TARGET] and only sees
## [constant CollisionLayers.SOLID]: the player and the slimes walk through it.

## Sprite animations.
const _ANIM_WALK := &"walk"
const _ANIM_JUMP := &"jump"
const _ANIM_STUCK := &"stuck"
const _ANIM_DAZZLED := &"dazzled"
## Color of its light while no laser goes through it.
const _CALM_COLOR := Color(0.85, 0.95, 1.0)
## Strength of its light, calm then dazzled, and seconds it takes to change.
const _LIGHT := {false: 0.5, true: 1.3}
const _LIGHT_FADE := 0.15
## Pitch of the note of each color: the four of them make a chord.
const _PITCHES: Dictionary[PaintTiles.PaintColor, float] = {
	PaintTiles.PaintColor.BLUE: 1.0,
	PaintTiles.PaintColor.GREEN: 1.25,
	PaintTiles.PaintColor.PURPLE: 1.5,
	PaintTiles.PaintColor.RED: 2.0,
}

## Walking speed, in px/s.
@export var speed := 24.0
## Seconds it stays dazzled after the laser left it. Not 0: it would walk between two frames.
@export var dazzle_time := 0.5
## Angle of the quill of each color, in degrees above the floor, for a Facet that walks to the
## right. Its picture shows these ones.
@export var quill_angles: Dictionary[PaintTiles.PaintColor, float] = {
	PaintTiles.PaintColor.BLUE: 20.0,
	PaintTiles.PaintColor.GREEN: 65.0,
	PaintTiles.PaintColor.PURPLE: 115.0,
	PaintTiles.PaintColor.RED: 160.0,
}

## Color of the laser that dazzles it, or neutral.
var dazzled_by := PaintTiles.PaintColor.NEUTRAL

## Seconds left before it walks again.
var _dazzle_left := 0.0

@onready var _quills: Sprite2D = $Quills
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _light: Glow = $Light
@onready var _audio: AudioStreamPlayer2D = $Audio
@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _floor_cast: RayCast2D = $FloorCast


func _ready() -> void:
	_face()


func _physics_process(delta: float) -> void:
	_dazzle_left -= delta
	if is_dazzled() and _dazzle_left <= 0.0:
		_show_laser(PaintTiles.PaintColor.NEUTRAL)
	var walks := _is_grounded() and not _is_held() and not is_dazzled()
	if walks:
		_look_ahead()
	# It falls straight down, and it goes on to the middle of the red tile it sticks to.
	_steer(speed if walks or stuck else 0.0, delta)
	_animate()
	_walk(delta)


## Relay of the laser, see [LaserRay]. The aim line goes through it too, but does not dazzle it.
func relay_laser(ray: LaserRay, _normal: Vector2) -> void:
	var color := ray.paint_type.color
	ray.leave(global_position, get_way_out(color))
	if not ray.firing:
		return
	_dazzle_left = dazzle_time
	if color != dazzled_by:
		_show_laser(color)
		_audio.pitch_scale = _PITCHES[color]
		_audio.play()


## Trap target, see [constant ContactDamage.TRAP_METHOD]: it turns back.
func on_trap_hit() -> void:
	_turn_back()


func is_dazzled() -> bool:
	return dazzled_by != PaintTiles.PaintColor.NEUTRAL


## Direction in which the laser of [param color] leaves it.
func get_way_out(color: PaintTiles.PaintColor) -> Vector2:
	var way := Vector2.from_angle(-deg_to_rad(quill_angles[color]))
	return Vector2(way.x * direction.x, way.y * gravity)


func _turn_over() -> void:
	for sprite: Node2D in [_quills, _sprite]:
		sprite.position.y = -sprite.position.y
	_quills.flip_v = gravity < 0.0
	_sprite.flip_v = gravity < 0.0
	_collision_shape.position.y = -_collision_shape.position.y
	_floor_cast.target_position.y = -_floor_cast.target_position.y


## Whether it is on its floor. Once its gravity is reversed, [method CharacterBody2D.is_on_floor]
## still speaks of the floor it leaves until it moves.
func _is_grounded() -> bool:
	return is_on_floor() and get_floor_normal().dot(up_direction) > 0.0


## Turns back at a wall or a pane of glass, and at the edge of its floor, however fast it goes.
func _look_ahead() -> void:
	_floor_cast.force_raycast_update()
	var blocked := is_on_wall() and get_wall_normal().x * direction.x < 0.0
	if blocked or not _floor_cast.is_colliding():
		_turn_back()


func _turn_back() -> void:
	direction = -direction
	_face()


## Turns its picture, and its eye for the edges, to its direction.
func _face() -> void:
	_quills.flip_h = direction.x < 0.0
	_sprite.flip_h = direction.x < 0.0
	_floor_cast.position.x = absf(_floor_cast.position.x) * direction.x


func _animate() -> void:
	_sprite.speed_scale = speed_factor
	if is_dazzled():
		_sprite.play(_ANIM_DAZZLED)
	elif stuck:
		_sprite.play(_ANIM_STUCK)
	elif _bouncing or not _is_grounded():
		_sprite.play(_ANIM_JUMP)
	else:
		_sprite.play(_ANIM_WALK)


## Lights its quill of [param color], or none if it is neutral.
func _show_laser(color: PaintTiles.PaintColor) -> void:
	dazzled_by = color
	# One picture for each color, in the order of the paint colors.
	_quills.frame = color
	_light.color = PaintPalette.get_type(color).glow_color if is_dazzled() else _CALM_COLOR
	_light.fade_to(_LIGHT[is_dazzled()], _LIGHT_FADE)
