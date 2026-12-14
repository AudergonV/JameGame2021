class_name Level
extends Node2D
## Root of a level. Every level scene inherits [code]level_base.tscn[/code], which holds what the
## levels share: the environment, the background, the out-of-zone area, the player with its
## camera, the tile layers and the [code]Spawn[/code] marker.
##
## A level draws its tiles in the layers of the base: [code]Platforms[/code] (paintable),
## [code]Landscape[/code] (terrain) and [code]BackLandscape[/code] (scenery). It moves
## [code]Spawn[/code], sets the camera with the exports below and adds its objects.

@export_group("Camera")
## Position of the camera from the player.
@export var camera_offset := Vector2(72, -34)
@export var camera_limit_top := -200
@export var camera_limit_bottom := 150
## Distance the player can go left of the camera before the camera follows, as a share of half
## the screen width.
@export_range(0.0, 1.0) var camera_drag_left_margin := 0.4


## Places the player and sets its camera before they enter the tree: the camera starts from
## there.
func _enter_tree() -> void:
	var player: Player = $Player
	var spawn: Marker2D = $Spawn
	player.position = spawn.position
	player.respawn_point = spawn.position
	var camera: Camera2D = $Player/Camera2D
	camera.position = camera_offset
	camera.limit_top = camera_limit_top
	camera.limit_bottom = camera_limit_bottom
	camera.drag_left_margin = camera_drag_left_margin
