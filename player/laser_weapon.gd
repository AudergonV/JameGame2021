class_name LaserWeapon
extends RayCast2D
## The player's paint gun: a ray that hits laser targets, such as the paintable platforms.
##
## A laser target has a method [code]on_laser_hit(paint_type: PaintType, point: Vector2,
## normal: Vector2)[/code], named by [constant HIT_METHOD]. While the laser is on, it calls it
## every physics frame on what its ray hits, with the [PaintType] of the laser and the point and
## normal of the hit. Hits on anything else go to the level's [PaintLayer], found by its group
## [constant PaintTiles.GROUP]: the paint tiles lie over terrain tiles that collide too.
##
## A relay, such as a [Mirror], a [TintedGlass] or a [Facet], sends the ray on its way again, in
## another direction or with the paint type of another color: see [LaserRay]. Each part of the way
## is a [LaserLeg]. The aim line follows the same way, so the player sees where the laser would go.
##
## This node only gives the ray its length and its collision mask: the weapon casts the ray of
## each leg itself.

## Method of the laser targets.
const HIT_METHOD := &"on_laser_hit"
## Method of the relays, see [LaserRay].
const RELAY_METHOD := &"relay_laser"
## Relays that the laser goes through at most: two mirrors can face each other.
const MAX_RELAYS := 4
## Strength of the light where the laser hits.
const _IMPACT_LIGHT := 1.6

@export var leg_scene: PackedScene

var _is_casting := false
var _hflipped := false
var _vflipped := false
var _tween: Tween
## The legs of the laser, from the gun. The weapon makes them when it needs them.
var _legs: Array[LaserLeg] = []
## Strength of the laser, from 0, off, to 1.
var _power := 0.0:
	set(value):
		_power = value
		for leg in _legs:
			leg.power = _power

@onready var _audio: AudioStreamPlayer2D = $Audio
@onready var _impact_light: Glow = $ImpactLight
@onready var _sparks: GPUParticles2D = $Sparks
@onready var _arm: Sprite2D = $Arm
@onready var _arm_flash: HitFlash = $Arm/HitFlash
@onready var _paint_layer: Node = get_tree().get_first_node_in_group(PaintTiles.GROUP)


func _ready() -> void:
	_show_laser(GameState.selected_laser)


func _physics_process(_delta: float) -> void:
	var ray := LaserRay.new(
		global_position,
		to_global(target_position) - global_position,
		PaintPalette.get_type(GameState.selected_laser)
	)
	ray.firing = _is_casting
	var hit := _trace(ray)
	if not _is_casting:
		return
	_sparks.emitting = not hit.is_empty()
	_impact_light.visible = not hit.is_empty()
	if hit.is_empty():
		return
	var target: Object = hit.collider
	if not target.has_method(RELAY_METHOD):
		if not target.has_method(HIT_METHOD):
			target = _paint_layer
		if target:
			target.call(HIT_METHOD, ray.paint_type, hit.position, hit.normal)
	_sparks.position = to_local(hit.position)
	_sparks.global_rotation = hit.normal.angle()
	_sparks.modulate = ray.paint_type.beam_color
	_impact_light.position = _sparks.position
	_impact_light.color = ray.paint_type.glow_color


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
	if casting == _is_casting:
		return
	_is_casting = casting
	if casting:
		_appear()
	else:
		_disappear()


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


## Casts [param ray] from relay to relay, and draws its legs. Returns its last hit, as
## [method PhysicsDirectSpaceState2D.intersect_ray] does: empty if it goes off without any.
func _trace(ray: LaserRay) -> Dictionary:
	var space := get_world_2d().direct_space_state
	var armed := GameState.has_any_laser()
	# Like the RayCast2D: not the body that holds the weapon. Then, not the relay just left either.
	var ignored: Array[RID] = []
	if get_parent() is CollisionObject2D:
		ignored.append((get_parent() as CollisionObject2D).get_rid())
	var own := ignored.size()
	var hit := {}
	var count := 0
	while count <= MAX_RELAYS:
		var query := PhysicsRayQueryParameters2D.create(
			ray.origin, ray.get_end(), collision_mask, ignored
		)
		hit = space.intersect_ray(query)
		var leg := _get_leg(count)
		var start := ray.origin
		var paint := ray.paint_type if armed else null
		count += 1
		ray.advance(ray.get_end() if hit.is_empty() else hit.position)
		var relayed: bool = (
			not hit.is_empty() and hit.collider.has_method(RELAY_METHOD) and count <= MAX_RELAYS
		)
		if relayed:
			ignored.resize(own)
			ignored.append(hit.rid)
			hit.collider.call(RELAY_METHOD, ray, hit.normal)
		# A relay may take the ray a little further, into itself.
		leg.stretch(to_local(start), to_local(ray.origin), paint)
		if not relayed:
			break
	for i in _legs.size():
		_legs[i].visible = i < count
	return hit


## The leg number [param index] of the laser, made if it is the first time.
func _get_leg(index: int) -> LaserLeg:
	if index == _legs.size():
		var leg: LaserLeg = leg_scene.instantiate()
		add_child(leg)
		# Behind the sparks and the arm.
		move_child(leg, index)
		leg.power = _power
		_legs.append(leg)
	return _legs[index]


func _appear() -> void:
	_restart_tween()
	_tween.tween_property(self, ^"_power", 1.0, 0.2).from(0.0)
	_impact_light.fade_to(_IMPACT_LIGHT, 0.2)
	_tween.tween_property(_audio, "volume_db", 1.0, 0.2).from(-40.0)
	_audio.play()


func _disappear() -> void:
	_restart_tween()
	_tween.tween_property(self, ^"_power", 0.0, 0.2).from(1.0)
	_impact_light.fade_to(0.0, 0.2)
	_sparks.emitting = false
	_tween.tween_property(_audio, "volume_db", -40.0, 0.2).from(1.0)
	_tween.chain().tween_callback(_audio.stop)


func _restart_tween() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()


## Gives the arm the look of the laser of [param color]. The beam follows at the next frame.
func _show_laser(color: PaintTiles.PaintColor) -> void:
	_arm.texture = PaintPalette.get_type(color).arm_texture
