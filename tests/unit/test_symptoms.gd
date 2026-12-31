extends GutTest

var catalog: PartCatalog

func before_each():
	catalog = PartCatalog.load_default()

func _ids(symptoms: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for s in symptoms:
		out.append(s.id)
	return out

func test_stock_has_no_symptoms():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	var syms := SymptomChecker.check(a, catalog)
	assert_eq(syms.size(), 0)
	var pen := SymptomChecker.penalties(syms)
	assert_almost_eq(pen.hp_mult, 1.0, 0.001)
	assert_almost_eq(pen.grip_mult, 1.0, 0.001)

func test_loose_carb_bolt_is_fuel_leak():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	a.loosen_fastener("carburettor", 0)
	var syms := SymptomChecker.check(a, catalog)
	assert_true(_ids(syms).has("fuel_leak"))
	var pen := SymptomChecker.penalties(syms)
	assert_almost_eq(pen.hp_mult, 0.90, 0.001)

func test_open_fuel_hose_is_fuel_leak_once():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	a.loosen_fastener("carburettor", 0)
	a.disconnect_line("carburettor", "fuel_hose")
	var syms := SymptomChecker.check(a, catalog)
	var pen := SymptomChecker.penalties(syms)
	assert_almost_eq(pen.hp_mult, 0.90, 0.001)

func test_open_throttle_linkage_is_poor_idle():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	a.disconnect_line("carburettor", "throttle_linkage")
	var syms := SymptomChecker.check(a, catalog)
	assert_true(_ids(syms).has("poor_idle"))
	var pen := SymptomChecker.penalties(syms)
	assert_almost_eq(pen.hp_mult, 0.95, 0.001)

func test_loose_intake_bolt_is_vacuum_leak_misfire():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	a.slots["intake_manifold"].fasteners_tight[0] = false
	var syms := SymptomChecker.check(a, catalog)
	assert_true(_ids(syms).has("vacuum_leak"))
	var pen := SymptomChecker.penalties(syms)
	assert_almost_eq(pen.hp_mult, 0.75, 0.001)

func test_loose_wheel_reduces_grip():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	a.loosen_fastener("tyre_rl", 1)
	var syms := SymptomChecker.check(a, catalog)
	assert_true(_ids(syms).has("loose_wheel"))
	var pen := SymptomChecker.penalties(syms)
	assert_almost_eq(pen.grip_mult, 0.80, 0.001)

func test_missing_part_reported_but_part_kept():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	for i in range(4):
		a.loosen_fastener("carburettor", i)
	a.disconnect_line("carburettor", "fuel_hose")
	a.disconnect_line("carburettor", "throttle_linkage")
	a.lift_part("carburettor")
	var syms := SymptomChecker.check(a, catalog)
	assert_true(_ids(syms).has("missing_part"))
	assert_eq(a.bench.size(), 1)
