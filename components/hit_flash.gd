class_name HitFlash
extends Node
## Makes its parent [CanvasItem] flash white, with the flash shader, when it is hit.
##
## It gives its parent its own copy of the flash material: each sprite flashes alone.
## [method flash] plays [member pattern].

const _SHADER := preload("res://assets/shaders/flash.gdshader")
const _STRENGTH := &"hit_strength"

## Durations of a flash, in seconds: white, then normal, then white again...
@export var pattern: PackedFloat32Array = [0.1]

var _material: ShaderMaterial
## Number of the last flash started: an older flash stops changing the material.
var _flash_count := 0


func _ready() -> void:
	var item := get_parent() as CanvasItem
	var material := item.material as ShaderMaterial
	if material:
		_material = material.duplicate()
	else:
		_material = ShaderMaterial.new()
		_material.shader = _SHADER
	item.material = _material


## Plays [member pattern], and returns once it is over. A new flash takes over from the one
## playing, which still lasts its whole pattern. The timers keep running while the game is
## paused. The flash stops if the node leaves the tree.
func flash() -> void:
	_flash_count += 1
	var count := _flash_count
	var white := true
	for duration in pattern:
		# Its level was taken out of the tree, and is freed at the end of the frame.
		if not is_inside_tree():
			return
		if count == _flash_count:
			_material.set_shader_parameter(_STRENGTH, 1.0 if white else 0.0)
		await get_tree().create_timer(duration).timeout
		white = not white
	if count == _flash_count:
		_material.set_shader_parameter(_STRENGTH, 0.0)
