extends Node3D

var sim: QuarterMileSim = null
var rival_sim: QuarterMileSim = null
var active_rival_id: String = ""
var last_message: String = ""
var _layout_phase: String = ""
var _phase: String = "select" # "select", "staging", "racing", "finished"
var _throttle_held: bool = false
var _rival_run_result: RunResult = null
var _rival_reaction_delay: float = 0.0
var _rival_launched: bool = false

var _player_visual: CarVisual = null
var _rival_visual: CarVisual = null
var _cam: StripCamera
var _router: InputRouter
var _tree: ChristmasTree
var _timeslip: TimeslipPanel
var _select_panel: RivalSelect
var _hud_lbl: Label
var _tach_bar: ProgressBar
var _shift_light_lbl: Label
var _msg_lbl: Label
var _buttons_row: HBoxContainer
var _launch_btn: Button

func _ready() -> void:
	_setup_3d_track()
	_router = InputRouter.new()
	add_child(_router)
	_router.throttle_changed.connect(set_throttle)
	_router.shift_pressed.connect(_on_shift_or_launch_key)
	_router.camera_toggle_pressed.connect(toggle_camera)
	_build_ui()
	_spawn_player_car()
	_show_select()

var _ui_root: Control
var _top_panel: PanelContainer
var _top_row: BoxContainer
var _back_btn: Button
var _cam_btn: Button
var _dash_panel: PanelContainer
var _throttle_btn: Button
var _shift_btn: Button

func _setup_3d_track() -> void:
	SceneDecor.strip(self, null)
	_cam = StripCamera.new()
	add_child(_cam)
	_cam.make_current()

func _spawn_player_car() -> void:
	if _player_visual != null:
		_player_visual.queue_free()
		_player_visual = null
	if Game.state == null or Game.state.active_car() == null:
		return
	var a := Game.state.active_car().assembly
	_player_visual = CarVisual.load_car(a.car_id, Game.catalog)
	_player_visual.position = Vector3(-2.2, 0.0, 0.0)
	add_child(_player_visual)
	_player_visual.apply_assembly(a)
	_cam.update_for_car(_player_visual)

func _spawn_rival_car(rival_id: String) -> void:
	if _rival_visual != null:
		_rival_visual.queue_free()
		_rival_visual = null
	if rival_id == "" or Game.state == null:
		return
	var r := Game.state.ladder.get_rival(rival_id)
	if r == null:
		return
	_rival_visual = CarVisual.load_car(r.car_id, Game.catalog)
	_rival_visual.set_body_colour(r.colour)
	_rival_visual.position = Vector3(2.2, 0.0, 0.0)
	add_child(_rival_visual)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	_ui_root = root
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	_top_panel = PanelContainer.new()
	var top_style := ResponsiveUI.panel_style(Color("#241c1ae8"))
	top_style.set_content_margin_all(8)
	_top_panel.add_theme_stylebox_override("panel", top_style)
	root.add_child(_top_panel)
	_top_row = BoxContainer.new()
	_top_row.vertical = false
	_top_row.add_theme_constant_override("separation", 10)
	_top_panel.add_child(_top_row)

	_back_btn = Button.new()
	_back_btn.text = "Back to Town"
	_back_btn.set_meta("no_wrap", true)
	_back_btn.autowrap_mode = TextServer.AUTOWRAP_OFF
	_back_btn.custom_minimum_size = Vector2(130, 64)
	_back_btn.pressed.connect(func(): Game.go_to("hub"))
	_top_row.add_child(_back_btn)

	_hud_lbl = Label.new()
	_hud_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hud_lbl.add_theme_font_size_override("font_size", 20)
	_top_row.add_child(_hud_lbl)

	_cam_btn = Button.new()
	_cam_btn.name = "CameraBtn"
	_cam_btn.text = "Cam (C)"
	_cam_btn.custom_minimum_size = Vector2(100, 64)
	_cam_btn.pressed.connect(toggle_camera)
	_top_row.add_child(_cam_btn)

	# Christmas tree
	_tree = ChristmasTree.new()
	_tree.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_tree)
	var bulbs := get_node_or_null("StartingLights/AnimatedBulbs")
	if bulbs != null:
		for bulb in bulbs.get_children():
			if bulb is MeshInstance3D:
				_tree.world_bulbs.append(bulb)
		_tree._update_visuals()

	# Tachometer + shift light
	_dash_panel = PanelContainer.new()
	_dash_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ds := ResponsiveUI.panel_style(Color("#241c1ae8"))
	ds.set_content_margin_all(8)
	_dash_panel.add_theme_stylebox_override("panel", ds)
	root.add_child(_dash_panel)
	var dash := VBoxContainer.new()
	dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dash.add_theme_constant_override("separation", 6)
	_dash_panel.add_child(dash)

	_shift_light_lbl = Label.new()
	_shift_light_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shift_light_lbl.add_theme_font_size_override("font_size", 22)
	_shift_light_lbl.text = "Hold GAS to rev (3000-4000 RPM), tap LAUNCH on GREEN!"
	dash.add_child(_shift_light_lbl)

	_tach_bar = ProgressBar.new()
	_tach_bar.min_value = 0.0
	_tach_bar.max_value = 6500.0
	_tach_bar.show_percentage = false
	_tach_bar.custom_minimum_size = Vector2(100, 24)
	dash.add_child(_tach_bar)

	_msg_lbl = Label.new()
	_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_lbl.add_theme_font_size_override("font_size", 18)
	_msg_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	dash.add_child(_msg_lbl)

	# Touch controls
	var throttle_btn := Button.new()
	_throttle_btn = throttle_btn
	throttle_btn.name = "ThrottleBtn"
	throttle_btn.text = "HOLD GAS\n(Space / W)"
	throttle_btn.custom_minimum_size = Vector2(100, 88)
	throttle_btn.button_down.connect(func(): set_throttle(true))
	throttle_btn.button_up.connect(func(): set_throttle(false))
	root.add_child(throttle_btn)

	var shift_btn := Button.new()
	_shift_btn = shift_btn
	shift_btn.name = "ShiftBtn"
	shift_btn.text = "SHIFT\n(Shift / E)"
	shift_btn.custom_minimum_size = Vector2(90, 88)
	shift_btn.pressed.connect(trigger_shift)
	root.add_child(shift_btn)

	_launch_btn = Button.new()
	_launch_btn.name = "LaunchBtn"
	_launch_btn.text = "LAUNCH\n(On Green)"
	_launch_btn.custom_minimum_size = Vector2(90, 88)
	_launch_btn.pressed.connect(trigger_launch)
	root.add_child(_launch_btn)

	var colours := {throttle_btn: Color("#b94d27"), shift_btn: Color("#286b67"), _launch_btn: Color("#337746")}
	for btn in colours:
		var col: Color = colours[btn]
		for state_name in ["normal", "hover", "pressed"]:
			var st := StyleBoxFlat.new()
			st.bg_color = col.lightened(0.18) if state_name == "pressed" else (col.lightened(0.08) if state_name == "hover" else col)
			st.set_corner_radius_all(14)
			st.set_border_width_all(2)
			st.border_color = col.lightened(0.35)
			st.content_margin_left = 4
			st.content_margin_right = 4
			st.content_margin_top = 6
			st.content_margin_bottom = 6
			(btn as Button).add_theme_stylebox_override(state_name, st)

	# Overlays: Rival Select & Timeslip
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	_select_panel = RivalSelect.new()
	_select_panel.test_pass_chosen.connect(func(): start_test_pass())
	_select_panel.rival_chosen.connect(func(rid): start_rival_race(rid))
	center.add_child(_select_panel)

	_timeslip = TimeslipPanel.new()
	_timeslip.visible = false
	_timeslip.race_again_requested.connect(_show_select)
	_timeslip.back_requested.connect(func(): Game.go_to("hub"))
	center.add_child(_timeslip)
	get_viewport().size_changed.connect(_layout_ui)
	_layout_ui()
	_layout_ui.call_deferred()

var _layout_queued: bool = false

func _queue_layout() -> void:
	if not _layout_queued:
		_layout_queued = true
		_run_queued_layout.call_deferred()

func _run_queued_layout() -> void:
	_layout_queued = false
	_layout_ui()

func _layout_ui() -> void:
	if _ui_root == null or not is_inside_tree():
		return
	var s := get_viewport().get_visible_rect().size
	var narrow := s.x < 760.0
	var m := 8.0 if narrow else 12.0

	if _buttons_row == null:
		var wrapper := VBoxContainer.new()
		wrapper.name = "Layout"
		wrapper.add_theme_constant_override("separation", 6)
		_top_panel.remove_child(_top_row)
		_top_panel.add_child(wrapper)
		_buttons_row = HBoxContainer.new()
		_buttons_row.name = "PhoneButtons"
		_buttons_row.add_theme_constant_override("separation", 8)
		wrapper.add_child(_buttons_row)
		wrapper.add_child(_top_row)
	var top_wrapper := _top_panel.get_child(0) as VBoxContainer
	if narrow:
		_reparent(_back_btn, _buttons_row)
		_reparent(_cam_btn, _buttons_row)
		_reparent(_hud_lbl, top_wrapper)
		_buttons_row.visible = true
		_back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_cam_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		_reparent(_back_btn, _top_row)
		_reparent(_hud_lbl, _top_row)
		_reparent(_cam_btn, _top_row)
		var order := [_back_btn, _hud_lbl, _cam_btn]
		for i in range(order.size()):
			if (order[i] as Node).get_index() != i:
				_top_row.move_child(order[i], i)
		_buttons_row.visible = false
		_back_btn.size_flags_horizontal = Control.SIZE_FILL
		_cam_btn.size_flags_horizontal = Control.SIZE_FILL

	_top_row.visible = not narrow
	_top_panel.position = Vector2(m, m)
	if absf(_top_panel.size.x - (s.x - 2.0 * m)) > 0.5:
		_top_panel.size = Vector2(s.x - 2.0 * m, _top_panel.size.y)
	_top_panel.reset_size()
	_top_panel.size.x = s.x - 2.0 * m
	var top_end := m + _top_panel.get_combined_minimum_size().y

	var overlay := _phase == "select" or _phase == "finished"
	_tree.set_horizontal(narrow or s.y < 500.0)
	_tree.position = Vector2(m, top_end + 8.0)
	_tree.visible = not overlay or not narrow
	if overlay and s.y < 500.0:
		_tree.visible = false

	var controls_h := 88.0 if s.y >= 500.0 else 72.0
	var cy := s.y - m - controls_h
	if narrow:
		var cw := (s.x - m * 2.0 - 16.0) / 3.0
		ResponsiveUI.place(_shift_btn, m, cy, cw, controls_h)
		ResponsiveUI.place(_launch_btn, m + cw + 8.0, cy, cw, controls_h)
		ResponsiveUI.place(_throttle_btn, m + (cw + 8.0) * 2.0, cy, cw, controls_h)
	else:
		var sw := 160.0
		ResponsiveUI.place(_shift_btn, m, cy, sw, controls_h)
		ResponsiveUI.place(_launch_btn, m + sw + 10.0, cy, sw, controls_h)
		ResponsiveUI.place(_throttle_btn, s.x - m - 200.0, cy, 200.0, controls_h)

	var show_controls := not overlay
	_shift_btn.visible = show_controls or not narrow
	_launch_btn.visible = show_controls or not narrow
	_throttle_btn.visible = show_controls or not narrow

	var dw := s.x - m * 2.0 if narrow else minf(760.0, s.x - m * 2.0)
	var short_landscape := not narrow and s.y < 500.0
	if short_landscape:
		dw = s.x - 230.0 - m
	_dash_panel.reset_size()
	var dh := _dash_panel.get_combined_minimum_size().y
	_dash_panel.size = Vector2(dw, dh)
	if short_landscape:
		_dash_panel.position = Vector2(230.0, top_end + 6.0)
	else:
		_dash_panel.position = Vector2((s.x - dw) * 0.5, cy - dh - 8.0)
	_dash_panel.visible = show_controls or not narrow
	if overlay and not narrow and s.y < 500.0:
		_dash_panel.visible = false

	if _cam != null:
		_cam.portrait = s.y > s.x
		if _player_visual != null:
			_cam.update_for_car(_player_visual)

func _reparent(c: Control, p: Node) -> void:
	if c.get_parent() != p:
		c.get_parent().remove_child(c)
		p.add_child(c)

func _show_select() -> void:
	_phase = "select"
	_tree.reset()
	_timeslip.visible = false
	_select_panel.visible = true
	if Game.state != null:
		_select_panel.populate(Game.state.ladder)
	_msg_lbl.text = last_message

func _check_runnable() -> bool:
	var a := Game.state.active_car().assembly
	var setup := CarSetup.from_assembly(a, Game.catalog)
	if not setup.runnable:
		var missing: Array[String] = []
		for s in SymptomChecker.check(a, Game.catalog):
			if s.get("id", "") == "missing_part":
				missing.append(str(s.get("slot", "")).replace("_", " "))
		last_message = "Cannot stage — missing part(s): %s. Fit them in the Garage!" % ", ".join(missing)
		if _msg_lbl != null:
			_msg_lbl.text = last_message
		return false
	return true

func start_test_pass() -> bool:
	return _begin_run("")

func start_rival_race(rival_id: String) -> bool:
	return _begin_run(rival_id)

func _begin_run(rival_id: String) -> bool:
	if not _check_runnable():
		return false
	active_rival_id = rival_id
	var a := Game.state.active_car().assembly
	var setup := CarSetup.from_assembly(a, Game.catalog)
	sim = QuarterMileSim.new(setup)
	_throttle_held = false
	_phase = "staging"
	_select_panel.visible = false
	_timeslip.visible = false
	last_message = ""
	_tree.start_sequence()

	if _player_visual != null:
		_player_visual.position = Vector3(-2.2, 0.0, 0.0)
	if rival_id != "":
		_spawn_rival_car(rival_id)
		var r_setup := Game.state.ladder.rival_setup(rival_id, Game.catalog)
		var r_inp := Game.state.ladder.rival_inputs(rival_id, Game.catalog)
		_rival_run_result = QuarterMileSim.run(r_setup, r_inp)
		rival_sim = QuarterMileSim.new(r_setup)
		_rival_reaction_delay = r_inp.reaction_time
		_rival_launched = false
	else:
		if _rival_visual != null:
			_rival_visual.queue_free()
			_rival_visual = null
		rival_sim = null
		_rival_run_result = null
	return true

func set_throttle(held: bool) -> void:
	_throttle_held = held
	if sim != null:
		sim.set_throttle(held)
	if held and _phase == "staging" and _tree.is_green:
		trigger_launch()

func trigger_launch() -> void:
	if _phase != "staging" or sim == null:
		return
	var reaction := _tree.time_since_green()
	if reaction < 0.0:
		_tree.mark_foul()
		last_message = "Jumped the start! Wait for green next time."
	sim.launch(sim.rpm(), reaction)
	sim.set_throttle(true)
	_phase = "racing"

func trigger_shift() -> void:
	if _phase == "racing" and sim != null:
		sim.shift()

func _on_shift_or_launch_key() -> void:
	if _phase == "staging":
		trigger_launch()
	elif _phase == "racing":
		trigger_shift()

func toggle_camera() -> void:
	if _cam != null:
		_cam.toggle()
		if _player_visual != null:
			_cam.update_for_car(_player_visual)

func camera_mode() -> String:
	return _cam.mode if _cam != null else "chase"

func advance_sim(dt: float) -> void:
	if _phase == "staging":
		_tree.advance(dt)
		if sim != null:
			sim.step(dt)
		# Auto-launch if player is holding throttle cleanly on green (after 0.15s reaction)
		if _tree.is_green and _throttle_held and _tree.time_since_green() >= 0.15:
			trigger_launch()
	elif _phase == "racing":
		_tree.advance(dt)
		if sim != null:
			sim.step(dt)
			if _player_visual != null:
				_player_visual.position.z = -sim.distance_m()
			_cam.update_for_car(_player_visual)
		if rival_sim != null:
			if not _rival_launched and _tree.time_since_green() >= _rival_reaction_delay:
				_rival_launched = true
				rival_sim.launch(3500.0, _rival_reaction_delay)
				rival_sim.set_throttle(true)
			if _rival_launched:
				if rival_sim.shift_light_on():
					rival_sim.shift()
				rival_sim.step(dt)
				if _rival_visual != null:
					_rival_visual.position.z = -rival_sim.distance_m()
		if sim != null and sim.is_finished():
			finish_run_with_result(sim.result())

func finish_run_with_result(player_res: RunResult) -> void:
	_phase = "finished"
	var a := Game.state.active_car().assembly
	WearModel.apply_run(a, player_res.overrev_seconds)
	Game.state.clock.advance_hours(0.5)

	var outcome: Dictionary = {}
	if active_rival_id != "":
		var r_res := _rival_run_result
		if r_res == null:
			r_res = Game.state.ladder.simulate_rival_run(active_rival_id, Game.catalog)
		outcome = Game.state.ladder.resolve_race(active_rival_id, player_res, r_res, Game.state.inventory)

	Game.autosave()
	_timeslip.show_timeslip(player_res, outcome)
	_timeslip.visible = true

var _layout_signature: Vector4 = Vector4.ZERO

func _process(delta: float) -> void:
	if _top_panel != null and _dash_panel != null:
		var sig := Vector4(_top_panel.get_combined_minimum_size().y, _dash_panel.get_combined_minimum_size().y, get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y)
		if sig != _layout_signature:
			_layout_signature = sig
			_queue_layout()
	if _layout_phase != _phase:
		_layout_phase = _phase
		_layout_ui()
	if _phase == "staging" or _phase == "racing":
		advance_sim(delta)
	_update_hud()

func _update_hud() -> void:
	_msg_lbl.visible = last_message != ""
	if sim == null:
		_hud_lbl.text = "DRAG STRIP — Select Test Pass or a Stock-Class Rival"
		return
	var kmh := sim.speed_mps() * 3.6
	if ResponsiveUI.is_narrow(self):
		_hud_lbl.text = "Gear %d  |  %d RPM\n%.0f km/h  |  %.0f / 402 m" % [
			sim.gear(), int(round(sim.rpm())), kmh, sim.distance_m()
		]
	else:
		_hud_lbl.text = "Gear: %d  |  RPM: %d  |  Speed: %.0f km/h  |  Dist: %.0f / 402 m" % [
			sim.gear(), int(round(sim.rpm())), kmh, sim.distance_m()
		]
	_tach_bar.value = sim.rpm()
	if _phase == "staging":
		if _tree.is_green:
			_shift_light_lbl.text = "GREEN! GO! GO! GO!"
			_shift_light_lbl.add_theme_color_override("font_color", Color("#38e54d"))
		else:
			var in_band := sim.rpm() >= 3000.0 and sim.rpm() <= 4000.0
			_shift_light_lbl.text = "STAGING — Target 3000–4000 RPM (%d)%s" % [int(round(sim.rpm())), " [SWEET SPOT]" if in_band else ""]
			_shift_light_lbl.add_theme_color_override("font_color", Color("#7bed9f") if in_band else Color("#ffd166"))
	elif _phase == "racing":
		if sim.shift_light_on():
			_shift_light_lbl.text = ">>> SHIFT NOW! <<<"
			_shift_light_lbl.add_theme_color_override("font_color", Color("#ff4757"))
		else:
			_shift_light_lbl.text = "FULL THROTTLE! Gear %d" % sim.gear()
			_shift_light_lbl.add_theme_color_override("font_color", Color("#ffffff"))
	_msg_lbl.visible = last_message != ""
	_msg_lbl.text = last_message
