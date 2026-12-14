extends Node
## State of the current game: the lasers the player picked up.
##
## [method reset] clears it when the player goes back to the title screen.

## Emitted when the player picks up the laser [param laser], from 1 to 4.
signal laser_unlocked(laser: int)

var _unlocked: Array[bool] = [false, false, false, false]


## Gives the player the laser [param laser], from 1 to 4.
func unlock_laser(laser: int) -> void:
	_unlocked[laser - 1] = true
	laser_unlocked.emit(laser)


func is_laser_unlocked(laser: int) -> bool:
	return _unlocked[laser - 1]


## Whether the player picked up at least one laser.
func has_any_laser() -> bool:
	return true in _unlocked


func reset() -> void:
	_unlocked = [false, false, false, false]
