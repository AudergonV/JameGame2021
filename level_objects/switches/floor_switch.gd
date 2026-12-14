class_name FloorSwitch
extends Switch
## Pressure switch: on while the player stands on it, and for [member Switch.time] seconds after.


func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is not Player:
		return
	_turn_on()
	_timer.stop()


func _on_area_2d_body_exited(body: Node2D) -> void:
	if body is Player:
		_timer.start(time)
