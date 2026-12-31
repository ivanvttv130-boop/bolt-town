class_name CarAssembly
extends RefCounted

var car_id: String = ""
var catalog: PartCatalog = null
var slots: Dictionary = {}
var bench: Array[InstalledPart] = []
var jack_raised: bool = false

static func stock(p_catalog: PartCatalog, p_car_id: String, condition: float = 100.0) -> CarAssembly:
	var a := CarAssembly.new()
	a.car_id = p_car_id
	a.catalog = p_catalog
	a.jack_raised = false
	var car_def := p_catalog.get_car(p_car_id)
	for slot in PartCatalog.all_slots():
		a.slots[slot] = null
	if car_def != null:
		for slot in car_def.stock_parts:
			var part_id: String = car_def.stock_parts[slot]
			var def := p_catalog.get_part(part_id)
			if def != null:
				a.slots[slot] = InstalledPart.create(def, true, condition)
	return a

func blockers_for(slot: String) -> Array[String]:
	var out: Array[String] = []
	var ip: InstalledPart = slots.get(slot, null)
	if ip == null:
		return out
	var def := catalog.get_part(ip.part_id)
	if def == null:
		return out
	for blocker_kind in def.blocked_by_kinds:
		for other_slot in slots:
			if other_slot == slot:
				continue
			if PartCatalog.slot_kind(other_slot) == blocker_kind and slots[other_slot] != null:
				out.append(other_slot)
	out.sort()
	return out

func _prereqs_missing_for_place(slot: String) -> Array[String]:
	# A slot S cannot be placed until any slot T that S blocks (T.blocked_by_kinds contains S's kind) is filled.
	var missing: Array[String] = []
	var my_kind := PartCatalog.slot_kind(slot)
	for other_slot in PartCatalog.REMOVABLE_SLOTS:
		if other_slot == slot:
			continue
		var other_kind := PartCatalog.slot_kind(other_slot)
		# Check if parts of other_kind are blocked by my_kind
		var other_blocked := false
		for p in catalog.all_parts():
			if p.kind == other_kind and p.blocked_by_kinds.has(my_kind):
				other_blocked = true
				break
		if other_blocked and slots.get(other_slot, null) == null:
			missing.append(other_slot)
	missing.sort()
	return missing

func loosen_fastener(slot: String, index: int) -> bool:
	if PartCatalog.is_fixed_slot(slot):
		return false
	var ip: InstalledPart = slots.get(slot, null)
	if ip == null:
		return false
	if blockers_for(slot).size() > 0:
		return false
	if index < 0 or index >= ip.fasteners_tight.size():
		return false
	if not ip.fasteners_tight[index]:
		return false
	ip.fasteners_tight[index] = false
	return true

func tighten_fastener(slot: String, index: int) -> bool:
	if PartCatalog.is_fixed_slot(slot):
		return false
	var ip: InstalledPart = slots.get(slot, null)
	if ip == null:
		return false
	if blockers_for(slot).size() > 0:
		return false
	if index < 0 or index >= ip.fasteners_tight.size():
		return false
	if ip.fasteners_tight[index]:
		return false
	ip.fasteners_tight[index] = true
	return true

func disconnect_line(slot: String, connection_id: String) -> bool:
	if PartCatalog.is_fixed_slot(slot):
		return false
	var ip: InstalledPart = slots.get(slot, null)
	if ip == null:
		return false
	if blockers_for(slot).size() > 0:
		return false
	if not ip.connections_made.has(connection_id):
		return false
	if not ip.connections_made[connection_id]:
		return false
	ip.connections_made[connection_id] = false
	return true

func connect_line(slot: String, connection_id: String) -> bool:
	if PartCatalog.is_fixed_slot(slot):
		return false
	var ip: InstalledPart = slots.get(slot, null)
	if ip == null:
		return false
	if blockers_for(slot).size() > 0:
		return false
	if not ip.connections_made.has(connection_id):
		return false
	if ip.connections_made[connection_id]:
		return false
	ip.connections_made[connection_id] = true
	return true

func can_lift(slot: String) -> bool:
	if PartCatalog.is_fixed_slot(slot):
		return false
	var ip: InstalledPart = slots.get(slot, null)
	if ip == null:
		return false
	if blockers_for(slot).size() > 0:
		return false
	if PartCatalog.TYRE_SLOTS.has(slot) and not jack_raised:
		return false
	return ip.all_fasteners_loose() and ip.all_connections_open()

func lift_part(slot: String) -> InstalledPart:
	if not can_lift(slot):
		return null
	var ip: InstalledPart = slots[slot]
	slots[slot] = null
	bench.append(ip)
	return ip

func take_from_bench(uid: int) -> InstalledPart:
	for i in range(bench.size()):
		if bench[i].uid == uid:
			var ip := bench[i]
			bench.remove_at(i)
			return ip
	return null

func place_part(slot: String, uid: int) -> bool:
	if PartCatalog.is_fixed_slot(slot):
		return false
	if slots.get(slot, null) != null:
		return false
	if _prereqs_missing_for_place(slot).size() > 0:
		return false
	var found_idx := -1
	for i in range(bench.size()):
		if bench[i].uid == uid:
			found_idx = i
			break
	if found_idx == -1:
		return false
	var ip := bench[found_idx]
	if not catalog.fits_slot(ip.part_id, slot):
		return false
	bench.remove_at(found_idx)
	ip.set_all_loose_and_open()
	slots[slot] = ip
	return true

func next_hint(slot: String, removing: bool) -> Dictionary:
	var empty_hint := {"action": "done", "slot": slot, "index": -1, "connection": ""}
	if PartCatalog.is_fixed_slot(slot):
		return empty_hint
	var ip: InstalledPart = slots.get(slot, null)
	if removing:
		if ip == null:
			return empty_hint
		var blockers := blockers_for(slot)
		if blockers.size() > 0:
			return {"action": "remove_blocker", "slot": blockers[0], "index": -1, "connection": ""}
		for i in range(ip.fasteners_tight.size()):
			if ip.fasteners_tight[i]:
				return {"action": "loosen", "slot": slot, "index": i, "connection": ""}
		var def := catalog.get_part(ip.part_id)
		if def != null:
			for conn_id in def.connection_ids:
				if ip.connections_made.get(conn_id, false):
					return {"action": "disconnect", "slot": slot, "index": -1, "connection": conn_id}
		if PartCatalog.TYRE_SLOTS.has(slot) and not jack_raised:
			return {"action": "raise_jack", "slot": slot, "index": -1, "connection": ""}
		return {"action": "lift", "slot": slot, "index": -1, "connection": ""}
	else:
		if ip == null:
			var prereqs := _prereqs_missing_for_place(slot)
			if prereqs.size() > 0:
				return {"action": "place", "slot": prereqs[0], "index": -1, "connection": ""}
			return {"action": "place", "slot": slot, "index": -1, "connection": ""}
		var blockers := blockers_for(slot)
		if blockers.size() > 0:
			return {"action": "remove_blocker", "slot": blockers[0], "index": -1, "connection": ""}
		for i in range(ip.fasteners_tight.size()):
			if not ip.fasteners_tight[i]:
				return {"action": "tighten", "slot": slot, "index": i, "connection": ""}
		var def := catalog.get_part(ip.part_id)
		if def != null:
			for conn_id in def.connection_ids:
				if not ip.connections_made.get(conn_id, false):
					return {"action": "connect", "slot": slot, "index": -1, "connection": conn_id}
		return empty_hint

func to_dict() -> Dictionary:
	var slots_d: Dictionary = {}
	for slot in slots:
		var ip: InstalledPart = slots[slot]
		slots_d[slot] = ip.to_dict() if ip != null else null
	var bench_arr: Array = []
	for ip in bench:
		bench_arr.append(ip.to_dict())
	return {
		"car_id": car_id,
		"jack_raised": jack_raised,
		"slots": slots_d,
		"bench": bench_arr,
	}

static func from_dict(d: Dictionary, p_catalog: PartCatalog) -> CarAssembly:
	var a := CarAssembly.new()
	a.car_id = str(d.get("car_id", "pippin_pup"))
	a.catalog = p_catalog
	a.jack_raised = bool(d.get("jack_raised", false))
	for slot in PartCatalog.all_slots():
		a.slots[slot] = null
	var slots_d = d.get("slots", {})
	if slots_d is Dictionary:
		for slot in slots_d:
			var val = slots_d[slot]
			if val is Dictionary:
				a.slots[str(slot)] = InstalledPart.from_dict(val)
			else:
				a.slots[str(slot)] = null
	var bench_arr = d.get("bench", [])
	if bench_arr is Array:
		for item in bench_arr:
			if item is Dictionary:
				a.bench.append(InstalledPart.from_dict(item))
	return a
