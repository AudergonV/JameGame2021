extends StaticBody2D
## Kills the player on contact (spikes).


func _on_area_body_entered(body: Node2D) -> void:
	if body is Player:
		(body as Player).take_damage(100)
