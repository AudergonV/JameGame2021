extends Node2D
## Horizontal laser barrier that kills the player. Connect a button to [method toggle_laser].

## Laser width and sound volume (dB), off and on.
const _WIDTH := {false: 0.0, true: 2.0}
const _VOLUME := {false: -40.0, true: -15.0}

@export var length := 0.0

var _status := true
var _tween: Tween

@onready var _left: Sprite2D = $Left
@onready var _right: Sprite2D = $Right
@onready var _laser: Line2D = $Laser
@onready var _audio: AudioStreamPlayer2D = $Audio
@onready var _collision_shape: CollisionShape2D = $Area2D/CollisionShape2D


func _ready() -> void:
	_laser.set_point_position(1, _laser.points[0] + Vector2(length, 0))
	_left.position = _laser.points[0]
	_right.position = _laser.points[1]
	# The shape is shared by every barrier of the scene: give this one its own copy.
	var segment := _collision_shape.shape.duplicate() as SegmentShape2D
	segment.a = _laser.points[0]
	segment.b = _laser.points[1]
	_collision_shape.shape = segment


## The barrier is off while the button is on ([param button_on]).
func toggle_laser(button_on: bool) -> void:
	var on := not button_on
	if on == _status:
		return
	_status = on
	_collision_shape.set_deferred("disabled", not on)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(_laser, "width", _WIDTH[on], 0.2).from(_WIDTH[not on])
	_tween.tween_property(_audio, "volume_db", _VOLUME[on], 0.2).from(_VOLUME[not on])


func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is Player:
		(body as Player).take_damage(100)
