class_name WallButton
extends StaticBody2D
## Button activated by the player's laser. Stays on for [member time] seconds.

signal status_changed(status: bool)

const _COLOR_OFF := Color(0.7, 1, 1)
const _COLOR_ON := Color(1.7, 1, 1)

## Seconds the button stays on after the laser left it.
@export_range(0.05, 10.0, 0.05, "or_greater", "suffix:s") var time := 1.0

var _status := false

@onready var _sprite: Sprite2D = $Sprite
@onready var _timer: Timer = $Timer
@onready var _audio: AudioStreamPlayer2D = $Audio


func _ready() -> void:
	_sprite.modulate = _COLOR_OFF


## Laser target: the button turns on.
func on_laser_hit(_paint_type: PaintType, _point: Vector2, _normal: Vector2) -> void:
	activate()


## Turns the button on, or keeps it on, for [member time] seconds.
func activate() -> void:
	if not _status:
		_audio.play()
	_status = true
	status_changed.emit(_status)
	_sprite.modulate = _COLOR_ON
	_timer.start(time)


func _on_timer_timeout() -> void:
	_status = false
	status_changed.emit(_status)
	_sprite.modulate = _COLOR_OFF
