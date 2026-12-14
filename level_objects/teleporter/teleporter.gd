extends StaticBody2D
## Sends the player to another level: the next one of the [LevelSequence], or [member target_level].
##
## When the player steps on it, the pad lights up, a column of light rises with sparks, and the
## player vanishes in it (see [method Player.teleport_from]). Then the level changes.

## Animation of the [AnimationPlayer]: the light of the pad, the column of light and the sparks.
## It calls [method teleport] at its end.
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
	var player := body as Player
	if player == null or player.is_teleporting() or _animation_player.is_playing():
		return
	_animation_player.play(_ANIM_TELEPORT)
	player.teleport_from(global_position)
