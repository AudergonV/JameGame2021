class_name GravityEffect
extends PaintEffect
## Purple: jumping from the paint reverses the gravity.


func on_jump(player: Player) -> void:
	player.reverse_gravity()
