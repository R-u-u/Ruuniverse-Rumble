extends RefCounted

const Schema = preload("res://player/schema.gd")
var path: String
var backup: String
var expected := ""
var diagnostic := ""
var locked := true


func _init(directory: String):
	path = directory.path_join("profile.json")
	backup = path + ".bak"


func read(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {"error": "Missing", "missing": true}
	var handle := FileAccess.open(file, FileAccess.READ)
	if not handle:
		return {"error": "Unreadable file", "incompatible": true}
	var raw := handle.get_as_text()
	handle.close()
	var result := Schema.decode(raw)
	result.raw = raw
	return result


func archive(file: String) -> bool:
	var dest := file + ".preserved-" + Schema.uid()
	return (
		DirAccess.copy_absolute(file, dest) == OK
		and FileAccess.get_sha256(file) == FileAccess.get_sha256(dest)
	)


func replace(file: String, text: String) -> bool:
	var temp := file + ".tmp"
	var handle := FileAccess.open(temp, FileAccess.WRITE)
	if not handle:
		return false
	handle.store_string(text)
	handle.flush()
	var ok := handle.get_error() == OK
	handle.close()
	if not ok or FileAccess.get_file_as_string(temp) != text:
		return false
	return DirAccess.rename_absolute(temp, file) == OK


func fingerprint() -> String:
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "missing"


func write(p: Dictionary, rotate := true) -> bool:
	if locked or expected != fingerprint():
		diagnostic = "Save blocked. File changed or protected. Reload before editing."
		return false
	var text := JSON.stringify(p, "  ", true, true) + "\n"
	if not Schema.decode(text).has("data"):
		diagnostic = "Invalid profile. No changes saved."
		return false
	if rotate and FileAccess.file_exists(path):
		var old := read(path)
		if not old.has("data"):
			diagnostic = "Invalid save preserved. Reload to recover."
			return false
		if FileAccess.file_exists(backup) and not read(backup).has("data"):
			if not archive(backup):
				diagnostic = "Could not preserve backup."
				return false
			push_warning("Invalid backup archived beside " + backup + " before rotation.")
		if not replace(backup, old.raw):
			diagnostic = "Backup write failed. Original unchanged."
			return false
	if not replace(path, text):
		diagnostic = "Save failed. Check disk space and permissions."
		return false
	expected = fingerprint()
	return true


func load_profile() -> Dictionary:
	locked = true
	diagnostic = ""
	expected = fingerprint()
	var primary := read(path)
	var result := primary
	var recovering := false
	if not primary.has("data"):
		diagnostic = primary.error + ". Original protected."
		if primary.get("incompatible", false):
			return {}
		result = read(backup)
		if primary.get("missing", false) and result.get("missing", false):
			diagnostic = "Created a new local profile."
			result = {"data": Schema.starter(), "migrated": false}
		elif not result.has("data"):
			diagnostic += " Backup: " + result.error + ". Read-only."
			return {}
		else:
			if not primary.get("missing", false) and not archive(path):
				diagnostic = "Could not archive invalid file. Read-only."
				return {}
			recovering = true
			diagnostic = primary.error + ". Restored backup. Existing invalid file preserved."
	locked = false
	if result.migrated:
		diagnostic += " Migrated v1 to v2."
	if recovering or result.migrated or primary.get("missing", false):
		if not write(result.data, not recovering):
			locked = true
			return {}
	return result.data
