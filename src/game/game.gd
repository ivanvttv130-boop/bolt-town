extends Node

signal save_failed(message: String)
signal state_changed

const SCENES := {
	"hub": "res://src/scenes/hub/hub.tscn",
	"garage": "res://src/scenes/garage/garage.tscn",
	"store": "res://src/scenes/store/store.tscn",
	"newspaper": "res://src/scenes/newspaper/newspaper.tscn",
	"repair": "res://src/scenes/repair/repair.tscn",
	"strip": "res://src/scenes/strip/strip.tscn",
}

var catalog: PartCatalog = null
var storage: SaveStorage = null
var state: GameState = null
var last_save_warning: String = ""

func _ready() -> void:
	catalog = PartCatalog.load_default()
	storage = SaveStorage.new(catalog, "user://")
	if not continue_game():
		new_game()

func new_game() -> void:
	if catalog == null:
		catalog = PartCatalog.load_default()
	if storage == null:
		storage = SaveStorage.new(catalog, "user://")
	state = GameState.new_game(catalog)
	last_save_warning = ""
	state_changed.emit()

func continue_game() -> bool:
	if catalog == null:
		catalog = PartCatalog.load_default()
	if storage == null:
		storage = SaveStorage.new(catalog, "user://")
	var res := storage.load()
	if res.ok and res.state != null:
		state = res.state
		last_save_warning = ""
		state_changed.emit()
		return true
	return false

func autosave() -> void:
	if state == null or storage == null:
		return
	var res := storage.save(state)
	if not res.ok:
		last_save_warning = "Saving unavailable"
		save_failed.emit(last_save_warning)
	else:
		last_save_warning = ""

func go_to(scene_name: String) -> void:
	var path: String = SCENES.get(scene_name, "")
	if path == "" or not ResourceLoader.exists(path):
		return
	get_tree().change_scene_to_file(path)

func export_save() -> String:
	if state == null:
		return ""
	return SaveCodec.encode(state)

func import_save(text: String) -> Dictionary:
	var res := SaveCodec.decode(text, catalog)
	if not res.ok:
		return {"ok": false, "error": str(res.error)}
	state = res.state
	autosave()
	state_changed.emit()
	return {"ok": true, "error": ""}
