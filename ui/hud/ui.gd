class_name UI
extends CanvasLayer
## In-game HUD: life bar, current laser and tutorial text box. It follows [GameState].

@onready var _weapon_icon: TextureRect = $Control/%WeaponIcon
@onready var _weapon_label: Label = $Control/%WeaponLabel
@onready var _text_box: TextBox = $Control/%TextBox
@onready var _life_bar: TextureProgressBar = $Control/%LifeBar


func _ready() -> void:
	_show_laser(GameState.selected_laser)
	_life_bar.value = GameState.player_life
	GameState.laser_unlocked.connect(_on_laser_unlocked)
	GameState.selected_laser_changed.connect(_show_laser)
	GameState.player_life_changed.connect(_on_player_life_changed)


## Shows the icon and the name of the laser of [param color], or nothing while the player has
## no laser.
func _show_laser(color: PaintTiles.PaintColor) -> void:
	if not GameState.has_any_laser():
		_weapon_icon.texture = null
		_weapon_label.text = ""
		return
	var paint_type := PaintPalette.get_type(color)
	_weapon_icon.texture = paint_type.icon
	_weapon_label.text = paint_type.display_name


func _on_laser_unlocked(color: PaintTiles.PaintColor) -> void:
	_text_box.show_text(PaintPalette.get_type(color).pickup_message)


func _on_player_life_changed(life: int) -> void:
	_life_bar.value = life
