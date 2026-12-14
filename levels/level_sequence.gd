class_name LevelSequence
extends Resource
## The levels, in the order the player goes through them.
##
## A teleporter sends the player to the next level of the sequence, or to the level it names.

@export var levels: Array[LevelEntry] = []


## The identifier of the first level.
func first_id() -> StringName:
	return levels[0].id if not levels.is_empty() else &""


func has_level(id: StringName) -> bool:
	return _index_of(id) >= 0


## The scene of the level [param id], or null if the sequence has no such level.
func get_scene(id: StringName) -> PackedScene:
	var index := _index_of(id)
	return levels[index].scene if index >= 0 else null


## The identifier of the level after [param id], or an empty one after the last level.
func next_id(id: StringName) -> StringName:
	var index := _index_of(id)
	if index < 0 or index + 1 >= levels.size():
		return &""
	return levels[index + 1].id


## The identifier of the level whose scene is the file [param path], or an empty one.
func find_id(path: String) -> StringName:
	for entry in levels:
		if entry and entry.scene and entry.scene.resource_path == path:
			return entry.id
	return &""


## Describes what is wrong in the sequence: empty entries, missing or repeated identifiers,
## missing scenes.
func get_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	var seen: Dictionary[StringName, bool] = {}
	for i in levels.size():
		var entry := levels[i]
		if entry == null:
			problems.append("entry %d is empty" % i)
			continue
		if entry.id.is_empty():
			problems.append("entry %d has no identifier" % i)
		elif seen.has(entry.id):
			problems.append("identifier %s is repeated" % entry.id)
		seen[entry.id] = true
		if entry.scene == null:
			problems.append("entry %d has no scene" % i)
	return problems


func _index_of(id: StringName) -> int:
	for i in levels.size():
		if levels[i] and levels[i].id == id:
			return i
	return -1
