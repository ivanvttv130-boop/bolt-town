extends Node3D

var car_visual: CarVisual = null
var selected_slot: String = "carburettor"
var last_message: String = ""
var current_hint: Dictionary = {}
var customer_assembly: CarAssembly = null

var _cam: GarageCamera
var _router: InputRouter
var _dyno_panel: DynoPanel
var _manual_panel: ManualPanel
var _msg_lbl: Label
var _hint_lbl: Label
var _trophy_lbl: Label
var _header_lbl: Label
var _jack_btn: Button
var _hint_btn: Button
var _bolts_box: VBoxContainer
var _bench_box: VBoxContainer
var _car_picker: OptionButton
var _back_btn: Button

func _ready() -> void:
	_setup_3d_scene()
	_router = InputRouter.new()
	add_child(_router)
	_router.drag.connect(_on_drag)
	_router.pinch.connect(_on_pinch)
	_router.tap.connect(_on_tap)
	_build_ui()
	_load_current_car()
	_refresh_ui()
	_focus_selected()

func set_customer_assembly(a: CarAssembly) -> void:
	customer_assembly = a
	if is_inside_tree():
		_load_current_car()
		_refresh_ui()
		if _back_btn != null:
			_back_btn.visible = false
		if _car_picker != null:
			_car_picker.visible = false
		_focus_selected()
		_layout_ui()

func _active_assembly() -> CarAssembly:
	if customer_assembly != null:
		return customer_assembly
	if Game.state == null or Game.state.active_car() == null:
		return null
	return Game.state.active_car().assembly

var _ui_root: Control
var _top_panel: PanelContainer
var _top_row: BoxContainer
var _top_tools: HBoxContainer
var _left_panel: PanelContainer
var _right_panel: PanelContainer
var _bottom: PanelContainer
var _tabs: HBoxContainer
var _tab_buttons: Array[Button] = []
var _mobile_tab: int = 2
var markers: GarageMarkers = null
var _overview: bool = false
var _part_picker: OptionButton
var _action_btn: Button
var _bottom_bar: HBoxContainer
var _details_lbl: Label
var _bolt_entries: VBoxContainer
var _bolt_toggle: Button
var _bolt_list_open: bool = false
var _blank_arrow: Texture2D = null
var _floaters: Array[Dictionary] = []
var _toast_time: float = 0.0
var _toast_message: String = ""
var _remove_modes: Dictionary = {}
const SLOT_NAMES := {
	"carburettor": "Carburettor",
	"intake_manifold": "Intake Manifold",
	"tyre_fl": "Front Left Tyre",
	"tyre_fr": "Front Right Tyre",
	"tyre_rl": "Rear Left Tyre",
	"tyre_rr": "Rear Right Tyre"
}

func _setup_3d_scene() -> void:
	SceneDecor.garage(self)
	_cam = GarageCamera.new()
	add_child(_cam)
	_cam.make_current()

var _layout_signature: Vector4 = Vector4.ZERO

func _process(_delta: float) -> void:
	if _top_panel != null and _bottom != null:
		var vs := get_viewport().get_visible_rect().size
		var sig := Vector4(_top_panel.get_combined_minimum_size().y, _bottom.get_combined_minimum_size().y, vs.x, vs.y)
		if sig != _layout_signature:
			_layout_signature = sig
			_queue_layout()
	SceneDecor.update_garage_walls(self, _cam)
	if _toast_time > 0.0:
		_toast_time -= _delta
		if _toast_time <= 0.0:
			_update_toast()
	for i in range(_floaters.size() - 1, -1, -1):
		var f: Dictionary = _floaters[i]
		f.age += _delta
		var label: Label = f.label
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.reset_size()
		if f.age >= 1.0 or _cam == null:
			label.queue_free()
			_floaters.remove_at(i)
			continue
		var p := _cam.unproject_position(f.world)
		var vp := get_viewport().get_visible_rect().size
		p += Vector2(-label.size.x * 0.5, -48.0 - 55.0 * float(f.age))
		p.x = clampf(p.x, 4.0, maxf(4.0, vp.x - label.size.x - 4.0))
		p.y = clampf(p.y, 4.0, maxf(4.0, vp.y - label.size.y - 4.0))
		label.position = p
		label.modulate.a = clampf((1.0 - float(f.age)) / 0.35, 0.0, 1.0)

func _load_current_car() -> void:
	if car_visual != null:
		car_visual.queue_free()
		car_visual = null
	var a := _active_assembly()
	if a == null:
		return
	car_visual = CarVisual.load_car(a.car_id, Game.catalog)
	add_child(car_visual)
	car_visual.apply_assembly(a)
	_remove_modes.clear()
	markers = GarageMarkers.new()
	markers.setup(car_visual, _cam)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	_ui_root = Control.new()
	_ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui_root)

	_top_panel = PanelContainer.new()
	_top_panel.add_theme_stylebox_override("panel", ResponsiveUI.panel_style(Color("#241c1ae8")))
	_ui_root.add_child(_top_panel)
	var top_v := VBoxContainer.new()
	top_v.add_theme_constant_override("separation", 4)
	_top_panel.add_child(top_v)

	_top_row = BoxContainer.new()
	_top_row.vertical = false
	_top_row.add_theme_constant_override("separation", 8)
	top_v.add_child(_top_row)

	_back_btn = _make_btn("Back to Town", _on_back_pressed)
	_back_btn.set_meta("no_wrap", true)
	_back_btn.autowrap_mode = TextServer.AUTOWRAP_OFF
	_top_row.add_child(_back_btn)

	_header_lbl = Label.new()
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_lbl.size_flags_vertical = Control.SIZE_FILL
	_header_lbl.custom_minimum_size = Vector2(0, 64)
	_header_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	_header_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_header_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	_top_row.add_child(_header_lbl)

	_car_picker = OptionButton.new()
	_car_picker.custom_minimum_size = Vector2(150, 64)
	_car_picker.item_selected.connect(_on_car_picker_selected)
	_top_row.add_child(_car_picker)

	_top_tools = HBoxContainer.new()
	_top_tools.add_theme_constant_override("separation", 8)

	_jack_btn = _make_btn("Jack: DOWN", toggle_jack)
	_top_tools.add_child(_jack_btn)
	_hint_btn = _make_btn("Hints: ON", _on_toggle_hints)
	_top_tools.add_child(_hint_btn)
	for tool_btn in [_jack_btn, _hint_btn]:
		(tool_btn as Button).set_meta("no_wrap", true)
		(tool_btn as Button).autowrap_mode = TextServer.AUTOWRAP_OFF
	_top_row.add_child(_top_tools)

	var lp_st := ResponsiveUI.panel_style(Color("#241c1aed"))
	lp_st.set_content_margin_all(8)

	# Left panel: slot selector + bolt/hose controls
	_left_panel = PanelContainer.new()
	_left_panel.add_theme_stylebox_override("panel", lp_st)
	_ui_root.add_child(_left_panel)
	var left_scroll := ResponsiveUI.vertical_scroll()
	_left_panel.add_child(left_scroll)
	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 8)
	left_scroll.add_child(left_v)

	var slot_lbl := Label.new()
	slot_lbl.text = "Select Part Slot:"
	left_v.add_child(slot_lbl)

	var slot_grid := GridContainer.new()
	slot_grid.columns = 2
	slot_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_grid.add_theme_constant_override("h_separation", 6)
	slot_grid.add_theme_constant_override("v_separation", 6)
	left_v.add_child(slot_grid)

	for slot in PartCatalog.REMOVABLE_SLOTS:
		var short_names := {"tyre_fl": "Front Left Tyre", "tyre_fr": "Front Right Tyre", "tyre_rl": "Rear Left Tyre", "tyre_rr": "Rear Right Tyre"}
		var sb := _make_btn(short_names.get(slot, slot.replace("_", " ").capitalize()), func(): _choose_slot(slot))
		sb.custom_minimum_size = Vector2(64, 64)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_grid.add_child(sb)

	# Keep the selected part's controls close to the top of the drawer.
	_bolts_box = VBoxContainer.new()
	_bolts_box.add_theme_constant_override("separation", 6)
	_bolts_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.add_child(_bolts_box)

	var lift_btn := _make_btn("Lift Part to Bench", lift_selected)
	left_v.add_child(lift_btn)

	# Right panel: dyno, bench/inventory, manual, trophies
	_right_panel = PanelContainer.new()
	_right_panel.add_theme_stylebox_override("panel", lp_st)
	_ui_root.add_child(_right_panel)
	var right_scroll := ResponsiveUI.vertical_scroll()
	_right_panel.add_child(right_scroll)
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 8)
	right_scroll.add_child(right_v)

	var dyno_btn := _make_btn("Run Dyno", func(): run_dyno())
	right_v.add_child(dyno_btn)

	_dyno_panel = DynoPanel.new()
	right_v.add_child(_dyno_panel)

	var bench_lbl := Label.new()
	bench_lbl.text = "Workbench & Matching Inventory:"
	right_v.add_child(bench_lbl)

	_bench_box = VBoxContainer.new()
	_bench_box.add_theme_constant_override("separation", 6)
	_bench_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_child(_bench_box)

	_manual_panel = ManualPanel.new()
	right_v.add_child(_manual_panel)

	_trophy_lbl = Label.new()
	_trophy_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_v.add_child(_trophy_lbl)

	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	_ui_root.add_child(_tabs)
	var names := ["Parts", "Bench", "View Car"]
	for i in range(3):
		var idx := i
		var tab := _make_btn(names[i], func(): _set_mobile_tab(idx))
		tab.custom_minimum_size = Vector2(64, 64)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.toggle_mode = true
		_tabs.add_child(tab)
		_tab_buttons.append(tab)

	# Bottom status & hint bar
	_bottom = PanelContainer.new()
	_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bs := ResponsiveUI.panel_style(Color("#241c1ae8"))
	bs.set_content_margin_all(8)
	_bottom.add_theme_stylebox_override("panel", bs)
	_ui_root.add_child(_bottom)
	var bot := VBoxContainer.new()
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot.add_theme_constant_override("separation", 2)
	_bottom.add_child(bot)

	_hint_lbl = Label.new()
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	bot.add_child(_hint_lbl)

	_msg_lbl = Label.new()
	_msg_lbl.add_theme_color_override("font_color", Color("#a8e6cf"))
	_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot.add_child(_msg_lbl)

	_tabs.visible = false
	_bottom_bar = HBoxContainer.new()
	_bottom_bar.add_theme_constant_override("separation", 6)
	_ui_root.add_child(_bottom_bar)

	_part_picker = OptionButton.new()
	_part_picker.name = "PartPicker"
	_part_picker.custom_minimum_size = Vector2(64, 64)
	_part_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_part_picker.size_flags_stretch_ratio = 2.2
	_part_picker.fit_to_longest_item = false
	for slot in PartCatalog.REMOVABLE_SLOTS:
		_part_picker.add_item(str(SLOT_NAMES[slot]))
	_part_picker.add_item("Whole Car")
	_part_picker.item_selected.connect(_on_part_picker_selected)
	_bottom_bar.add_child(_part_picker)

	_action_btn = _make_btn("Lift", _on_action_pressed)
	_action_btn.name = "PartAction"
	_bottom_bar.add_child(_action_btn)

	var bench_btn := _make_btn("Bench", func(): _toggle_drawer(1))
	bench_btn.name = "BenchDrawer"
	_bottom_bar.add_child(bench_btn)
	var list_btn := _make_btn("More", func(): _toggle_drawer(0))
	list_btn.name = "MoreDrawer"
	_bottom_bar.add_child(list_btn)

	for b in [_back_btn, _part_picker, _action_btn, bench_btn, list_btn, _car_picker]:
		_slim_button(b)

	_header_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_header_lbl.clip_text = true
	_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_details_lbl = Label.new()
	_details_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	var details_parent := _left_panel.get_child(0).get_child(0)
	details_parent.add_child(_details_lbl)
	details_parent.move_child(_details_lbl, 0)

	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.max_lines_visible = 2
	_msg_lbl.max_lines_visible = 2


	get_viewport().size_changed.connect(_layout_ui)
	_layout_ui()
	_layout_ui.call_deferred()

func _slim_button(b: Button) -> void:
	b.set_meta("no_wrap", true)
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.clip_text = b is OptionButton
	b.custom_minimum_size = Vector2(64, 64)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var original := b.get_theme_stylebox(state)
		if original == null:
			var theme_res: Theme = load(ResponsiveUI.THEME_PATH)
			original = theme_res.get_stylebox(state, "Button")
		var st := original.duplicate() as StyleBox
		if st is StyleBoxFlat:
			st.content_margin_left = 6
			st.content_margin_right = 6
			st.content_margin_top = 4
			st.content_margin_bottom = 4
		b.add_theme_stylebox_override(state, st)

func _set_mobile_tab(idx: int) -> void:
	_mobile_tab = idx
	_layout_ui()

func _toggle_drawer(idx: int) -> void:
	_set_mobile_tab(2 if _mobile_tab == idx else idx)

func _move(c: Control, parent: Control, index: int = -1) -> void:
	if c.get_parent() != parent:
		c.get_parent().remove_child(c)
		parent.add_child(c)
	if index >= 0 and c.get_index() != index:
		parent.move_child(c, index)

var _laying_out: bool = false
var _layout_queued: bool = false

func _queue_layout() -> void:
	if not _layout_queued:
		_layout_queued = true
		_run_queued_layout.call_deferred()

func _run_queued_layout() -> void:
	_layout_queued = false
	_layout_ui()

func _layout_ui() -> void:
	if _laying_out or _ui_root == null or not is_inside_tree():
		return
	_laying_out = true
	var s := get_viewport().get_visible_rect().size
	var portrait := s.y > s.x
	var m := 8.0

	# One row: navigation, car and money. Repair Bay supplies its own single row.
	_move(_header_lbl, _top_row, 1)
	_top_row.add_theme_constant_override("separation", 6)
	_back_btn.text = "Back" if s.x < 700.0 else "Back to Town"
	_back_btn.size_flags_horizontal = Control.SIZE_FILL
	_car_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL if s.x < 700.0 else Control.SIZE_FILL
	_car_picker.custom_minimum_size.x = 64.0 if s.x < 700.0 else 150.0
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var top_st := ResponsiveUI.panel_style(Color("#241c1ae8"))
	top_st.set_content_margin_all(0)
	_top_panel.add_theme_stylebox_override("panel", top_st)
	var left_v := _left_panel.get_child(0).get_child(0) as VBoxContainer
	if _top_tools.get_parent() != left_v:
		_move(_top_tools, left_v, 1)
	_jack_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	_top_panel.visible = customer_assembly == null
	var bar_w := s.x - m * 2.0
	var top_w := minf(bar_w, 760.0)
	var top_x := (s.x - top_w) * 0.5
	_top_panel.position = Vector2(top_x, m)
	_top_panel.size = Vector2(top_w, 64.0)
	_top_panel.reset_size()
	_top_panel.size = Vector2(top_w, 64.0)
	var top_end := m + 64.0

	var bottom_w := minf(bar_w, 760.0)
	var bottom_x := (s.x - bottom_w) * 0.5
	var bottom_y := s.y - m - 64.0
	if _bottom_bar != null:
		ResponsiveUI.place(_bottom_bar, bottom_x, bottom_y, bottom_w, 64.0)
	_tabs.visible = false

	_update_toast()
	var bh := _toast_height(bottom_w)
	_bottom.size = Vector2(bottom_w, 0)
	ResponsiveUI.place(_bottom, bottom_x, bottom_y - bh - 6.0, bottom_w, bh)

	_left_panel.visible = _mobile_tab == 0
	_right_panel.visible = _mobile_tab == 1
	if _mobile_tab != 2:
		var drawer := _left_panel if _mobile_tab == 0 else _right_panel
		if portrait or s.x < 700.0:
			var available := bottom_y - top_end - 12.0
			var drawer_h := minf(available, maxf(180.0, s.y * 0.52))
			ResponsiveUI.place(drawer, bottom_x, bottom_y - 6.0 - drawer_h, bottom_w, drawer_h)
		else:
			var dw := minf(420.0, s.x * 0.42)
			ResponsiveUI.place(drawer, s.x - m - dw, top_end + 6.0, dw, bottom_y - top_end - 12.0)
		drawer.move_to_front()
		_bottom.visible = false

	if _cam != null:
		var visible_bottom := bottom_y - (bh + 6.0 if _bottom.visible else 0.0)
		var center := (top_end + visible_bottom) * 0.5
		_cam.set_framing(1.65 if portrait else 1.0, 0.5 - center / s.y)
	if _part_picker != null:
		var short := {"carburettor": "Carburettor", "intake_manifold": "Intake", "tyre_fl": "Front Left", "tyre_fr": "Front Right", "tyre_rl": "Rear Left", "tyre_rr": "Rear Right"}
		for i in range(PartCatalog.REMOVABLE_SLOTS.size()):
			var slot: String = PartCatalog.REMOVABLE_SLOTS[i]
			_part_picker.set_item_text(i, str(short[slot]) if s.x < 420.0 else str(SLOT_NAMES[slot]))
		if s.x < 420.0:
			if _blank_arrow == null:
				_blank_arrow = ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))
			_part_picker.add_theme_icon_override("arrow", _blank_arrow)
			_part_picker.add_theme_constant_override("h_separation", 0)
		else:
			_part_picker.remove_theme_icon_override("arrow")
			_part_picker.remove_theme_constant_override("h_separation")
	_refresh_header()
	_laying_out = false

func _make_btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(64, 64)
	b.pressed.connect(cb)
	return b

func select_slot(slot: String) -> void:
	selected_slot = slot
	_overview = false
	_mobile_tab = 2
	if _manual_panel != null:
		_manual_panel.show_for_slot(slot)
	_focus_selected()
	_refresh_ui()
	_layout_ui()

func _on_part_picker_selected(idx: int) -> void:
	if idx >= PartCatalog.REMOVABLE_SLOTS.size():
		_show_whole_car()
	else:
		_choose_slot(PartCatalog.REMOVABLE_SLOTS[idx])

func _choose_slot(slot: String) -> void:
	var a := _active_assembly()
	if a != null and PartCatalog.TYRE_SLOTS.has(slot) and not a.jack_raised:
		a.jack_raised = true
		selected_slot = slot
		last_message = "Jack raised."
		_after_change()
	select_slot(slot)

func _focus_selected() -> void:
	if car_visual == null or _cam == null or markers == null:
		return
	if _overview:
		return
	var c := markers.centre(selected_slot)
	var b: AABB = markers.part_bounds[selected_slot]
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(1.0, vp.y)
	var half_v := tan(deg_to_rad(_cam.fov) * 0.5)
	var half_h := half_v * aspect
	if PartCatalog.TYRE_SLOTS.has(selected_slot):
		var side := -1.0 if b.get_center().x < 0.0 else 1.0
		var radius := maxf(b.size.y, b.size.z) * 0.5
		var dist := maxf(1.0, (radius + 0.18) / minf(half_h, half_v * 0.65))
		_cam.focus_on(c + Vector3(side * b.size.x * 0.5, 0, 0), dist, side * PI * 0.5, 0.16)
	else:
		var points: Array[Vector3] = []
		for mk in markers.markers:
			if mk.slot == selected_slot:
				points.append((mk.holder as Node3D).global_position)
		if not points.is_empty():
			var avg := Vector3.ZERO
			for p in points:
				avg += p
			c = avg / float(points.size())
		var extent := maxf(b.size.x, b.size.z) * 0.5
		for p in points:
			extent = maxf(extent, absf(p.x - c.x) + 0.09)
			extent = maxf(extent, absf(p.z - c.z) + 0.09)
		var dist := maxf(0.85, (extent + 0.06) / minf(half_h, half_v * 0.65))
		_cam.focus_on(c, dist, -0.28 if selected_slot == "carburettor" else -0.38, 1.16)

func _show_whole_car() -> void:
	_overview = true
	_mobile_tab = 2
	_cam.show_whole_car()
	_refresh_ui()
	_layout_ui()

func tap_bolt(slot: String, index: int) -> void:
	var a := _active_assembly()
	if a == null:
		return
	var blockers := a.blockers_for(slot)
	if blockers.size() > 0:
		last_message = "Take the %s off first." % blockers[0].replace("_", " ")
		_refresh_ui()
		return
	var ip: InstalledPart = a.slots.get(slot, null)
	if ip == null or index < 0 or index >= ip.fasteners_tight.size():
		return
	var was_tight: bool = ip.fasteners_tight[index]
	if was_tight:
		a.loosen_fastener(slot, index)
		last_message = "Loosened %s bolt %d." % [slot.replace("_", " "), index + 1]
	else:
		a.tighten_fastener(slot, index)
		last_message = "Tightened %s bolt %d." % [slot.replace("_", " "), index + 1]
	_remove_modes[slot] = was_tight
	_after_change()
	if markers != null:
		markers.animate(slot, index)
		_float_label(markers.find_marker(slot, index), "Bolt %d %s" % [index + 1, "loose" if was_tight else "tight"])

func tap_connection(slot: String, connection_id: String) -> void:
	var a := _active_assembly()
	if a == null:
		return
	var blockers := a.blockers_for(slot)
	if blockers.size() > 0:
		last_message = "Take the %s off first." % blockers[0].replace("_", " ")
		_refresh_ui()
		return
	var ip: InstalledPart = a.slots.get(slot, null)
	if ip == null or not ip.connections_made.has(connection_id):
		return
	if ip.connections_made[connection_id]:
		a.disconnect_line(slot, connection_id)
		last_message = "Unplugged %s." % connection_id.replace("_", " ")
	else:
		a.connect_line(slot, connection_id)
		last_message = "Connected %s." % connection_id.replace("_", " ")
	var connected := bool(ip.connections_made[connection_id])
	_remove_modes[slot] = not connected
	_after_change()
	if markers != null:
		markers.animate(slot, -1, connection_id)
		_float_label(markers.find_marker(slot, -1, connection_id), ("Connected " if connected else "Unplugged ") + connection_id.replace("_", " "))

func lift_selected() -> void:
	var a := _active_assembly()
	if a == null:
		return
	var blockers := a.blockers_for(selected_slot)
	if blockers.size() > 0:
		last_message = "Take the %s off first." % blockers[0].replace("_", " ")
		_refresh_ui()
		return
	if PartCatalog.TYRE_SLOTS.has(selected_slot) and not a.jack_raised:
		last_message = "Raise the jack before lifting a tyre."
		_refresh_ui()
		return
	var lifted := a.lift_part(selected_slot)
	if lifted == null:
		last_message = "Loosen all bolts and unplug all lines before lifting."
		_refresh_ui()
		return
	if Game.state != null:
		Game.state.clock.advance_hours(0.25)
	last_message = "Lifted %s onto the workbench." % selected_slot.replace("_", " ")
	_after_change()
	if markers != null:
		markers.animate_remove(selected_slot, Vector3(-1.65, 1.15, -3.9))

func fit_part(uid: int, slot: String) -> void:
	var a := _active_assembly()
	if a == null:
		return
	# If part is in inventory, move to bench first so CarAssembly.place_part can place it cleanly
	var from_inv := false
	var inv_part: InstalledPart = null
	if customer_assembly == null and Game.state != null:
		inv_part = Game.state.inventory.take(uid)
		if inv_part != null:
			from_inv = true
			a.bench.append(inv_part)

	var ok := a.place_part(slot, uid)
	if not ok:
		if from_inv and inv_part != null:
			a.take_from_bench(inv_part.uid)
			Game.state.inventory.add(inv_part)
		last_message = "Cannot fit that part into %s right now." % slot.replace("_", " ")
		_refresh_ui()
		return

	if Game.state != null:
		Game.state.clock.advance_hours(0.25)
	last_message = "Fitted part into %s. Tighten all bolts and connect lines!" % slot.replace("_", " ")
	_remove_modes[slot] = false
	var changed := selected_slot != slot or _overview
	selected_slot = slot
	_overview = false
	_mobile_tab = 2
	_after_change()
	if markers != null:
		markers.animate_fit(slot)
	if changed:
		_focus_selected()
	_layout_ui()

func toggle_jack() -> void:
	var a := _active_assembly()
	if a == null:
		return
	a.jack_raised = not a.jack_raised
	last_message = "Jack %s." % ("RAISED" if a.jack_raised else "LOWERED")
	_after_change()
	_focus_selected()

func run_dyno() -> Dictionary:
	var a := _active_assembly()
	if a == null:
		return {"hp": 0.0, "et": 0.0, "symptoms": []}
	var syms := SymptomChecker.check(a, Game.catalog)
	var setup := CarSetup.from_assembly(a, Game.catalog)
	var hp := setup.hp
	var et := PerformanceModel.estimate_quarter_mile(a, Game.catalog) if setup.runnable else 0.0
	var res := {"hp": hp, "et": et, "symptoms": syms}
	if _dyno_panel != null:
		_dyno_panel.show_result(res)
	return res

func select_car(uid: int) -> void:
	if Game.state == null or customer_assembly != null:
		return
	flush_bench_to_inventory()
	Game.state.active_car_uid = uid
	_load_current_car()
	Game.autosave()
	_focus_selected()
	_refresh_ui()

func repair_part(uid: int) -> bool:
	var a := _active_assembly()
	if a == null or Game.state == null:
		return false
	var target: InstalledPart = null
	for slot in a.slots:
		var ip: InstalledPart = a.slots[slot]
		if ip != null and ip.uid == uid:
			target = ip
			break
	if target == null:
		for ip in a.bench:
			if ip.uid == uid:
				target = ip
				break
	if target == null:
		target = Game.state.inventory.find(uid)
	if target == null:
		return false
	var cost := WearModel.repair_cost(target)
	if Game.state.money < cost:
		last_message = "Need $%d to repair this part." % cost
		_refresh_ui()
		return false
	Game.state.money -= cost
	WearModel.repair(target)
	last_message = "Repaired part to 100%% for $%d." % cost
	_after_change()
	return true

func flush_bench_to_inventory() -> void:
	if customer_assembly != null or Game.state == null:
		return
	var a := _active_assembly()
	if a == null:
		return
	while a.bench.size() > 0:
		var ip: InstalledPart = a.bench.pop_back()
		Game.state.inventory.add(ip)

func trophy_text() -> String:
	if Game.state == null or Game.state.ladder.trophies.is_empty():
		return "Trophy Shelf: (Win at the Drag Strip to earn trophies!)"
	return "Trophy Shelf: " + ", ".join(Game.state.ladder.trophies)

var _refresh_from_change: bool = false

func _after_change() -> void:
	_refresh_from_change = true
	var a := _active_assembly()
	if car_visual != null and a != null:
		car_visual.apply_assembly(a)
	if customer_assembly == null:
		Game.autosave()
	_refresh_ui()

func _refresh_ui() -> void:
	var a := _active_assembly()
	if a == null:
		return
	if _header_lbl != null and Game.state != null:
		var label_car := "Customer Car" if customer_assembly != null else Game.state.active_car().nickname
		_header_lbl.text = "GARAGE  |  %s  |  $%d  |  %s %s" % [
			label_car, Game.state.money, Game.state.clock.day_name(), Game.state.clock.formatted_time()
		]
	if _jack_btn != null:
		_jack_btn.text = "Jack: UP" if a.jack_raised else "Jack: DOWN"
	var hints_on := Game.state.hints_enabled if Game.state != null else true
	if _hint_btn != null:
		_hint_btn.text = "Hints: ON" if hints_on else "Hints: OFF"

	# Update car picker
	if _car_picker != null and Game.state != null and customer_assembly == null:
		_car_picker.clear()
		var sel_idx := 0
		for i in range(Game.state.cars.size()):
			var c := Game.state.cars[i]
			_car_picker.add_item(c.nickname, c.uid)
			if c.uid == Game.state.active_car_uid:
				sel_idx = i
		if _car_picker.item_count > 0:
			_car_picker.select(sel_idx)

	# Compute hint for selected slot
	var slot_part: InstalledPart = a.slots.get(selected_slot, null)
	var removing := slot_part != null and slot_part.all_fasteners_tight() and slot_part.all_connections_made()
	# Follow the direction of the user's last action instead of immediately reversing the hint.
	if slot_part != null and _remove_modes.has(selected_slot):
		removing = bool(_remove_modes[selected_slot])
	if slot_part != null and slot_part.all_fasteners_loose() and slot_part.all_connections_open():
		removing = true
	current_hint = a.next_hint(selected_slot, removing)
	if hints_on and car_visual != null:
		if current_hint.action in ["loosen", "tighten"]:
			car_visual.set_hint_highlight(current_hint.slot, int(current_hint.index), "")
		elif current_hint.action in ["disconnect", "connect"]:
			car_visual.set_hint_highlight(current_hint.slot, -1, str(current_hint.connection))
		else:
			car_visual.set_hint_highlight("", -1, "")
	elif car_visual != null:
		car_visual.set_hint_highlight("", -1, "")

	if _hint_lbl != null:
		if hints_on:
			_hint_lbl.text = _format_hint(current_hint)
		else:
			_hint_lbl.text = ""
	if _msg_lbl != null:
		_msg_lbl.text = last_message
	if _trophy_lbl != null:
		_trophy_lbl.text = trophy_text()
	if last_message != _toast_message:
		_toast_message = last_message
		_toast_time = 2.2 if last_message != "" else 0.0
	elif last_message != "" and _refresh_from_change:
		_toast_time = 2.2
	_refresh_from_change = false
	if _details_lbl != null and Game.state != null:
		var car_name := "Customer Car" if customer_assembly != null else Game.state.active_car().nickname
		_details_lbl.text = "%s | $%d | %s %s" % [car_name, Game.state.money, Game.state.clock.day_name(), Game.state.clock.formatted_time()]
		if customer_assembly != null and Game.state.current_job.has("complaint"):
			_details_lbl.text += "\nCustomer: " + str(Game.state.current_job.complaint)
	if _part_picker != null:
		_part_picker.select(PartCatalog.REMOVABLE_SLOTS.size() if _overview else PartCatalog.REMOVABLE_SLOTS.find(selected_slot))
	if _action_btn != null:
		if slot_part == null:
			_action_btn.text = "Fit"
		elif PartCatalog.TYRE_SLOTS.has(selected_slot) and not a.jack_raised:
			_action_btn.text = "Jack"
		else:
			_action_btn.text = "Lift"
		_action_btn.tooltip_text = "Fit a part" if slot_part == null else ("Raise the jack" if _action_btn.text == "Jack" else "Lift part to bench")
	if markers != null:
		markers.sync(a, selected_slot, current_hint, hints_on, _overview)
	_refresh_header()
	_update_toast()
	_queue_layout()
	_rebuild_bolts_ui(a)
	_rebuild_bench_ui(a)

func _format_hint(h: Dictionary) -> String:
	match str(h.get("action", "done")):
		"loosen":
			return "Tap bolt %d to loosen" % [int(h.index) + 1]
		"tighten":
			return "Tap bolt %d to tighten" % [int(h.index) + 1]
		"disconnect":
			return "Unplug %s (%s)" % [str(h.connection).replace("_", " "), "F" if str(h.connection) == "fuel_hose" else "T"]
		"connect":
			return "Connect %s (%s)" % [str(h.connection).replace("_", " "), "F" if str(h.connection) == "fuel_hose" else "T"]
		"raise_jack":
			return "Raise the jack first"
		"remove_blocker":
			return "Remove %s first" % str(h.slot).replace("_", " ")
		"lift":
			return "Tap the part to lift it out"
		"place":
			return "Tap Fit to install a part" if str(h.slot) == selected_slot else "Fit %s first" % str(h.slot).replace("_", " ")
		_:
			return "All done. Choose another part."

func _rebuild_bolts_ui(a: CarAssembly) -> void:
	if _bolts_box == null:
		return
	for c in _bolts_box.get_children():
		c.queue_free()
	var ip: InstalledPart = a.slots.get(selected_slot, null)
	if ip == null:
		var lbl := Label.new()
		lbl.text = "(%s slot is empty — fit a part from Workbench)" % selected_slot.replace("_", " ")
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bolts_box.add_child(lbl)
		return
	var def := Game.catalog.get_part(ip.part_id)
	var title := Label.new()
	title.text = "%s (Cond: %d%%)" % [def.display_name if def != null else ip.part_id, int(round(ip.condition))]
	_bolts_box.add_child(title)

	if customer_assembly == null and ip.condition < 99.5:
		var rcost := WearModel.repair_cost(ip)
		var rbtn := _make_btn("Repair Part ($%d)" % rcost, func(): repair_part(ip.uid))
		rbtn.custom_minimum_size = Vector2(64, 64)
		_bolts_box.add_child(rbtn)

	_bolt_entries = VBoxContainer.new()
	_bolt_entries.add_theme_constant_override("separation", 6)
	_bolt_entries.visible = _bolt_list_open
	_bolt_toggle = _make_btn("Hide bolt list" if _bolt_list_open else "Show bolt list", _toggle_bolt_list)
	_bolts_box.add_child(_bolt_toggle)
	_bolts_box.add_child(_bolt_entries)

	for i in range(ip.fasteners_tight.size()):
		var tight: bool = ip.fasteners_tight[i]
		var idx := i
		var b := _make_btn("Bolt %d: %s" % [i + 1, "TIGHT" if tight else "LOOSE"], func(): tap_bolt(selected_slot, idx))
		b.custom_minimum_size = Vector2(64, 64)
		_bolt_entries.add_child(b)

	if def != null:
		for cid in def.connection_ids:
			var made: bool = bool(ip.connections_made.get(cid, false))
			var c_id: String = cid
			var cb := _make_btn("%s: %s" % [cid.replace("_", " ").capitalize(), "CONNECTED" if made else "OPEN"], func(): tap_connection(selected_slot, c_id))
			cb.custom_minimum_size = Vector2(64, 64)
			_bolt_entries.add_child(cb)

func _toggle_bolt_list() -> void:
	_bolt_list_open = not _bolt_list_open
	_bolt_entries.visible = _bolt_list_open
	_bolt_toggle.text = "Hide bolt list" if _bolt_list_open else "Show bolt list"

func _rebuild_bench_ui(a: CarAssembly) -> void:
	if _bench_box == null:
		return
	for c in _bench_box.get_children():
		c.queue_free()
	var shown := 0
	for ip in a.bench:
		var def := Game.catalog.get_part(ip.part_id)
		var fits := Game.catalog.fits_slot(ip.part_id, selected_slot)
		var lbl := "[Bench] %s (%d%%)" % [def.display_name if def != null else ip.part_id, int(round(ip.condition))]
		var uid := ip.uid
		var btn := _make_btn("Fit " + lbl if fits else lbl, func(): fit_part(uid, selected_slot))
		btn.disabled = not fits or a.slots.get(selected_slot, null) != null
		btn.custom_minimum_size = Vector2(64, 64)
		_bench_box.add_child(btn)
		shown += 1

	if customer_assembly == null and Game.state != null:
		for ip in Game.state.inventory.parts:
			if not Game.catalog.fits_slot(ip.part_id, selected_slot):
				continue
			var def := Game.catalog.get_part(ip.part_id)
			var uid := ip.uid
			var btn := _make_btn("Fit [Inv] %s (%d%%)" % [def.display_name if def != null else ip.part_id, int(round(ip.condition))], func(): fit_part(uid, selected_slot))
			btn.disabled = a.slots.get(selected_slot, null) != null
			btn.custom_minimum_size = Vector2(64, 64)
			_bench_box.add_child(btn)
			shown += 1

	if shown == 0:
		var empty_lbl := Label.new()
		empty_lbl.text = "(No bench or matching inventory parts)"
		_bench_box.add_child(empty_lbl)

func _on_drag(delta: Vector2) -> void:
	if _cam != null:
		_cam.orbit(delta)

func _on_pinch(factor: float) -> void:
	if _cam != null:
		_cam.zoom(factor)

func _on_tap(screen_pos: Vector2) -> void:
	if car_visual == null or _cam == null or markers == null:
		return
	var a := _active_assembly()
	if a == null:
		return
	# Keep a generous touch radius even if the viewport is rendered at another scale.
	var radius := 48.0
	var rect := get_viewport().get_visible_rect().size
	var physical := Vector2(get_viewport().get_texture().get_size()) if get_viewport().get_texture() != null else rect
	if physical.x > 0.0 and rect.x > 0.0:
		radius = maxf(radius, 48.0 * rect.x / physical.x)

	var mk := markers.pick(screen_pos, radius)
	if not mk.is_empty():
		var slot: String = mk.slot
		# When ready to lift, an exact tap on a marker still toggles that marker.
		# Otherwise prefer lifting only away from the marker centres.
		if a.can_lift(slot):
			var marker_pos := _cam.unproject_position((mk.holder as Node3D).global_position)
			if marker_pos.distance_to(screen_pos) > 24.0 and markers.part_hit(slot, screen_pos, 0.0):
				lift_selected()
				return
		if str(mk.conn) == "":
			tap_bolt(slot, int(mk.index))
		else:
			tap_connection(slot, str(mk.conn))
		return

	if not _overview:
		if a.slots.get(selected_slot, null) != null and markers.part_hit(selected_slot, screen_pos):
			if a.can_lift(selected_slot):
				lift_selected()
			elif PartCatalog.TYRE_SLOTS.has(selected_slot) and not a.jack_raised:
				last_message = "Raise the jack before lifting a tyre."
				_refresh_ui()
			return
		elif a.slots.get(selected_slot, null) == null:
			var c := markers.centre(selected_slot)
			if not _cam.is_position_behind(c) and _cam.unproject_position(c).distance_to(screen_pos) <= radius:
				_set_mobile_tab(1)
				return

	# Tapping another part chooses it and moves the camera there.
	var best := ""
	var best_d := INF
	var from := _cam.project_ray_origin(screen_pos)
	var to := from + _cam.project_ray_normal(screen_pos) * 100.0
	for slot in PartCatalog.REMOVABLE_SLOTS:
		if slot == selected_slot and not _overview:
			continue
		var p := car_visual.part_node(slot) as MeshInstance3D
		if p == null or not p.visible:
			continue
		var hit = (p.global_transform * p.get_aabb()).intersects_segment(from, to)
		if hit != null:
			var d := from.distance_to(hit as Vector3)
			if d < best_d:
				best_d = d
				best = slot
	if best != "":
		_choose_slot(best)

func _on_action_pressed() -> void:
	var a := _active_assembly()
	if a == null:
		return
	if _overview:
		select_slot(selected_slot)
	if a.slots.get(selected_slot, null) == null:
		_toggle_drawer(1)
	elif PartCatalog.TYRE_SLOTS.has(selected_slot) and not a.jack_raised:
		toggle_jack()
	else:
		lift_selected()

func _refresh_header() -> void:
	if _header_lbl == null or Game.state == null or Game.state.active_car() == null:
		return
	var s := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720)
	if s.x < 700.0:
		_header_lbl.text = "$%d" % Game.state.money
	else:
		_header_lbl.text = "GARAGE  |  $%d  |  %s %s" % [Game.state.money, Game.state.clock.day_name(), Game.state.clock.formatted_time()]

func _update_toast() -> void:
	if _hint_lbl == null or _msg_lbl == null or _bottom == null:
		return
	var show_message := _toast_time > 0.0 and _msg_lbl.text != ""
	# The floating label reports ordinary bolt and connection changes.
	if _toast_message.begins_with("Loosened ") or _toast_message.begins_with("Tightened ") or _toast_message.begins_with("Unplugged ") or _toast_message.begins_with("Connected "):
		show_message = false
	_msg_lbl.visible = show_message
	_hint_lbl.visible = not show_message and _hint_lbl.text != ""
	_bottom.visible = (_msg_lbl.visible or _hint_lbl.visible) and _mobile_tab == 2
	if _toast_time <= 0.0 and _bottom.is_inside_tree():
		# Reposition after the content returns to the hint.
		var s := get_viewport().get_visible_rect().size
		var bh := _toast_height(_bottom.size.x)
		_bottom.size.y = bh
		_bottom.position.y = s.y - 8.0 - 64.0 - bh - 6.0

func _toast_height(width: float) -> float:
	var label := _msg_lbl if _msg_lbl.visible else _hint_lbl
	var font := label.get_theme_font("font")
	var fs := label.get_theme_font_size("font_size")
	var text_w := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var lines := clampi(int(ceil(text_w / maxf(80.0, width - 24.0))), 1, 2)
	return 20.0 + float(lines) * 28.0

func _float_label(mk: Dictionary, caption: String) -> void:
	if mk.is_empty() or _ui_root == null:
		return
	var label := Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color("#fff6e5"))
	label.add_theme_color_override("font_outline_color", Color("#211a17"))
	label.add_theme_constant_override("outline_size", 7)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_ui_root.add_child(label)
	_floaters.append({"label": label, "world": (mk.holder as Node3D).global_position, "age": 0.0})

func _on_toggle_hints() -> void:
	if Game.state != null:
		Game.state.hints_enabled = not Game.state.hints_enabled
		Game.autosave()
		_refresh_ui()

func _on_car_picker_selected(idx: int) -> void:
	var uid := _car_picker.get_item_id(idx)
	select_car(uid)

func _on_back_pressed() -> void:
	flush_bench_to_inventory()
	Game.autosave()
	Game.go_to("hub")
