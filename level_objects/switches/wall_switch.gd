class_name WallSwitch
extends Switch
## Switch hit by the player's laser: on while the laser touches it, and for
## [member Switch.time] seconds after.
##
## Its scene is a [StaticBody2D] alone on the physics layer [constant CollisionLayers.LASER_TARGET]:
## the player walks through it, but the laser hits it.


## Laser target: the switch turns on, or stays on.
func on_laser_hit(_paint_type: PaintType, _point: Vector2, _normal: Vector2) -> void:
	activate()


## Turns the switch on, or keeps it on, for [member Switch.time] seconds.
func activate() -> void:
	_turn_on()
	_timer.start(time)
