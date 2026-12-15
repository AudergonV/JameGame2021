class_name PaintLayer
extends TileMapLayer
## Paintable platforms of a level, in the group [constant PaintTiles.GROUP]: the player's laser
## repaints their tiles.
##
## The laser also sends this layer its hits on bodies that are not laser targets: the paint tiles
## lie over terrain tiles that collide too, and the ray reports one or the other.

## Emitted once a frame when tiles changed, whoever changed them: the signal [signal changed] of
## [TileMapLayer] says nothing of the cells.
signal cells_changed

@export var particles_scene: PackedScene = preload("res://effects/paint_particles.tscn")
@export var splat_sound_scene: PackedScene = preload("res://effects/splat_sound.tscn")


## Laser target: paints the tile hit at [param point], on a surface facing [param normal].
func on_laser_hit(paint_type: PaintType, point: Vector2, normal: Vector2) -> void:
	if PaintTiles.paint_hit(self, point, normal, paint_type.color):
		_spawn_paint_effects(paint_type, point, normal)


func _update_cells(_coords: Array[Vector2i], _forced_cleanup: bool) -> void:
	cells_changed.emit()


func _spawn_paint_effects(paint_type: PaintType, point: Vector2, normal: Vector2) -> void:
	var particles := OneShotEffect.spawn(particles_scene, point) as GPUParticles2D
	particles.process_material = paint_type.particles_material
	if normal.y > 0:
		particles.rotation = PI
	OneShotEffect.spawn(splat_sound_scene, point)
