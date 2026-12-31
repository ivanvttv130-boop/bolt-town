class_name InstalledPart
extends RefCounted

static var _next_uid: int = 1

var uid: int = 0
var part_id: String = ""
var condition: float = 100.0
var fasteners_tight: Array[bool] = []
var connections_made: Dictionary = {}

static func allocate_uid() -> int:
	var id := _next_uid
	_next_uid += 1
	return id

static func bump_next_uid(min_uid: int) -> void:
	if min_uid >= _next_uid:
		_next_uid = min_uid + 1

static func create(def: PartDefinition, tight: bool = true, cond: float = 100.0) -> InstalledPart:
	var ip := InstalledPart.new()
	ip.uid = allocate_uid()
	ip.part_id = def.id
	ip.condition = clampf(cond, 0.0, 100.0)
	ip.fasteners_tight.clear()
	for _i in range(def.fastener_count):
		ip.fasteners_tight.append(tight)
	ip.connections_made.clear()
	for conn_id in def.connection_ids:
		ip.connections_made[conn_id] = tight
	return ip

func all_fasteners_loose() -> bool:
	for t in fasteners_tight:
		if t:
			return false
	return true

func all_fasteners_tight() -> bool:
	for t in fasteners_tight:
		if not t:
			return false
	return true

func all_connections_open() -> bool:
	for k in connections_made:
		if connections_made[k]:
			return false
	return true

func all_connections_made() -> bool:
	for k in connections_made:
		if not connections_made[k]:
			return false
	return true

func set_all_loose_and_open() -> void:
	for i in range(fasteners_tight.size()):
		fasteners_tight[i] = false
	for k in connections_made:
		connections_made[k] = false

func to_dict() -> Dictionary:
	var f_arr: Array = []
	for t in fasteners_tight:
		f_arr.append(bool(t))
	var c_dict: Dictionary = {}
	for k in connections_made:
		c_dict[str(k)] = bool(connections_made[k])
	return {
		"uid": uid,
		"part_id": part_id,
		"condition": condition,
		"fasteners_tight": f_arr,
		"connections_made": c_dict,
	}

static func from_dict(d: Dictionary) -> InstalledPart:
	var ip := InstalledPart.new()
	ip.uid = int(d.get("uid", 0))
	if ip.uid <= 0:
		ip.uid = allocate_uid()
	else:
		bump_next_uid(ip.uid)
	ip.part_id = str(d.get("part_id", ""))
	ip.condition = clampf(float(d.get("condition", 100.0)), 0.0, 100.0)
	ip.fasteners_tight.clear()
	var f_arr = d.get("fasteners_tight", [])
	if f_arr is Array:
		for v in f_arr:
			ip.fasteners_tight.append(bool(v))
	ip.connections_made.clear()
	var c_dict = d.get("connections_made", {})
	if c_dict is Dictionary:
		for k in c_dict:
			ip.connections_made[str(k)] = bool(c_dict[k])
	return ip
