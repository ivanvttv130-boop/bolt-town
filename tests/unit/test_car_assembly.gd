extends GutTest

var catalog: PartCatalog

func before_each():
	catalog = PartCatalog.load_default()

func test_stock_car_is_complete():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	for slot in PartCatalog.all_slots():
		var ip: InstalledPart = a.slots.get(slot, null)
		assert_not_null(ip, "Slot %s should be filled" % slot)
		for tight in ip.fasteners_tight:
			assert_true(tight, "Fastener on %s should be tight" % slot)
		for conn_id in ip.connections_made:
			assert_true(ip.connections_made[conn_id], "Connection %s on %s should be made" % [conn_id, slot])
	assert_eq(a.bench.size(), 0, "Bench should start empty")

func test_intake_cannot_be_removed_before_carb():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	assert_eq(a.blockers_for("intake_manifold"), ["carburettor"])
	assert_false(a.loosen_fastener("intake_manifold", 0))

func test_carb_lifts_only_when_loose_and_unplugged():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	for i in range(3):
		assert_true(a.loosen_fastener("carburettor", i))
	assert_true(a.disconnect_line("carburettor", "fuel_hose"))
	assert_true(a.disconnect_line("carburettor", "throttle_linkage"))
	assert_false(a.can_lift("carburettor"), "3 of 4 bolts loose should not allow lift")
	assert_true(a.loosen_fastener("carburettor", 3))
	assert_true(a.can_lift("carburettor"), "All bolts loose and unplugged should allow lift")
	var lifted := a.lift_part("carburettor")
	assert_not_null(lifted)
	assert_null(a.slots["carburettor"])
	assert_eq(a.bench.size(), 1)
	assert_eq(a.bench[0].uid, lifted.uid)

func test_intake_removable_after_carb():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	for i in range(4):
		a.loosen_fastener("carburettor", i)
	a.disconnect_line("carburettor", "fuel_hose")
	a.disconnect_line("carburettor", "throttle_linkage")
	assert_not_null(a.lift_part("carburettor"))
	assert_eq(a.blockers_for("intake_manifold"), [])
	for i in range(6):
		assert_true(a.loosen_fastener("intake_manifold", i))
	assert_true(a.can_lift("intake_manifold"))
	var intake := a.lift_part("intake_manifold")
	assert_not_null(intake)
	assert_null(a.slots["intake_manifold"])
	assert_eq(a.bench.size(), 2)

func test_tyre_needs_jack():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	for i in range(4):
		assert_true(a.loosen_fastener("tyre_rl", i))
	assert_false(a.can_lift("tyre_rl"), "Tyre cannot lift with jack down")
	a.jack_raised = true
	assert_true(a.can_lift("tyre_rl"), "Tyre can lift with jack raised")

func test_refit_order_intake_before_carb():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	for i in range(4):
		a.loosen_fastener("carburettor", i)
	a.disconnect_line("carburettor", "fuel_hose")
	a.disconnect_line("carburettor", "throttle_linkage")
	var carb := a.lift_part("carburettor")
	for i in range(6):
		a.loosen_fastener("intake_manifold", i)
	var intake := a.lift_part("intake_manifold")

	assert_false(a.place_part("carburettor", carb.uid), "Carb cannot be placed while intake slot is empty")
	assert_true(a.place_part("intake_manifold", intake.uid), "Intake places first")
	var placed_intake: InstalledPart = a.slots["intake_manifold"]
	assert_not_null(placed_intake)
	assert_true(placed_intake.all_fasteners_loose(), "Placed intake should have all fasteners loose")
	assert_true(a.place_part("carburettor", carb.uid), "Carb can be placed once intake is in")

func test_wrong_kind_rejected():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	a.jack_raised = true
	for i in range(4):
		a.loosen_fastener("tyre_rl", i)
	var tyre := a.lift_part("tyre_rl")
	for i in range(4):
		a.loosen_fastener("carburettor", i)
	a.disconnect_line("carburettor", "fuel_hose")
	a.disconnect_line("carburettor", "throttle_linkage")
	a.lift_part("carburettor")
	assert_false(a.place_part("carburettor", tyre.uid), "Tyre must not fit carburettor slot")

func test_hint_sequence_for_carb_removal():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	var actions: Array[String] = []
	for _step in range(12):
		var h := a.next_hint("carburettor", true)
		actions.append(h.action + (":" + h.connection if h.connection != "" else ""))
		match h.action:
			"loosen":
				a.loosen_fastener(h.slot, h.index)
			"disconnect":
				a.disconnect_line(h.slot, h.connection)
			"lift":
				a.lift_part(h.slot)
			"done":
				break
	assert_eq(actions, [
		"loosen", "loosen", "loosen", "loosen",
		"disconnect:fuel_hose", "disconnect:throttle_linkage",
		"lift", "done"
	])

func test_round_trip_dict():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	a.loosen_fastener("carburettor", 0)
	a.loosen_fastener("carburettor", 2)
	a.jack_raised = true
	for i in range(4):
		a.loosen_fastener("tyre_fl", i)
	a.lift_part("tyre_fl")

	var d := a.to_dict()
	var b := CarAssembly.from_dict(d, catalog)
	assert_eq(b.car_id, "pippin_pup")
	assert_true(b.jack_raised)
	assert_null(b.slots["tyre_fl"])
	assert_eq(b.bench.size(), 1)
	assert_eq(b.bench[0].part_id, "tyre_stock")
	var carb: InstalledPart = b.slots["carburettor"]
	assert_false(carb.fasteners_tight[0])
	assert_true(carb.fasteners_tight[1])
	assert_false(carb.fasteners_tight[2])
	assert_true(carb.fasteners_tight[3])
