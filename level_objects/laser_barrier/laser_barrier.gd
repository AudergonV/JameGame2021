class_name LaserBarrier
extends Node2D
## Laser barrier that kills the player and the slimes, with its [ContactDamage] area. A [Switch]
## turns it off while the switch is on: the barrier is one of its [member Switch.targets].
##
## The beam starts at the barrier's position and goes right or down, see [member direction]. A
## rotation of the barrier tilts it.

## Direction of the beam.
enum Direction { HORIZONTAL, VERTICAL }

## Laser width and sound volume (dB), off and on.
const _WIDTH := {false: 0.0, true: 2.0}
const _VOLUME := {false: -40.0, true: -15.0}
## Strength of the light of the laser, off and on.
const _LIGHT := {false: 0.0, true: 0.8}

## Direction of the beam from the barrier's position: right or down.
@export var direction := Direction.HORIZONTAL
## Length of the beam, in pixels.
@export var length := 48.0

var _status := true
var _tween: Tween

@onready var _start: Sprite2D = $Start
@onready var _end: Sprite2D = $End
@onready var _laser: Line2D = $Laser
@onready var _light: Glow = $Light
@onready var _audio: AudioStreamPlayer2D = $Audio
@onready var _collision_shape: CollisionShape2D = $Area2D/CollisionShape2D


func _ready() -> void:
	var axis := Vector2.RIGHT if direction == Direction.HORIZONTAL else Vector2.DOWN
	_laser.set_point_position(1, _laser.points[0] + axis * length)
	_start.position = _laser.points[0]
	_end.position = _laser.points[1]
	_light.stretch(_laser.points[0], _laser.points[1])
	# The shape is shared by every barrier of the scene: give this one its own copy.
	var segment := _collision_shape.shape.duplicate() as SegmentShape2D
	segment.a = _laser.points[0]
	segment.b = _laser.points[1]
	_collision_shape.shape = segment


## Switch target: the barrier is off while the switch is on ([param switch_on]).
func on_switch_changed(switch_on: bool) -> void:
	var on := not switch_on
	if on == _status:
		return
	_status = on
	_collision_shape.set_deferred("disabled", not on)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(_laser, "width", _WIDTH[on], 0.2).from(_WIDTH[not on])
	_light.fade_to(_LIGHT[on], 0.2)
	_tween.tween_property(_audio, "volume_db", _VOLUME[on], 0.2).from(_VOLUME[not on])
