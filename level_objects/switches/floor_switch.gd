class_name FloorSwitch
extends Switch
## Pressure switch: on while the player or a slime stands on it, and for [member Switch.time]
## seconds after the last one left.

## Number of bodies on the switch.
var _pressing := 0


func _on_area_2d_body_entered(body: Node2D) -> void:
	if not _can_press(body):
		return
	_pressing += 1
	_turn_on()
	_timer.stop()


func _on_area_2d_body_exited(body: Node2D) -> void:
	if not _can_press(body):
		return
	_pressing -= 1
	# A slime stuck on the switch leaves it when the level goes away, with the timer.
	if _pressing == 0 and _timer.is_inside_tree():
		_timer.start(time)


func _can_press(body: Node2D) -> bool:
	return body is Player or body is Slime
