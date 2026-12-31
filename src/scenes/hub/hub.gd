extends Control

var _status_lbl: Label
var _warning_lbl: Label
var _toast_lbl: Label
var _save_menu: Control

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_build_ui()
	if not Game.save_failed.is_connected(_on_save_failed):
		Game.save_failed.connect(_on_save_failed)
	if not Game.state_changed.is_connected(_refresh):
		Game.state_changed.connect(_refresh)
	_refresh()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#18202c")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 18)
	margin.add_child(root_v)

	# Top bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	root_v.add_child(top)

	var title := Label.new()
	title.text = "BOLT TOWN"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color("#ffd166"))
	top.add_child(title)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	var save_btn := _make_nav_button("SaveMenuBtn", "Save / Settings", Color("#4a5568"), _on_open_save_menu)
	save_btn.custom_minimum_size = Vector2(160, 52)
	top.add_child(save_btn)

	# Status bar
	var status_panel := PanelContainer.new()
	var sstyle := StyleBoxFlat.new()
	sstyle.bg_color = Color("#243042")
	sstyle.set_corner_radius_all(8)
	sstyle.set_content_margin_all(14)
	status_panel.add_theme_stylebox_override("panel", sstyle)
	root_v.add_child(status_panel)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 20)
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_panel.add_child(_status_lbl)

	_warning_lbl = Label.new()
	_warning_lbl.add_theme_color_override("font_color", Color("#ff6b6b"))
	_warning_lbl.add_theme_font_size_override("font_size", 18)
	_warning_lbl.visible = false
	root_v.add_child(_warning_lbl)

	# Main destination grid
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(grid)

	grid.add_child(_make_nav_button("GoGarage", "Garage\nWrench, Dyno & Trophies", Color("#d96b27"), func(): Game.go_to("garage")))
	grid.add_child(_make_nav_button("GoStrip", "Drag Strip\nTest Pass & Rivals", Color("#c93b3b"), func(): Game.go_to("strip")))
	grid.add_child(_make_nav_button("GoStore", "Online Store\nNew Parts (Next Day)", Color("#2b7a78"), func(): Game.go_to("store")))
	grid.add_child(_make_nav_button("GoNewspaper", "Morning Paper\nUsed Cars & Haggling", Color("#6c5ce7"), func(): Game.go_to("newspaper")))
	grid.add_child(_make_nav_button("GoRepair", "Repair Bay\nCustomer Jobs ($)", Color("#2e8b57"), func(): Game.go_to("repair")))
	grid.add_child(_make_nav_button("Sleep", "Sleep Until Morning\nDeliver Orders", Color("#3b5998"), on_sleep_pressed))

	_toast_lbl = Label.new()
	_toast_lbl.add_theme_font_size_override("font_size", 18)
	_toast_lbl.add_theme_color_override("font_color", Color("#7bed9f"))
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_v.add_child(_toast_lbl)

	# Save menu overlay
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var save_scene: PackedScene = load("res://src/scenes/ui/save_menu.tscn")
	_save_menu = save_scene.instantiate()
	_save_menu.visible = false
	_save_menu.closed.connect(_refresh)
	center.add_child(_save_menu)

func _make_nav_button(node_name: String, label: String, col: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = label
	b.custom_minimum_size = Vector2(180, 96)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 20)
	var st := StyleBoxFlat.new()
	st.bg_color = col
	st.set_corner_radius_all(12)
	st.set_content_margin_all(12)
	var st_h := st.duplicate()
	st_h.bg_color = col.lightened(0.15)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st_h)
	b.add_theme_stylebox_override("pressed", st_h)
	b.pressed.connect(cb)
	return b

func _refresh() -> void:
	if Game.state == null:
		return
	var s := Game.state
	var car := s.active_car()
	var car_name := car.nickname if car != null else "None"
	var pending_count := s.store.pending.size()
	_status_lbl.text = "%s (Day %d)  %s   |   $%d   |   Rep: %d/10   |   Car: %s   |   Trophies: %d   |   Deliveries: %d" % [
		s.clock.day_name(),
		s.clock.day,
		s.clock.formatted_time(),
		s.money,
		s.reputation,
		car_name,
		s.ladder.trophies.size(),
		pending_count,
	]
	if Game.last_save_warning != "":
		_warning_lbl.text = Game.last_save_warning
		_warning_lbl.visible = true
	else:
		_warning_lbl.visible = false

func on_sleep_pressed() -> void:
	if Game.state == null:
		return
	var delivered := Game.state.advance_to_morning(Game.catalog)
	Game.autosave()
	if delivered.size() > 0:
		_toast_lbl.text = "Good morning! %d part(s) delivered to your inventory." % delivered.size()
	else:
		_toast_lbl.text = "Good morning! Welcome to %s (Day %d)." % [Game.state.clock.day_name(), Game.state.clock.day]
	_refresh()

func _on_open_save_menu() -> void:
	_save_menu.visible = true

func _on_save_failed(msg: String) -> void:
	_warning_lbl.text = msg
	_warning_lbl.visible = true
