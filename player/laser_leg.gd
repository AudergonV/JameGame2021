class_name LaserLeg
extends Node2D
## A straight part of the player's laser, from the gun or a relay to what it meets: the aim line,
## always there, and the beam with its light while the laser is on.

## Strength of the light along the beam.
const _LIGHT := 0.7
## Opacity of the aim line.
const _AIM_ALPHA := 0.25

## Width of the beam, in pixels.
@export var width := 3.0

## Strength of the laser, from 0, off, to 1.
var power := 0.0:
	set(value):
		power = value
		_beam.width = width * power
		_light.strength = _LIGHT * power

@onready var _aim_line: Line2D = $AimLine
@onready var _beam: Line2D = $Beam
@onready var _light: Glow = $Light


## Goes from [param from] to [param to], in the coordinates of its parent. Without
## [param paint_type], as the player has no laser yet, it keeps the color of its scene.
func stretch(from: Vector2, to: Vector2, paint_type: PaintType) -> void:
	for line: Line2D in [_aim_line, _beam]:
		line.points = PackedVector2Array([from, to])
	_light.stretch(from, to)
	if paint_type:
		_aim_line.default_color = Color(paint_type.glow_color, _AIM_ALPHA)
		_beam.default_color = paint_type.beam_color
		_light.color = paint_type.glow_color
