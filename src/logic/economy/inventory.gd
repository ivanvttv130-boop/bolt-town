class_name Inventory
extends RefCounted

var parts: Array[InstalledPart] = []

func add(p: InstalledPart) -> void:
	if p != null:
		parts.append(p)

func take(uid: int) -> InstalledPart:
	for i in range(parts.size()):
		if parts[i].uid == uid:
			var p := parts[i]
			parts.remove_at(i)
			return p
	return null

func find(uid: int) -> InstalledPart:
	for p in parts:
		if p.uid == uid:
			return p
	return null

func to_dict() -> Dictionary:
	var arr: Array = []
	for p in parts:
		arr.append(p.to_dict())
	return {"parts": arr}

static func from_dict(d: Dictionary) -> Inventory:
	var inv := Inventory.new()
	var arr = d.get("parts", [])
	if arr is Array:
		for item in arr:
			if item is Dictionary:
				inv.parts.append(InstalledPart.from_dict(item))
	return inv
