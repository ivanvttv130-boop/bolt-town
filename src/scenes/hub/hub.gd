extends Control

var _status_lbl: Label
var _warning_lbl: Label
var _toast_lbl: Label
var _save_menu: Control
var _tiles: Array[Button] = []

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_build_ui()
	_update_tile_fonts()
	get_viewport().size_changed.connect(_update_tile_fonts)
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
	save_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	save_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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

	grid.add_child(_make_nav_button("GoGarage", "Garage\nWrench, Dyno & Trophies", Color("#d96b27"), func(): Game.go_to("garage"), "res://assets/ui/hub/tile_garage.jpg"))
	grid.add_child(_make_nav_button("GoStrip", "Drag Strip\nTest Pass & Rivals", Color("#c93b3b"), func(): Game.go_to("strip"), "res://assets/ui/hub/tile_strip.jpg"))
	grid.add_child(_make_nav_button("GoStore", "Online Store\nNew Parts (Next Day)", Color("#2b7a78"), func(): Game.go_to("store"), "res://assets/ui/hub/tile_store.jpg"))
	grid.add_child(_make_nav_button("GoNewspaper", "Morning Paper\nUsed Cars & Haggling", Color("#6c5ce7"), func(): Game.go_to("newspaper"), "res://assets/ui/hub/tile_paper.jpg"))
	grid.add_child(_make_nav_button("GoRepair", "Repair Bay\nCustomer Jobs ($)", Color("#2e8b57"), func(): Game.go_to("repair"), "res://assets/ui/hub/tile_repair.jpg"))
	grid.add_child(_make_nav_button("Sleep", "Sleep Until Morning\nDeliver Orders", Color("#3b5998"), on_sleep_pressed, "res://assets/ui/hub/tile_sleep.jpg"))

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

func _make_nav_button(node_name: String, label: String, col: Color, cb: Callable, texture_path: String = "") -> Button:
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
	if texture_path != "":
		_add_tile_art(b, label, col, texture_path)
	return b

func _add_tile_art(b: Button, label: String, col: Color, texture_path: String) -> void:
	var parts := label.split("\n", true, 1)
	b.text = ""
	b.accessibility_name = parts[0]
	b.accessibility_description = parts[1] if parts.size() > 1 else ""
	b.clip_contents = true
	b.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW

	for state_name in ["normal", "hover", "pressed", "hover_pressed"]:
		var style: StyleBoxFlat = (b.get_theme_stylebox("normal") as StyleBoxFlat).duplicate()
		style.bg_color = col.darkened(0.3)
		style.border_color = col.lightened(0.3) if state_name != "normal" else col
		style.set_border_width_all(3)
		style.set_content_margin_all(0)
		b.add_theme_stylebox_override(state_name, style)

	var img := TextureRect.new()
	img.name = "TileImage"
	img.texture = load(texture_path)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	b.add_child(img)

	var bar := PanelContainer.new()
	bar.name = "LabelBar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	var dark := col.darkened(0.62)
	dark.a = 0.88
	st.bg_color = dark
	st.border_color = col
	st.border_width_top = 4
	st.corner_radius_bottom_left = 9
	st.corner_radius_bottom_right = 9
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 12
	st.content_margin_bottom = 12
	bar.add_theme_stylebox_override("panel", st)
	b.add_child(bar)
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = 3
	bar.offset_right = -3
	bar.offset_top = -4
	bar.offset_bottom = -3
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var text_box := VBoxContainer.new()
	text_box.name = "Text"
	text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_box.alignment = BoxContainer.ALIGNMENT_CENTER
	text_box.add_theme_constant_override("separation", 4)
	bar.add_child(text_box)

	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.7

	for i in range(2):
		var l := Label.new()
		l.name = "Title" if i == 0 else "Subtitle"
		l.add_theme_constant_override("line_spacing", 0)
		l.text = parts[i] if i < parts.size() else ""
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_size_override("font_size", 40 if i == 0 else 22)
		l.add_theme_color_override("font_color", Color.WHITE if i == 0 else Color("#f2f2f2"))
		if i == 0:
			l.add_theme_font_override("font", bold)
		text_box.add_child(l)
	b.add_to_group("hub_picture_tiles")
	_tiles.append(b)

	b.button_down.connect(func(): img.modulate = Color(0.75, 0.75, 0.75))
	b.button_up.connect(func(): img.modulate = Color.WHITE)

func _update_tile_fonts() -> void:
	var portrait := get_viewport_rect().size.y > get_viewport_rect().size.x
	for b in _tiles:
		var title: Label = b.get_node("LabelBar/Text/Title")
		var sub: Label = b.get_node("LabelBar/Text/Subtitle")
		title.add_theme_font_size_override("font_size", 46 if portrait else 40)
		sub.add_theme_font_size_override("font_size", 30 if portrait else 22)
		var bar: PanelContainer = b.get_node("LabelBar")
		var st: StyleBoxFlat = bar.get_theme_stylebox("panel")
		st.content_margin_top = 12 if portrait else 4
		st.content_margin_bottom = 12 if portrait else 4
		var box: VBoxContainer = b.get_node("LabelBar/Text")
		box.add_theme_constant_override("separation", 4 if portrait else 0)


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
