extends Node
## Steps of the smoke test, started by tests/smoke_test.gd: loads every scene, then plays
## through the levels and menus.

## Seconds of the game after which the test gives up.
const TIMEOUT := 900.0
const LEVEL_BASE_PATH := "res://levels/level_base.tscn"

var main: Node
var failures := 0


func _ready() -> void:
	get_tree().create_timer(TIMEOUT).timeout.connect(_on_timeout)
	# The root is still adding its children: add the main scene once it is done.
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("CHECK %s: %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func level() -> Node:
	return SceneRouter.current_level()


func menu() -> Node:
	return SceneRouter.current_menu()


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
	_check_animations("res://player/player.tscn", "Sprite")
	_check_animations("res://enemies/slime/slime.tscn")
	_check_animations("res://enemies/blotter/blotter.tscn")
	_check_animations("res://enemies/facet/facet.tscn")
	_check_animations("res://level_objects/stand/stand.tscn")
	_check_animations("res://level_objects/teleporter/teleporter.tscn")
	_check_animations("res://ui/hud/game_ui.tscn", "TextBox")

	# The level sequence is valid, and each teleporter goes to the next level or to a known one.
	var sequence := SceneRouter.level_sequence
	check(sequence.get_problems().is_empty(), "level sequence valid %s" % [sequence.get_problems()])
	var ids := sequence.levels.map(func(entry: LevelEntry) -> StringName: return entry.id)
	check(
		ids == [&"level_1", &"level_2", &"level_3", &"level_4", &"level_5", &"level_end"],
		"level order %s" % [ids]
	)
	# One complete paint type per color but the neutral one.
	var colors: Array[String] = []
	for paint_type in PaintPalette.TYPES:
		var color_name: String = PaintTiles.PaintColor.find_key(paint_type.color)
		colors.append(color_name)
		var missing := []
		for property in paint_type.get_property_list():
			if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				var value: Variant = paint_type.get(property.name)
				if value == null or (value is String and value.is_empty()):
					missing.append(property.name)
		check(missing.is_empty(), "paint type %s complete %s" % [color_name, missing])
	check(colors == ["BLUE", "GREEN", "PURPLE", "RED"], "paint types %s" % [colors])

	# Each level has the stand of its laser.
	var stand_colors := {}
	for entry in sequence.levels:
		var instance := entry.instantiate()
		for node in instance.find_children("*", "StaticBody2D"):
			if "target_level" in node:
				var target: StringName = node.target_level
				var where := target if target else &"the next level"
				check(
					target.is_empty() or sequence.has_level(target),
					"%s: %s goes to %s" % [entry.id, node.name, where]
				)
		for node in instance.find_children("Stand*", "Node2D", false):
			stand_colors[entry.id] = PaintTiles.PaintColor.find_key(node.color)
		if instance.has_node("Player"):
			check(
				instance.get_node("Platforms") is PaintLayer,
				"%s: the platforms are a laser target" % entry.id
			)
			check(
				(
					instance is Level
					and instance.scene_file_path == LEVEL_BASE_PATH
					and entry.data_file == "res://levels/data/%s.json" % entry.id
				),
				"%s: built from its level file on level_base.tscn" % entry.id
			)
		# Each switch commands barriers.
		for node in instance.get_children():
			if node is Switch:
				var targets: Array[Node] = node.targets
				var names := targets.map(func(target: Node) -> String: return target.name)
				check(
					(
						not targets.is_empty()
						and targets.all(func(target: Node) -> bool: return target is LaserBarrier)
					),
					"%s: %s commands %s" % [entry.id, node.name, names]
				)
		instance.free()
	check(
		(
			stand_colors
			== {
				&"level_1": "BLUE",
				&"level_2": "GREEN",
				&"level_3": "RED",
				&"level_4": "PURPLE",
			}
		),
		"laser stands %s" % [stand_colors]
	)

	# The paint effects on the player, each in a room of its own.
	var paint_effects: Node2D = load("res://tests/paint_effects_test.gd").new()
	add_child(paint_effects)
	await paint_effects.run(self)
	paint_effects.queue_free()

	# The run-up of the player, and its jump that follows the key.
	var movement: Node2D = load("res://tests/player_movement_test.gd").new()
	add_child(movement)
	await movement.run(self)
	movement.queue_free()

	# The same paint on the slimes, which the traps kill and which press the floor switches.
	var slime_paint: Node2D = load("res://tests/slime_paint_test.gd").new()
	add_child(slime_paint)
	await slime_paint.run(self)
	slime_paint.queue_free()

	# The Blotter, which drinks the paint.
	var blotter: Node2D = load("res://tests/blotter_test.gd").new()
	add_child(blotter)
	await blotter.run(self)
	blotter.queue_free()

	# The mirrors and the tinted glass, which send the laser on its way again.
	var relays: Node2D = load("res://tests/laser_relays_test.gd").new()
	add_child(relays)
	await relays.run(self)
	relays.queue_free()

	# The Facet, which sends the laser along its quills.
	var facet: Node2D = load("res://tests/facet_test.gd").new()
	add_child(facet)
	await facet.run(self)
	facet.queue_free()

	# The mural, and the floor switches that must be held.
	var switches: Node2D = load("res://tests/switches_test.gd").new()
	add_child(switches)
	await switches.run(self)
	switches.queue_free()

	# The puzzle rooms, played by their solutions.
	var rooms: Node = load("res://tests/rooms_test.gd").new()
	add_child(rooms)
	await rooms.run(self)
	rooms.queue_free()

	# Level 5, played from its start to its teleporter.
	var level_5: Node = load("res://tests/level_5_test.gd").new()
	add_child(level_5)
	await level_5.run(self)
	level_5.queue_free()

	# The lights of the levels, of the paint and of the objects.
	var lighting: Node2D = load("res://tests/lighting_test.gd").new()
	add_child(lighting)
	await lighting.run(self)
	lighting.queue_free()

	# The level format: its catalog describes the objects of the levels, which can be built from
	# level files.
	var level_format: Node = load("res://tests/level_format_test.gd").new()
	add_child(level_format)
	await level_format.run(self)
	level_format.queue_free()

	main = load("res://main/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await frames(5)
	check(menu().name == "TitleScreen", "title screen shown")
	check(main.get_node("Music").playing, "music playing")
	check(not main.get_node("UI").visible, "no HUD on the title screen")

	# Play.
	menu().get_node("VBoxContainer/PlayButton").pressed.emit()
	await frames(5)
	check(level() != null and level().has_node("Platforms"), "level 1 loaded")
	check(main.get_node("UI").visible, "HUD shown in the level")
	check(main.get_node("UI/Control/%WeaponLabel").text == "", "no laser in the HUD at first")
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
	check(
		GameState.has_any_laser() and GameState.is_laser_unlocked(PaintTiles.PaintColor.BLUE),
		"blue laser picked up"
	)
	check(main.get_node("UI/Control/%WeaponLabel").text == "Speed", "HUD shows the speed laser")
	var text_box: TextBox = main.get_node("UI/Control/%TextBox")
	check(
		text_box.visible and "blue laser" in text_box.get_node("Label").text,
		"tutorial text of the blue laser shown"
	)

	# Jump.
	await frames(20)
	var y0 := player.position.y
	Input.action_press(InputActions.JUMP)
	await frames(8)
	Input.action_release(InputActions.JUMP)
	check(player.position.y < y0 - 10, "player jumped (%.1f -> %.1f)" % [y0, player.position.y])
	await frames(60)

	# The one-shot effects start in the current level, then free themselves after 1 s.
	var effects := []
	for path in _scenes("res://effects"):
		effects.append(OneShotEffect.spawn(load(path), player.global_position))
	await get_tree().process_frame
	var started := effects.all(
		func(effect: Node2D) -> bool:
			var playing: bool = (
				(effect as GPUParticles2D).emitting
				if effect is GPUParticles2D
				else (effect as AudioStreamPlayer2D).playing
			)
			return effect.get_parent() == level() and playing
	)
	await get_tree().create_timer(1.1).timeout
	check(
		(
			effects.size() == 7
			and started
			and not effects.any(func(effect) -> bool: return is_instance_valid(effect))
		),
		"%d one-shot effects started in the level, then freed" % effects.size()
	)

	# A slime patrols at its patrol_speed.
	var walker: Slime = level().get_node("Slime2")
	walker.patrol_speed = 25.0
	await frames(2)
	check(absf(walker.velocity.x) == 25.0, "slime patrols at its speed (%.1f)" % walker.velocity.x)

	# A slime hurts the player on contact, and again at the end of the invincibility while the
	# player stays.
	var slime: Slime = level().get_node("Slime")
	slime.set_physics_process(false)
	player.set_physics_process(false)
	var lives := [player.health.life]
	player.global_position = slime.global_position
	await frames(3)
	lives.append(player.health.life)
	await get_tree().create_timer(1.1).timeout
	lives.append(player.health.life)
	check(
		lives == [lives[0], lives[0] - 20, lives[0] - 40],
		"slime hurts the player on contact, then each second (%s)" % [lives]
	)

	# A slime hit by the laser dies. There is no mouse in headless mode: aim by setting the
	# rotation of the laser while the player and the slime are frozen.
	player.global_position = slime.global_position + Vector2(-40, -10)
	await get_tree().physics_frame
	player.weapon.rotation = player.weapon.global_position.angle_to_point(slime.global_position)
	player.weapon.toggle_casting(true)
	await frames(35)
	player.weapon.toggle_casting(false)
	player.set_physics_process(true)
	var slime_bar: Range = slime.get_node("LifeBar")
	check(
		slime.health.is_dead() and slime_bar.value == slime.health.life,
		"slime killed by the laser (life %d, bar %d)" % [slime.health.life, slime_bar.value]
	)
	await frames(70)
	check(not is_instance_valid(slime), "dead slime freed")
	for node in level().get_children():
		if node is Slime:
			node.queue_free()
	await frames(70)  # End of the invincibility if a slime hit the player.

	# Paint a neutral platform tile from above.
	var target := _free_neutral_cell(platforms)
	await _paint_from_above(player, platforms, target)
	check(
		PaintTiles.get_color(platforms, target) == PaintTiles.PaintColor.BLUE,
		"laser painted %s in blue" % target
	)
	# The paint tiles lie over terrain tiles that collide too, and the ray often reports the
	# terrain: such a hit paints as well. Without the collisions of the platforms, the ray only
	# reports the terrain.
	platforms.collision_enabled = false
	target = _free_neutral_cell(platforms)
	await _paint_from_above(player, platforms, target)
	platforms.collision_enabled = true
	check(
		PaintTiles.get_color(platforms, target) == PaintTiles.PaintColor.BLUE,
		"laser hitting the terrain painted %s in blue" % target
	)

	# The floor switch turns its barrier off while the player stands on it, and for 0.25 s after.
	var barrier_shape: CollisionShape2D = level().get_node("VerticalLaser/Area2D/CollisionShape2D")
	var floor_switch: FloorSwitch = level().get_node("Button")
	player.global_position = floor_switch.global_position + Vector2(0, -16)
	player.velocity = Vector2.ZERO
	await frames(20)
	var off_on_switch := barrier_shape.disabled
	player.global_position = floor_switch.global_position + Vector2(-48, -16)
	await frames(5)
	var off_after := barrier_shape.disabled
	await frames(20)
	check(
		off_on_switch and off_after and not barrier_shape.disabled,
		"floor switch: barrier off while pressed, on again 0.25 s after"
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
			and player.health.life == 100
		),
		"player respawned (%s)" % player.position
	)
	var life_bar: Range = main.get_node("UI/Control/%LifeBar")
	check(life_bar.value == 100, "HUD shows the life back to 100")
	player.take_damage(10)
	check(GameState.player_life == 90 and life_bar.value == 90, "HUD follows the player's life")
	player.take_damage(10)
	check(player.health.life == 90, "player invincible right after a hit")
	# The player and its arm flash together, each with its own material.
	var body_material: ShaderMaterial = player.get_node("Sprite").material
	var arm_material: ShaderMaterial = player.weapon.get_node("Arm").material
	var white := [
		body_material.get_shader_parameter("hit_strength"),
		arm_material.get_shader_parameter("hit_strength"),
	]
	await get_tree().create_timer(0.5).timeout
	var normal := [
		body_material.get_shader_parameter("hit_strength"),
		arm_material.get_shader_parameter("hit_strength"),
	]
	check(
		body_material != arm_material and white == [1.0, 1.0] and normal == [0.0, 0.0],
		"player and arm flash when hit (%s, then %s)" % [white, normal]
	)
	await get_tree().create_timer(0.6).timeout
	check(
		not player.health.is_invincible() and player.health._timer.is_stopped(),
		"player no longer invincible 1.1 s after the hit, timer stopped"
	)
	# Below the level, the out-of-zone area sends the player back to its respawn point and
	# takes 30 of life.
	var out_of_zone_shape: Node2D = level().get_node("OutOfZone/CollisionShape2D")
	player.global_position.y = out_of_zone_shape.global_position.y
	player.velocity = Vector2.ZERO
	await frames(5)
	check(
		player.position.distance_to(player.respawn_point) < 4 and player.health.life == 60,
		"out of zone: player back at its respawn point (%s), 60 of life" % player.position
	)

	# Two messages in a row: the second one stays for its whole duration.
	var label: Label = text_box.get_node("Label")
	text_box.show_text("first", 1.0)
	await get_tree().create_timer(0.5).timeout
	text_box.show_text("second", 1.0)
	await get_tree().process_frame
	check(label.visible_ratio < 0.2, "second message typed from the start")
	await get_tree().create_timer(0.75).timeout
	check(text_box.visible and label.text == "second", "second message kept for its duration")
	await get_tree().create_timer(0.5).timeout
	check(not text_box.visible, "second message hidden after its duration")

	# Pause, then resume. The key is pressed at the start of a frame, before SceneRouter reads it.
	await get_tree().process_frame
	Input.action_press(InputActions.PAUSE)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(InputActions.PAUSE)
	check(get_tree().paused and menu().name == "Pause", "pause menu")
	menu().get_node("VBoxContainer/SettingsButton").pressed.emit()
	await get_tree().process_frame
	check(menu().name == "Settings", "settings from the pause menu")
	menu().get_node("GridContainer/BackButton").pressed.emit()
	await get_tree().process_frame
	check(get_tree().paused and menu().name == "Pause", "settings back to the pause menu")
	menu().get_node("VBoxContainer/ResumeButton").pressed.emit()
	await get_tree().process_frame
	check(not get_tree().paused and menu() == null, "resumed")

	# Teleporter to level 2, with the green laser selected and 60 of life.
	GameState.unlock_laser(PaintTiles.PaintColor.GREEN)
	player.weapon.change_weapon(PaintTiles.PaintColor.RED)
	var lasers: Array[PaintTiles.PaintColor] = [GameState.selected_laser]
	for i in 2:
		player.weapon.next_weapon()
		lasers.append(GameState.selected_laser)
	var names := lasers.map(
		func(color: int) -> String: return PaintTiles.PaintColor.find_key(color)
	)
	# The red laser is refused: it was not picked up.
	check(names == ["BLUE", "GREEN", "BLUE"], "lasers picked up, in turn %s" % [names])
	player.weapon.change_weapon(PaintTiles.PaintColor.GREEN)
	var teleporter: Node2D = level().get_node("Teleporter")
	player.global_position = teleporter.global_position + Vector2(-8, -10)
	player.velocity = Vector2.ZERO
	var life: int = player.health.life
	for i in 10:
		if player.is_teleporting():
			break
		await frames(1)
	var vulnerable := not player.health.is_invincible()
	player.take_damage(10)
	check(
		(
			vulnerable
			and player.is_teleporting()
			and not player.is_physics_processing()
			and player.health.life == life
		),
		"teleporter: the player stops and takes no damage"
	)
	await frames(30)
	var sprite: Node2D = player.get_node("Sprite")
	check(
		(
			is_equal_approx(player.global_position.x, teleporter.global_position.x)
			and sprite.scale.x < 1.0
			and sprite.modulate.b > 1.0
			and player.weapon.modulate.a == 0.0
		),
		"teleporter: the player slid over it and vanishes"
	)
	await frames(60)
	check(level() != null and level().has_node("HorizontalLaser"), "teleported to level 2")
	# A new player: it keeps the laser selected and starts with its whole life.
	var weapon: LaserWeapon = level().get_node("Player").weapon
	var green := PaintPalette.get_type(PaintTiles.PaintColor.GREEN)
	check(
		(
			GameState.selected_laser == PaintTiles.PaintColor.GREEN
			and weapon.get_node("Arm").texture == green.arm_texture
			and weapon.get_node("LaserLeg/Beam").default_color == green.beam_color
			and main.get_node("UI/Control/%WeaponLabel").text == "Jump"
		),
		"level 2: green laser kept, HUD in step"
	)
	check(life_bar.value == 100, "level 2: HUD shows the life of the new player")

	# A laser barrier is off while its button is on.
	var vertical: LaserBarrier = (
		load("res://level_objects/laser_barrier/laser_barrier.tscn").instantiate()
	)
	vertical.direction = LaserBarrier.Direction.VERTICAL
	vertical.length = 40.0
	vertical.position = Vector2(-1000, -1000)
	level().add_child(vertical)
	var horizontal: LaserBarrier = level().get_node("HorizontalLaser")
	check(
		(
			horizontal.get_node("Laser").points[1] == Vector2(112, 0)
			and horizontal.get_node("End").position == Vector2(112, 0)
			and vertical.get_node("Laser").points[1] == Vector2(0, 40)
			and vertical.get_node("End").position == Vector2(0, 40)
		),
		"laser barriers: horizontal and vertical beams"
	)
	for barrier: LaserBarrier in [horizontal, vertical]:
		await _check_barrier(barrier)
	vertical.queue_free()

	# The wall button is alone on its physics layer: the player walks through it, the laser hits
	# it and turns the barriers off.
	player = level().get_node("Player")
	var wall_button: WallSwitch = level().get_node("Button")
	var tiles: TileSet = level().get_node("Platforms").tile_set
	var terrain_layers := (
		CollisionLayers.WORLD | CollisionLayers.LASER_TARGET | CollisionLayers.SOLID
	)
	var all_layers := terrain_layers | CollisionLayers.PAINTABLE
	check(player.collision_mask == CollisionLayers.WORLD, "player mask")
	check(player.weapon.collision_mask == CollisionLayers.LASER_MASK, "laser mask")
	var wall_body := wall_button as Node as StaticBody2D
	check(wall_body.collision_layer == CollisionLayers.LASER_TARGET, "wall button layer")
	check(tiles.get_physics_layer_collision_layer(0) == all_layers, "paint tile layers")
	check(tiles.get_physics_layer_collision_layer(1) == terrain_layers, "terrain tile layers")
	var button_point: Vector2 = wall_button.get_node("CollisionShape2D").global_position
	player.set_physics_process(false)
	player.global_position = button_point + Vector2(-40, 0)
	await get_tree().physics_frame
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
	# The barrier kills the player, who respawns before the next level loads.
	var beam: Line2D = horizontal.get_node("Laser")
	player.global_position = horizontal.to_global(beam.points[1] / 2)
	player.velocity = Vector2.ZERO
	await frames(5)
	check(not player.is_physics_processing(), "player killed by the laser barrier")
	await frames(60)
	check(
		player.is_physics_processing() and player.health.life == 100,
		"player respawned after the barrier"
	)

	# SceneRouter takes the old level out of the tree at once, and frees it at the end of the
	# frame. A level taken out during the death animation: the death of its player stops, rather
	# than resuming out of the tree, where get_tree() is null (a SCRIPT ERROR).
	var dying_level := level()
	var dying: Player = dying_level.get_node("Player")
	dying.take_damage(100)
	dying_level.get_parent().remove_child(dying_level)
	await get_tree().create_timer(1.0).timeout
	check(
		not dying.is_physics_processing() and dying.health.is_dead(),
		"death stopped out of the tree"
	)
	dying_level.free()

	# Every other level runs for a while.
	for id: StringName in [&"level_3", &"level_4", &"level_5"]:
		SceneRouter.load_level(id)
		var spawn: Vector2 = level().get_node("Spawn").position
		check(
			level().get_node("Player").position == spawn,
			"level %s: player placed at its spawn point %s" % [id, spawn]
		)
		await frames(120)
		check(level().get_node("Player").is_on_floor(), "level %s: player on the ground" % id)

	# Pause menu "Main menu", then the end screen goes back to the title screen.
	SceneRouter.set_paused(true)
	await get_tree().process_frame
	menu().get_node("VBoxContainer/ExitButton").pressed.emit()
	await get_tree().process_frame
	check(not get_tree().paused and menu().name == "TitleScreen", "main menu from pause, unpaused")
	check(not main.get_node("UI").visible, "no HUD back on the title screen")
	check(
		(
			GameState.selected_laser == PaintTiles.PaintColor.BLUE
			and main.get_node("UI/Control/%WeaponLabel").text == ""
		),
		"no laser in the HUD for a new game"
	)
	SceneRouter.clear_menu()
	SceneRouter.load_level(&"level_4")
	await get_tree().process_frame
	var jump: Node = level().get_node("Teleporter")
	jump.target_level = &"level_2"
	jump.teleport()
	await get_tree().process_frame
	check(SceneRouter.current_level_id() == &"level_2", "teleporter to a named level")
	SceneRouter.load_level(&"level_4")
	print("The next ERROR is expected: the test loads an unknown level.")
	SceneRouter.load_level(&"level_9")
	check(SceneRouter.current_level_id() == &"level_4", "unknown level refused")
	SceneRouter.next_level()
	check(SceneRouter.current_level_id() == &"level_5", "level 4 -> level 5")
	SceneRouter.next_level()
	await get_tree().process_frame
	check(SceneRouter.current_level_id() == &"level_end", "level 5 -> end screen")
	check(not main.get_node("UI").visible, "no HUD on the end screen")
	Input.action_press(InputActions.PAUSE)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(InputActions.PAUSE)
	check(not get_tree().paused and menu() == null, "no pause on the end screen")
	await frames(200)
	check(
		main.get_node("Menus").get_child_count() == 1 and menu().name == "TitleScreen",
		"end screen -> title"
	)

	# Settings and credits menus.
	menu().get_node("VBoxContainer/SettingsButton").pressed.emit()
	await get_tree().process_frame
	check(menu().name == "Settings", "settings from the title screen")
	# The settings are saved when the menu closes, here in a file of the test.
	Settings.save_path = "user://smoke_test_settings.cfg"
	menu().get_node("%MusicSlider").value = 0.5
	check(is_equal_approx(Settings.music_volume, 0.5), "music slider")
	menu().get_node("GridContainer/BackButton").pressed.emit()
	await get_tree().process_frame
	Settings.music_volume = 0.1
	Settings.load_from_file()
	check(is_equal_approx(Settings.music_volume, 0.5), "settings saved and read back")
	DirAccess.remove_absolute(Settings.save_path)
	Settings.save_path = ""
	check(menu().name == "TitleScreen", "settings back to the title screen")
	menu().get_node("VBoxContainer/CreditsButton").pressed.emit()
	await get_tree().process_frame
	check(menu().name == "Credits", "credits from the title screen")
	menu().get_node("BackButton").pressed.emit()
	await get_tree().process_frame
	check(menu().name == "TitleScreen", "credits back")

	# Levels menu: each level starts with the lasers of the stands before it.
	menu().get_node("VBoxContainer/LevelsButton").pressed.emit()
	await get_tree().process_frame
	var labels: Array = menu().get_node("%LevelButtons").get_children().map(
		func(button: Button) -> String: return button.text
	)
	check(
		(
			menu().name == "Levels"
			and labels == ["Level 1", "Level 2", "Level 3", "Level 4", "Level 5"]
		),
		"levels menu from the title screen %s" % [labels]
	)
	menu().get_node("VBoxContainer/BackButton").pressed.emit()
	await get_tree().process_frame
	check(menu().name == "TitleScreen", "levels menu back")
	var expected_lasers := []
	for i in labels.size():
		menu().get_node("VBoxContainer/LevelsButton").pressed.emit()
		await get_tree().process_frame
		menu().get_node("%LevelButtons").get_child(i).pressed.emit()
		await get_tree().process_frame
		var started := StringName("level_%d" % (i + 1))
		var lasers := PaintTiles.PaintColor.values().filter(GameState.is_laser_unlocked)
		check(
			(
				menu() == null
				and SceneRouter.current_level_id() == started
				and lasers == expected_lasers
				and main.get_node("UI").visible
			),
			"%s started from the menu, with the lasers %s" % [started, lasers]
		)
		if started in stand_colors:
			expected_lasers.append(PaintTiles.PaintColor[stand_colors[started]])
			expected_lasers.sort()
		SceneRouter.restart()
		await get_tree().process_frame

	# A level without the main scene, as when a level scene made by tools/import_level.gd is
	# started alone with F6 in the editor: the level replaces the current scene.
	main.queue_free()
	await get_tree().process_frame
	SceneRouter.load_level(&"level_1")
	await frames(60)
	var alone: Player = get_tree().current_scene.get_node("Player")
	check(alone.is_on_floor(), "level 1 alone: player on the ground")
	Input.action_press(InputActions.RIGHT)
	await frames(90)
	Input.action_release(InputActions.RIGHT)
	check(
		GameState.is_laser_unlocked(PaintTiles.PaintColor.BLUE),
		"level 1 alone: blue laser picked up, without HUD"
	)
	Input.action_press(InputActions.PAUSE)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(InputActions.PAUSE)
	check(not get_tree().paused, "level 1 alone: no pause without the pause menu")
	await _press(InputActions.RESTART)
	var started_again := get_tree().current_scene
	check(
		(
			not is_instance_valid(alone)
			and not started_again.has_node("HorizontalLaser")
			and SceneRouter.current_level_id() == &"level_1"
		),
		"level 1 alone: started again"
	)
	alone = started_again.get_node("Player")
	alone.global_position = (
		get_tree().current_scene.get_node("Teleporter").global_position + Vector2(0, -10)
	)
	alone.velocity = Vector2.ZERO
	await frames(90)
	check(
		get_tree().current_scene.has_node("HorizontalLaser"), "level 1 alone: teleported to level 2"
	)
	await _check_edited_level()

	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures > 0 else 0)


## A level scene being edited starts again from its scene: the level of the sequence is another one.
func _check_edited_level() -> void:
	var path := "user://smoke_test_level.tscn"
	var edited := LevelBuilder.new().build(LevelFile.read("res://levels/data/level_1.json"), true)
	var spawn: Node2D = edited.get_node("Spawn")
	spawn.position.x += 48.0
	var place := spawn.position
	var scene := PackedScene.new()
	scene.pack(edited)
	edited.free()
	ResourceSaver.save(scene, path)
	get_tree().change_scene_to_file(path)
	await frames(10)
	var first := get_tree().current_scene
	await _press(InputActions.RESTART)
	await frames(5)
	var second := get_tree().current_scene
	DirAccess.remove_absolute(path)
	check(
		(
			not is_instance_valid(first)
			and second.scene_file_path == path
			and absf(second.get_node("Player").position.x - place.x) < 1.0
		),
		"edited level alone: started again from its scene"
	)


## Presses the key of [param action] at the start of a frame, before SceneRouter reads it.
func _press(action: StringName) -> void:
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(action)
	await get_tree().process_frame


## Turns [param barrier] off then on again, as its button would.
func _check_barrier(barrier: Node2D) -> void:
	var laser: Line2D = barrier.get_node("Laser")
	var shape: CollisionShape2D = barrier.get_node("Area2D/CollisionShape2D")
	barrier.on_switch_changed(true)
	await frames(30)
	check(laser.width == 0.0 and shape.disabled, "%s off while its button is on" % barrier.name)
	barrier.on_switch_changed(false)
	await frames(30)
	check(laser.width == 2.0 and not shape.disabled, "%s on again" % barrier.name)


## Checks that the animations named by the [code]_ANIM_*[/code] constants of the script of
## [param node_path], in the scene [param path], exist in its sprite or animation player.
func _check_animations(path: String, node_path := NodePath(".")) -> void:
	var instance: Node = load(path).instantiate()
	var node := instance.get_node(node_path)
	var available := PackedStringArray()
	for child in [node] + node.get_children():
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


## Casts the laser of [param player] for a while at the top of [param cell]. There is no mouse
## in headless mode: aims by setting the rotation of the laser while the player is frozen.
func _paint_from_above(player: Player, platforms: TileMapLayer, cell: Vector2i) -> void:
	var tile_top := platforms.to_global(platforms.map_to_local(cell)) - Vector2(0, 8)
	player.set_physics_process(false)
	player.global_position = tile_top + Vector2(-40, -60)
	player.weapon.rotation = player.weapon.global_position.angle_to_point(tile_top + Vector2(0, 4))
	player.weapon.toggle_casting(true)
	await frames(10)
	player.weapon.toggle_casting(false)
	player.set_physics_process(true)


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
	get_tree().quit(1)
