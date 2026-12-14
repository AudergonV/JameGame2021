extends Node2D
## Pressure button: on while the player stands on it, and for [member time] seconds after.

signal status_changed(status: bool)

const _COLOR_OFF := Color(0.7, 1, 1)
const _COLOR_ON := Color(1.4, 1, 1)

## Seconds the button stays on after the player left it.
@export_range(0.05, 10.0, 0.05, "or_greater", "suffix:s") var time := 1.0

var _status := false

@onready var _sprite: Sprite2D = $Sprite
@onready var _timer: Timer = $Timer
@onready var _audio: AudioStreamPlayer2D = $Audio


func _ready() -> void:
	_sprite.modulate = _COLOR_OFF


func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is not Player:
		return
	if not _status:
		_audio.play()
	_status = true
	status_changed.emit(_status)
	_sprite.modulate = _COLOR_ON
	_timer.stop()


func _on_area_2d_body_exited(body: Node2D) -> void:
	if body is Player:
		_timer.start(time)


func _on_timer_timeout() -> void:
	_status = false
	status_changed.emit(_status)
	_sprite.modulate = _COLOR_OFF
