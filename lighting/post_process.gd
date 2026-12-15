class_name PostProcess
extends CanvasLayer
## Last touch on the picture of a level, see post_process.gdshader. Its layer is above the level
## and under the HUD.
##
## The scene hides it: in the editor, it would cover the level.


func _ready() -> void:
	show()
