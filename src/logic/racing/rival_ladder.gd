class_name RivalLadder
extends RefCounted

const RIVALS_PATH := "res://src/logic/racing/data/rivals.json"

var _rivals: Array[Rival] = []
var trophies: Array[String] = []

static func stock_class() -> RivalLadder:
	var ladder := RivalLadder.new()
	var text := FileAccess.get_file_as_string(RIVALS_PATH)
	var parsed = JSON.parse_string(text)
	if parsed is Array:
		for item in parsed:
			if item is Dictionary:
				ladder._rivals.append(Rival.from_dict(item))
	return ladder

func rivals() -> Array[Rival]:
	return _rivals

func get_rival(rival_id: String) -> Rival:
	for r in _rivals:
		if r.id == rival_id:
			return r
	return null

func rival_setup(rival_id: String, catalog: PartCatalog) -> CarSetup:
	var r := get_rival(rival_id)
	if r == null:
		return CarSetup.new()
	var a := CarAssembly.stock(catalog, r.car_id, r.condition)
	for slot in r.part_overrides:
		var part_id: String = str(r.part_overrides[slot])
		var def := catalog.get_part(part_id)
		if def != null:
			a.slots[slot] = InstalledPart.create(def, true, r.condition)
	var setup := CarSetup.from_assembly(a, catalog)
	setup.hp *= pow(1.03, float(r.upgrade_level))
	return setup

func rival_inputs(rival_id: String, catalog: PartCatalog) -> RunInputs:
	var r := get_rival(rival_id)
	var car := catalog.get_car(r.car_id if r != null else "comet_coupe")
	var inp := RunInputs.new()
	var sk := r.skill if r != null else 0.5
	inp.reaction_time = 0.6 - 0.4 * sk
	inp.launch_rpm = 3500.0
	var shift_rpm := car.shift_light_rpm + (1.0 - sk) * 600.0
	inp.shift_rpms.clear()
	for _i in range(maxi(1, car.gear_ratios.size() - 1)):
		inp.shift_rpms.append(shift_rpm)
	return inp

func simulate_rival_run(rival_id: String, catalog: PartCatalog) -> RunResult:
	var setup := rival_setup(rival_id, catalog)
	var inp := rival_inputs(rival_id, catalog)
	return QuarterMileSim.run(setup, inp)

func resolve_race(rival_id: String, player: RunResult, rival_run: RunResult, inventory: Inventory) -> Dictionary:
	var r := get_rival(rival_id)
	if r == null:
		return {"won": false, "reason": "unknown_rival", "trophy": "", "rare_part": null, "first_trophy": false}
	if player.jumped:
		return {"won": false, "reason": "jumped", "trophy": "", "rare_part": null, "first_trophy": false}
	if not player.finished or player.quarter_mile_time >= rival_run.quarter_mile_time:
		return {"won": false, "reason": "slower", "trophy": "", "rare_part": null, "first_trophy": false}

	var trophy := ""
	var rare_part: InstalledPart = null
	var first_trophy := false

	if not r.beaten:
		r.beaten = true
		first_trophy = trophies.is_empty()
		trophy = "Stock Cup – %s" % r.name
		if not trophies.has(trophy):
			trophies.append(trophy)
		var catalog := PartCatalog.load_default()
		var rare_def := catalog.get_part("carb_twin")
		if rare_def != null:
			rare_part = InstalledPart.create(rare_def, false, 100.0)
			if inventory != null:
				inventory.add(rare_part)

	r.upgrade_level = mini(3, r.upgrade_level + 1)
	return {
		"won": true,
		"reason": "won",
		"trophy": trophy,
		"rare_part": rare_part,
		"first_trophy": first_trophy,
	}

func to_dict() -> Dictionary:
	var r_arr: Array = []
	for r in _rivals:
		r_arr.append(r.to_dict())
	var t_arr: Array = []
	for t in trophies:
		t_arr.append(t)
	return {
		"rivals": r_arr,
		"trophies": t_arr,
	}

static func from_dict(d: Dictionary) -> RivalLadder:
	var ladder := stock_class()
	var r_arr = d.get("rivals", [])
	if r_arr is Array and r_arr.size() > 0:
		ladder._rivals.clear()
		for item in r_arr:
			if item is Dictionary:
				ladder._rivals.append(Rival.from_dict(item))
	ladder.trophies.clear()
	var t_arr = d.get("trophies", [])
	if t_arr is Array:
		for t in t_arr:
			ladder.trophies.append(str(t))
	return ladder
