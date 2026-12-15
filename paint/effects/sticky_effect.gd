class_name StickyEffect
extends PaintEffect
## Red: the player sticks to the paint above it, until it jumps or presses down. A slime sticks to
## the paint it walks on, until the paint changes.

@export var sound: PackedScene = preload("res://effects/splat_sound.tscn")


func on_ceiling(player: Player) -> void:
	if not player.sticky:
		OneShotEffect.spawn(sound, player.global_position)
	player.sticky = true


func reset(player: Player) -> void:
	if not player.is_on_floor():
		player.sticky = false


func on_slime(slime: Slime) -> void:
	if not slime.stuck:
		OneShotEffect.spawn(sound, slime.global_position)
	slime.stuck = true


func reset_slime(slime: Slime) -> void:
	slime.stuck = false
