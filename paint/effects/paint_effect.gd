class_name PaintEffect
extends Resource
## Effect of a paint on the player and on the [Walker]s, given by its [PaintType].
##
## After it moved, at each physics frame, the player calls:
## [br]- [method on_floor] on the paint it stands on, or [method on_ceiling] on the paint above it
## while it is in the air (below it when the gravity is reversed);
## [br]- [method reset] on every other paint, so that each one can undo what it did.
## [br]It calls [method on_jump] on the paint it jumps from.
##
## An effect keeps no state: it changes the player through [member Player.run_speed],
## [member Player.jump_strength], [member Player.friction], [member Player.sticky],
## [member Player.fall_energy], [method Player.jump] and [method Player.reverse_gravity].
##
## A walker on the floor calls, after it moved, at each physics frame:
## [br]- [method reset_walker] on every paint but the one it walks on;
## [br]- then [method on_walker] on the paint it walks on.
## [br]The effect changes the walker through [member Walker.speed_factor], [member Walker.stuck],
## [method Walker.bounce] and [method Walker.reverse_gravity].


## The player stands on the paint.
func on_floor(_player: Player) -> void:
	pass


## The player is in the air with the paint above it.
func on_ceiling(_player: Player) -> void:
	pass


## The player jumps from the paint.
func on_jump(_player: Player) -> void:
	pass


## The player is neither on the paint nor under it.
func reset(_player: Player) -> void:
	pass


## The walker walks on the paint.
func on_walker(_walker: Walker) -> void:
	pass


## The walker is on the floor, but not on the paint.
func reset_walker(_walker: Walker) -> void:
	pass


## Whether a slime that patrols turns back at the paint, as at the edge of its floor.
func is_avoided_by_slimes() -> bool:
	return false
