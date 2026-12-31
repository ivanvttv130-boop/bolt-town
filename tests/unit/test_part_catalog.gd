extends GutTest

var catalog: PartCatalog

func before_each():
	catalog = PartCatalog.load_default()

func test_loads_all_parts():
	var sport := catalog.get_part("carb_sport")
	assert_not_null(sport, "carb_sport should load")
	assert_almost_eq(sport.hp_mult, 1.08, 0.001)
	assert_null(catalog.get_part("nope"), "unknown part should return null")

func test_store_lists_only_non_rare_store_parts():
	var listings := catalog.store_listings()
	var ids: Array[String] = []
	for p in listings:
		ids.append(p.id)
	ids.sort()
	var expected: Array[String] = [
		"carb_sport",
		"carb_stock",
		"intake_stock",
		"intake_tunnel",
		"tyre_slick",
		"tyre_stock",
		"tyre_street",
	]
	assert_eq(ids, expected, "Store should list exactly the 7 non-rare store parts")
	assert_false(ids.has("carb_twin"), "carb_twin must not be in store")

func test_rare_parts_are_trophy_only():
	var rares := catalog.rare_parts()
	var ids: Array[String] = []
	for p in rares:
		ids.append(p.id)
		assert_false(p.sold_in_store, "Rare part %s must not be sold in store" % p.id)
	assert_eq(ids, ["carb_twin"])

func test_intake_is_blocked_by_carburettor():
	var intake := catalog.get_part("intake_stock")
	assert_not_null(intake)
	assert_true(intake.blocked_by_kinds.has("carburettor"))

func test_fits_slot():
	assert_true(catalog.fits_slot("tyre_slick", "tyre_rr"))
	assert_false(catalog.fits_slot("carb_sport", "tyre_rr"))

func test_two_car_models():
	var pippin := catalog.get_car("pippin_pup")
	var comet := catalog.get_car("comet_coupe")
	assert_not_null(pippin)
	assert_not_null(comet)
	assert_eq(pippin.display_name, "Pippin Pup")
	assert_eq(comet.display_name, "Comet Coupe")
	for car in [pippin, comet]:
		for slot in car.stock_parts:
			var part_id: String = car.stock_parts[slot]
			assert_not_null(catalog.get_part(part_id), "Stock part %s for %s must exist" % [part_id, car.id])
