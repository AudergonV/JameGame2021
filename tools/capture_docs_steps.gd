extends Node
## Steps of tools/capture_docs.gd: drives the game and saves the screenshots of docs/images/.

const OUT_DIR := "res://docs/images/"
const SCREEN := Vector2i(1280, 720)
## Zoom of the cameras of the levels.
const GAME_ZOOM := 2.04082
const MAP_WIDTH := 1600
## Zoom of the captures stitched into a map. Close to the zoom of the game: the parallax
## background does not cover the screen when the camera zooms out much further.
const MAP_CAPTURE_ZOOM := 2.0
## Color of the rock of the caves in the dark, behind the parts of the map with nothing drawn.
const MAP_BACKGROUND := Color8(6, 0, 22)
const MARKER_COLOR := Color8(255, 214, 0)
const MARKER_TEXT_COLOR := Color8(255, 235, 120)
## The markers keep their colors in the dark.
const MARKER_MATERIAL := preload("res://lighting/bright_material.tres")
const FONT := preload("res://assets/fonts/FFFFORWA.TTF")
const LASER_NAMES: Dictionary[PaintTiles.PaintColor, String] = {
	PaintTiles.PaintColor.BLUE: "bleu",
	PaintTiles.PaintColor.GREEN: "vert",
	PaintTiles.PaintColor.PURPLE: "violet",
	PaintTiles.PaintColor.RED: "rouge",
}
## Labels of the map markers, by scene file name.
const MARKER_NAMES := {
	"player": "Départ",
	"teleporter": "Téléporteur",
	"floor_switch": "Bouton",
	"wall_switch": "Bouton mural",
}

var _main: Node


func _ready() -> void:
	# The root is still adding its children: add the main scene once it is done.
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(SCREEN)
	_main = load("res://main/main.tscn").instantiate()
	get_tree().root.add_child(_main)
	await _frames(10)
	await _shot("title")
	SceneRouter.current_menu().get_node("VBoxContainer/SettingsButton").pressed.emit()
	await _frames(3)
	await _shot("settings")
	SceneRouter.go_back()
	SceneRouter.current_menu().get_node("VBoxContainer/CreditsButton").pressed.emit()
	await _frames(3)
	await _shot("credits")
	SceneRouter.go_back()
	await _frames(2)
	SceneRouter.current_menu().get_node("VBoxContainer/PlayButton").pressed.emit()
	await _frames(30)
	await _shot("level1_start")

	# Picking up the blue laser: HUD and tutorial message.
	_player().global_position = _level().get_node("Stand").global_position + Vector2(0, -8)
	await _frames(100)
	# The player aims at the mouse, wherever it is: aim at the right instead.
	_player().set_physics_process(false)
	_player().weapon.rotation = -0.26
	await _frames(2)
	await _shot("pickup")
	_player().set_physics_process(true)

	# The four paints on the floor of level 1, the red one being painted by the laser.
	_unlock_all_lasers()
	(_main.get_node("UI/Control/%TextBox") as CanvasItem).hide()
	_paint(_row(4, 56, 62), PaintTiles.PaintColor.BLUE)
	_paint(_row(4, 71, 73), PaintTiles.PaintColor.BLUE)
	_paint(_row(4, 74, 77), PaintTiles.PaintColor.GREEN)
	_paint(_row(4, 85, 87), PaintTiles.PaintColor.PURPLE)
	_player().global_position = _cell_top(Vector2i(72, 4)) - Vector2(0, 20)
	await _frames(40)
	_player().set_physics_process(false)
	_player().weapon.change_weapon(PaintTiles.PaintColor.RED)
	_player().weapon.toggle_casting(true)
	for x in range(88, 91):
		var target := _cell_top(Vector2i(x, 4)) + Vector2(0, 3)
		_player().weapon.rotation = _player().weapon.global_position.angle_to_point(target)
		await _frames(6)
	await _frames(2)
	await _shot("paint_colors")
	_player().weapon.toggle_casting(false)
	_player().set_physics_process(true)

	# Close-up on two slimes.
	_look_at(_level().get_node("Slime2").global_position + Vector2(0, -20), 4.0)
	await _frames(2)
	await _shot("slime", Rect2i(SCREEN / 4, SCREEN / 2))

	# Red: stuck to the ceiling in level 3.
	await _load_level(&"level_3")
	_player().weapon.change_weapon(PaintTiles.PaintColor.RED)
	_paint(_row(-1, 14, 37), PaintTiles.PaintColor.RED)
	_player().global_position = Vector2(300, 18)
	_player().velocity = Vector2(0, -60)
	await _frames(30)
	await _shot("sticky")

	# Purple: reversed gravity in level 4.
	await _load_level(&"level_4")
	_player().weapon.change_weapon(PaintTiles.PaintColor.PURPLE)
	_paint(_row(2, 32, 43), PaintTiles.PaintColor.PURPLE)
	_paint(_row(-8, 32, 36), PaintTiles.PaintColor.PURPLE)
	_player().global_position = Vector2(560, -60)
	_player().reverse_gravity()
	await _frames(60)
	await _shot("gravity")

	# Traps of level 4: laser barriers, floor buttons and spikes.
	_look_at(Vector2(1110, -80))
	await _frames(10)
	await _shot("traps")

	# Close-up on the Blotter of level 2, which drinks its third tile.
	await _load_level(&"level_2")
	var blotter: Blotter = _level().get_node("Blotter")
	_player().global_position = _cell_top(Vector2i(30, -2)) - Vector2(0, 16)
	_look_at(blotter.global_position + Vector2(-24, -16), 4.0)
	while blotter.drunk < 2:
		await _frames(1)
	await _frames(60)
	await _shot("blotter", Rect2i(SCREEN / 4, SCREEN / 2))

	# Laser barriers of level 2 and their wall button.
	_look_at(Vector2(1300, -80))
	await _frames(10)
	await _shot("wall_button")

	# Pause menu over the start of level 4.
	await _load_level(&"level_4")
	await _frames(20)
	SceneRouter.set_paused(true)
	await _frames(3)
	await _shot("pause")
	SceneRouter.set_paused(false)

	# Level maps.
	for n in range(1, 5):
		await _load_level(StringName("level_%d" % n))
		await _map(str(n))

	await _load_level(&"level_end")
	await _frames(60)
	await _shot("level_end")

	await _rooms()

	await _paint_atlas()
	get_tree().quit()


## The seven puzzle rooms, each with the shot that solves it, or with the last one.
func _rooms() -> void:
	var game_sequence := SceneRouter.level_sequence
	SceneRouter.level_sequence = load("res://levels/room_sequence.tres")

	# Under the pillar to the mirror, then back up to the button.
	await _load_level(&"room_1")
	await _room_shot("room_1", 110.0, PaintTiles.PaintColor.BLUE, Vector2(505.5, 60.0))

	# Green by the ceiling, once the two other tiles are right.
	await _load_level(&"room_2")
	_paint(_row(10, 16, 16), PaintTiles.PaintColor.BLUE)
	_paint(_row(10, 17, 17), PaintTiles.PaintColor.RED)
	await _room_shot("room_2", 140.0, PaintTiles.PaintColor.GREEN, Vector2(296.0, -126.0))

	# Green beside the Blotter, which digests.
	await _load_level(&"room_3")
	_player().global_position.x = 126.0
	var blotter: Blotter = _level().get_node("Blotter")
	while blotter.drunk < blotter.capacity:
		await _frames(1)
	await _room_shot("room_3", 126.0, PaintTiles.PaintColor.GREEN, Vector2(296.0, 160.0))

	# Red by both mirrors, while the slime is away.
	await _load_level(&"room_4")
	var slime: Slime = _level().get_node("Slime")
	while slime.global_position.x > 240.0:
		await _frames(1)
	await _room_shot("room_4", 124.0, PaintTiles.PaintColor.RED, Vector2(406.0, -126.0))

	# Green up to the button, then a close-up on the Facet that sends it there.
	await _load_level(&"room_5")
	var facet := _place_facet(Vector2(272.0, 152.0), Vector2.RIGHT)
	await _room_shot("room_5", 190.0, PaintTiles.PaintColor.GREEN, facet.global_position)
	_look_at(facet.global_position + Vector2(0, -20), 4.0)
	await _frames(10)
	await _shot("facet", Rect2i(SCREEN / 4, SCREEN / 2))

	# Blue through the green glass, once the other tile is right.
	await _load_level(&"room_6")
	_paint(_row(5, 19, 19), PaintTiles.PaintColor.BLUE)
	facet = _place_facet(Vector2(173.0, 152.0), Vector2.RIGHT)
	await _room_shot("room_6", 120.0, PaintTiles.PaintColor.BLUE, facet.global_position)

	# Purple behind the rock, from the ceiling, once the other tile is right.
	await _load_level(&"room_7")
	_paint(_row(10, 11, 11), PaintTiles.PaintColor.PURPLE)
	_paint(_row(10, 20, 20), PaintTiles.PaintColor.GREEN)
	facet = _place_facet(Vector2(280.0, 24.0), Vector2.LEFT)
	await _room_shot("room_7", 119.0, PaintTiles.PaintColor.PURPLE, facet.global_position)

	SceneRouter.level_sequence = game_sequence


## Puts the Facet of the room at [param where], on its ceiling if it is high, looking to
## [param side].
func _place_facet(where: Vector2, side: Vector2) -> Facet:
	var facet: Facet = _level().get_node("Facet")
	facet.global_position = where
	if where.y < 88.0:
		facet.reverse_gravity()
	if facet.direction != side:
		facet.on_trap_hit()
	return facet


## Saves the room with the player at [param x], who shoots the laser [param color] toward
## [param aim].
func _room_shot(file_name: String, x: float, color: PaintTiles.PaintColor, aim: Vector2) -> void:
	var player := _player()
	player.set_physics_process(false)
	player.global_position.x = x
	player.weapon.change_weapon(color)
	_look_at(Vector2(224.0, 88.0))
	await _frames(2)
	player.weapon.rotation = player.weapon.global_position.angle_to_point(aim)
	player.weapon.toggle_casting(true)
	await _frames(20)
	await _shot(file_name, Rect2i(160, 120, 960, 480))


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## Returns the last rendered frame, at the base size of the game whatever the window size.
func _screen() -> Image:
	await RenderingServer.frame_post_draw
	var image := get_tree().root.get_texture().get_image()
	# With HDR 2D (see project.godot) the viewport holds linear colors: convert them to the
	# sRGB colors shown on screen.
	if image.get_format() in [Image.FORMAT_RGBH, Image.FORMAT_RGBAH]:
		image.linear_to_srgb()
	image.convert(Image.FORMAT_RGB8)
	if image.get_size() != SCREEN:
		image.resize(SCREEN.x, SCREEN.y, Image.INTERPOLATE_LANCZOS)
	return image


## Saves the screen, or the [param region] of it, as docs/images/<file_name>.png.
func _shot(file_name: String, region := Rect2i()) -> void:
	var image: Image = await _screen()
	if region.has_area():
		image = image.get_region(region)
	_save(image, file_name)


func _save(image: Image, file_name: String) -> void:
	image.save_png(ProjectSettings.globalize_path(OUT_DIR + file_name + ".png"))
	print("captured ", file_name)


func _level() -> Node2D:
	return SceneRouter.current_level()


func _player() -> Player:
	return _level().get_node("Player")


func _platforms() -> TileMapLayer:
	return _level().get_node("Platforms")


func _load_level(id: StringName) -> void:
	SceneRouter.load_level(id)
	await _frames(20)


func _unlock_all_lasers() -> void:
	for color: PaintTiles.PaintColor in LASER_NAMES:
		GameState.unlock_laser(color)


func _row(y: int, from_x: int, to_x: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(from_x, to_x + 1):
		cells.append(Vector2i(x, y))
	return cells


func _paint(cells: Array[Vector2i], color: PaintTiles.PaintColor) -> void:
	var platforms := _platforms()
	for cell in cells:
		var coords := platforms.get_cell_atlas_coords(cell)
		coords.x = color * PaintTiles.BLOCK_SIZE.x + coords.x % PaintTiles.BLOCK_SIZE.x
		var alternative := platforms.get_cell_alternative_tile(cell)
		platforms.set_cell(cell, PaintTiles.SOURCE_ID, coords, alternative)


## Global position of the middle of the top edge of [param cell].
func _cell_top(cell: Vector2i) -> Vector2:
	var platforms := _platforms()
	return platforms.to_global(platforms.map_to_local(cell)) - Vector2(0, 8)


## Adds a camera at [param target] and makes it current. It keeps working while paused.
func _look_at(target: Vector2, zoom := GAME_ZOOM) -> Camera2D:
	var camera := Camera2D.new()
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	camera.zoom = Vector2(zoom, zoom)
	_level().add_child(camera)
	camera.global_position = target
	camera.make_current()
	camera.force_update_scroll()
	return camera


## Saves an annotated map of the current level as docs/images/level<id>_map.png, without the
## HUD. The next level loaded shows the HUD again.
func _map(id: String) -> void:
	_main.get_node("UI").hide()
	var level := _level()
	# The vignette and the dust follow the camera: they would show the seams of the map.
	level.get_node("PostProcess").hide()
	level.get_node("Lighting/Dust").hide()
	var bounds := _tiles_rect(level, ["Landscape", "Platforms"])
	var area := _tiles_rect(level, ["BackLandscape", "Platforms"])
	var markers: Array[Array] = []
	for node in level.get_children():
		if node is not Node2D or node.scene_file_path.is_empty():
			continue
		var kind: String = node.scene_file_path.get_file().get_basename()
		if kind != "out_of_zone":
			area = area.expand(node.global_position)
		var text: String = MARKER_NAMES.get(kind, "")
		if kind == "stand":
			text = "Laser " + LASER_NAMES[node.color]
		if not text.is_empty():
			markers.append([node.global_position, text])
	area = area.grow_individual(56, 96, 56, 56).intersection(bounds)
	area = Rect2(area.position.floor(), area.size.floor())
	var scale := MAP_WIDTH / area.size.x

	markers.sort_custom(func(a: Array, b: Array) -> bool: return a[0].x < b[0].x)
	var placed: Array[Rect2] = []
	for marker in markers:
		_add_marker(level, marker[0], marker[1], scale, area, placed)
	for layer in level.get_node("ParallaxBackground").get_children():
		(layer as ParallaxLayer).motion_scale = Vector2.ONE

	var clear_color := RenderingServer.get_default_clear_color()
	RenderingServer.set_default_clear_color(MAP_BACKGROUND)
	get_tree().paused = true
	var camera := _look_at(Vector2.ZERO, MAP_CAPTURE_ZOOM)
	var map_size := Vector2i(area.size * MAP_CAPTURE_ZOOM)
	var map := Image.create(map_size.x, map_size.y, false, Image.FORMAT_RGB8)
	var step := Vector2i(Vector2(SCREEN) / MAP_CAPTURE_ZOOM)
	for y in range(int(area.position.y), int(area.end.y), step.y):
		for x in range(int(area.position.x), int(area.end.x), step.x):
			camera.global_position = Vector2(x, y) + Vector2(step) / 2
			camera.force_update_scroll()
			await _frames(3)
			var tile: Image = await _screen()
			var at := Vector2i((Vector2(x, y) - area.position) * MAP_CAPTURE_ZOOM)
			map.blit_rect(tile, Rect2i(Vector2i.ZERO, SCREEN), at)
	get_tree().paused = false
	RenderingServer.set_default_clear_color(clear_color)

	map.resize(MAP_WIDTH, roundi(area.size.y * scale), Image.INTERPOLATE_LANCZOS)
	_save(map, "level%s_map" % id)


## Union of the cells used by the tile layers [param layer_names], in global coordinates.
func _tiles_rect(level: Node, layer_names: Array[String]) -> Rect2:
	var rect := Rect2()
	for layer_name in layer_names:
		var layer: TileMapLayer = level.get_node(layer_name)
		var cells := layer.get_used_rect()
		var half_tile := Vector2(layer.tile_set.tile_size) / 2
		var start := layer.to_global(layer.map_to_local(cells.position)) - half_tile
		var end := layer.to_global(layer.map_to_local(cells.end)) - half_tile
		var layer_rect := Rect2(start, end - start)
		rect = layer_rect if rect.size == Vector2.ZERO else rect.merge(layer_rect)
	return rect


## Draws a ring and a label in the level at [param where]. Sizes are divided by
## [param scale], so that they have the wanted size in pixels on the scaled-down map. The label
## goes above or below the ring, where it does not overlap the labels already [param placed].
func _add_marker(
	level: Node, where: Vector2, text: String, scale: float, area: Rect2, placed: Array[Rect2]
) -> void:
	var ring := Line2D.new()
	ring.closed = true
	ring.width = 2.0 / scale
	ring.default_color = MARKER_COLOR
	ring.z_index = RenderingServer.CANVAS_ITEM_Z_MAX
	ring.material = MARKER_MATERIAL
	for i in 32:
		ring.add_point(where + Vector2.from_angle(TAU * i / 32) * 9.0 / scale)
	level.add_child(ring)

	var settings := LabelSettings.new()
	settings.font = FONT
	settings.font_size = roundi(13 / scale)
	settings.font_color = MARKER_TEXT_COLOR
	settings.outline_size = roundi(6 / scale)
	settings.outline_color = Color.BLACK
	var text_size := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, settings.font_size)
	var box := Rect2()
	for offset: float in [-34.0, 14.0, -54.0, 34.0]:
		box = Rect2(
			where.x - text_size.x / 2 - 3 / scale,
			where.y + offset / scale,
			text_size.x + 6 / scale,
			20 / scale
		)
		if (
			area.encloses(box)
			and placed.all(func(other: Rect2) -> bool: return not other.intersects(box))
		):
			break
	placed.append(box)
	var label := Label.new()
	label.text = text
	label.label_settings = settings
	label.position = Vector2(where.x - text_size.x / 2, box.position.y)
	label.z_index = RenderingServer.CANVAS_ITEM_Z_MAX
	label.material = MARKER_MATERIAL
	level.add_child(label)


## Saves the paint tiles of the atlas, one labelled block per color, as
## docs/images/paint_atlas.png.
func _paint_atlas() -> void:
	const ZOOM := 4
	var block_size := Vector2(PaintTiles.BLOCK_SIZE * 16 * ZOOM)
	var colors := PaintTiles.PaintColor.size()
	var size := Vector2i(int(block_size.x) * colors, int(block_size.y) + 40)

	var overlay := CanvasLayer.new()
	overlay.layer = 128
	get_tree().root.add_child(overlay)
	var background := ColorRect.new()
	background.color = Color8(20, 16, 28)
	background.size = size
	overlay.add_child(background)
	var atlas := AtlasTexture.new()
	atlas.atlas = load("res://assets/sprites/env/Tilesetv3.png")
	atlas.region = Rect2(Vector2.ZERO, block_size * Vector2(colors, 1) / ZOOM)
	var tiles := TextureRect.new()
	tiles.texture = atlas
	tiles.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tiles.stretch_mode = TextureRect.STRETCH_SCALE
	tiles.size = block_size * Vector2(colors, 1)
	overlay.add_child(tiles)
	var settings := LabelSettings.new()
	settings.font = FONT
	settings.font_size = 16
	settings.font_color = Color8(255, 235, 120)
	for color in colors:
		var frame := ReferenceRect.new()
		frame.editor_only = false
		frame.border_color = Color8(255, 214, 0)
		frame.border_width = 2
		frame.position = Vector2(color * block_size.x, 0)
		frame.size = block_size
		overlay.add_child(frame)
		var label := Label.new()
		label.text = "%s (%d)" % [PaintTiles.PaintColor.keys()[color], color]
		label.label_settings = settings
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(color * block_size.x, block_size.y + 8)
		label.size = Vector2(block_size.x, 30)
		overlay.add_child(label)
	await _frames(3)
	await _shot("paint_atlas", Rect2i(Vector2i.ZERO, size))
	overlay.queue_free()
