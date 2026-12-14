class_name SpeedEffect
extends PaintEffect
## Blue: the player runs faster and slides. Elsewhere on the floor, its speed falls back to normal.

## Top running speed, times [member Player.speed].
@export var max_speed := 250.0
## Share of the gap to the top speed made up at each physics frame while running.
@export_range(0.0, 1.0) var acceleration := 0.02
## Share of the gap to the normal speed made up at each physics frame without running, or on
## another floor.
@export_range(0.0, 1.0) var deceleration := 0.2
## Friction on the paint, instead of [constant Player.FRICTION].
@export_range(0.0, 1.0) var slide_friction := 0.05


func on_floor(player: Player) -> void:
	if player.is_running():
		player.run_speed = lerpf(player.run_speed, player.speed * max_speed, acceleration)
	else:
		player.run_speed = lerpf(player.run_speed, player.speed * Player.MIN_SPEED, deceleration)
	player.friction = slide_friction


func reset(player: Player) -> void:
	if player.is_on_floor():
		player.run_speed = lerpf(player.run_speed, player.speed * Player.MIN_SPEED, deceleration)
