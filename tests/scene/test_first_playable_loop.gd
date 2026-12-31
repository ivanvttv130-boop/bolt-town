extends GutTest

const TEST_SAVE_DIR := "user://test_e2e_saves"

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

func test_buy_fit_dyno_race_faster():
	# 1. Measure stock dyno ET in the Garage
	var g_scene: PackedScene = load("res://src/scenes/garage/garage.tscn")
	var garage: Node3D = g_scene.instantiate()
	add_child_autofree(garage)
	var dyno_before: Dictionary = garage.run_dyno()
	assert_gt(float(dyno_before.et), 15.0)

	# 2. Earn extra cash with 2 quick repair jobs ($800 + $200+ = enough for full upgrade set $990)
	var r_scene: PackedScene = load("res://src/scenes/repair/repair.tscn")
	var repair: Control = r_scene.instantiate()
	add_child_autofree(repair)
	for _j in range(2):
		repair.accept_job()
		var cust_car: CarAssembly = repair.current_job.car
		var carb: InstalledPart = cust_car.slots["carburettor"]
		for i in range(carb.fasteners_tight.size()):
			if not carb.fasteners_tight[i]:
				cust_car.tighten_fastener("carburettor", i)
		for k in carb.connections_made:
			if not carb.connections_made[k]:
				cust_car.connect_line("carburettor", k)
		var jres: Dictionary = repair.finish_job()
		assert_true(jres.ok)

	# 3. Order carb_sport, intake_tunnel, and 4x tyre_slick
	for pid in ["carb_sport", "intake_tunnel", "tyre_slick", "tyre_slick", "tyre_slick", "tyre_slick"]:
		var buy_res := Game.state.store.buy(pid, Game.state.money, Game.state.clock, Game.catalog)
		assert_true(buy_res.ok, "Failed to buy %s: %s" % [pid, buy_res.reason])
		Game.state.money = buy_res.money

	# 4. Sleep until morning via Hub -> delivers all 6 parts
	var h_scene: PackedScene = load("res://src/scenes/hub/hub.tscn")
	var hub: Control = h_scene.instantiate()
	add_child_autofree(hub)
	hub.on_sleep_pressed()
	assert_eq(Game.state.inventory.parts.size(), 6)

	# 5. Fit all 6 parts bolt by bolt in the Garage
	# Remove carb first, then intake
	garage.select_slot("carburettor")
	for i in range(4):
		garage.tap_bolt("carburettor", i)
	garage.tap_connection("carburettor", "fuel_hose")
	garage.tap_connection("carburettor", "throttle_linkage")
	garage.lift_selected()

	garage.select_slot("intake_manifold")
	for i in range(6):
		garage.tap_bolt("intake_manifold", i)
	garage.lift_selected()

	# Fit intake_tunnel first, tighten 6 bolts
	var intake_uid := -1
	var carb_uid := -1
	var tyre_uids: Array[int] = []
	for ip in Game.state.inventory.parts:
		if ip.part_id == "intake_tunnel":
			intake_uid = ip.uid
		elif ip.part_id == "carb_sport":
			carb_uid = ip.uid
		elif ip.part_id == "tyre_slick":
			tyre_uids.append(ip.uid)

	garage.fit_part(intake_uid, "intake_manifold")
	for i in range(6):
		garage.tap_bolt("intake_manifold", i)

	# Fit carb_sport, tighten 4 bolts, plug 2 lines
	garage.fit_part(carb_uid, "carburettor")
	for i in range(4):
		garage.tap_bolt("carburettor", i)
	garage.tap_connection("carburettor", "fuel_hose")
	garage.tap_connection("carburettor", "throttle_linkage")

	# Raise jack, swap all 4 tyres
	garage.toggle_jack()
	for idx in range(PartCatalog.TYRE_SLOTS.size()):
		var tslot: String = PartCatalog.TYRE_SLOTS[idx]
		garage.select_slot(tslot)
		for i in range(4):
			garage.tap_bolt(tslot, i)
		garage.lift_selected()
		garage.fit_part(tyre_uids[idx], tslot)
		for i in range(4):
			garage.tap_bolt(tslot, i)
	garage.toggle_jack()

	# 6. Dyno ET is now strictly lower and clean
	var dyno_after: Dictionary = garage.run_dyno()
	assert_eq(dyno_after.symptoms.size(), 0)
	assert_gt(float(dyno_after.hp), float(dyno_before.hp))
	assert_lt(float(dyno_after.et), float(dyno_before.et))

	# 7. Race Mabel at the Strip and beat her
	var s_scene: PackedScene = load("res://src/scenes/strip/strip.tscn")
	var strip: Node3D = s_scene.instantiate()
	add_child_autofree(strip)
	assert_true(strip.start_rival_race("mabel"))
	strip.advance_sim(2.05)
	strip.set_throttle(true)
	strip.trigger_launch()
	var guard := 0
	while not strip.sim.is_finished() and guard < 3000:
		if strip.sim.shift_light_on():
			strip.trigger_shift()
		strip.advance_sim(1.0 / 60.0)
		guard += 1
	assert_true(strip.sim.is_finished())
	assert_eq(Game.state.ladder.trophies.size(), 1)

	# 8. Save & reload -> progress intact
	Game.autosave()
	var money_saved := Game.state.money
	Game.state = null
	assert_true(Game.continue_game())
	assert_eq(Game.state.money, money_saved)
	assert_eq(Game.state.ladder.trophies.size(), 1)
	assert_eq(Game.state.active_car().assembly.slots["carburettor"].part_id, "carb_sport")
