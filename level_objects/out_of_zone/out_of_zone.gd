extends Area2D
## Area below the level: brings the player back to [member respawn_point] and hurts it.

@export var respawn_point := Vector2.ZERO


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		body.position = respawn_point
		(body as Player).take_damage(30)
