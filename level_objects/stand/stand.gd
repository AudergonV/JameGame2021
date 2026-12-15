extends Node2D
## Pedestal holding a laser. The player picks the laser up by touching it.

## Animations of the [AnimationPlayer].
const _ANIM_IDLE := &"default"
const _ANIM_PICKUP := &"Pickup"
## Seconds the light of the laser takes to go out, once the laser is picked up.
const _FADE_TIME := 0.4

## Color of the laser on the stand, whose look comes from its [PaintType].
## [constant PaintTiles.PaintColor.NEUTRAL] is not a laser.
@export var color := PaintTiles.PaintColor.BLUE

var _took := false
var _paint_type: PaintType

@onready var _stand: Sprite2D = $Stand
@onready var _ball: Sprite2D = $Ball
@onready var _light: Glow = $Ball/Light
@onready var _animation_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	_paint_type = PaintPalette.get_type(color)
	_stand.texture = _paint_type.stand_texture
	_ball.texture = _paint_type.ball_texture
	_stand.modulate = _paint_type.stand_tint
	_ball.modulate = _paint_type.stand_tint
	_light.color = _paint_type.glow_color
	_animation_player.play(_ANIM_IDLE)


func _on_area_2d_body_entered(body: Node2D) -> void:
	var player := body as Player
	if _took or player == null:
		return
	_took = true
	_animation_player.play(_ANIM_PICKUP)
	_stand.modulate = _paint_type.stand_tint_taken
	_light.fade_to(0.0, _FADE_TIME)
	GameState.unlock_laser(color)
	player.weapon.change_weapon(color)
