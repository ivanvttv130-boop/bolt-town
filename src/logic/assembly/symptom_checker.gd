class_name SymptomChecker
extends RefCounted

static func check(assembly: CarAssembly, _catalog: PartCatalog) -> Array[Dictionary]:
	var symptoms: Array[Dictionary] = []
	if assembly == null:
		return symptoms

	# Check required removable slots for missing parts
	for slot in PartCatalog.REMOVABLE_SLOTS:
		var ip: InstalledPart = assembly.slots.get(slot, null)
		if ip == null:
			symptoms.append({
				"id": "missing_part",
				"slot": slot,
				"text": "Missing %s" % slot.replace("_", " "),
			})

	# Carburettor checks
	var carb: InstalledPart = assembly.slots.get(PartCatalog.SLOT_CARBURETTOR, null)
	if carb != null:
		var loose_carb := not carb.all_fasteners_tight()
		var open_fuel := not bool(carb.connections_made.get("fuel_hose", true))
		if loose_carb or open_fuel:
			symptoms.append({
				"id": "fuel_leak",
				"slot": PartCatalog.SLOT_CARBURETTOR,
				"text": "Fuel leak at carburettor",
			})
		var open_throttle := not bool(carb.connections_made.get("throttle_linkage", true))
		if open_throttle:
			symptoms.append({
				"id": "poor_idle",
				"slot": PartCatalog.SLOT_CARBURETTOR,
				"text": "Poor idle (throttle linkage disconnected)",
			})

	# Intake manifold checks
	var intake: InstalledPart = assembly.slots.get(PartCatalog.SLOT_INTAKE_MANIFOLD, null)
	if intake != null:
		if not intake.all_fasteners_tight():
			symptoms.append({
				"id": "vacuum_leak",
				"slot": PartCatalog.SLOT_INTAKE_MANIFOLD,
				"text": "Misfire (intake vacuum leak)",
			})

	# Tyre checks
	for slot in PartCatalog.TYRE_SLOTS:
		var tyre: InstalledPart = assembly.slots.get(slot, null)
		if tyre != null and not tyre.all_fasteners_tight():
			symptoms.append({
				"id": "loose_wheel",
				"slot": slot,
				"text": "Loose wheel bolts on %s" % slot.replace("_", " "),
			})

	return symptoms

static func penalties(symptoms: Array[Dictionary]) -> Dictionary:
	var hp_mult := 1.0
	var grip_mult := 1.0
	var seen: Dictionary = {}
	for s in symptoms:
		var sid: String = str(s.get("id", ""))
		var slot: String = str(s.get("slot", ""))
		var key := sid + ":" + slot
		if seen.has(key):
			continue
		seen[key] = true
		match sid:
			"fuel_leak":
				hp_mult *= 0.90
			"poor_idle":
				hp_mult *= 0.95
			"vacuum_leak":
				hp_mult *= 0.75
			"loose_wheel":
				grip_mult *= 0.80
	return {"hp_mult": hp_mult, "grip_mult": grip_mult}
