class_name Store
extends RefCounted

var pending: Array[Dictionary] = []

func buy(part_id: String, money: int, clock: GameClock, catalog: PartCatalog) -> Dictionary:
	var def := catalog.get_part(part_id)
	if def == null:
		return {"ok": false, "money": money, "reason": "unknown_part"}
	if def.rare or not def.sold_in_store:
		return {"ok": false, "money": money, "reason": "trophy_only"}
	if money < def.price or def.price < 0:
		return {"ok": false, "money": money, "reason": "not_enough_money"}
	var new_money := money - def.price
	pending.append({
		"part_id": part_id,
		"deliver_on_day": clock.day + 1,
	})
	return {"ok": true, "money": new_money, "reason": ""}

func deliver_due(clock: GameClock, inventory: Inventory) -> Array[InstalledPart]:
	var delivered: Array[InstalledPart] = []
	var remaining: Array[Dictionary] = []
	var catalog := PartCatalog.load_default()
	for order in pending:
		if int(order.get("deliver_on_day", 999999)) <= clock.day:
			var def := catalog.get_part(str(order.get("part_id", "")))
			if def != null:
				var part := InstalledPart.create(def, false, 100.0)
				inventory.add(part)
				delivered.append(part)
		else:
			remaining.append(order)
	pending = remaining
	return delivered

func to_dict() -> Dictionary:
	var arr: Array = []
	for o in pending:
		arr.append({"part_id": str(o.get("part_id", "")), "deliver_on_day": int(o.get("deliver_on_day", 1))})
	return {"pending": arr}

static func from_dict(d: Dictionary) -> Store:
	var s := Store.new()
	var arr = d.get("pending", [])
	if arr is Array:
		for item in arr:
			if item is Dictionary:
				s.pending.append({
					"part_id": str(item.get("part_id", "")),
					"deliver_on_day": int(item.get("deliver_on_day", 1)),
				})
	return s
