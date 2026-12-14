extends Node
## Loads the levels and the menus, pauses the game and goes back to the title screen.
##
## The main scene gives it its level container and its menu layer with [method attach].
## Without them, as when a level is started alone with F6 in the editor, a level replaces the
## current scene and there is no pause menu.

## Emitted when the level of the container changes. [param level] is null when there is no
## level anymore, back on the title screen.
signal level_changed(level: Node)

const TITLE_MENU := "TitleScreen"
const PAUSE_MENU := "Pause"
const FIRST_LEVEL := "1"

## Menu the settings screen goes back to.
var back_menu := ""

var _levels: Node
var _menus: CanvasLayer


func _process(_delta: float) -> void:
	if not Input.is_action_just_pressed(InputActions.PAUSE):
		return
	if _menus and current_menu() == null and is_playing():
		set_paused(true)


## Makes [param levels] hold the current level and [param menus] the current menu.
func attach(levels: Node, menus: CanvasLayer) -> void:
	_levels = levels
	_menus = menus


## Replaces the current level with [code]res://levels/level_<id>.tscn[/code], where
## [param id] is in snake_case: [code]"End"[/code] loads [code]level_end.tscn[/code].
func load_level(id: String) -> void:
	var path := "res://levels/level_%s.tscn" % id.to_snake_case()
	if _levels == null:
		get_tree().change_scene_to_file(path)
		return
	_clear(_levels)
	var level := (load(path) as PackedScene).instantiate()
	_levels.add_child(level)
	level_changed.emit(level)


func current_level() -> Node:
	return _levels.get_child(0) if _levels and _levels.get_child_count() > 0 else null


## Whether a level is being played: the current level has a player, unlike the end screen.
func is_playing() -> bool:
	var level := current_level()
	return level != null and level.get_node_or_null(^"Player") is Player


## Replaces the current menu with [code]res://ui/menus/<menu_name>.tscn[/code], where
## [param menu_name] is in snake_case: [code]"TitleScreen"[/code] loads
## [code]title_screen.tscn[/code].
func load_menu(menu_name: String) -> void:
	_clear(_menus)
	var path := "res://ui/menus/%s.tscn" % menu_name.to_snake_case()
	_menus.add_child((load(path) as PackedScene).instantiate())


func clear_menu() -> void:
	_clear(_menus)


func current_menu() -> Node:
	return _menus.get_child(0) if _menus and _menus.get_child_count() > 0 else null


## Leaves the menus for the first level.
func start_game() -> void:
	clear_menu()
	load_level(FIRST_LEVEL)


## Pauses the game behind the pause menu, or resumes it.
func set_paused(paused: bool) -> void:
	get_tree().paused = paused
	if paused:
		load_menu(PAUSE_MENU)
	else:
		clear_menu()


## Goes back to the title screen. The lasers picked up are lost.
func restart() -> void:
	# Leaving from the pause menu: the next game must not start paused.
	get_tree().paused = false
	GameState.reset()
	if _levels == null:
		get_tree().change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
		return
	_clear(_levels)
	level_changed.emit(null)
	load_menu(TITLE_MENU)


static func _clear(container: Node) -> void:
	if container == null:
		return
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
