extends Sprite2D
## First paint gun, which shot paint bullets. Not used anymore: the player has a [Laser].

const BULLETS: Array[PackedScene] = [
	preload("res://scenes/BlueBullet.tscn"),
	preload("res://scenes/GreenBullet.tscn"),
	preload("res://scenes/PurpleBullet.tscn"),
	preload("res://scenes/RedBullet.tscn"),
]

var _bullet_type := 1

@onready var _timer: Timer = $Timer


func change_weapon() -> void:
	_bullet_type = _bullet_type % 4 + 1


func shoot() -> void:
	if not _timer.is_stopped():
		return
	var bullet: Bullet = BULLETS[_bullet_type - 1].instantiate()
	bullet.transform = transform
	bullet.fire(global_position, Vector2.from_angle(rotation), _bullet_type)
	get_parent().get_parent().add_child(bullet)
	_timer.start()
