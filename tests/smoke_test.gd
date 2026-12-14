extends SceneTree
## Smoke test of the whole game: loads every scene, then plays through the levels and menus.
##
## Run it headless from the project folder:
## [codeblock]
## godot --headless --path . --script tests/smoke_test.gd
## [/codeblock]
## Prints one "CHECK ok" or "CHECK FAIL" line per check and exits with code 1 if any check
## fails (or if the test does not finish in time).

## Seconds after which the test gives up.
const TIMEOUT := 120.0

var global: Global
var failures := 0


func _initialize() -> void:
	create_timer(TIMEOUT).timeout.connect(_on_timeout)
	_run()


func check(ok: bool, what: String) -> void:
	print("CHECK %s: %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func level() -> Node:
	if global.scene_loader.get_child_count() == 0:
		return null
	return global.scene_loader.get_child(0)


func _run() -> void:
	# Every scene loads and instantiates.
	for path in _scenes("res://"):
		var scene: PackedScene = load(path)
		var instance := scene.instantiate() if scene else null
		check(instance != null, "load " + path)
		if instance:
			instance.free()
	var theme: AudioStreamWAV = load("res://assets/music/theme.wav")
	check(theme.loop_mode == AudioStreamWAV.LOOP_FORWARD, "music loops")
	var laser_sound: AudioStreamWAV = load("res://assets/sounds/laser.wav")
	check(laser_sound.loop_mode == AudioStreamWAV.LOOP_FORWARD, "laser sound loops")

	# The names given by constants exist.
	var actions: Dictionary = InputActions.new().get_script().get_script_constant_map()
	var unknown := actions.values().filter(
		func(action: StringName) -> bool: return not InputMap.has_action(action)
	)
	check(unknown.is_empty(), "input actions exist %s" % [unknown])
	_check_animations("res://player/player.tscn")
	_check_animations("res://enemies/slime/slime.tscn")
	_check_animations("res://level_objects/stand/stand.tscn")
	_check_animations("res://level_objects/teleporter/teleporter.tscn")
	_check_animations("res://ui/hud/game_ui.tscn", "TextBox")

	global = load("res://main/main.tscn").instantiate()
	root.add_child(global)
	await frames(5)
	check(global.menu.get_child(0).name == "TitleScreen", "title screen shown")
	check(global.get_node("Music").playing, "music playing")

	# Play.
	global.menu.get_child(0).get_node("VBoxContainer/PlayButton").pressed.emit()
	await frames(5)
	check(level() != null and level().has_node("Platforms"), "level 1 loaded")
	var player: Player = level().get_node("Player")
	var platforms: TileMapLayer = level().get_node("Platforms")
	await frames(60)
	check(player.is_on_floor(), "player stands on the ground (y=%.1f)" % player.position.y)

	# Walk right to the stand: picks up the blue laser.
	var x0 := player.position.x
	Input.action_press(InputActions.RIGHT)
	await frames(90)
	Input.action_release(InputActions.RIGHT)
	check(
		player.position.x > x0 + 100, "player walked right (%.1f -> %.1f)" % [x0, player.position.x]
	)
	check(global.is_weapon_unlocked() and global.is_weapon_enabled(1), "blue laser picked up")
	check(global.ui.get_node("Control/%WeaponLabel").text == "Speed", "HUD shows the speed laser")
	check(global.ui.get_node("Control/%TextBox").visible, "tutorial text shown")

	# Jump.
	await frames(20)
	var y0 := player.position.y
	Input.action_press(InputActions.JUMP)
	await frames(8)
	Input.action_release(InputActions.JUMP)
	check(player.position.y < y0 - 10, "player jumped (%.1f -> %.1f)" % [y0, player.position.y])
	await frames(60)

	# A slime hit by the laser dies.
	var slime: Slime = level().get_node("Slime")
	for i in 30:
		slime.lose_life(10)
	await frames(70)
	check(not is_instance_valid(slime), "slime killed and freed")
	for node in level().get_children():
		if node is Slime:
			node.queue_free()
	await frames(70)  # End of the invincibility if a slime hit the player.

	# Paint a neutral platform tile from above. There is no mouse in headless mode: aim by
	# setting the rotation of the laser while the player is frozen.
	var target := _free_neutral_cell(platforms)
	var tile_top := platforms.to_global(platforms.map_to_local(target)) - Vector2(0, 8)
	player.set_physics_process(false)
	player.global_position = tile_top + Vector2(-40, -60)
	player.weapon.rotation = player.weapon.global_position.angle_to_point(tile_top + Vector2(0, 4))
	player.weapon.toggle_casting(true)
	await frames(10)
	player.weapon.toggle_casting(false)
	player.set_physics_process(true)
	check(
		PaintTiles.get_color(platforms, target) == PaintTiles.PaintColor.BLUE,
		"laser painted %s in blue" % target
	)

	# Spikes kill the player, who respawns.
	var spike: Node2D = level().get_node("Spike")
	player.global_position = spike.global_position + Vector2(0, -12)
	player.velocity = Vector2.ZERO
	await frames(10)
	check(not player.is_physics_processing(), "player killed by the spike")
	await frames(60)
	check(
		(
			player.is_physics_processing()
			and player.position.distance_to(player.respawn_point) < 4
			and player._life == 100
		),
		"player respawned (%s)" % player.position
	)

	# Pause, then resume.
	Input.action_press(InputActions.PAUSE)
	await process_frame
	await process_frame
	Input.action_release(InputActions.PAUSE)
	check(paused and global.menu.get_child(0).name == "Pause", "pause menu")
	global.menu.get_child(0).get_node("VBoxContainer/ResumeButton").pressed.emit()
	await process_frame
	check(not paused and global.menu.get_child_count() == 0, "resumed")

	# Teleporter to level 2.
	var teleporter: Node2D = level().get_node("Teleporter")
	player.global_position = teleporter.global_position + Vector2(0, -10)
	player.velocity = Vector2.ZERO
	await frames(90)
	check(level() != null and level().has_node("HorizontalLaser"), "teleported to level 2")

	# A laser barrier is off while its button is on.
	var vertical: Node2D = (
		load("res://level_objects/laser_barrier/vertical_laser.tscn").instantiate()
	)
	vertical.length = 40.0
	vertical.position = Vector2(-1000, -1000)
	level().add_child(vertical)
	for barrier: Node2D in [level().get_node("HorizontalLaser"), vertical]:
		await _check_barrier(barrier)
	vertical.queue_free()

	# The wall button is alone on its physics layer: the player walks through it, the laser hits
	# it and turns the barriers off.
	player = level().get_node("Player")
	var wall_button: WallButton = level().get_node("Button")
	var tiles: TileSet = level().get_node("Platforms").tile_set
	var all_layers := (
		CollisionLayers.WORLD | CollisionLayers.PAINTABLE | CollisionLayers.LASER_TARGET
	)
	check(player.collision_mask == CollisionLayers.WORLD, "player mask")
	check(player.weapon.collision_mask == CollisionLayers.LASER_MASK, "laser mask")
	check(wall_button.collision_layer == CollisionLayers.LASER_TARGET, "wall button layer")
	check(tiles.get_physics_layer_collision_layer(0) == all_layers, "paint tile layers")
	var terrain_layers := CollisionLayers.WORLD | CollisionLayers.LASER_TARGET
	check(tiles.get_physics_layer_collision_layer(1) == terrain_layers, "terrain tile layers")
	var button_point: Vector2 = wall_button.get_node("CollisionShape2D").global_position
	player.set_physics_process(false)
	player.global_position = button_point + Vector2(-40, 0)
	await physics_frame
	player.weapon.rotation = player.weapon.global_position.angle_to_point(button_point)
	player.weapon.toggle_casting(true)
	await frames(5)
	player.weapon.toggle_casting(false)
	player.set_physics_process(true)
	var barrier_area: Area2D = level().get_node("HorizontalLaser/Area2D")
	check(barrier_area.get_child(0).disabled, "laser activated the wall button: barrier off")
	# This button keeps the default duration, 1 s.
	await frames(30)
	var still_off: bool = barrier_area.get_child(0).disabled
	await frames(60)
	check(still_off and not barrier_area.get_child(0).disabled, "barrier on again after 1 s")

	# Every other level runs for a while.
	for id in ["3", "4"]:
		global.scene_loader.load_level(id)
		await frames(120)
		check(level().get_node("Player").is_on_floor(), "level %s: player on the ground" % id)

	# Pause menu "Main menu", then the end screen goes back to the title screen.
	global.toggle_pause(true)
	await process_frame
	global.menu.get_child(0).get_node("VBoxContainer/ExitButton").pressed.emit()
	await process_frame
	check(
		not paused and global.menu.get_child(0).name == "TitleScreen",
		"main menu from pause, unpaused"
	)
	global.menu.clear()
	global.scene_loader.load_level("End")
	await frames(200)
	check(
		global.menu.get_child_count() == 1 and global.menu.get_child(0).name == "TitleScreen",
		"end screen -> title"
	)

	# Settings and credits menus.
	global.menu.load_menu("Settings")
	await process_frame
	global.menu.get_child(0).get_node("%MusicSlider").value = 0.5
	check(is_equal_approx(global.music_volume, 0.5), "music slider")
	global.menu.get_child(0).get_node("GridContainer/BackButton").pressed.emit()
	await process_frame
	global.menu.load_menu("Credits")
	await process_frame
	global.menu.get_child(0).get_node("BackButton").pressed.emit()
	await process_frame
	check(global.menu.get_child(0).name == "TitleScreen", "credits back")

	print("DONE failures=%d" % failures)
	quit(1 if failures > 0 else 0)


## Turns [param barrier] off then on again, as its button would.
func _check_barrier(barrier: Node2D) -> void:
	var laser: Line2D = barrier.get_node("Laser")
	var shape: CollisionShape2D = barrier.get_node("Area2D/CollisionShape2D")
	barrier.toggle_laser(true)
	await frames(30)
	check(laser.width == 0.0 and shape.disabled, "%s off while its button is on" % barrier.name)
	barrier.toggle_laser(false)
	await frames(30)
	check(laser.width == 2.0 and not shape.disabled, "%s on again" % barrier.name)


## Checks that the animations named by the [code]_ANIM_*[/code] constants of the script of
## [param node_path], in the scene [param path], exist in its sprite or animation player.
func _check_animations(path: String, node_path := NodePath(".")) -> void:
	var instance: Node = load(path).instantiate()
	var node := instance.get_node(node_path)
	var available := PackedStringArray()
	for child in node.get_children():
		if child is AnimatedSprite2D:
			available.append_array((child as AnimatedSprite2D).sprite_frames.get_animation_names())
		elif child is AnimationPlayer:
			available.append_array((child as AnimationPlayer).get_animation_list())
	var missing: Array[String] = []
	var constants: Dictionary = node.get_script().get_script_constant_map()
	for constant: String in constants:
		if constant.begins_with("_ANIM_"):
			var value: Variant = constants[constant]
			for animation: StringName in value if value is Array else [value]:
				if String(animation) not in available:
					missing.append(animation)
	instance.free()
	check(missing.is_empty(), "animations of %s exist %s" % [path.get_file(), missing])


## Returns every scene file under [param dir], subfolders included, except in the hidden
## folders and the folders Godot ignores.
func _scenes(dir: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".tscn"):
			found.append(dir.path_join(file))
	for subdir in DirAccess.get_directories_at(dir):
		var path := dir.path_join(subdir)
		if not subdir.begins_with(".") and not FileAccess.file_exists(path.path_join(".gdignore")):
			found.append_array(_scenes(path))
	return found


## Returns a neutral paint cell with nothing above it, so the laser can reach it from above.
func _free_neutral_cell(platforms: TileMapLayer) -> Vector2i:
	for cell in platforms.get_used_cells():
		if PaintTiles.get_color(platforms, cell) != PaintTiles.PaintColor.NEUTRAL:
			continue
		var clear_above := true
		for height in range(1, 4):
			if platforms.get_cell_source_id(cell + Vector2i(0, -height)) != -1:
				clear_above = false
		if clear_above:
			return cell
	return Vector2i(999, 999)


func _on_timeout() -> void:
	print("CHECK FAIL: the test did not finish in %d s" % TIMEOUT)
	quit(1)
