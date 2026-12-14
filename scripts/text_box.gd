class_name TextBox
extends ColorRect
## Box that types a message, then hides itself.

## Animation of the [AnimationPlayer] that types the message.
const _ANIM_SHOW := &"show"

@onready var _label: Label = $Label
@onready var _animation_player: AnimationPlayer = $AnimationPlayer


func show_text(text: String, time := 5.0) -> void:
	show()
	_label.text = text
	_animation_player.play(_ANIM_SHOW)
	await get_tree().create_timer(time).timeout
	hide()
