extends Node3D

var sim: QuarterMileSim = null
var rival_sim: QuarterMileSim = null
var active_rival_id: String = ""
var last_message: String = ""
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

func _setup_3d_track() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#6bb5f2")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#ffffff")
	e.ambient_light_energy = 0.7
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 1.3
	add_child(sun)

	# Grass ground
	var grass := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = Vector2(90, 560)
	grass.mesh = gm
	grass.position = Vector3(0.0, -0.02, -220.0)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color("#4a8f4d")
	grass.material_override = gmat
	add_child(grass)

	# Asphalt strip
	var road := MeshInstance3D.new()
	var rm := PlaneMesh.new()
	rm.size = Vector2(12.0, 520.0)
	road.mesh = rm
	road.position = Vector3(0.0, 0.0, -220.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color("#2f333b")
	road.material_override = rmat
	add_child(road)

	# Centre dashed line & distance markers
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color("#f5f6fa")
	for m in range(0, 440, 20):
		var dash := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.18, 0.02, 8.0)
		dash.mesh = bm
		dash.position = Vector3(0.0, 0.01, -float(m))
		dash.material_override = lmat
		add_child(dash)

	# Finish gantry at 402.336 m
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color("#e84118")
	var arch := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(13.0, 0.8, 0.6)
	arch.mesh = am
	arch.position = Vector3(0.0, 4.5, -402.336)
	arch.material_override = fmat
	add_child(arch)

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
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	# Top bar
	var top := HBoxContainer.new()
	top.position = Vector2(12, 10)
	top.size = Vector2(1256, 52)
	top.add_theme_constant_override("separation", 12)
	root.add_child(top)

	var back := Button.new()
	back.text = "Back to Town"
	back.custom_minimum_size = Vector2(140, 48)
	back.pressed.connect(func(): Game.go_to("hub"))
	top.add_child(back)

	_hud_lbl = Label.new()
	_hud_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_lbl.add_theme_font_size_override("font_size", 20)
	top.add_child(_hud_lbl)

	var cam_btn := Button.new()
	cam_btn.name = "CameraBtn"
	cam_btn.text = "Cam (C)"
	cam_btn.custom_minimum_size = Vector2(110, 64)
	cam_btn.pressed.connect(toggle_camera)
	top.add_child(cam_btn)

	# Christmas tree on left
	_tree = ChristmasTree.new()
	_tree.position = Vector2(20, 90)
	root.add_child(_tree)

	# Tachometer + Shift light at bottom centre
	var dash := VBoxContainer.new()
	dash.position = Vector2(360, 560)
	dash.size = Vector2(560, 140)
	dash.add_theme_constant_override("separation", 6)
	root.add_child(dash)

	_shift_light_lbl = Label.new()
	_shift_light_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shift_light_lbl.add_theme_font_size_override("font_size", 22)
	_shift_light_lbl.text = "Hold GAS to rev (3000-4000 RPM), tap LAUNCH on GREEN!"
	dash.add_child(_shift_light_lbl)

	_tach_bar = ProgressBar.new()
	_tach_bar.min_value = 0.0
	_tach_bar.max_value = 6500.0
	_tach_bar.custom_minimum_size = Vector2(540, 32)
	dash.add_child(_tach_bar)

	_msg_lbl = Label.new()
	_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_lbl.add_theme_font_size_override("font_size", 18)
	_msg_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	dash.add_child(_msg_lbl)

	# Touch controls: Throttle (bottom-right), Shift & Launch (bottom-left)
	var throttle_btn := Button.new()
	throttle_btn.name = "ThrottleBtn"
	throttle_btn.text = "HOLD GAS\n(Space / W)"
	throttle_btn.custom_minimum_size = Vector2(180, 100)
	throttle_btn.position = Vector2(1080, 596)
	throttle_btn.button_down.connect(func(): set_throttle(true))
	throttle_btn.button_up.connect(func(): set_throttle(false))
	root.add_child(throttle_btn)

	var shift_btn := Button.new()
	shift_btn.name = "ShiftBtn"
	shift_btn.text = "SHIFT\n(Shift / E)"
	shift_btn.custom_minimum_size = Vector2(160, 100)
	shift_btn.position = Vector2(20, 596)
	shift_btn.pressed.connect(trigger_shift)
	root.add_child(shift_btn)

	_launch_btn = Button.new()
	_launch_btn.name = "LaunchBtn"
	_launch_btn.text = "LAUNCH\n(On Green)"
	_launch_btn.custom_minimum_size = Vector2(150, 100)
	_launch_btn.position = Vector2(192, 596)
	_launch_btn.pressed.connect(trigger_launch)
	root.add_child(_launch_btn)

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

func _process(delta: float) -> void:
	if _phase == "staging" or _phase == "racing":
		advance_sim(delta)
	_update_hud()

func _update_hud() -> void:
	if sim == null:
		_hud_lbl.text = "DRAG STRIP — Select Test Pass or a Stock-Class Rival"
		return
	var kmh := sim.speed_mps() * 3.6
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
	_msg_lbl.text = last_message
