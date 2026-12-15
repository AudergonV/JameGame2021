class_name Switch
extends Node2D
## Switch of a level: commands its [member targets], such as laser barriers. It stays on for
## [member time] seconds after what turned it on left it.
##
## [FloorSwitch], [WallSwitch] and [Mural] only add what turns them on, and call
## [method _turn_on].
## The scene of a switch has a [code]Sprite[/code], a [code]Timer[/code] whose
## [code]timeout[/code] is connected to [method _on_timer_timeout], an [code]Audio[/code] player
## and a [Glow] named [code]Light[/code].

## Emitted when the switch turns on, at each new contact while it is on, and when it turns off.
signal status_changed(status: bool)

## Method of the targets.
const TARGET_METHOD := &"on_switch_changed"
## Color of the light of the switch, off and on.
const _LIGHT_COLOR := {false: Color(0.3, 0.9, 0.9), true: Color(1.0, 0.3, 0.3)}

## Seconds the switch stays on after what turned it on left it.
@export_range(0.05, 10.0, 0.05, "or_greater", "suffix:s") var time := 1.0
## Nodes commanded by the switch. Each one has a method [code]on_switch_changed(status: bool)
## [/code], named by [constant TARGET_METHOD], connected to [signal status_changed].
@export var targets: Array[Node] = []
## Tint of the sprite while the switch is off.
@export var color_off := Color(0.7, 1, 1)
## Tint of the sprite while the switch is on. Channels above 1 make it glow.
@export var color_on := Color(1.4, 1, 1)

var _status := false

@onready var _sprite: Sprite2D = $Sprite
@onready var _light: Glow = $Light
@onready var _timer: Timer = $Timer
@onready var _audio: AudioStreamPlayer2D = $Audio


func _ready() -> void:
	_show_status()
	for target in targets:
		if target and target.has_method(TARGET_METHOD):
			status_changed.connect(Callable(target, TARGET_METHOD))
		else:
			push_error("%s: %s is not a switch target" % [get_path(), target])


## Turns the switch on, or keeps it on.
func _turn_on() -> void:
	if not _status:
		_audio.play()
	_status = true
	status_changed.emit(_status)
	_show_status()


func _on_timer_timeout() -> void:
	_status = false
	status_changed.emit(_status)
	_show_status()


func _show_status() -> void:
	_sprite.modulate = color_on if _status else color_off
	_light.color = _LIGHT_COLOR[_status]
