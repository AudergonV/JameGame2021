extends Node
## Main scene: the music, the current level, the HUD and the menus.

@onready var _hud: CanvasLayer = $UI


func _ready() -> void:
	SceneRouter.attach($Level, $Menus)
	SceneRouter.level_changed.connect(_on_level_changed)
	_hud.hide()
	SceneRouter.load_menu(SceneRouter.TITLE_MENU)


func _exit_tree() -> void:
	SceneRouter.attach(null, null)


## The HUD only shows while a level is played: not on the menus or the end screen.
func _on_level_changed(_level: Node) -> void:
	_hud.visible = SceneRouter.is_playing()
