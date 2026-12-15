class_name SpeedEffect
extends PaintEffect
## Blue: the player runs faster and slides. Elsewhere on the floor, its speed falls back to normal.
##
## A walker goes faster too. A slime goes so fast that it falls from the edge of its floor instead
## of turning back, see [constant Slime.CARELESS_FACTOR].

## Top running speed, times [member Player.speed].
@export var max_speed := 250.0
## Share of the gap to the top speed made up in 1/60 s while running.
@export_range(0.0, 1.0) var acceleration := 0.02
## Share of the gap to the normal speed made up in 1/60 s without running, or on another floor.
@export_range(0.0, 1.0) var deceleration := 0.2
## Friction on the paint, instead of [constant Player.FRICTION]: share of the speed lost in
## 1/60 s.
@export_range(0.0, 1.0) var slide_friction := 0.05

@export_group("Walker", "walker_")
## Top speed of a walker, times its normal speed.
@export var walker_max_factor := 3.0
## Share of the gap to the top speed made up in 1/60 s on the paint.
@export_range(0.0, 1.0) var walker_acceleration := 0.1
## Share of the gap to the normal speed made up in 1/60 s on another floor.
@export_range(0.0, 1.0) var walker_deceleration := 0.05


func on_floor(player: Player) -> void:
	if player.is_running():
		_approach(player, player.speed * max_speed, acceleration)
	else:
		_approach(player, player.speed * Player.MIN_SPEED, deceleration)
	player.friction = slide_friction


func reset(player: Player) -> void:
	if player.is_on_floor():
		_approach(player, player.speed * Player.MIN_SPEED, deceleration)


func on_walker(walker: Walker) -> void:
	_approach_factor(walker, walker_max_factor, walker_acceleration)


func reset_walker(walker: Walker) -> void:
	_approach_factor(walker, 1.0, walker_deceleration)


## Brings the running speed closer to [param target], by [param share] of the gap in 1/60 s.
func _approach(player: Player, target: float, share: float) -> void:
	var weight := GamePhysics.lerp_weight(share, player.get_physics_process_delta_time())
	player.run_speed = lerpf(player.run_speed, target, weight)


## Brings the speed factor of the walker closer to [param target], by [param share] of the gap in
## 1/60 s.
func _approach_factor(walker: Walker, target: float, share: float) -> void:
	var weight := GamePhysics.lerp_weight(share, walker.get_physics_process_delta_time())
	walker.speed_factor = lerpf(walker.speed_factor, target, weight)
