class_name BounceEffect
extends PaintEffect
## Green: the player bounces, higher after a longer fall. A walker, such as a slime, bounces on the
## spot, high enough for the player to run under it.

## Jump strength gained per pixel of the fall.
@export var fall_factor := 5.0
## Highest jump strength after a fall.
@export var max_jump_strength := 500.0
## Jump strength gained per 100 px/s of horizontal speed when the player walks onto the paint.
@export var run_gain := 50.0
@export var sound: PackedScene = preload("res://effects/bounce_sound.tscn")
## Vertical speed of a walker that bounces, in px/s.
@export var walker_speed := 280.0


func on_floor(player: Player) -> void:
	if player.fall_energy == 0.0:
		if player.run_speed >= Player.MIN_SPEED:
			player.jump_strength += run_gain * absf(player.velocity.x) / 100.0
		else:
			player.jump_strength += run_gain
	else:
		player.jump_strength = minf(
			Player.MIN_JUMP_FORCE + player.fall_energy * fall_factor, max_jump_strength
		)
	OneShotEffect.spawn(sound, player.global_position)
	player.jump()


func reset(player: Player) -> void:
	if player.is_on_floor():
		player.jump_strength = Player.MIN_JUMP_FORCE


func on_walker(walker: Walker) -> void:
	OneShotEffect.spawn(sound, walker.global_position)
	walker.bounce(walker_speed)
