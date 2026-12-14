extends Node
## Main scene: the music, the current level, the HUD and the menus.

@export var title_menu: PackedScene
@export var pause_menu: PackedScene

@onready var _hud: CanvasLayer = $UI


func _ready() -> void:
	SceneRouter.attach($Level, $Menus, title_menu, pause_menu)
	SceneRouter.level_changed.connect(_on_level_changed)
	_hud.hide()
	SceneRouter.show_title_menu()


func _exit_tree() -> void:
	SceneRouter.attach(null, null)


## The HUD only shows while a level is played: not on the menus or the end screen.
func _on_level_changed(_level: Node) -> void:
	_hud.visible = SceneRouter.is_playing()
