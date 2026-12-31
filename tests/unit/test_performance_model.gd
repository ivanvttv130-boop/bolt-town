extends GutTest

var catalog: PartCatalog

func before_each():
	catalog = PartCatalog.load_default()

func _swap_part(a: CarAssembly, slot: String, new_part_id: String) -> void:
	var def := catalog.get_part(new_part_id)
	a.slots[slot] = InstalledPart.create(def, true, 100.0)

func test_stock_pippin_hp_is_base():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	assert_almost_eq(PerformanceModel.horsepower(a, catalog), 90.0, 0.2)

func test_sport_carb_raises_hp():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	_swap_part(a, "carburettor", "carb_sport")
	assert_almost_eq(PerformanceModel.horsepower(a, catalog), 97.2, 0.2)

func test_worn_parts_lower_hp():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	for slot in a.slots:
		if a.slots[slot] != null:
			a.slots[slot].condition = 0.0
	assert_almost_eq(PerformanceModel.horsepower(a, catalog), 63.0, 0.2)

func test_symptom_lowers_hp():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	a.slots["intake_manifold"].fasteners_tight[0] = false
	assert_almost_eq(PerformanceModel.horsepower(a, catalog), 67.5, 0.2)

func test_stock_estimate_is_plausible():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	var et := PerformanceModel.estimate_quarter_mile(a, catalog)
	assert_gt(et, 15.0, "Stock Pippin ET should be > 15.0s, got %f" % et)
	assert_lt(et, 22.0, "Stock Pippin ET should be < 22.0s, got %f" % et)

func test_better_parts_lower_estimate():
	var stock_a := CarAssembly.stock(catalog, "pippin_pup")
	var upgraded := CarAssembly.stock(catalog, "pippin_pup")
	_swap_part(upgraded, "carburettor", "carb_sport")
	_swap_part(upgraded, "intake_manifold", "intake_tunnel")
	for s in PartCatalog.TYRE_SLOTS:
		_swap_part(upgraded, s, "tyre_slick")
	var et_stock := PerformanceModel.estimate_quarter_mile(stock_a, catalog)
	var et_up := PerformanceModel.estimate_quarter_mile(upgraded, catalog)
	assert_lt(et_up, et_stock, "Upgraded Pippin should be faster than stock")

func test_dyno_and_batch_sim_agree():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	var car := catalog.get_car("pippin_pup")
	var setup := CarSetup.from_assembly(a, catalog)
	var batch := QuarterMileSim.run(setup, RunInputs.ideal(car))
	var dyno := PerformanceModel.estimate_quarter_mile(a, catalog)
	assert_almost_eq(dyno, batch.elapsed_time, 0.0001)

func test_wheelspin_and_bog_slower_than_good_launch():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	var car := catalog.get_car("pippin_pup")
	var setup := CarSetup.from_assembly(a, catalog)

	var good_in := RunInputs.ideal(car)
	good_in.launch_rpm = 3500.0
	var good_res := QuarterMileSim.run(setup, good_in)

	var spin_in := RunInputs.ideal(car)
	spin_in.launch_rpm = 5500.0
	var spin_res := QuarterMileSim.run(setup, spin_in)

	var bog_in := RunInputs.ideal(car)
	bog_in.launch_rpm = 1500.0
	var bog_res := QuarterMileSim.run(setup, bog_in)

	assert_eq(good_res.launch_quality, "good")
	assert_eq(spin_res.launch_quality, "wheelspin")
	assert_eq(bog_res.launch_quality, "bog")
	assert_gt(spin_res.elapsed_time, good_res.elapsed_time)
	assert_gt(bog_res.elapsed_time, good_res.elapsed_time)

func test_perfect_shift_faster_than_early_shift():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	var car := catalog.get_car("pippin_pup")
	var setup := CarSetup.from_assembly(a, catalog)

	var ideal := RunInputs.ideal(car)
	var early := RunInputs.ideal(car)
	var early_shifts: Array[float] = []
	for r in ideal.shift_rpms:
		early_shifts.append(r - 1000.0)
	early.shift_rpms = early_shifts

	var res_ideal := QuarterMileSim.run(setup, ideal)
	var res_early := QuarterMileSim.run(setup, early)
	assert_lt(res_ideal.elapsed_time, res_early.elapsed_time)
	assert_gt(res_ideal.perfect_shifts, 0)

func test_negative_reaction_is_jumped():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	var car := catalog.get_car("pippin_pup")
	var setup := CarSetup.from_assembly(a, catalog)
	var inp := RunInputs.ideal(car)
	inp.reaction_time = -0.1
	var res := QuarterMileSim.run(setup, inp)
	assert_true(res.jumped)
	assert_true(res.finished)

func test_overrev_counts_seconds():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	var car := catalog.get_car("pippin_pup")
	var setup := CarSetup.from_assembly(a, catalog)
	var inp := RunInputs.ideal(car)
	inp.shift_rpms = [99999.0]
	var res := QuarterMileSim.run(setup, inp)
	assert_gt(res.overrev_seconds, 0.0)

func test_interactive_matches_batch():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	var car := catalog.get_car("pippin_pup")
	var setup := CarSetup.from_assembly(a, catalog)
	var batch := QuarterMileSim.run(setup, RunInputs.ideal(car))

	var sim := QuarterMileSim.new(setup)
	sim.launch(3500.0, 0.0)
	sim.set_throttle(true)
	var dt := 1.0 / 60.0
	var guard := 0
	while not sim.is_finished() and guard < 6000:
		if sim.shift_light_on():
			sim.shift()
		sim.step(dt)
		guard += 1
	var inter := sim.result()
	assert_true(inter.finished)
	assert_almost_eq(inter.elapsed_time, batch.elapsed_time, 0.05)

func test_missing_carb_not_runnable():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	for i in range(4):
		a.loosen_fastener("carburettor", i)
	a.disconnect_line("carburettor", "fuel_hose")
	a.disconnect_line("carburettor", "throttle_linkage")
	a.lift_part("carburettor")
	var setup := CarSetup.from_assembly(a, catalog)
	assert_false(setup.runnable)
