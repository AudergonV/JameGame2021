extends AudioStreamPlayer2D
## Plays its sound with a random pitch.


func _ready() -> void:
	pitch_scale = randf_range(0.7, 1.7)
