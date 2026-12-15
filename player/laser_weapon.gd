class_name LaserWeapon
extends RayCast2D
## The player's paint gun: a ray that hits laser targets, such as the paintable platforms.
##
## A laser target has a method [code]on_laser_hit(paint_type: PaintType, point: Vector2,
## normal: Vector2)[/code], named by [constant HIT_METHOD]. The laser calls it every physics
## frame on what its ray hits, with the [PaintType] of the laser selected and the point and
## normal of the hit. Hits on anything else go to the level's [PaintLayer], found by its group
## [constant PaintTiles.GROUP]: the paint tiles lie over terrain tiles that collide too.

## Method of the laser targets.
const HIT_METHOD := &"on_laser_hit"
## Strength of the lights of the laser, along its beam and where it hits.
const _BEAM_LIGHT := 0.7
const _IMPACT_LIGHT := 1.6

@export var laser_width := 1.5

var _is_casting := false
var _hflipped := false
var _vflipped := false
var _tween: Tween

@onready var _audio: AudioStreamPlayer2D = $Audio
@onready var _beam: Line2D = $Beam
@onready var _beam_light: Glow = $BeamLight
@onready var _impact_light: Glow = $ImpactLight
@onready var _sparks: GPUParticles2D = $Sparks
@onready var _arm: Sprite2D = $Arm
@onready var _arm_flash: HitFlash = $Arm/HitFlash
@onready var _paint_layer: Node = get_tree().get_first_node_in_group(PaintTiles.GROUP)


func _ready() -> void:
	set_physics_process(false)
	_show_laser(GameState.selected_laser)


func _physics_process(_delta: float) -> void:
	var cast_point := target_position
	force_raycast_update()
	_sparks.emitting = is_colliding()
	_impact_light.visible = is_colliding()
	if is_colliding():
		var point := get_collision_point()
		cast_point = to_local(point)
		var target := get_collider()
		if not target.has_method(HIT_METHOD):
			target = _paint_layer
		if target:
			var paint_type := PaintPalette.get_type(GameState.selected_laser)
			target.call(HIT_METHOD, paint_type, point, get_collision_normal())
		_sparks.position = cast_point
		_sparks.global_rotation = get_collision_normal().angle()
	_beam.set_point_position(1, cast_point)
	_beam_light.stretch(Vector2.ZERO, cast_point)
	_impact_light.position = cast_point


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


## Switches to the laser of [param color], if the player picked it up.
##
## The laser selected is kept in [GameState], so it stays the same in the next level.
func change_weapon(color: PaintTiles.PaintColor) -> void:
	if GameState.is_laser_unlocked(color):
		GameState.select_laser(color)
		_show_laser(color)


## Switches to the next laser the player picked up, in the order of
## [enum PaintTiles.PaintColor].
func next_weapon() -> void:
	var colors := PaintTiles.PaintColor.values()
	var current := colors.find(GameState.selected_laser)
	for step in range(1, colors.size() + 1):
		var color: PaintTiles.PaintColor = colors[(current + step) % colors.size()]
		if GameState.is_laser_unlocked(color):
			change_weapon(color)
			return


## Makes the arm flash, with the player.
func flash() -> void:
	_arm_flash.flash()


func _appear() -> void:
	_restart_tween()
	_tween.tween_property(_beam, "width", laser_width, 0.2).from(0.0)
	_beam_light.fade_to(_BEAM_LIGHT, 0.2)
	_impact_light.fade_to(_IMPACT_LIGHT, 0.2)
	_tween.tween_property(_audio, "volume_db", 1.0, 0.2).from(-40.0)
	_audio.play()


func _disappear() -> void:
	_restart_tween()
	_tween.tween_property(_beam, "width", 0.0, 0.2).from(laser_width)
	_beam_light.fade_to(0.0, 0.2)
	_impact_light.fade_to(0.0, 0.2)
	_sparks.emitting = false
	_tween.tween_property(_audio, "volume_db", -40.0, 0.2).from(1.0)
	_tween.chain().tween_callback(_audio.stop)


func _restart_tween() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()


## Gives the beam and the arm the look of the laser of [param color].
func _show_laser(color: PaintTiles.PaintColor) -> void:
	var paint_type := PaintPalette.get_type(color)
	_beam.default_color = paint_type.beam_color
	_beam_light.color = paint_type.glow_color
	_impact_light.color = paint_type.glow_color
	_sparks.modulate = paint_type.beam_color
	_arm.texture = paint_type.arm_texture
