class_name PartCatalog
extends RefCounted

const SLOT_CARBURETTOR := "carburettor"
const SLOT_INTAKE_MANIFOLD := "intake_manifold"
const SLOT_TYRE_FL := "tyre_fl"
const SLOT_TYRE_FR := "tyre_fr"
const SLOT_TYRE_RL := "tyre_rl"
const SLOT_TYRE_RR := "tyre_rr"

const SLOT_BODY := "body"
const SLOT_ENGINE_BLOCK := "engine_block"
const SLOT_HEADS := "heads"
const SLOT_IGNITION_WIRES := "ignition_wires"
const SLOT_HEADERS := "headers"
const SLOT_CLUTCH := "clutch"
const SLOT_GEARBOX := "gearbox"
const SLOT_DIFFERENTIAL := "differential"
const SLOT_REAR_SUSPENSION := "rear_suspension"
const SLOT_BUMPERS := "bumpers"

const TYRE_SLOTS: Array[String] = [
	SLOT_TYRE_FL,
	SLOT_TYRE_FR,
	SLOT_TYRE_RL,
	SLOT_TYRE_RR,
]

const REMOVABLE_SLOTS: Array[String] = [
	SLOT_CARBURETTOR,
	SLOT_INTAKE_MANIFOLD,
	SLOT_TYRE_FL,
	SLOT_TYRE_FR,
	SLOT_TYRE_RL,
	SLOT_TYRE_RR,
]

const FIXED_SLOTS: Array[String] = [
	SLOT_BODY,
	SLOT_ENGINE_BLOCK,
	SLOT_HEADS,
	SLOT_IGNITION_WIRES,
	SLOT_HEADERS,
	SLOT_CLUTCH,
	SLOT_GEARBOX,
	SLOT_DIFFERENTIAL,
	SLOT_REAR_SUSPENSION,
	SLOT_BUMPERS,
]

const ENGINE_SLOTS: Array[String] = [
	SLOT_CARBURETTOR,
	SLOT_INTAKE_MANIFOLD,
	SLOT_ENGINE_BLOCK,
	SLOT_HEADS,
	SLOT_IGNITION_WIRES,
	SLOT_HEADERS,
]

const PARTS_DIR := "res://src/logic/parts/data/parts"
const CARS_DIR := "res://src/logic/parts/data/cars"

var _parts: Dictionary = {}
var _cars: Dictionary = {}

static func slot_kind(slot: String) -> String:
	if slot == SLOT_CARBURETTOR:
		return "carburettor"
	if slot == SLOT_INTAKE_MANIFOLD:
		return "intake_manifold"
	if TYRE_SLOTS.has(slot):
		return "tyre"
	if FIXED_SLOTS.has(slot):
		return "fixed"
	return ""

static func is_fixed_slot(slot: String) -> bool:
	return FIXED_SLOTS.has(slot)

static func all_slots() -> Array[String]:
	var result: Array[String] = []
	result.append_array(REMOVABLE_SLOTS)
	result.append_array(FIXED_SLOTS)
	return result

static func load_default() -> PartCatalog:
	var cat := PartCatalog.new()
	cat._load_dir_parts(PARTS_DIR)
	cat._load_dir_cars(CARS_DIR)
	return cat

func _load_dir_parts(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir():
			var clean := fname.trim_suffix(".remap")
			if clean.ends_with(".tres"):
				var res := ResourceLoader.load(dir_path.path_join(clean))
				if res is PartDefinition:
					_parts[res.id] = res
		fname = dir.get_next()
	dir.list_dir_end()

func _load_dir_cars(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir():
			var clean := fname.trim_suffix(".remap")
			if clean.ends_with(".tres"):
				var res := ResourceLoader.load(dir_path.path_join(clean))
				if res is CarDefinition:
					_cars[res.id] = res
		fname = dir.get_next()
	dir.list_dir_end()

func get_part(id: String) -> PartDefinition:
	return _parts.get(id, null)

func get_car(id: String) -> CarDefinition:
	return _cars.get(id, null)

func all_parts() -> Array[PartDefinition]:
	var out: Array[PartDefinition] = []
	var keys := _parts.keys()
	keys.sort()
	for k in keys:
		out.append(_parts[k])
	return out

func store_listings() -> Array[PartDefinition]:
	var out: Array[PartDefinition] = []
	var keys := _parts.keys()
	keys.sort()
	for k in keys:
		var p: PartDefinition = _parts[k]
		if p.sold_in_store and not p.rare:
			out.append(p)
	return out

func rare_parts() -> Array[PartDefinition]:
	var out: Array[PartDefinition] = []
	var keys := _parts.keys()
	keys.sort()
	for k in keys:
		var p: PartDefinition = _parts[k]
		if p.rare:
			out.append(p)
	return out

func fits_slot(part_id: String, slot: String) -> bool:
	var p := get_part(part_id)
	if p == null:
		return false
	var sk := slot_kind(slot)
	if sk == "":
		return false
	return p.kind == sk
