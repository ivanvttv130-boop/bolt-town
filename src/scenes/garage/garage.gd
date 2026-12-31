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

func _active_assembly() -> CarAssembly:
	if customer_assembly != null:
		return customer_assembly
	if Game.state == null or Game.state.active_car() == null:
		return null
	return Game.state.active_car().assembly

func _setup_3d_scene() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#242b38")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#d8e2f0")
	e.ambient_light_energy = 0.75
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_energy = 1.2
	add_child(sun)

	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(18, 18)
	floor_mesh.mesh = pm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color("#363d4a")
	floor_mesh.material_override = fmat
	add_child(floor_mesh)

	_cam = GarageCamera.new()
	add_child(_cam)
	_cam.make_current()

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

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	# Top bar
	var top_bar := HBoxContainer.new()
	top_bar.position = Vector2(12, 10)
	top_bar.size = Vector2(1256, 52)
	top_bar.add_theme_constant_override("separation", 10)
	root.add_child(top_bar)

	_back_btn = _make_btn("Back to Town", _on_back_pressed)
	top_bar.add_child(_back_btn)

	_header_lbl = Label.new()
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_lbl.add_theme_font_size_override("font_size", 18)
	top_bar.add_child(_header_lbl)

	_car_picker = OptionButton.new()
	_car_picker.custom_minimum_size = Vector2(170, 48)
	_car_picker.item_selected.connect(_on_car_picker_selected)
	top_bar.add_child(_car_picker)

	_jack_btn = _make_btn("Jack: DOWN", toggle_jack)
	top_bar.add_child(_jack_btn)

	_hint_btn = _make_btn("Hints: ON", _on_toggle_hints)
	top_bar.add_child(_hint_btn)

	# Left panel: slot selector + bolt/hose controls
	var left_panel := PanelContainer.new()
	left_panel.position = Vector2(12, 72)
	left_panel.custom_minimum_size = Vector2(275, 540)
	var lp_st := StyleBoxFlat.new()
	lp_st.bg_color = Color("#18202cdd")
	lp_st.set_corner_radius_all(8)
	lp_st.set_content_margin_all(10)
	left_panel.add_theme_stylebox_override("panel", lp_st)
	root.add_child(left_panel)

	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 6)
	left_panel.add_child(left_v)

	var slot_lbl := Label.new()
	slot_lbl.text = "Select Part Slot:"
	left_v.add_child(slot_lbl)

	var slot_grid := GridContainer.new()
	slot_grid.columns = 2
	slot_grid.add_theme_constant_override("h_separation", 6)
	slot_grid.add_theme_constant_override("v_separation", 6)
	left_v.add_child(slot_grid)

	for slot in PartCatalog.REMOVABLE_SLOTS:
		var sb := _make_btn(slot.replace("_", " ").capitalize(), func(): select_slot(slot))
		sb.custom_minimum_size = Vector2(118, 42)
		slot_grid.add_child(sb)

	var lift_btn := _make_btn("Lift Part to Bench", lift_selected)
	left_v.add_child(lift_btn)

	var scroll_bolts := ScrollContainer.new()
	scroll_bolts.custom_minimum_size = Vector2(250, 260)
	scroll_bolts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.add_child(scroll_bolts)

	_bolts_box = VBoxContainer.new()
	_bolts_box.add_theme_constant_override("separation", 5)
	_bolts_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_bolts.add_child(_bolts_box)

	# Right panel: dyno, bench/inventory, manual, trophies
	var right_panel := PanelContainer.new()
	right_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right_panel.position = Vector2(968, 72)
	right_panel.custom_minimum_size = Vector2(300, 620)
	right_panel.add_theme_stylebox_override("panel", lp_st)
	root.add_child(right_panel)

	var right_v := VBoxContainer.new()
	right_v.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_v)

	var dyno_btn := _make_btn("Run Dyno", func(): run_dyno())
	right_v.add_child(dyno_btn)

	_dyno_panel = DynoPanel.new()
	right_v.add_child(_dyno_panel)

	var bench_lbl := Label.new()
	bench_lbl.text = "Workbench & Matching Inventory:"
	right_v.add_child(bench_lbl)

	var scroll_bench := ScrollContainer.new()
	scroll_bench.custom_minimum_size = Vector2(276, 175)
	right_v.add_child(scroll_bench)

	_bench_box = VBoxContainer.new()
	_bench_box.add_theme_constant_override("separation", 5)
	_bench_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_bench.add_child(_bench_box)

	_manual_panel = ManualPanel.new()
	right_v.add_child(_manual_panel)

	_trophy_lbl = Label.new()
	_trophy_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_v.add_child(_trophy_lbl)

	# Bottom status & hint bar
	var bot := VBoxContainer.new()
	bot.position = Vector2(296, 624)
	bot.size = Vector2(660, 86)
	root.add_child(bot)

	_hint_lbl = Label.new()
	_hint_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	_hint_lbl.add_theme_font_size_override("font_size", 16)
	bot.add_child(_hint_lbl)

	_msg_lbl = Label.new()
	_msg_lbl.add_theme_color_override("font_color", Color("#a8e6cf"))
	_msg_lbl.add_theme_font_size_override("font_size", 16)
	_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bot.add_child(_msg_lbl)

func _make_btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(110, 44)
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
		lbl.text = "(%s slot is empty — fit a part from the right panel)" % selected_slot.replace("_", " ")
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
		rbtn.custom_minimum_size = Vector2(220, 38)
		_bolts_box.add_child(rbtn)

	for i in range(ip.fasteners_tight.size()):
		var tight: bool = ip.fasteners_tight[i]
		var idx := i
		var b := _make_btn("Bolt %d: %s" % [i + 1, "TIGHT" if tight else "LOOSE"], func(): tap_bolt(selected_slot, idx))
		b.custom_minimum_size = Vector2(220, 38)
		_bolts_box.add_child(b)

	if def != null:
		for cid in def.connection_ids:
			var made: bool = bool(ip.connections_made.get(cid, false))
			var c_id: String = cid
			var cb := _make_btn("%s: %s" % [cid.replace("_", " ").capitalize(), "CONNECTED" if made else "OPEN"], func(): tap_connection(selected_slot, c_id))
			cb.custom_minimum_size = Vector2(220, 38)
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
		btn.custom_minimum_size = Vector2(250, 40)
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
			btn.custom_minimum_size = Vector2(250, 40)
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
