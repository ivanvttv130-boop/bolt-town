extends GutTest

const TEST_SAVE_DIR := "user://test_strip_saves"

func _clean_dir(path: String) -> void:
	var abs_p := ProjectSettings.globalize_path(path)
	if DirAccess.dir_exists_absolute(abs_p):
		var d := DirAccess.open(abs_p)
		if d != null:
			d.list_dir_begin()
			var f := d.get_next()
			while f != "":
				if f != "." and f != "..":
					var child := abs_p.path_join(f)
					if d.current_is_dir():
						_clean_dir(child)
					else:
						DirAccess.remove_absolute(child)
				f = d.get_next()
			d.list_dir_end()
		DirAccess.remove_absolute(abs_p)

func before_each():
	_clean_dir(TEST_SAVE_DIR)
	Game.storage = SaveStorage.new(Game.catalog, TEST_SAVE_DIR)
	Game.new_game()

func after_each():
	_clean_dir(TEST_SAVE_DIR)

func _load_strip() -> Node3D:
	var packed: PackedScene = load("res://src/scenes/strip/strip.tscn")
	var s: Node3D = packed.instantiate()
	add_child_autofree(s)
	return s

func test_tree_sequence_timing():
	var tree := ChristmasTree.new()
	add_child_autofree(tree)
	tree.start_sequence()
	assert_eq(tree.amber_count, 0)
	assert_false(tree.is_green)
	tree.advance(0.5)
	assert_eq(tree.amber_count, 1)
	assert_false(tree.is_green)
	tree.advance(0.5)
	assert_eq(tree.amber_count, 2)
	tree.advance(0.5)
	assert_eq(tree.amber_count, 3)
	assert_false(tree.is_green)
	tree.advance(0.5)
	assert_true(tree.is_green)

func test_launch_before_green_is_jumped():
	var s := _load_strip()
	s.start_test_pass()
	s.advance_sim(1.0)
	s.trigger_launch()
	assert_true(s.sim.result().jumped)

func test_shift_input_changes_gear():
	var s := _load_strip()
	s.start_test_pass()
	s.advance_sim(2.1)
	s.set_throttle(true)
	s.trigger_launch()
	assert_eq(s.sim.gear(), 1)
	s.trigger_shift()
	assert_eq(s.sim.gear(), 2)

func test_camera_toggle_switches_views():
	var s := _load_strip()
	var mode1: String = s.camera_mode()
	s.toggle_camera()
	var mode2: String = s.camera_mode()
	assert_ne(mode1, mode2)
	s.toggle_camera()
	assert_eq(s.camera_mode(), mode1)

func test_timeslip_shows_reaction_et_and_top_speed():
	var panel := TimeslipPanel.new()
	add_child_autofree(panel)
	var r := RunResult.new()
	r.reaction_time = 0.23
	r.elapsed_time = 16.45
	r.quarter_mile_time = 16.68
	r.top_speed_kmh = 132.4
	r.launch_quality = "good"
	r.finished = true
	panel.show_timeslip(r, {})
	var txt := panel.summary_text()
	assert_true(txt.contains("0.23"))
	assert_true(txt.contains("16.45"))
	assert_true(txt.contains("132.4"))

func test_rival_win_awards_first_trophy():
	var s := _load_strip()
	s.start_rival_race("mabel")
	var fast := RunResult.new()
	fast.finished = true
	fast.jumped = false
	fast.reaction_time = 0.05
	fast.elapsed_time = 14.0
	fast.quarter_mile_time = 14.05
	fast.top_speed_kmh = 155.0
	s.finish_run_with_result(fast)
	assert_eq(Game.state.ladder.trophies.size(), 1)

func test_run_wears_parts_but_never_removes_car():
	var s := _load_strip()
	var cars_before := Game.state.cars.size()
	s.start_test_pass()
	var r := RunResult.new()
	r.finished = true
	r.overrev_seconds = 2.0
	r.elapsed_time = 17.5
	r.quarter_mile_time = 17.8
	r.top_speed_kmh = 120.0
	s.finish_run_with_result(r)
	assert_eq(Game.state.cars.size(), cars_before)
	assert_lt(Game.state.active_car().assembly.slots["carburettor"].condition, 100.0)

func test_missing_part_blocks_staging():
	var a := Game.state.active_car().assembly
	for i in range(4):
		a.loosen_fastener("carburettor", i)
	a.disconnect_line("carburettor", "fuel_hose")
	a.disconnect_line("carburettor", "throttle_linkage")
	a.lift_part("carburettor")
	var s := _load_strip()
	var ok: bool = s.start_test_pass()
	assert_false(ok)
	assert_true(s.last_message.to_lower().contains("carburettor"))

func test_touch_controls_present_and_sized():
	var s := _load_strip()
	for btn_name in ["ThrottleBtn", "ShiftBtn", "CameraBtn"]:
		var btn: Button = s.find_child(btn_name, true, false)
		assert_not_null(btn, "Strip missing button %s" % btn_name)
		assert_gte(btn.custom_minimum_size.x, 64.0)
		assert_gte(btn.custom_minimum_size.y, 64.0)

func test_driver_view_clears_cabin_for_both_cars_and_restores_exterior():
	for id in ["pippin_pup", "comet_coupe"]:
		var owned := OwnedCar.create(id, CarAssembly.stock(Game.catalog, id))
		Game.state.cars.clear()
		Game.state.cars.append(owned)
		Game.state.active_car_uid = owned.uid
		var s := _load_strip()
		var cv: CarVisual = s._player_visual
		var body := cv.part_node("body") as MeshInstance3D
		var before: Array = []
		for i in range(body.mesh.get_surface_count()):
			before.append(body.get_active_material(i))
		s.toggle_camera()
		assert_true(s._cam.global_transform.is_equal_approx(cv.driver_camera_transform()))
		for i in range(body.mesh.get_surface_count()):
			assert_true(body.get_active_material(i) is ShaderMaterial, id + " driver view should clear the cabin")
		s.toggle_camera()
		for i in range(body.mesh.get_surface_count()):
			assert_eq(body.get_active_material(i), before[i], id + " exterior restored")
		s.toggle_camera()
		cv.set_body_colour(Color.GREEN)
		s.toggle_camera()
		var found := false
		for i in range(body.mesh.get_surface_count()):
			var m := body.get_active_material(i) as BaseMaterial3D
			assert_not_null(m)
			if m != null and m.resource_name == "body_paint":
				found = true
				assert_eq(m.albedo_color, Color.GREEN)
		assert_true(found)
