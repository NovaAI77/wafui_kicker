extends Node
# Runs first. If a patch newer than this build is installed, it is laid over the game's own files, then the game starts.
# A patch that stops the game from starting is skipped next time, so a bad one can never lock anybody out.

const DIR := "user://patches"
const TRY := "user://patches/starting.txt"


func _ready() -> void:
	var mine := int(FileAccess.get_file_as_string("res://version.txt"))
	DirAccess.make_dir_recursive_absolute(DIR)
	var bad := FileAccess.get_file_as_string(TRY) if FileAccess.file_exists(TRY) else ""
	if bad != "":
		DirAccess.rename_absolute(DIR + "/" + bad, DIR + "/" + bad + ".broken")
		DirAccess.remove_absolute(TRY)
	var found: Array = Array(DirAccess.get_files_at(DIR)).filter(func(f: String) -> bool: return patch_version(f) > mine)
	found.sort_custom(func(a: String, b: String) -> bool: return patch_version(a) > patch_version(b))
	if not OS.has_feature("editor"):
		# newest first; a damaged file falls through to the one before it
		for f in found:
			var mark := FileAccess.open(TRY, FileAccess.WRITE)
			if mark != null:
				mark.store_string(f)
				mark.close()
			if ProjectSettings.load_resource_pack(DIR + "/" + f, true):
				break
			DirAccess.remove_absolute(TRY)
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")


static func patch_version(file: String) -> int:
	# WaifuBowling-Patch-8.pck -> 8
	if not file.to_lower().begins_with("waifubowling-patch-") or file.get_extension().to_lower() != "pck":
		return -1
	var n := file.get_basename().get_slice("-", 2)
	return int(n) if n.is_valid_int() else -1
