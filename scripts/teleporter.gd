extends StaticBody2D
## Sends the player to another level.

## Animation of the [AnimationPlayer]. It calls [method teleport].
const _ANIM_TELEPORT := &"teleport"

## Level to load: [code]res://scenes/levels/Level<teleport_to>.tscn[/code].
@export var teleport_to := "1"

@onready var _global: Global = get_node("/root/Global")
@onready var _animation_player: AnimationPlayer = $AnimationPlayer


## Called by the [constant _ANIM_TELEPORT] animation.
func teleport() -> void:
	_global.scene_loader.load_level.call_deferred(teleport_to)


func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is Player:
		_animation_player.play(_ANIM_TELEPORT)
