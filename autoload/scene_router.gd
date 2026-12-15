extends Node
## Loads the levels and the menus, pauses the game and goes back to the title screen.
##
## The levels and their order come from [member level_sequence]. The main scene gives this
## router its level container, its menu layer and its title and pause menus with
## [method attach]. Without them, as when a scene is started alone with F6 in the editor, a
## level replaces the current scene and there is no pause menu.

## Emitted when the level of the container changes. [param level] is null when there is no
## level anymore, back on the title screen.
signal level_changed(level: Node)

const LEVEL_SEQUENCE_PATH := LevelSequence.PATH

## The levels of the game. tools/play_rooms.tscn puts other ones here.
var level_sequence: LevelSequence

var _levels: Node
var _menus: CanvasLayer
var _title_menu: PackedScene
var _pause_menu: PackedScene
## The menus opened one from the other, the current one last.
var _menu_history: Array[PackedScene] = []


func _ready() -> void:
	level_sequence = load(LEVEL_SEQUENCE_PATH)
	for problem in level_sequence.get_problems():
		push_error("%s: %s" % [LEVEL_SEQUENCE_PATH, problem])


func _process(_delta: float) -> void:
	if current_menu() or not is_playing():
		return
	if _menus and Input.is_action_just_pressed(InputActions.PAUSE):
		set_paused(true)
	elif Input.is_action_just_pressed(InputActions.RESTART):
		restart_level()


## Makes [param levels] hold the current level and [param menus] the current menu. The
## [param title_menu] shows at the start and on the way back from a game, the
## [param pause_menu] when the player pauses.
func attach(
	levels: Node,
	menus: CanvasLayer,
	title_menu: PackedScene = null,
	pause_menu: PackedScene = null,
) -> void:
	_levels = levels
	_menus = menus
	_title_menu = title_menu
	_pause_menu = pause_menu
	_menu_history.clear()


## Replaces the current level with the level [param id] of the sequence.
func load_level(id: StringName) -> void:
	var level := level_sequence.instantiate(id)
	if level == null:
		push_error("Cannot load the level %s, see %s" % [id, level_sequence.resource_path])
		return
	level.set_meta(LevelSequence.LEVEL_ID_META, id)
	GameState.give_lasers(level_sequence.get_lasers(id))
	if _levels == null:
		get_tree().change_scene_to_node(level)
		return
	_clear(_levels)
	_levels.add_child(level)
	level_changed.emit(level)


## Replaces the current level with the next one of the sequence. After the last level, goes
## back to the title screen.
func next_level() -> void:
	var id := current_level_id()
	if id.is_empty():
		push_error("The current level is not in %s" % level_sequence.resource_path)
		return
	var next := level_sequence.next_id(id)
	if next.is_empty():
		restart()
	else:
		load_level(next)


## Starts the current level again, as the player found it. The player keeps its lasers.
func restart_level() -> void:
	if get_tree().paused:
		set_paused(false)
	var level := current_level()
	if _levels == null and level.scene_file_path != LevelBuilder.BASE_SCENE_PATH:
		# A scene started alone, such as a level being edited: the sequence may hold another one.
		get_tree().reload_current_scene()
	else:
		load_level(current_level_id())


## The current level: the child of the level container, or the current scene without one.
func current_level() -> Node:
	if _levels == null:
		return get_tree().current_scene
	return _levels.get_child(0) if _levels.get_child_count() > 0 else null


## Identifier of the current level in the sequence, or an empty one. A level has it in its
## metadata, or else is found by its scene file, such as the end screen started alone.
func current_level_id() -> StringName:
	var level := current_level()
	if level == null:
		return &""
	if level.has_meta(LevelSequence.LEVEL_ID_META):
		return level.get_meta(LevelSequence.LEVEL_ID_META)
	return level_sequence.find_id(level.scene_file_path)


## Whether a level is being played: the current level has a player, unlike the end screen.
func is_playing() -> bool:
	var level := current_level()
	return level != null and level.get_node_or_null(^"Player") is Player


## Replaces the current menu with [param menu]. [method go_back] comes back to the current
## one.
func load_menu(menu: PackedScene) -> void:
	_menu_history.append(menu)
	_show_menu(menu)


## Closes the current menu and shows again the one that opened it, if any.
func go_back() -> void:
	_menu_history.pop_back()
	if _menu_history.is_empty():
		_clear(_menus)
	else:
		_show_menu(_menu_history.back())


func clear_menu() -> void:
	_menu_history.clear()
	_clear(_menus)


func current_menu() -> Node:
	return _menus.get_child(0) if _menus and _menus.get_child_count() > 0 else null


func show_title_menu() -> void:
	clear_menu()
	load_menu(_title_menu)


## Leaves the menus for the level [param id], or for the first one.
func start_game(id := level_sequence.first_id()) -> void:
	clear_menu()
	load_level(id)


## Pauses the game behind the pause menu, or resumes it.
func set_paused(paused: bool) -> void:
	get_tree().paused = paused
	clear_menu()
	if paused:
		load_menu(_pause_menu)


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
	show_title_menu()


func _show_menu(menu: PackedScene) -> void:
	_clear(_menus)
	_menus.add_child(menu.instantiate())


static func _clear(container: Node) -> void:
	if container == null:
		return
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
