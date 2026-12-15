class_name StickyEffect
extends PaintEffect
## Red: the player sticks to the paint above it, until it jumps or presses down. A walker sticks to
## the paint it walks on, until the paint changes.

@export var sound: PackedScene = preload("res://effects/splat_sound.tscn")


func on_ceiling(player: Player) -> void:
	if not player.sticky:
		OneShotEffect.spawn(sound, player.global_position)
	player.sticky = true


func reset(player: Player) -> void:
	if not player.is_on_floor():
		player.sticky = false


func on_walker(walker: Walker) -> void:
	if not walker.stuck:
		OneShotEffect.spawn(sound, walker.global_position)
	walker.stuck = true


func reset_walker(walker: Walker) -> void:
	walker.stuck = false
