class_name Mirror
extends StaticBody2D
## Mirror: the player's laser bounces on it, on both sides, and can go as far as from the gun
## again.
##
## Its position is its middle, and it is horizontal until it is turned. It is only on
## [constant CollisionLayers.LASER_TARGET]: the player and the slimes walk through it.

## Length, in pixels.
@export var length := 48.0

@onready var _glass: TextureRect = $Glass
@onready var _light: Glow = $Light


func _ready() -> void:
	var end := Vector2(length / 2.0, 0.0)
	# The shape is shared by every mirror of the scene: give this one its own copy.
	var collision_shape: CollisionShape2D = $CollisionShape2D
	var segment := collision_shape.shape.duplicate() as SegmentShape2D
	segment.a = -end
	segment.b = end
	collision_shape.shape = segment
	_glass.position.x = -end.x
	_glass.size.x = length
	($Start as Node2D).position = -end
	($End as Node2D).position = end
	_light.stretch(-end, end)


## Relay of the laser, see [LaserRay].
func relay_laser(ray: LaserRay, normal: Vector2) -> void:
	ray.reflect(normal)
