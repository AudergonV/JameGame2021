class_name GamePhysics
## Physics values shared by the player and the walkers.
##
## Speeds are in pixels per second, and accelerations in pixels per second squared. A share of
## a gap made up by [method @GlobalScope.lerpf], such as a friction, is given for 1/60 s, the
## frame length the game was tuned at: [method lerp_weight] converts it for any frame length.

## Frame rate the shares were tuned at.
const TUNED_FPS := 60.0
## Pulls the player and the walkers down, in px/s².
const GRAVITY := 600.0


## Weight for [method @GlobalScope.lerpf] that makes up [param share] of a gap in 1/60 s, over
## [param delta] seconds. It is [param share] itself at 60 frames per second.
static func lerp_weight(share: float, delta: float) -> float:
	return 1.0 - pow(1.0 - share, TUNED_FPS * delta)
