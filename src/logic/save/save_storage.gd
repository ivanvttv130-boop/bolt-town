class_name SaveStorage
extends RefCounted

const SAVE_FILE := "bolt_town_save.json"
const BACKUP_FILE := "bolt_town_save.bak.json"
const TEMP_FILE := "bolt_town_save.tmp.json"
const PROBE_FILE := ".bolt_town_probe"

var _catalog: PartCatalog
var _base_path: String

func _init(catalog: PartCatalog, base_path: String = "user://") -> void:
	_catalog = catalog
	_base_path = base_path

func _abs_base() -> String:
	return ProjectSettings.globalize_path(_base_path)

func _ensure_dir() -> bool:
	var abs_p := _abs_base()
	if FileAccess.file_exists(abs_p) and not DirAccess.dir_exists_absolute(abs_p):
		return false
	if not DirAccess.dir_exists_absolute(abs_p):
		var err := DirAccess.make_dir_recursive_absolute(abs_p)
		if err != OK:
			return false
	return DirAccess.dir_exists_absolute(abs_p)

func is_available() -> bool:
	if not _ensure_dir():
		return false
	var probe := _base_path.path_join(PROBE_FILE)
	var f := FileAccess.open(probe, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string("ok")
	f.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(probe))
	return true

func save(state: GameState) -> Dictionary:
	if not _ensure_dir():
		return {"ok": false, "error": "Save folder is not writable."}
	var encoded := SaveCodec.encode(state)
	var main_path := _base_path.path_join(SAVE_FILE)
	var bak_path := _base_path.path_join(BACKUP_FILE)
	var tmp_path := _base_path.path_join(TEMP_FILE)

	# Copy previous good save to backup first
	if FileAccess.file_exists(main_path):
		var prev_text := FileAccess.get_file_as_string(main_path)
		var prev_check := SaveCodec.decode(prev_text, _catalog)
		if prev_check.ok:
			var bf := FileAccess.open(bak_path, FileAccess.WRITE)
			if bf != null:
				bf.store_string(prev_text)
				bf.close()

	# Write temp file then rename
	var tf := FileAccess.open(tmp_path, FileAccess.WRITE)
	if tf == null:
		return {"ok": false, "error": "Could not write save file."}
	tf.store_string(encoded)
	tf.close()

	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var abs_main := ProjectSettings.globalize_path(main_path)
	if FileAccess.file_exists(main_path):
		DirAccess.remove_absolute(abs_main)
	var ren_err := DirAccess.rename_absolute(abs_tmp, abs_main)
	if ren_err != OK:
		return {"ok": false, "error": "Could not finalize save file."}
	return {"ok": true, "error": ""}

func load() -> Dictionary:
	var main_path := _base_path.path_join(SAVE_FILE)
	var bak_path := _base_path.path_join(BACKUP_FILE)
	var last_error := "No save file found."

	if FileAccess.file_exists(main_path):
		var text := FileAccess.get_file_as_string(main_path)
		var res := SaveCodec.decode(text, _catalog)
		if res.ok:
			return {"ok": true, "state": res.state, "source": "save", "error": ""}
		last_error = res.error

	if FileAccess.file_exists(bak_path):
		var bak_text := FileAccess.get_file_as_string(bak_path)
		var bak_res := SaveCodec.decode(bak_text, _catalog)
		if bak_res.ok:
			return {"ok": true, "state": bak_res.state, "source": "backup", "error": ""}
		last_error = bak_res.error

	return {"ok": false, "state": null, "source": "none", "error": last_error}
