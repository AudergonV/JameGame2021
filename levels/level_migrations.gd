class_name LevelMigrations
## Brings the data of a level file from an older version of the format to the current one,
## [constant LevelFile.FORMAT_VERSION], one version after the other.
##
## To change the format: raise [constant LevelFile.FORMAT_VERSION], add to [method get_steps] a
## function that turns the data of the previous version into the data of the new one, and
## describe the new version in docs/LEVEL_FORMAT.md. The files of the older versions keep
## loading. tools/import_level.gd then tools/export_level.gd rewrite a file in the new version.

## The migrations, in order: the one at index [code]i[/code] takes the data of version
## [code]i + 1[/code] and returns the data of version [code]i + 2[/code].
var steps := get_steps()
## Version the data is brought to.
var version := LevelFile.FORMAT_VERSION


## The migrations of the game.
static func get_steps() -> Array[Callable]:
	return [_to_version_2, _to_version_3, _to_version_4]


## [param data] brought to [member version], or [param data] itself if it is not older or if
## its version is not a known one: [LevelValidator] then reports it. [param data] is not changed.
func migrate(data: Dictionary) -> Dictionary:
	var from: Variant = data.get("format_version")
	if not (from is float or from is int) or from != floorf(from):
		return data
	if from < 1 or from >= version or version - 1 > steps.size():
		return data
	var migrated := data.duplicate(true)
	for step in range(int(from), version):
		migrated = steps[step - 1].call(migrated)
		migrated.format_version = step + 1
	return migrated


## Version 2 added the type of entity [code]blotter[/code]: the files of version 1 have none, and
## nothing in them changes.
static func _to_version_2(data: Dictionary) -> Dictionary:
	return data


## Version 3 added the types [code]mirror[/code], [code]glass[/code] and [code]mural[/code], and
## the [code]hold[/code] time of a [code]floor_switch[/code]: the files of version 2 have none, and
## nothing in them changes.
static func _to_version_3(data: Dictionary) -> Dictionary:
	return data


## Version 4 added the type [code]facet[/code]: the files of version 3 have none, and nothing in
## them changes.
static func _to_version_4(data: Dictionary) -> Dictionary:
	return data
