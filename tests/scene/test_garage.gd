extends GutTest

const TEST_SAVE_DIR := "user://test_garage_saves"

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

func _load_garage() -> Node3D:
	var packed: PackedScene = load("res://src/scenes/garage/garage.tscn")
	var g: Node3D = packed.instantiate()
	add_child_autofree(g)
	return g

func test_garage_loads_active_car():
	var g := _load_garage()
	assert_not_null(g.car_visual)
	assert_eq(g.car_visual.car_id, "pippin_pup")

func test_tap_bolt_loosens_then_tightens():
	var g := _load_garage()
	var a := Game.state.active_car().assembly
	assert_true(a.slots["carburettor"].fasteners_tight[0])
	g.tap_bolt("carburettor", 0)
	assert_false(a.slots["carburettor"].fasteners_tight[0])
	g.tap_bolt("carburettor", 0)
	assert_true(a.slots["carburettor"].fasteners_tight[0])

func test_remove_carb_to_bench():
	var g := _load_garage()
	g.select_slot("carburettor")
	for i in range(4):
		g.tap_bolt("carburettor", i)
	g.tap_connection("carburettor", "fuel_hose")
	g.tap_connection("carburettor", "throttle_linkage")
	g.lift_selected()
	var a := Game.state.active_car().assembly
	assert_eq(a.bench.size(), 1)
	assert_null(a.slots["carburettor"])
	assert_false(g.car_visual.part_node("carburettor").visible)

func test_blocked_intake_shows_reason():
	var g := _load_garage()
	g.tap_bolt("intake_manifold", 0)
	assert_true(g.last_message.to_lower().contains("carburettor"), "Expected blocked message naming carburettor, got: %s" % g.last_message)

func test_hint_highlights_next_target():
	var g := _load_garage()
	Game.state.hints_enabled = true
	g.select_slot("carburettor")
	assert_eq(g.current_hint.action, "loosen")
	assert_eq(g.current_hint.slot, "carburettor")
	assert_eq(g.current_hint.index, 0)

func test_swap_carb_changes_dyno():
	var g := _load_garage()
	var before: Dictionary = g.run_dyno()
	var sport_def := Game.catalog.get_part("carb_sport")
	var sport := InstalledPart.create(sport_def, false, 100.0)
	Game.state.inventory.add(sport)

	g.select_slot("carburettor")
	for i in range(4):
		g.tap_bolt("carburettor", i)
	g.tap_connection("carburettor", "fuel_hose")
	g.tap_connection("carburettor", "throttle_linkage")
	g.lift_selected()

	g.fit_part(sport.uid, "carburettor")
	for i in range(4):
		g.tap_bolt("carburettor", i)
	g.tap_connection("carburettor", "fuel_hose")
	g.tap_connection("carburettor", "throttle_linkage")

	var after: Dictionary = g.run_dyno()
	assert_gt(after.hp, before.hp)
	assert_lt(after.et, before.et)

func test_loose_bolt_shows_symptom_and_lowers_dyno():
	var g := _load_garage()
	var before: Dictionary = g.run_dyno()
	g.tap_bolt("carburettor", 0)
	var after: Dictionary = g.run_dyno()
	assert_gt(after.symptoms.size(), 0)
	assert_lt(after.hp, before.hp)

func test_tyre_swap_requires_jack():
	var g := _load_garage()
	g.select_slot("tyre_rl")
	for i in range(4):
		g.tap_bolt("tyre_rl", i)
	g.lift_selected()
	assert_not_null(Game.state.active_car().assembly.slots["tyre_rl"], "Tyre should not lift with jack down")
	g.toggle_jack()
	g.lift_selected()
	assert_null(Game.state.active_car().assembly.slots["tyre_rl"], "Tyre should lift with jack raised")

func test_leaving_garage_moves_bench_to_inventory_once():
	var g := _load_garage()
	g.select_slot("carburettor")
	for i in range(4):
		g.tap_bolt("carburettor", i)
	g.tap_connection("carburettor", "fuel_hose")
	g.tap_connection("carburettor", "throttle_linkage")
	g.lift_selected()
	assert_eq(Game.state.active_car().assembly.bench.size(), 1)
	g.flush_bench_to_inventory()
	g.flush_bench_to_inventory()
	assert_eq(Game.state.active_car().assembly.bench.size(), 0)
	assert_eq(Game.state.inventory.parts.size(), 1)

func test_garage_change_autosaves():
	var g := _load_garage()
	g.tap_bolt("carburettor", 0)
	var loaded := Game.storage.load()
	assert_true(loaded.ok)
	assert_false(loaded.state.active_car().assembly.slots["carburettor"].fasteners_tight[0])

func test_trophy_shelf_shows_trophies():
	Game.state.ladder.trophies.append("Stock Cup – Mabel Quick")
	var g := _load_garage()
	assert_true(g.trophy_text().contains("Mabel Quick"))

func _marker_garage(id: String = "pippin_pup") -> Array:
	if id != Game.state.active_car().assembly.car_id:
		var c := OwnedCar.create(id, CarAssembly.stock(Game.catalog, id))
		Game.state.cars.clear()
		Game.state.cars.append(c)
		Game.state.active_car_uid = c.uid
	var vp := SubViewport.new()
	vp.size = Vector2i(480, 1000)
	vp.own_world_3d = true
	add_child_autofree(vp)
	var g: Node3D = (load("res://src/scenes/garage/garage.tscn") as PackedScene).instantiate()
	vp.add_child(g)
	g.select_slot("carburettor")
	g._cam.finish_transition()
	return [vp, g]

func _tap_marker(g: Node3D, slot: String, index: int, conn: String = "") -> void:
	var m: Dictionary = g.markers.find_marker(slot, index, conn)
	assert_false(m.is_empty())
	if not m.is_empty():
		g._on_tap(g._cam.unproject_position((m.holder as Node3D).global_position))

func test_marker_taps_change_bolts_and_connections_on_both_cars():
	for id in ["pippin_pup", "comet_coupe"]:
		var data := _marker_garage(id)
		var g: Node3D = data[1]
		var a := Game.state.active_car().assembly
		_tap_marker(g, "carburettor", 0)
		assert_false(a.slots["carburettor"].fasteners_tight[0], id + " marker loosens bolt")
		assert_true(g.current_hint.action == "loosen", "Hint continues removing bolts")
		assert_gt(g._floaters.size(), 0, "Tapping shows a floating label")
		_tap_marker(g, "carburettor", 0)
		assert_true(a.slots["carburettor"].fasteners_tight[0], id + " marker tightens bolt")
		_tap_marker(g, "carburettor", -1, "fuel_hose")
		assert_false(a.slots["carburettor"].connections_made["fuel_hose"])
		_tap_marker(g, "carburettor", -1, "fuel_hose")
		assert_true(a.slots["carburettor"].connections_made["fuel_hose"])
		(data[0] as SubViewport).free()

func test_marker_accepts_tap_near_but_not_on_marker():
	var data := _marker_garage()
	var g: Node3D = data[1]
	var m: Dictionary = g.markers.find_marker("carburettor", 0)
	var pos: Vector2 = g._cam.unproject_position((m.holder as Node3D).global_position)
	var near: Dictionary = g.markers.pick(pos + Vector2(-30, -30))
	assert_false(near.is_empty(), "A tap within 48 px should hit a marker")
	assert_true(g.markers.pick(Vector2(-500, -500)).is_empty())

func test_tyre_marker_taps_for_all_four_wheels():
	var data := _marker_garage()
	var g: Node3D = data[1]
	var a := Game.state.active_car().assembly
	for slot in PartCatalog.TYRE_SLOTS:
		g._on_part_picker_selected(PartCatalog.REMOVABLE_SLOTS.find(slot))
		g._cam.finish_transition()
		assert_true(a.jack_raised)
		assert_eq(g.selected_slot, slot)
		_tap_marker(g, slot, 1)
		assert_false(a.slots[slot].fasteners_tight[1], slot)

func test_tapping_loose_part_lifts_it_and_fitting_drops_it_back():
	var data := _marker_garage()
	var g: Node3D = data[1]
	var a := Game.state.active_car().assembly
	var p: Node3D = g.car_visual.part_node("carburettor")
	var home := p.transform
	_tap_marker(g, "carburettor", 0)
	for i in range(1, 4):
		g.tap_bolt("carburettor", i)
	g.tap_connection("carburettor", "fuel_hose")
	g.tap_connection("carburettor", "throttle_linkage")
	assert_true(a.can_lift("carburettor"))
	var c: Vector3 = g.markers.centre("carburettor")
	var uid: int = a.slots["carburettor"].uid
	g._on_tap(g._cam.unproject_position(c))
	assert_null(a.slots["carburettor"])
	assert_false(p.visible)
	assert_true(g.markers._ghosts.has("carburettor"), "Removed part animates to the bench")
	g.fit_part(uid, "carburettor")
	assert_not_null(a.slots["carburettor"])
	assert_true(a.slots["carburettor"].all_fasteners_loose())
	assert_false(p.transform.is_equal_approx(home), "Fitted part starts above its socket")
	await get_tree().create_timer(0.6).timeout
	assert_true(p.transform.is_equal_approx(home), "Fitted part reaches its socket")

func test_phone_garage_and_repair_leave_most_screen_for_car():
	for screen in ["garage", "repair"]:
		var vp := SubViewport.new()
		vp.size = Vector2i(360, 740)
		add_child_autofree(vp)
		var inst: Node = (load(Game.SCENES[screen]) as PackedScene).instantiate()
		vp.add_child(inst)
		if inst is Control:
			(inst as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var g: Node3D
		if screen == "repair":
			inst.accept_job()
			g = inst._garage_host
		else:
			g = inst
		await get_tree().process_frame
		g._layout_ui()
		assert_false(g._left_panel.visible, screen + " drawer starts closed")
		assert_false(g._right_panel.visible)
		assert_lte(g._bottom_bar.get_global_rect().end.x, 361.0, screen + " bottom bar fits")
		var free_height: float = g._bottom.position.y - 72.0
		assert_gte(free_height / 740.0, 0.65, screen + " visible 3D area")
		if screen == "repair":
			assert_false(g._top_panel.visible)
			assert_lte(inst._work_bar.get_global_rect().end.x, 361.0)
		vp.free()
