class_name FloorSwitch
extends Switch
## Pressure switch: on while the player or a slime stands on it, and for [member Switch.time]
## seconds after the last one left. With [member hold], someone who only walks over it does not
## turn it on.

## Gauge of the time the switch was held, above it.
const _GAUGE := Rect2(-8.0, -10.0, 16.0, 2.0)
const _GAUGE_COLOR := Color(1.0, 0.76, 0.23)
const _GAUGE_BACK := Color(0.16, 0.1, 0.25)

## Seconds it must be held before it turns on.
@export_range(0.0, 10.0, 0.05, "or_greater", "suffix:s") var hold := 0.0

## Number of bodies on the switch.
var _pressing := 0
## Seconds since the first of them came.
var _held := 0.0


func _ready() -> void:
	super()
	set_physics_process(false)


## Only runs while the switch is held, until it turns on.
func _physics_process(delta: float) -> void:
	_held += delta
	if _held >= hold:
		_press()
	queue_redraw()


func _draw() -> void:
	if not is_physics_processing():
		return
	draw_rect(_GAUGE.grow(1.0), _GAUGE_BACK)
	var share := clampf(_held / hold, 0.0, 1.0)
	draw_rect(Rect2(_GAUGE.position, _GAUGE.size * Vector2(share, 1.0)), _GAUGE_COLOR)


func _on_area_2d_body_entered(body: Node2D) -> void:
	if not _can_press(body):
		return
	_pressing += 1
	if _status or hold <= 0.0:
		_press()
	elif _pressing == 1:
		_held = 0.0
		set_physics_process(true)


func _on_area_2d_body_exited(body: Node2D) -> void:
	if not _can_press(body):
		return
	_pressing -= 1
	if _pressing > 0:
		return
	set_physics_process(false)
	queue_redraw()
	# A slime stuck on the switch leaves it when the level goes away, with the timer.
	if _status and _timer.is_inside_tree():
		_timer.start(time)


func _press() -> void:
	set_physics_process(false)
	_turn_on()
	_timer.stop()


func _can_press(body: Node2D) -> bool:
	return body is Player or body is Slime
