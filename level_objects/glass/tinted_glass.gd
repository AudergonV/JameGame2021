class_name TintedGlass
extends StaticBody2D
## Pane of tinted glass: the player's laser goes through it and takes its [member color], even one
## whose laser the player does not have. The player and the slimes do not go through.
##
## Its position is its middle, and it is horizontal until it is turned.

const _THICKNESS := 8.0

## Color that the laser takes. [constant PaintTiles.PaintColor.NEUTRAL] is not a laser.
@export var color := PaintTiles.PaintColor.RED
## Length, in pixels.
@export var length := 48.0

var _paint_type: PaintType

@onready var _glass: TextureRect = $Glass
@onready var _light: Glow = $Light


func _ready() -> void:
	_paint_type = PaintPalette.get_type(color)
	var end := Vector2(length / 2.0, 0.0)
	# The shape is shared by every pane of the scene: give this one its own copy.
	var collision_shape: CollisionShape2D = $CollisionShape2D
	var rectangle := collision_shape.shape.duplicate() as RectangleShape2D
	rectangle.size = Vector2(length, _THICKNESS)
	collision_shape.shape = rectangle
	_glass.position.x = -end.x
	_glass.size.x = length
	_glass.modulate = _paint_type.glow_color
	($Start as Node2D).position = -end
	($End as Node2D).position = end
	_light.color = _paint_type.glow_color
	_light.stretch(-end, end)


## Relay of the laser, see [LaserRay].
func relay_laser(ray: LaserRay, _normal: Vector2) -> void:
	ray.paint_type = _paint_type
