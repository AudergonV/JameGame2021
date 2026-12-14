extends Node
## State of the current game: the lasers picked up, the laser selected and the player's life.
##
## The HUD follows it through its signals. [method reset] clears it when the player goes back
## to the title screen.

## Emitted when the player picks up the laser [param laser], from 1 to 4.
signal laser_unlocked(laser: int)
## Emitted when the player switches to the laser [param laser], from 1 to 4.
signal selected_laser_changed(laser: int)
## Emitted when the player's life changes.
signal player_life_changed(life: int)

## Laser the player switched to last, from 1 to 4.
var selected_laser := 1
var player_life := 100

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


func select_laser(laser: int) -> void:
	selected_laser = laser
	selected_laser_changed.emit(laser)


func set_player_life(life: int) -> void:
	player_life = life
	player_life_changed.emit(life)


## Starts a new game. The HUD follows the laser and the life set back.
func reset() -> void:
	_unlocked = [false, false, false, false]
	select_laser(1)
	set_player_life(100)
