class_name PlayerAnimator
extends AnimatedSprite2D
## The player's sprite: picks its animation from how the player moves, turns the laser with it
## and makes both flash when the player is hit.

## Sprite animations, facing right then left.
const _ANIM_IDLE := &"Idle"
const _ANIM_IDLE_LEFT := &"IdleLeft"
const _ANIM_RUNNING := &"Running"
const _ANIM_RUNNING_LEFT := &"RunningLeft"
const _ANIM_FALLING := &"Falling"
const _ANIM_FALLING_LEFT := &"FallingLeft"
const _ANIM_JUMPING := &"Jumping"
const _ANIM_JUMPING_LEFT := &"JumpingLeft"

## Tint of the player vanishing in a teleporter. Channels above 1 make it glow.
const _VANISH_COLOR := Color(1.1, 1.3, 1.7)
## Scale of the sprite once it vanished: a thin vertical line.
const _VANISH_SCALE := Vector2(0.0, 1.8)
## How far the sprite rises while it vanishes, in pixels, against the gravity.
const _VANISH_RISE := 8.0

@export var weapon: LaserWeapon

@onready var _hit_flash: HitFlash = $HitFlash


## Follows the moves of [param player], at each physics frame before it moves.
func animate(player: Player) -> void:
	var upside_down := player.gravity < 0
	weapon.flip(player.facing_left, upside_down)
	flip_h = player.facing_left
	flip_v = upside_down
	var velocity := player.velocity
	speed_scale = absf(velocity.x) / 150.0 if player.is_running() else 1.0
	if player.is_on_floor():
		if player.is_running():
			play(_ANIM_RUNNING if velocity.x > 0 else _ANIM_RUNNING_LEFT)
		else:
			stand(velocity)
	elif velocity.y * player.gravity > 0:
		play(_ANIM_FALLING if velocity.x > 0 else _ANIM_FALLING_LEFT)
	else:
		play(_ANIM_JUMPING if velocity.x > 0 else _ANIM_JUMPING_LEFT)


## Shows the player standing, facing the way it moved at [param velocity].
func stand(velocity: Vector2) -> void:
	play(_ANIM_IDLE if velocity.x >= 0 else _ANIM_IDLE_LEFT)


## Makes the player vanish in [param duration] seconds: it glows, its laser fades, then it
## narrows into a line of light that rises toward [param up].
func vanish(duration: float, up: Vector2) -> void:
	speed_scale = 1.0
	var half := duration / 2.0
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "modulate", _VANISH_COLOR, half)
	tween.tween_property(weapon, "modulate:a", 0.0, half)
	var narrow := tween.chain().tween_property(self, "scale", _VANISH_SCALE, half)
	narrow.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "position", position + up * _VANISH_RISE, half)


## Makes the player and its laser flash, and returns once the flash is over.
func flash() -> void:
	weapon.flash()
	await _hit_flash.flash()
