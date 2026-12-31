extends GutTest

var catalog: PartCatalog

func before_each():
	catalog = PartCatalog.load_default()

func test_wear_per_run_and_overrev():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	WearModel.apply_run(a, 0.0)
	for slot in a.slots:
		var ip: InstalledPart = a.slots[slot]
		if ip != null:
			assert_almost_eq(ip.condition, 99.0, 0.001, "Slot %s should be 99 after 1 clean run" % slot)
	WearModel.apply_run(a, 1.5)
	assert_almost_eq(a.slots["carburettor"].condition, 95.0, 0.001)
	assert_almost_eq(a.slots["tyre_rl"].condition, 98.0, 0.001)

func test_condition_floor_zero_and_repair():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	for _i in range(150):
		WearModel.apply_run(a, 2.0)
	for slot in a.slots:
		var ip: InstalledPart = a.slots[slot]
		if ip != null:
			assert_gte(ip.condition, 0.0, "Condition must never go below 0")
	var p: InstalledPart = a.slots["carburettor"]
	p.condition = 90.0
	assert_eq(WearModel.repair_cost(p), 5)
	WearModel.repair(p)
	assert_almost_eq(p.condition, 100.0, 0.001)
