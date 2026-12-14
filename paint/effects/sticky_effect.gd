class_name StickyEffect
extends PaintEffect
## Red: the player sticks to the paint above it, until it jumps or presses down.

@export var sound: PackedScene = preload("res://effects/splat_sound.tscn")


func on_ceiling(player: Player) -> void:
	if not player.sticky:
		player.spawn_effect(sound, player.get_tree().root)
	player.sticky = true


func reset(player: Player) -> void:
	if not player.is_on_floor():
		player.sticky = false
