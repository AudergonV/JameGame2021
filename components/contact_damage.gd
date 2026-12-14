class_name ContactDamage
extends Area2D
## Area that hurts the player on contact. A trap is made in the editor from this area and a
## collision shape, without a script of its own.

## Life points the player loses on contact.
@export var damage := 100
## Hurts the player again at each frame while it stays in the area. Its invincibility after a
## hit spaces the hits out.
@export var continuous := false
## Sends the player back to its respawn point before hurting it.
@export var respawn := false

## Player in the area, while [member continuous].
var _player: Player


func _ready() -> void:
	set_process(false)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(_delta: float) -> void:
	_player.take_damage(damage)


func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if not player:
		return
	if respawn:
		player.position = player.respawn_point
	player.take_damage(damage)
	if continuous:
		_player = player
		set_process(true)


func _on_body_exited(body: Node2D) -> void:
	if body == _player:
		_player = null
		set_process(false)
