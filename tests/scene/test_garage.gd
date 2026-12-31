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
