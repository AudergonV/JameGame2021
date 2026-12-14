extends Node
## Main scene: the music, the current level, the HUD and the menus.


func _ready() -> void:
	SceneRouter.attach($Level, $Menus)
	SceneRouter.load_menu(SceneRouter.TITLE_MENU)


func _exit_tree() -> void:
	SceneRouter.attach(null, null)
