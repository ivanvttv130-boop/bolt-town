class_name PerformanceModel
extends RefCounted

static func horsepower(a: CarAssembly, catalog: PartCatalog) -> float:
	var setup := CarSetup.from_assembly(a, catalog)
	return setup.hp

static func estimate_quarter_mile(a: CarAssembly, catalog: PartCatalog) -> float:
	var car := catalog.get_car(a.car_id)
	if car == null:
		return 0.0
	var setup := CarSetup.from_assembly(a, catalog)
	var res := QuarterMileSim.run(setup, RunInputs.ideal(car))
	return res.elapsed_time
