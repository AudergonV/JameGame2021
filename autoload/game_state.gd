extends Node
## State of the current game: the lasers picked up, the laser selected and the player's life.
##
## A laser is named by the [enum PaintTiles.PaintColor] it paints. The HUD follows this state
## through its signals. [method reset] clears it when the player goes back to the title screen.

## Emitted when the player picks up the laser of [param color].
signal laser_unlocked(color: PaintTiles.PaintColor)
## Emitted when the player switches to the laser of [param color].
signal selected_laser_changed(color: PaintTiles.PaintColor)
## Emitted when the player's life changes.
signal player_life_changed(life: int)

## Color of the laser the player switched to last.
var selected_laser := PaintTiles.PaintColor.BLUE
var player_life := 100

var _unlocked: Array[PaintTiles.PaintColor] = []


## Gives the player the laser of [param color].
func unlock_laser(color: PaintTiles.PaintColor) -> void:
	if color not in _unlocked:
		_unlocked.append(color)
	laser_unlocked.emit(color)


func is_laser_unlocked(color: PaintTiles.PaintColor) -> bool:
	return color in _unlocked


## Whether the player picked up at least one laser.
func has_any_laser() -> bool:
	return not _unlocked.is_empty()


func select_laser(color: PaintTiles.PaintColor) -> void:
	selected_laser = color
	selected_laser_changed.emit(color)


func set_player_life(life: int) -> void:
	player_life = life
	player_life_changed.emit(life)


## Starts a new game. The HUD follows the laser and the life set back.
func reset() -> void:
	_unlocked.clear()
	select_laser(PaintTiles.PaintColor.BLUE)
	set_player_life(100)
