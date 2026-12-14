class_name Bullet
extends CharacterBody2D
## Paint bullet of the first paint gun (see weapon.gd). Not used anymore.

@export var bullet_type := 0
@export var paint_material: Material
@export var particles_scene: PackedScene
@export var bullet_speed := 50

var _launched := false
var _direction := Vector2.ZERO


func _ready() -> void:
	motion_mode = MOTION_MODE_FLOATING


func fire(pos: Vector2, direction: Vector2, type: int) -> void:
	position = pos
	_direction = direction
	bullet_type = type
	_launched = true


func _physics_process(_delta: float) -> void:
	if _launched:
		velocity = _direction * bullet_speed
		move_and_slide()
	if get_slide_collision_count() == 0:
		return
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var layer := collision.get_collider() as TileMapLayer
		if layer == null or not layer.is_in_group("paint_platforms"):
			continue
		if PaintTiles.paint_hit(
			layer, collision.get_position(), collision.get_normal(), bullet_type
		):
			var particles: GPUParticles2D = particles_scene.instantiate()
			particles.process_material = paint_material
			if _direction.y < 0:
				particles.rotation = PI
			get_parent().add_child(particles)
			particles.global_position = global_position
	queue_free()
