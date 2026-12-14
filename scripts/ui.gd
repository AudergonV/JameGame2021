class_name UI
extends CanvasLayer
## In-game HUD: life bar, current laser and tutorial text box.

@export var speed_icon: Texture2D
@export var jump_icon: Texture2D
@export var gravity_icon: Texture2D
@export var sticky_icon: Texture2D

@onready var _weapon_icon: TextureRect = $Control/WeaponIcon
@onready var _weapon_label: Label = $Control/Label
@onready var _text_box: TextBox = $Control/TextBox
@onready var _life_progress: TextureProgressBar = $Control/HBoxContainer/Control/TextureProgress


## Shows the icon and the name of the laser [param weapon], from 1 to 4.
func set_weapon(weapon: int) -> void:
	match weapon:
		2:
			_weapon_icon.texture = jump_icon
			_weapon_label.text = "Jump"
		3:
			_weapon_icon.texture = gravity_icon
			_weapon_label.text = "Gravity"
		4:
			_weapon_icon.texture = sticky_icon
			_weapon_label.text = "Sticky"
		_:
			_weapon_icon.texture = speed_icon
			_weapon_label.text = "Speed"


func show_text(text: String) -> void:
	_text_box.show_text(text)


func set_life(amount: int) -> void:
	_life_progress.value = amount
