class_name UI
extends CanvasLayer
## In-game HUD: life bar, current laser and tutorial text box. It follows [GameState].

## Shown when the player picks up the laser of each color.
const _PICKUP_MESSAGES: Dictionary[PaintTiles.PaintColor, String] = {
	PaintTiles.PaintColor.BLUE:
	"You picked up the blue laser. Color the platforms in blue to run faster!",
	PaintTiles.PaintColor.GREEN:
	"You picked up the green laser. Color the platforms in green to jump higher!",
	PaintTiles.PaintColor.PURPLE:
	"You picked up the purple laser. Color the platforms in purple and jump to reverse gravity!",
	PaintTiles.PaintColor.RED:
	"You picked up the red laser. Color the ceiling in red and get sticked to it!",
}

@export var speed_icon: Texture2D
@export var jump_icon: Texture2D
@export var gravity_icon: Texture2D
@export var sticky_icon: Texture2D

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
	match color:
		PaintTiles.PaintColor.GREEN:
			_weapon_icon.texture = jump_icon
			_weapon_label.text = "Jump"
		PaintTiles.PaintColor.PURPLE:
			_weapon_icon.texture = gravity_icon
			_weapon_label.text = "Gravity"
		PaintTiles.PaintColor.RED:
			_weapon_icon.texture = sticky_icon
			_weapon_label.text = "Sticky"
		_:
			_weapon_icon.texture = speed_icon
			_weapon_label.text = "Speed"


func _on_laser_unlocked(color: PaintTiles.PaintColor) -> void:
	_text_box.show_text(_PICKUP_MESSAGES[color])


func _on_player_life_changed(life: int) -> void:
	_life_bar.value = life
