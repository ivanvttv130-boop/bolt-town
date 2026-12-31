extends PanelContainer

signal closed

var _status_label: Label
var _hints_check: CheckButton
var _paste_box: TextEdit
var _import_panel: VBoxContainer
var _js_callback = null

func _ready() -> void:
	custom_minimum_size = Vector2(460, 360)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#1d232e")
	style.border_color = Color("#f0a830")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16)
	add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	var title := Label.new()
	title.text = "Save & Settings"
	title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)

	_hints_check = CheckButton.new()
	_hints_check.text = "Garage Bolt Hints"
	_hints_check.custom_minimum_size = Vector2(200, 48)
	_hints_check.button_pressed = Game.state.hints_enabled if Game.state != null else true
	_hints_check.toggled.connect(_on_hints_toggled)
	vbox.add_child(_hints_check)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vbox.add_child(row)

	var save_btn := _make_btn("Save Now", _on_save_now)
	var exp_btn := _make_btn("Export Save", _on_export)
	var imp_btn := _make_btn("Import Save", _on_import_toggle)
	row.add_child(save_btn)
	row.add_child(exp_btn)
	row.add_child(imp_btn)

	_import_panel = VBoxContainer.new()
	_import_panel.visible = false
	_import_panel.add_theme_constant_override("separation", 6)
	vbox.add_child(_import_panel)

	var hint_lbl := Label.new()
	hint_lbl.text = "Paste exported save JSON below, then tap Apply Import:"
	_import_panel.add_child(hint_lbl)

	_paste_box = TextEdit.new()
	_paste_box.custom_minimum_size = Vector2(400, 100)
	_import_panel.add_child(_paste_box)

	var apply_btn := _make_btn("Apply Import", _on_apply_paste_import)
	_import_panel.add_child(apply_btn)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_status_label)

	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 8)
	vbox.add_child(bottom_row)

	var new_btn := _make_btn("New Game", _on_new_game)
	var close_btn := _make_btn("Close", _on_close)
	bottom_row.add_child(new_btn)
	bottom_row.add_child(close_btn)

func _make_btn(label: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(120, 48)
	b.pressed.connect(cb)
	return b

func _on_hints_toggled(pressed: bool) -> void:
	if Game.state != null:
		Game.state.hints_enabled = pressed
		Game.autosave()
		_status_label.text = "Hints %s." % ("ON" if pressed else "OFF")

func _on_save_now() -> void:
	Game.autosave()
	if Game.last_save_warning != "":
		_status_label.text = Game.last_save_warning
	else:
		_status_label.text = "Game saved!"

func _on_export() -> void:
	var data := Game.export_save()
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(data.to_utf8_buffer(), "bolt_town_save.json", "application/json")
		_status_label.text = "Downloaded bolt_town_save.json."
	else:
		var path := "user://bolt_town_export.json"
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f != null:
			f.store_string(data)
			f.close()
			_status_label.text = "Exported to %s" % path
		else:
			_status_label.text = "Export failed."

func _on_import_toggle() -> void:
	if OS.has_feature("web"):
		_trigger_web_file_import()
	else:
		_import_panel.visible = not _import_panel.visible

func _trigger_web_file_import() -> void:
	_js_callback = JavaScriptBridge.create_callback(_on_web_file_loaded)
	var win = JavaScriptBridge.get_interface("window")
	win._boltTownImportCb = _js_callback
	JavaScriptBridge.eval("""
		(function(){
			var inp = document.createElement('input');
			inp.type = 'file';
			inp.accept = '.json,application/json';
			inp.onchange = function(e) {
				var file = e.target.files[0];
				if (!file) return;
				var r = new FileReader();
				r.onload = function() { window._boltTownImportCb(String(r.result)); };
				r.readAsText(file);
			};
			inp.click();
		})();
	""")

func _on_web_file_loaded(args: Array) -> void:
	if args.is_empty():
		return
	var res := Game.import_save(str(args[0]))
	if res.ok:
		_status_label.text = "Save imported!"
	else:
		_status_label.text = "Import rejected: %s" % res.error

func _on_apply_paste_import() -> void:
	var res := Game.import_save(_paste_box.text)
	if res.ok:
		_status_label.text = "Save imported!"
		_import_panel.visible = false
	else:
		_status_label.text = "Import rejected: %s" % res.error

func _on_new_game() -> void:
	Game.new_game()
	Game.autosave()
	_status_label.text = "Started a fresh game!"

func _on_close() -> void:
	visible = false
	closed.emit()
