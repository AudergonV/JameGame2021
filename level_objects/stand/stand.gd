extends Node2D
## Pedestal holding a laser. The player picks the laser up by touching it.

enum StandColor { BLUE, GREEN, PURPLE, RED }

## Animations of the [AnimationPlayer].
const _ANIM_IDLE := &"default"
const _ANIM_PICKUP := &"Pickup"
const _MODULATE_ON: Array[Color] = [
	Color(1, 1, 1.4),
	Color(1, 1.4, 1),
	Color(1.4, 1, 1.4),
	Color(1.4, 1, 1),
]
const _MODULATE_OFF: Array[Color] = [
	Color(1, 1, 0.8),
	Color(1, 0.8, 1),
	Color(0.8, 1, 0.8),
	Color(0.8, 1, 1),
]

@export var color: StandColor
@export var blue_ball: Texture2D
@export var green_ball: Texture2D
@export var purple_ball: Texture2D
@export var red_ball: Texture2D
@export var blue_stand: Texture2D
@export var green_stand: Texture2D
@export var purple_stand: Texture2D
@export var red_stand: Texture2D

var _took := false

@onready var _stand: Sprite2D = $Stand
@onready var _ball: Sprite2D = $Ball
@onready var _animation_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	_stand.texture = [blue_stand, green_stand, purple_stand, red_stand][color]
	_ball.texture = [blue_ball, green_ball, purple_ball, red_ball][color]
	_stand.modulate = _MODULATE_ON[color]
	_ball.modulate = _MODULATE_ON[color]
	_animation_player.play(_ANIM_IDLE)


func _on_area_2d_body_entered(body: Node2D) -> void:
	var player := body as Player
	if _took or player == null:
		return
	_took = true
	_animation_player.play(_ANIM_PICKUP)
	_stand.modulate = _MODULATE_OFF[color]
	var weapon := color + 1
	GameState.unlock_laser(weapon)
	player.weapon.change_weapon(weapon)
