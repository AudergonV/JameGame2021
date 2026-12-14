class_name PaintLayer
extends TileMapLayer
## Paintable platforms of a level, in the group [constant PaintTiles.GROUP]: the player's laser
## repaints their tiles.
##
## The laser also sends this layer its hits on bodies that are not laser targets: the paint tiles
## lie over terrain tiles that collide too, and the ray reports one or the other.

@export var particles_scene: PackedScene = preload("res://effects/paint_particles.tscn")
@export var splat_sound_scene: PackedScene = preload("res://effects/splat_sound.tscn")


## Laser target: paints the tile hit at [param point], on a surface facing [param normal].
func on_laser_hit(paint_type: PaintType, point: Vector2, normal: Vector2) -> void:
	if PaintTiles.paint_hit(self, point, normal, paint_type.color):
		_spawn_paint_effects(paint_type, point, normal)


func _spawn_paint_effects(paint_type: PaintType, point: Vector2, normal: Vector2) -> void:
	var particles: GPUParticles2D = particles_scene.instantiate()
	particles.process_material = paint_type.particles_material
	if normal.y > 0:
		particles.rotation = PI
	get_tree().root.add_child(particles)
	particles.global_position = point
	var splat_sound: Node2D = splat_sound_scene.instantiate()
	get_tree().root.add_child(splat_sound)
	splat_sound.global_position = point
