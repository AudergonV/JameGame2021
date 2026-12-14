extends StaticBody2D
## Sends the player to another level: the next one of the [LevelSequence], or [member target_level].

## Animation of the [AnimationPlayer]. It calls [method teleport].
const _ANIM_TELEPORT := &"teleport"

## Identifier of the level to send the player to, in the [LevelSequence]. Empty: the next
## level.
@export var target_level: StringName

@onready var _animation_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	if target_level.is_empty() or SceneRouter.level_sequence.has_level(target_level):
		return
	push_error("%s: unknown target level %s" % [get_path(), target_level])


## Called by the [constant _ANIM_TELEPORT] animation.
func teleport() -> void:
	if target_level.is_empty():
		SceneRouter.next_level.call_deferred()
	else:
		SceneRouter.load_level.call_deferred(target_level)


func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is Player:
		_animation_player.play(_ANIM_TELEPORT)
