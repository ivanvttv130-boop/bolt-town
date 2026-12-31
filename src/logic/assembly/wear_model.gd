class_name WearModel
extends RefCounted

static func apply_run(assembly: CarAssembly, overrev_seconds: float) -> void:
	if assembly == null:
		return
	var overrev := maxf(0.0, overrev_seconds)
	for slot in assembly.slots:
		var ip: InstalledPart = assembly.slots[slot]
		if ip == null:
			continue
		var drop := 1.0
		if PartCatalog.ENGINE_SLOTS.has(slot):
			drop += 2.0 * overrev
		ip.condition = maxf(0.0, ip.condition - drop)

static func repair_cost(part: InstalledPart) -> int:
	if part == null:
		return 0
	return ceili(maxf(0.0, 100.0 - part.condition) * 0.5)

static func repair(part: InstalledPart) -> void:
	if part == null:
		return
	part.condition = 100.0
