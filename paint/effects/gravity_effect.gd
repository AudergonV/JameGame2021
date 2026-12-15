class_name GravityEffect
extends PaintEffect
## Purple: jumping from the paint reverses the gravity.
##
## Walking on it is enough for a walker. A slime that patrols does not step on it by itself: the
## player lures the slime, or paints under it.

## Sound of a walker whose gravity is reversed. The player has its own.
@export var walker_sound: PackedScene = preload("res://effects/gravity_sound.tscn")


func on_jump(player: Player) -> void:
	player.reverse_gravity()


func on_walker(walker: Walker) -> void:
	OneShotEffect.spawn(walker_sound, walker.global_position)
	walker.reverse_gravity()


func is_avoided_by_slimes() -> bool:
	return true
