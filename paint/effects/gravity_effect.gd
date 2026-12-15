class_name GravityEffect
extends PaintEffect
## Purple: jumping from the paint reverses the gravity.
##
## Walking on it is enough for a slime. A slime that patrols does not step on it by itself: the
## player lures the slime, or paints under it.

## Sound of a slime whose gravity is reversed. The player has its own.
@export var slime_sound: PackedScene = preload("res://effects/gravity_sound.tscn")


func on_jump(player: Player) -> void:
	player.reverse_gravity()


func on_slime(slime: Slime) -> void:
	OneShotEffect.spawn(slime_sound, slime.global_position)
	slime.reverse_gravity()


func is_avoided_by_slimes() -> bool:
	return true
