class_name TextBox
extends ColorRect
## Box that types a message, then hides itself.
##
## A new message replaces the current one and gets its whole duration.

## Animation of the [AnimationPlayer] that types the message.
const _ANIM_SHOW := &"show"

var _timer := Timer.new()

@onready var _label: Label = $Label
@onready var _animation_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	_timer.one_shot = true
	_timer.timeout.connect(hide)
	add_child(_timer)


func show_text(text: String, time := 5.0) -> void:
	show()
	_label.text = text
	_animation_player.stop()
	_animation_player.play(_ANIM_SHOW)
	_timer.start(time)
