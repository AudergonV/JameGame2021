class_name LaserWeapon
extends RayCast2D
## The player's paint gun: a ray that paints the platform it hits.
##
## It also activates the wall buttons and hurts the slimes.

@export var particles_scene: PackedScene
@export var splat_sound_scene: PackedScene
@export var blue_material: Material
@export var green_material: Material
@export var purple_material: Material
@export var red_material: Material
@export var laser_width := 1.5

var _is_casting := false
var _hflipped := false
var _vflipped := false
var _tween: Tween

@onready var _audio: AudioStreamPlayer2D = $Audio
@onready var _lasers: Array[Line2D] = [$BlueLaser, $GreenLaser, $PurpleLaser, $RedLaser]
@onready var _arms: Array[Sprite2D] = [$BlueArm, $GreenArm, $PurpleArm, $RedArm]
@onready var _materials: Array[Material] = [
	blue_material,
	green_material,
	purple_material,
	red_material,
]
@onready var _platforms: TileMapLayer = get_tree().get_first_node_in_group(PaintTiles.GROUP)


func _ready() -> void:
	set_physics_process(false)
	_show_laser(GameState.selected_laser)


func _physics_process(_delta: float) -> void:
	var cast_point := target_position
	force_raycast_update()
	if is_colliding():
		var point := get_collision_point()
		cast_point = to_local(point)
		var collider := get_collider()
		if collider is WallButton:
			(collider as WallButton).activate()
		elif collider is Slime:
			(collider as Slime).lose_life(10)
		elif PaintTiles.paint_hit(
			_platforms, point, get_collision_normal(), GameState.selected_laser
		):
			_spawn_paint_effects(point, get_collision_normal())
	for laser in _lasers:
		laser.set_point_position(1, cast_point)


func flip(left: bool, upside_down: bool) -> void:
	if left != _hflipped:
		_hflipped = left
		z_index = -z_index
	if upside_down != _vflipped:
		_vflipped = upside_down
		position.y = -position.y


func toggle_casting(casting: bool) -> void:
	if not GameState.has_any_laser():
		return
	if casting != _is_casting:
		_is_casting = casting
		if casting:
			_appear()
		else:
			_disappear()
	set_physics_process(_is_casting)


## Switches to the laser [param id] (1 to 4), or to the next unlocked one if [param id] < 1.
##
## The laser selected is kept in [GameState], so it stays the same in the next level.
func change_weapon(id := -1) -> void:
	if not GameState.has_any_laser():
		return
	var laser := GameState.selected_laser
	if id < 1:
		while true:
			laser = laser % 4 + 1
			if GameState.is_laser_unlocked(laser):
				break
	elif GameState.is_laser_unlocked(id):
		laser = id
	GameState.select_laser(laser)
	_show_laser(laser)


func flash() -> void:
	_set_hit_strength(1.0)
	await get_tree().create_timer(0.1).timeout
	_set_hit_strength(0.0)
	await get_tree().create_timer(0.1).timeout
	_set_hit_strength(1.0)
	await get_tree().create_timer(0.2).timeout
	_set_hit_strength(0.0)


func _appear() -> void:
	_restart_tween()
	for laser in _lasers:
		_tween.tween_property(laser, "width", laser_width, 0.2).from(0.0)
	_tween.tween_property(_audio, "volume_db", 1.0, 0.2).from(-40.0)
	_audio.play()


func _disappear() -> void:
	_restart_tween()
	for laser in _lasers:
		_tween.tween_property(laser, "width", 0.0, 0.2).from(laser_width)
	_tween.tween_property(_audio, "volume_db", -40.0, 0.2).from(1.0)
	_tween.chain().tween_callback(_audio.stop)


func _restart_tween() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()


func _spawn_paint_effects(point: Vector2, normal: Vector2) -> void:
	var particles: GPUParticles2D = particles_scene.instantiate()
	particles.process_material = _materials[GameState.selected_laser - 1]
	if normal.y > 0:
		particles.rotation = PI
	get_tree().root.add_child(particles)
	particles.global_position = point
	var splat_sound: Node2D = splat_sound_scene.instantiate()
	get_tree().root.add_child(splat_sound)
	splat_sound.global_position = point


## Shows the beam and the arm of the laser [param laser], from 1 to 4.
func _show_laser(laser: int) -> void:
	for i in _lasers.size():
		_lasers[i].visible = i == laser - 1
		_arms[i].visible = i == laser - 1


func _set_hit_strength(value: float) -> void:
	for arm in _arms:
		(arm.material as ShaderMaterial).set_shader_parameter("hit_strength", value)
