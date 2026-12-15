class_name LaserRay
extends RefCounted
## The player's laser on its way, in global coordinates. The relays it meets change it: a [Mirror]
## turns it, a [TintedGlass] gives it another color and a [Facet] sends it along one of its quills.
##
## A relay has a method [code]relay_laser(ray: LaserRay, normal: Vector2)[/code], named by
## [constant LaserWeapon.RELAY_METHOD], which the [LaserWeapon] calls once the ray is there.

var origin: Vector2
var direction: Vector2
var paint_type: PaintType
## How far it can still go, in pixels.
var reach: float
## Whether the laser is on. The aim line goes the same way, but nothing happens to what it meets.
var firing := false

var _range: float


## A ray from [param from], which goes toward [param way] and as far as its length.
func _init(from: Vector2, way: Vector2, paint: PaintType) -> void:
	origin = from
	direction = way.normalized()
	paint_type = paint
	_range = way.length()
	reach = _range


## Where it stops if it meets nothing.
func get_end() -> Vector2:
	return origin + direction * reach


## Goes on to [param point], on its way.
func advance(point: Vector2) -> void:
	reach -= origin.distance_to(point)
	origin = point


## Bounces on a surface facing [param normal], and can go as far as from the gun again.
func reflect(normal: Vector2) -> void:
	direction = direction.bounce(normal)
	reach = _range


## Starts again from [param point] toward [param way], and can go as far as from the gun again.
func leave(point: Vector2, way: Vector2) -> void:
	origin = point
	direction = way.normalized()
	reach = _range
