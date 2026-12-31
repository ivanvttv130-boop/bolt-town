class_name RepairJobs
extends RefCounted

const CUSTOMERS: Array[String] = [
	"Clara Sparkplug",
	"Bertie Manifold",
	"Tilly Tailpipe",
	"Gordy Gearbox",
	"Minnie Muffler",
	"Sidney Sump",
]

const FAULTS: Array[String] = [
	"loose_carb_bolt",
	"open_fuel_hose",
	"open_throttle_linkage",
]

func offer_for_day(day: int, reputation: int, catalog: PartCatalog) -> Dictionary:
	var fault_idx := posmod(day - 1, FAULTS.size())
	var fault := FAULTS[fault_idx]
	var customer := CUSTOMERS[posmod(day - 1, CUSTOMERS.size())]
	var car := CarAssembly.stock(catalog, "pippin_pup", 75.0)
	var complaint := "It misfires and smells of fuel"
	match fault:
		"loose_carb_bolt":
			car.loosen_fastener(PartCatalog.SLOT_CARBURETTOR, 0)
			complaint = "It misfires and smells of fuel"
		"open_fuel_hose":
			car.disconnect_line(PartCatalog.SLOT_CARBURETTOR, "fuel_hose")
			complaint = "It misfires and smells of fuel"
		"open_throttle_linkage":
			car.disconnect_line(PartCatalog.SLOT_CARBURETTOR, "throttle_linkage")
			complaint = "It won't idle properly"
	var rep := clampi(reputation, 0, 10)
	return {
		"job_id": "job_day_%d" % day,
		"customer": customer,
		"complaint": complaint,
		"car": car,
		"fault": fault,
		"base_pay": 80 + 5 * rep,
	}

func is_fixed(job: Dictionary, catalog: PartCatalog) -> bool:
	var car: CarAssembly = job.get("car", null)
	if car == null:
		return false
	var syms := SymptomChecker.check(car, catalog)
	return syms.is_empty()

func complete(job: Dictionary, hours_taken: float, reputation: int, catalog: PartCatalog) -> Dictionary:
	if not is_fixed(job, catalog):
		return {"ok": false, "pay": 0, "tip": 0, "reputation": reputation}
	var rep := clampi(reputation, 0, 10)
	var pay := 80 + 5 * rep
	var tip := 20 if hours_taken <= 2.0 else 0
	var new_rep := mini(10, rep + 1)
	return {"ok": true, "pay": pay, "tip": tip, "reputation": new_rep}
