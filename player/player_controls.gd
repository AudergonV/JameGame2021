class_name PlayerControls
extends Node
## Reads the controls, the only place that does, and drives the player and its laser.
##
## The player calls [method drive] at each physics frame, before it moves.

@export var pointer: Texture2D


func _ready() -> void:
	Input.set_custom_mouse_cursor(pointer, Input.CURSOR_ARROW, Vector2(16, 16))


func drive(player: Player) -> void:
	var weapon := player.weapon
	weapon.rotation = weapon.global_position.angle_to_point(player.get_global_mouse_position())
	weapon.toggle_casting(Input.is_action_pressed(InputActions.FIRE))
	if Input.is_action_just_pressed(InputActions.SECONDARY):
		weapon.next_weapon()
	var direction := 0
	if Input.is_action_pressed(InputActions.LEFT):
		direction = -1
	if Input.is_action_pressed(InputActions.RIGHT):
		direction = 1
	player.run(direction)
	var jump_key := InputActions.JUMP if player.gravity > 0 else InputActions.DOWN
	if not Input.is_action_pressed(jump_key):
		player.shorten_jump()
	# The jump key jumps and the down key leaves the ceiling, the other way round while the
	# gravity is reversed. A jump can reverse the gravity before the second test.
	if Input.is_action_just_pressed(InputActions.DOWN):
		if player.gravity > 0:
			player.sticky = false
		else:
			player.jump(true)
	if Input.is_action_pressed(InputActions.JUMP):
		if player.gravity > 0:
			player.jump(true)
		else:
			player.sticky = false
