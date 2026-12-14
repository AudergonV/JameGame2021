class_name OneShotEffect
extends Node
## Plays its parent once, particles or a sound, then frees it after [member lifetime].
##
## [method spawn] adds an effect scene to the current level. The effect stops while the game is
## paused, and goes away with its level.

## Seconds before the effect is freed.
@export var lifetime := 1.0


## Adds the effect [param scene] to the current level, or to the root of the tree without a
## level, at [param position]. Returns the root of the effect.
static func spawn(scene: PackedScene, position: Vector2) -> Node2D:
	var effect: Node2D = scene.instantiate()
	var parent := SceneRouter.current_level()
	if parent == null:
		parent = (Engine.get_main_loop() as SceneTree).root
	parent.add_child(effect)
	effect.global_position = position
	return effect


func _ready() -> void:
	var effect := get_parent()
	if effect is GPUParticles2D:
		(effect as GPUParticles2D).emitting = true
	elif effect is AudioStreamPlayer2D:
		(effect as AudioStreamPlayer2D).play()
	get_tree().create_timer(lifetime, false).timeout.connect(effect.queue_free)
