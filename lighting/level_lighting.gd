class_name LevelLighting
extends Node2D
## Lights of a level: a dark cave, lit by its paint, its crystals and its mushrooms.
##
## The objects of the level bring their own lights. This node makes the cave dark, makes the rock
## cast shadows, lights the tiles that glow and lets dust float in front of the camera. It leaves
## the level as it is in the editor.

const _GLOW_SCENE := preload("res://lighting/glow.tscn")
## Custom data of the tiles that glow, in the tile set: the color of their light.
const GLOW_DATA := &"glow"
## Parameter of the tile shader that makes up for the ambient light.
const _EXPOSURE := &"exposure"

## Light of the cave where nothing else lights it.
@export var ambient := Color(0.55, 0.53, 0.7)
## Layers of the rock, which casts shadows.
@export var solid_layers: Array[TileMapLayer] = []
## Layers with tiles that glow.
@export var decor_layers: Array[TileMapLayer] = []
## Paintable layer.
@export var paint_layer: PaintLayer
@export var dust: GPUParticles2D


func _ready() -> void:
	var modulate_node := CanvasModulate.new()
	modulate_node.color = ambient
	add_child(modulate_node)
	var shadows := TerrainShadows.new()
	add_child(shadows)
	shadows.build(solid_layers)
	var paint_glow := PaintGlow.new()
	add_child(paint_glow)
	paint_glow.follow(paint_layer)
	for layer in decor_layers:
		_light_decor(layer)
	_set_exposure()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera:
		dust.global_position = camera.get_screen_center_position()


## Adds a light to each tile of [param layer] that glows.
func _light_decor(layer: TileMapLayer) -> void:
	for cell in layer.get_used_cells():
		var glow_color: Color = layer.get_cell_tile_data(cell).get_custom_data(GLOW_DATA)
		# The other tiles have the default value: opaque black.
		if glow_color.v == 0.0:
			continue
		var glow: Glow = _GLOW_SCENE.instantiate()
		glow.color = Color(glow_color, 1.0)
		glow.strength = glow_color.a
		glow.position = layer.map_to_local(cell)
		add_child(glow)


## The paint and the crystals make their own light: their shader gives back what the ambient
## light takes from them.
func _set_exposure() -> void:
	var linear := ambient.srgb_to_linear()
	var exposure := Vector3(1.0 / linear.r, 1.0 / linear.g, 1.0 / linear.b)
	var materials := {}
	for layer: TileMapLayer in solid_layers + decor_layers + [paint_layer]:
		materials[layer.material] = true
	for tile_material: ShaderMaterial in materials:
		tile_material.set_shader_parameter(_EXPOSURE, exposure)
