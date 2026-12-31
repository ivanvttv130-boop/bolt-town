class_name CarSetup
extends RefCounted

var hp: float = 90.0
var mass_kg: float = 1050.0
var grip: float = 0.85
var gear_ratios: PackedFloat32Array = PackedFloat32Array([3.2, 2.1, 1.4, 1.0])
var final_drive: float = 3.7
var tyre_radius_m: float = 0.31
var redline_rpm: float = 6000.0
var shift_light_rpm: float = 5500.0
var runnable: bool = true

static func from_assembly(a: CarAssembly, catalog: PartCatalog) -> CarSetup:
	var setup := CarSetup.new()
	if a == null or catalog == null:
		setup.runnable = false
		return setup
	var car := catalog.get_car(a.car_id)
	if car == null:
		setup.runnable = false
		return setup

	var syms := SymptomChecker.check(a, catalog)
	var pen := SymptomChecker.penalties(syms)
	setup.runnable = true
	for s in syms:
		if s.get("id", "") == "missing_part":
			setup.runnable = false
			break

	# Horsepower: base_hp * product(part hp_mult) * average_part_condition_factor * symptom_hp_mult
	var part_hp_mult := 1.0
	var cond_sum := 0.0
	var cond_count := 0
	var total_mass := car.mass_kg
	for slot in a.slots:
		var ip: InstalledPart = a.slots[slot]
		if ip == null:
			continue
		var def := catalog.get_part(ip.part_id)
		if def != null:
			part_hp_mult *= def.hp_mult
			total_mass += def.weight_kg
		cond_sum += ip.condition
		cond_count += 1

	var avg_cond := (cond_sum / float(cond_count)) if cond_count > 0 else 0.0
	var cond_factor := 0.7 + 0.3 * (avg_cond / 100.0)
	setup.hp = car.base_hp * part_hp_mult * cond_factor * float(pen.hp_mult)
	setup.mass_kg = maxf(200.0, total_mass)

	# Grip: average grip of rear tyres * rear_suspension condition factor * symptom grip_mult
	var rl: InstalledPart = a.slots.get(PartCatalog.SLOT_TYRE_RL, null)
	var rr: InstalledPart = a.slots.get(PartCatalog.SLOT_TYRE_RR, null)
	var rl_grip := catalog.get_part(rl.part_id).grip if (rl != null and catalog.get_part(rl.part_id) != null) else 0.5
	var rr_grip := catalog.get_part(rr.part_id).grip if (rr != null and catalog.get_part(rr.part_id) != null) else 0.5
	var rear_susp: InstalledPart = a.slots.get(PartCatalog.SLOT_REAR_SUSPENSION, null)
	var susp_cond := rear_susp.condition if rear_susp != null else 100.0
	var susp_factor := 0.7 + 0.3 * (susp_cond / 100.0)
	setup.grip = ((rl_grip + rr_grip) * 0.5) * susp_factor * float(pen.grip_mult)

	setup.gear_ratios = car.gear_ratios
	setup.final_drive = car.final_drive
	setup.tyre_radius_m = car.tyre_radius_m
	setup.redline_rpm = car.redline_rpm
	setup.shift_light_rpm = car.shift_light_rpm
	return setup
