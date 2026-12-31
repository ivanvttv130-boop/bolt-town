class_name OwnedCar
extends RefCounted

static var _next_uid: int = 1

var uid: int = 0
var nickname: String = ""
var assembly: CarAssembly = null

static func create(p_nickname: String, p_assembly: CarAssembly) -> OwnedCar:
	var c := OwnedCar.new()
	c.uid = _next_uid
	_next_uid += 1
	c.nickname = p_nickname
	c.assembly = p_assembly
	return c

static func bump_next_uid(min_uid: int) -> void:
	if min_uid >= _next_uid:
		_next_uid = min_uid + 1

func to_dict() -> Dictionary:
	return {
		"uid": uid,
		"nickname": nickname,
		"assembly": assembly.to_dict() if assembly != null else {},
	}

static func from_dict(d: Dictionary, catalog: PartCatalog) -> OwnedCar:
	var c := OwnedCar.new()
	c.uid = int(d.get("uid", 0))
	if c.uid <= 0:
		c.uid = _next_uid
		_next_uid += 1
	else:
		bump_next_uid(c.uid)
	c.nickname = str(d.get("nickname", "Pippin Pup"))
	var asm_d = d.get("assembly", {})
	if asm_d is Dictionary:
		c.assembly = CarAssembly.from_dict(asm_d, catalog)
	else:
		c.assembly = CarAssembly.stock(catalog, "pippin_pup")
	return c
