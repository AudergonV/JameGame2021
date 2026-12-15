class_name ContactDamage
extends Area2D
## Area that hurts the player on contact. A trap is made in the editor from this area and a
## collision shape, without a script of its own.
##
## With [member kills_enemies], it also kills the enemies that touch it: the bodies with a method
## [code]on_trap_hit()[/code], named by [constant TRAP_METHOD]. A [Facet] only turns back.

## Method of the bodies that the traps act on.
const TRAP_METHOD := &"on_trap_hit"

## Life points the player loses on contact.
@export var damage := 100
## Hurts the player again at each frame while it stays in the area. Its invincibility after a
## hit spaces the hits out.
@export var continuous := false
## Sends the player back to its respawn point before hurting it.
@export var respawn := false
## Kills the enemies on contact, whatever the [member damage].
@export var kills_enemies := false

## Player in the area, while [member continuous].
var _player: Player


func _ready() -> void:
	set_process(false)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(_delta: float) -> void:
	_player.take_damage(damage)


func _on_body_entered(body: Node2D) -> void:
	if kills_enemies and body.has_method(TRAP_METHOD):
		body.call(TRAP_METHOD)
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
