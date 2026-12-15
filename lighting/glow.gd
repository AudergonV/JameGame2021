class_name Glow
extends PointLight2D
## Soft colored light, with a halo in the air around it.
##
## The light only brightens the sprites. The halo, drawn behind them, shows the light in the air
## of the cave, where there is nothing to light but the background.

const _HALO_MATERIAL := preload("res://lighting/halo_material.tres")
## Behind everything in the level, in front of the background.
const _HALO_Z := -1

## Brightness of the light, which the pulse lowers in turn.
@export_range(0.0, 4.0) var strength := 1.0
## How far the light goes, in pixels.
@export var radius := 48.0:
	set(value):
		radius = value
		if texture:
			texture_scale = value * 2.0 / texture.get_width()
## Brightness of the halo, as a share of the light.
@export_range(0.0, 1.0) var halo := 0.15
## Share of the brightness lost at the lowest point of the pulse.
@export_range(0.0, 1.0) var pulse := 0.0
## Seconds between two pulses.
@export var pulse_time := 3.0

var _halo: Sprite2D
var _tween: Tween
## The lights do not pulse together.
var _time := randf() * 100.0


func _ready() -> void:
	radius = radius
	_halo = Sprite2D.new()
	_halo.texture = texture
	_halo.material = _HALO_MATERIAL
	_halo.z_as_relative = false
	_halo.z_index = _HALO_Z
	add_child(_halo)
	_update()


func _process(delta: float) -> void:
	_time += delta
	_update()


## Stretches the light along the segment between [param from] and [param to], in the coordinates
## of its parent.
func stretch(from: Vector2, to: Vector2) -> void:
	position = (from + to) / 2.0
	rotation = from.angle_to_point(to)
	scale = Vector2(1.0 + from.distance_to(to) / 2.0 / radius, 1.0)


## Changes the strength to [param target] in [param duration] seconds.
func fade_to(target: float, duration: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"strength", target, duration)


func _update() -> void:
	var wave := 0.5 - 0.5 * cos(_time * TAU / pulse_time)
	energy = strength * (1.0 - pulse * wave)
	_halo.visible = energy > 0.0 and halo > 0.0
	_halo.scale = Vector2.ONE * texture_scale
	# The colors of the nodes are in sRGB: dim the light in linear colors, then come back.
	var light := color.srgb_to_linear() * (energy * halo)
	_halo.modulate = Color(light, 1.0).linear_to_srgb()
