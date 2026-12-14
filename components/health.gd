class_name Health
extends Node
## Life points of its parent. After a hit, the parent can stay invincible for a while.
##
## The timer of the invincibility stops while the game is paused.

## Emitted when [member life] changes, after a hit or [method reset].
signal changed(life: int)
## Emitted after a hit that took [param amount] points, before [signal died].
signal damaged(amount: int)
## Emitted when [member life] reaches 0. The next hits are ignored until [method reset].
signal died

@export var max_life := 100
## Seconds during which the hits are ignored after a hit, or 0 for none.
@export var invincibility := 0.0

var life := 0

var _invincible := false
var _timer: Timer


func _ready() -> void:
	life = max_life
	if invincibility > 0.0:
		_timer = Timer.new()
		_timer.wait_time = invincibility
		_timer.one_shot = true
		_timer.timeout.connect(_on_timer_timeout)
		add_child(_timer)


func is_dead() -> bool:
	return life <= 0


func is_invincible() -> bool:
	return _invincible


## Takes [param amount] points, unless the parent is invincible or dead.
func take_damage(amount: int) -> void:
	if _invincible or is_dead():
		return
	if _timer:
		_invincible = true
		_timer.start()
	life -= amount
	changed.emit(life)
	damaged.emit(amount)
	if is_dead():
		died.emit()


## Gives back [member max_life]. The invincibility goes on until its end.
func reset() -> void:
	life = max_life
	changed.emit(life)


func _on_timer_timeout() -> void:
	_invincible = false
