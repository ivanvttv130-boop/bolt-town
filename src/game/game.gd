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

var _scale_timer: float = 0.0
var _applying_scale: bool = false

func _ready() -> void:
	var tree := get_tree()
	var shared: Theme = load(ResponsiveUI.THEME_PATH)
	(shared.get_font("font", "TitleLabel") as FontVariation).base_font = ThemeDB.fallback_font
	tree.root.theme = shared
	tree.node_added.connect(_on_node_added)
	tree.root.size_changed.connect(_adapt_to_screen)
	_adapt_to_screen()
	_adapt_to_screen.call_deferred()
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

func _on_node_added(n: Node) -> void:
	if n is Control:
		_apply_control.call_deferred(n.get_instance_id())

func _apply_control(id: int) -> void:
	if is_instance_id_valid(id):
		var obj := instance_from_id(id)
		if obj is Control and (obj as Control).is_inside_tree():
			ResponsiveUI.apply_control(obj)

func _process(delta: float) -> void:
	_scale_timer += delta
	if _scale_timer >= 0.75:
		_scale_timer = 0.0
		_adapt_to_screen()

func _adapt_to_screen() -> void:
	if _applying_scale:
		return
	var w := get_tree().root
	var css := Vector2(w.size)
	if OS.has_feature("web"):
		var raw = JavaScriptBridge.eval("(function(){var c=document.querySelector('canvas');if(!c)return '';var r=c.getBoundingClientRect();return r.width+','+r.height+','+(window.devicePixelRatio||1);})()")
		var parts := str(raw).split(",") if raw != null else PackedStringArray()
		if parts.size() == 3 and float(parts[0]) > 0.0 and float(parts[1]) > 0.0:
			css = Vector2(float(parts[0]), float(parts[1]))
		else:
			var ratio := maxf(1.0, DisplayServer.screen_get_scale())
			css /= ratio
	elif DisplayServer.get_name() == "headless":
		return
	elif OS.has_feature("mobile"):
		var dpi := float(DisplayServer.screen_get_dpi())
		var native_scale := DisplayServer.screen_get_scale()
		if native_scale > 1.0:
			css /= native_scale
		elif dpi > 0.0:
			css /= maxf(1.0, dpi / 160.0)
	else:
		var desktop_scale := DisplayServer.screen_get_scale()
		if desktop_scale > 1.0:
			css /= desktop_scale
	if css.x < 1.0 or css.y < 1.0:
		return
	var logical := ResponsiveUI.logical_size(css)
	if w.content_scale_size != logical:
		_applying_scale = true
		w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		w.content_scale_size = logical
		_applying_scale = false

