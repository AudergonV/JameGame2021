extends Node2D
## Pedestal holding a laser. The player picks the laser up by touching it.

## Animations of the [AnimationPlayer].
const _ANIM_IDLE := &"default"
const _ANIM_PICKUP := &"Pickup"
const _MODULATE_ON: Dictionary[PaintTiles.PaintColor, Color] = {
	PaintTiles.PaintColor.BLUE: Color(1, 1, 1.4),
	PaintTiles.PaintColor.GREEN: Color(1, 1.4, 1),
	PaintTiles.PaintColor.PURPLE: Color(1.4, 1, 1.4),
	PaintTiles.PaintColor.RED: Color(1.4, 1, 1),
}
const _MODULATE_OFF: Dictionary[PaintTiles.PaintColor, Color] = {
	PaintTiles.PaintColor.BLUE: Color(1, 1, 0.8),
	PaintTiles.PaintColor.GREEN: Color(1, 0.8, 1),
	PaintTiles.PaintColor.PURPLE: Color(0.8, 1, 0.8),
	PaintTiles.PaintColor.RED: Color(0.8, 1, 1),
}

## Color of the laser on the stand. [constant PaintTiles.PaintColor.NEUTRAL] is not a laser.
@export var color := PaintTiles.PaintColor.BLUE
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
	var stands := {
		PaintTiles.PaintColor.BLUE: blue_stand,
		PaintTiles.PaintColor.GREEN: green_stand,
		PaintTiles.PaintColor.PURPLE: purple_stand,
		PaintTiles.PaintColor.RED: red_stand,
	}
	var balls := {
		PaintTiles.PaintColor.BLUE: blue_ball,
		PaintTiles.PaintColor.GREEN: green_ball,
		PaintTiles.PaintColor.PURPLE: purple_ball,
		PaintTiles.PaintColor.RED: red_ball,
	}
	_stand.texture = stands[color]
	_ball.texture = balls[color]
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
	GameState.unlock_laser(color)
	player.weapon.change_weapon(color)
