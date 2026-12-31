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

func set_customer_assembly(a: CarAssembly) -> void:
	customer_assembly = a
	if is_inside_tree():
		_load_current_car()
		_refresh_ui()
		if _back_btn != null:
			_back_btn.visible = false
		if _car_picker != null:
			_car_picker.visible = false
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
var _mobile_tab: int = 0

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
		var sb := _make_btn(short_names.get(slot, slot.replace("_", " ").capitalize()), func(): select_slot(slot))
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

	get_viewport().size_changed.connect(_layout_ui)
	_layout_ui()
	_layout_ui.call_deferred()

func _set_mobile_tab(idx: int) -> void:
	_mobile_tab = idx
	_layout_ui()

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
	var narrow := s.x < 1000.0 and (s.y > s.x or s.x < 700.0)
	var portrait := s.y > s.x
	var compact := portrait or s.x < 1000.0 or s.y < 560.0
	var m := 8.0 if compact else 12.0
	var y := m
	if customer_assembly != null:
		y += 80.0

	var top_v := _top_panel.get_child(0) as VBoxContainer
	if compact:
		if portrait or s.x < 700.0:
			_move(_header_lbl, top_v, 1)
		else:
			_move(_header_lbl, _top_row, 1)
		var left_v := _left_panel.get_child(0).get_child(0) as VBoxContainer
		if _top_tools.get_parent() != left_v:
			_move(_top_tools, left_v)
			left_v.move_child(_top_tools, left_v.get_child_count() - 1)
	else:
		_move(_header_lbl, _top_row, 1)
		if _top_tools.get_parent() != _top_row:
			_move(_top_tools, _top_row)
			_top_row.move_child(_top_tools, _top_row.get_child_count() - 1)

	_back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL if narrow else Control.SIZE_FILL
	_car_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL if narrow else Control.SIZE_FILL
	_jack_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL if narrow else Control.SIZE_FILL
	_hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL if narrow else Control.SIZE_FILL

	_top_panel.position = Vector2(m, y)
	_top_panel.size = Vector2(s.x - m * 2.0, _top_panel.get_combined_minimum_size().y)
	var top_end := y + _top_panel.get_combined_minimum_size().y

	_tabs.visible = compact
	for i in range(_tab_buttons.size()):
		_tab_buttons[i].set_pressed_no_signal(i == _mobile_tab)

	if not compact:
		_left_panel.visible = true
		_right_panel.visible = true
		var side_w := clampf(s.x * 0.26, 300.0, 380.0)
		ResponsiveUI.place(_left_panel, m, top_end + m, side_w, s.y - top_end - m * 2.0)
		ResponsiveUI.place(_right_panel, s.x - m - side_w, top_end + m, side_w, s.y - top_end - m * 2.0)
		var bw := s.x - (side_w + m * 2.0) * 2.0
		_bottom.size = Vector2(bw, _bottom.get_combined_minimum_size().y)
		_bottom.position = Vector2(side_w + m * 2.0, s.y - m - _bottom.get_combined_minimum_size().y)
		if _cam != null:
			_cam.set_framing(1.0, 0.0)
	else:
		_left_panel.visible = _mobile_tab == 0
		_right_panel.visible = _mobile_tab == 1
		if portrait or s.x < 600.0:
			# Put the two compact tool buttons beside each other in the drawer tabs area.
			var drawer := _left_panel if _mobile_tab == 0 else _right_panel
			var available := s.y - top_end - m
			var drawer_h := clampf(available * 0.43, 180.0, 400.0)
			var tabs_y := s.y - m - 64.0
			if _mobile_tab != 2:
				tabs_y = s.y - m - drawer_h - 64.0 - 4.0
				ResponsiveUI.place(drawer, m, tabs_y + 68.0, s.x - m * 2.0, drawer_h)
			ResponsiveUI.place(_tabs, m, tabs_y, s.x - m * 2.0, 64.0)
			_bottom.size = Vector2(s.x - m * 2.0, _bottom.get_combined_minimum_size().y)
			var bh := _bottom.get_combined_minimum_size().y
			_bottom.position = Vector2(m, tabs_y - bh - 6.0)
			if _cam != null:
				var center := (top_end + _bottom.position.y) * 0.5
				var shift := 0.5 - center / s.y
				_cam.set_framing(1.65 if portrait else 1.25, shift)
		else:
			# Landscape phones: a single drawer on the left leaves the car visible.
			var dw := minf(420.0, s.x * 0.48)
			ResponsiveUI.place(_tabs, m, top_end + 4.0, dw, 64.0)
			var drawer2 := _left_panel if _mobile_tab == 0 else _right_panel
			if _mobile_tab != 2:
				ResponsiveUI.place(drawer2, m, top_end + 72.0, dw, s.y - top_end - 72.0 - m)
			_bottom.size = Vector2(s.x - dw - m * 3.0, _bottom.get_combined_minimum_size().y)
			_bottom.position = Vector2(dw + m * 2.0, s.y - m - _bottom.get_combined_minimum_size().y)
			if _cam != null:
				_cam.set_framing(1.0, 0.0)
	_laying_out = false

func _make_btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(64, 64)
	b.pressed.connect(cb)
	return b

func select_slot(slot: String) -> void:
	selected_slot = slot
	if _manual_panel != null:
		_manual_panel.show_for_slot(slot)
	if car_visual != null:
		var pnode := car_visual.part_node(slot)
		if pnode != null and _cam != null:
			_cam.focus_on(pnode.global_position if pnode.is_inside_tree() else pnode.position, 2.5)
	_refresh_ui()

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
	if ip.fasteners_tight[index]:
		a.loosen_fastener(slot, index)
		last_message = "Loosened %s bolt %d." % [slot.replace("_", " "), index + 1]
	else:
		a.tighten_fastener(slot, index)
		last_message = "Tightened %s bolt %d." % [slot.replace("_", " "), index + 1]
	_after_change()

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
	_after_change()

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
	_after_change()

func toggle_jack() -> void:
	var a := _active_assembly()
	if a == null:
		return
	a.jack_raised = not a.jack_raised
	last_message = "Jack %s." % ("RAISED" if a.jack_raised else "LOWERED")
	_after_change()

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

func _after_change() -> void:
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
	# If part is installed with any loose bolt or open connection, guide tightening; if all tight, guide removal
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
			_hint_lbl.text = "Hint (%s): %s" % [selected_slot.replace("_", " "), _format_hint(current_hint)]
		else:
			_hint_lbl.text = ""
	if _msg_lbl != null:
		_msg_lbl.text = last_message
	if _trophy_lbl != null:
		_trophy_lbl.text = trophy_text()

	if _msg_lbl != null:
		_msg_lbl.visible = _msg_lbl.text != ""
	if _hint_lbl != null:
		_hint_lbl.visible = _hint_lbl.text != ""
	if _bottom != null:
		_bottom.visible = _msg_lbl.text != "" or _hint_lbl.text != ""
	_rebuild_bolts_ui(a)
	_rebuild_bench_ui(a)

func _format_hint(h: Dictionary) -> String:
	match str(h.get("action", "done")):
		"loosen":
			return "Tap bolt %d on %s to loosen" % [int(h.index) + 1, str(h.slot).replace("_", " ")]
		"tighten":
			return "Tap bolt %d on %s to tighten" % [int(h.index) + 1, str(h.slot).replace("_", " ")]
		"disconnect":
			return "Unplug %s" % str(h.connection).replace("_", " ")
		"connect":
			return "Connect %s" % str(h.connection).replace("_", " ")
		"raise_jack":
			return "Raise the jack first"
		"remove_blocker":
			return "Remove %s first" % str(h.slot).replace("_", " ")
		"lift":
			return "Tap 'Lift Part to Bench'"
		"place":
			return "Fit a part into %s from bench/inventory" % str(h.slot).replace("_", " ")
		_:
			return "Slot complete!"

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

	for i in range(ip.fasteners_tight.size()):
		var tight: bool = ip.fasteners_tight[i]
		var idx := i
		var b := _make_btn("Bolt %d: %s" % [i + 1, "TIGHT" if tight else "LOOSE"], func(): tap_bolt(selected_slot, idx))
		b.custom_minimum_size = Vector2(64, 64)
		_bolts_box.add_child(b)

	if def != null:
		for cid in def.connection_ids:
			var made: bool = bool(ip.connections_made.get(cid, false))
			var c_id: String = cid
			var cb := _make_btn("%s: %s" % [cid.replace("_", " ").capitalize(), "CONNECTED" if made else "OPEN"], func(): tap_connection(selected_slot, c_id))
			cb.custom_minimum_size = Vector2(64, 64)
			_bolts_box.add_child(cb)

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
	if car_visual == null or _cam == null:
		return
	var a := _active_assembly()
	if a == null:
		return
	var best_dist := 48.0
	var best_type := ""
	var best_slot := ""
	var best_idx := -1
	var best_conn := ""

	for slot in PartCatalog.REMOVABLE_SLOTS:
		if a.slots.get(slot, null) == null:
			continue
		var bolts := car_visual.bolt_nodes(slot)
		for i in range(bolts.size()):
			var b: Node3D = bolts[i]
			if _cam.is_position_behind(b.global_position):
				continue
			var p2 := _cam.unproject_position(b.global_position)
			var d := p2.distance_to(screen_pos)
			if d < best_dist:
				best_dist = d
				best_type = "bolt"
				best_slot = slot
				best_idx = i
		var conns := car_visual.connection_nodes(slot)
		for cid in conns:
			var cn: Node3D = conns[cid]
			if _cam.is_position_behind(cn.global_position):
				continue
			var p2 := _cam.unproject_position(cn.global_position)
			var d := p2.distance_to(screen_pos)
			if d < best_dist:
				best_dist = d
				best_type = "conn"
				best_slot = slot
				best_conn = str(cid)

	if best_type == "bolt":
		selected_slot = best_slot
		tap_bolt(best_slot, best_idx)
	elif best_type == "conn":
		selected_slot = best_slot
		tap_connection(best_slot, best_conn)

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
