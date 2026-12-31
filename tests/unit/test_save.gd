extends GutTest

var catalog: PartCatalog
const TEST_BASE := "user://test_saves"

func before_each():
	catalog = PartCatalog.load_default()
	_clean_dir(TEST_BASE)

func after_each():
	_clean_dir(TEST_BASE)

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
	elif FileAccess.file_exists(abs_p):
		DirAccess.remove_absolute(abs_p)

func test_new_game_has_one_stock_pippin_and_800():
	var s := GameState.new_game(catalog)
	assert_eq(s.money, 800)
	assert_eq(s.cars.size(), 1)
	assert_eq(s.active_car().assembly.car_id, "pippin_pup")
	assert_true(s.hints_enabled)

func test_round_trip_full_state():
	var s := GameState.new_game(catalog)
	s.money = 432
	s.reputation = 4
	s.hints_enabled = false
	var buy_res := s.store.buy("carb_sport", s.money, s.clock, catalog)
	s.money = buy_res.money
	var mabel_run := s.ladder.simulate_rival_run("mabel", catalog)
	var win_run := RunResult.new()
	win_run.finished = true
	win_run.quarter_mile_time = mabel_run.quarter_mile_time - 1.0
	s.ladder.resolve_race("mabel", win_run, mabel_run, s.inventory)
	var ads := s.newspaper.ads_for_day(s.clock.day)
	var np_res := s.newspaper.buy(ads[0].ad_id, ads[0].asking_price, 1000, catalog)
	s.cars.append(np_res.car)

	var encoded := SaveCodec.encode(s)
	var dec := SaveCodec.decode(encoded, catalog)
	assert_true(dec.ok, dec.error)
	var s2: GameState = dec.state
	assert_eq(s2.money, s.money)
	assert_eq(s2.reputation, 4)
	assert_false(s2.hints_enabled)
	assert_eq(s2.store.pending.size(), 1)
	assert_eq(s2.ladder.trophies.size(), 1)
	assert_eq(s2.inventory.parts.size(), 1)
	assert_eq(s2.cars.size(), 2)

func test_mid_garage_state_survives():
	var s := GameState.new_game(catalog)
	var a := s.active_car().assembly
	for i in range(4):
		a.loosen_fastener("carburettor", i)
	a.disconnect_line("carburettor", "fuel_hose")
	a.disconnect_line("carburettor", "throttle_linkage")
	a.lift_part("carburettor")
	a.loosen_fastener("intake_manifold", 0)
	a.loosen_fastener("intake_manifold", 3)
	a.jack_raised = true

	var dec := SaveCodec.decode(SaveCodec.encode(s), catalog)
	assert_true(dec.ok)
	var a2: CarAssembly = dec.state.active_car().assembly
	assert_null(a2.slots["carburettor"])
	assert_eq(a2.bench.size(), 1)
	assert_eq(a2.bench[0].part_id, "carb_stock")
	assert_false(a2.bench[0].connections_made["fuel_hose"])
	assert_false(a2.slots["intake_manifold"].fasteners_tight[0])
	assert_false(a2.slots["intake_manifold"].fasteners_tight[3])
	assert_true(a2.slots["intake_manifold"].fasteners_tight[1])
	assert_true(a2.jack_raised)

func test_corrupt_save_rejected():
	var d1 := SaveCodec.decode("{not json", catalog)
	assert_false(d1.ok)
	assert_ne(d1.error, "")
	var s := GameState.new_game(catalog)
	var enc := SaveCodec.encode(s)
	var d2 := SaveCodec.decode(enc.substr(0, enc.length() / 2), catalog)
	assert_false(d2.ok)
	assert_ne(d2.error, "")

func test_foreign_file_rejected():
	var d := SaveCodec.decode('{"game": "other", "version": 1}', catalog)
	assert_false(d.ok)
	assert_ne(d.error, "")

func test_future_version_rejected():
	var d := SaveCodec.decode('{"game": "bolt_town", "version": 99}', catalog)
	assert_false(d.ok)
	assert_ne(d.error, "")

func test_missing_fields_get_defaults_and_clamps():
	var d := SaveCodec.decode('{"game": "bolt_town", "version": 1, "money": -50}', catalog)
	assert_true(d.ok, d.error)
	assert_eq(d.state.reputation, 0)
	assert_eq(d.state.money, 0)
	assert_gte(d.state.cars.size(), 1)

func test_storage_save_and_load():
	var st := SaveStorage.new(catalog, TEST_BASE)
	assert_true(st.is_available())
	var s := GameState.new_game(catalog)
	s.money = 999
	var sr := st.save(s)
	assert_true(sr.ok, sr.error)
	var lr := st.load()
	assert_true(lr.ok, lr.error)
	assert_eq(lr.source, "save")
	assert_eq(lr.state.money, 999)

func test_storage_falls_back_to_backup():
	var st := SaveStorage.new(catalog, TEST_BASE)
	var s1 := GameState.new_game(catalog)
	s1.money = 777
	assert_true(st.save(s1).ok)
	var s2 := GameState.new_game(catalog)
	s2.money = 888
	assert_true(st.save(s2).ok)
	# Corrupt main save
	var f := FileAccess.open(TEST_BASE.path_join("bolt_town_save.json"), FileAccess.WRITE)
	f.store_string("CORRUPT GARBAGE {{{")
	f.close()
	var lr := st.load()
	assert_true(lr.ok, lr.error)
	assert_eq(lr.source, "backup")
	assert_eq(lr.state.money, 777)

func test_no_save_returns_none():
	var st := SaveStorage.new(catalog, TEST_BASE)
	var lr := st.load()
	assert_false(lr.ok)
	assert_eq(lr.source, "none")

func test_unwritable_storage_reports_error():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEST_BASE))
	var blocked_path := TEST_BASE.path_join("blocked")
	var f := FileAccess.open(blocked_path, FileAccess.WRITE)
	f.store_string("i am a file, not a directory")
	f.close()
	var st := SaveStorage.new(catalog, blocked_path)
	assert_false(st.is_available())
	var sr := st.save(GameState.new_game(catalog))
	assert_false(sr.ok)
	assert_ne(sr.error, "")
