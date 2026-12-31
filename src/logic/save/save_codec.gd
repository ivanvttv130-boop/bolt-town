class_name SaveCodec
extends RefCounted

const GAME_TAG := "bolt_town"
const VERSION := 1

static func encode(state: GameState) -> String:
	var cars_arr: Array = []
	for c in state.cars:
		cars_arr.append(c.to_dict())

	var job_d: Dictionary = {}
	if not state.current_job.is_empty():
		job_d = {
			"job_id": str(state.current_job.get("job_id", "")),
			"customer": str(state.current_job.get("customer", "")),
			"complaint": str(state.current_job.get("complaint", "")),
			"fault": str(state.current_job.get("fault", "")),
			"base_pay": int(state.current_job.get("base_pay", 80)),
			"hours_spent": float(state.current_job.get("hours_spent", 0.0)),
		}
		var jcar = state.current_job.get("car", null)
		if jcar is CarAssembly:
			job_d["car"] = jcar.to_dict()

	var payload := {
		"game": GAME_TAG,
		"version": VERSION,
		"money": maxi(0, state.money),
		"reputation": clampi(state.reputation, 0, 10),
		"clock": state.clock.to_dict() if state.clock != null else {"day": 1, "hour": 8.0},
		"inventory": state.inventory.to_dict() if state.inventory != null else {"parts": []},
		"store": state.store.to_dict() if state.store != null else {"pending": []},
		"newspaper": state.newspaper.to_dict() if state.newspaper != null else {"sold_ids": []},
		"cars": cars_arr,
		"active_car_uid": state.active_car_uid,
		"ladder": state.ladder.to_dict() if state.ladder != null else {},
		"hints_enabled": state.hints_enabled,
		"current_job": job_d,
	}
	return JSON.stringify(payload, "	")

static func decode(text: String, catalog: PartCatalog) -> Dictionary:
	if text.strip_edges() == "":
		return {"ok": false, "state": null, "error": "Save data is empty."}
	var json := JSON.new()
	var err := json.parse(text)
	if err != OK:
		return {"ok": false, "state": null, "error": "Invalid JSON: %s" % json.get_error_message()}
	var data = json.data
	if not (data is Dictionary):
		return {"ok": false, "state": null, "error": "Save file root must be an object."}
	if str(data.get("game", "")) != GAME_TAG:
		return {"ok": false, "state": null, "error": "Not a Bolt Town save file."}
	var ver := int(data.get("version", -1))
	if ver != VERSION:
		return {"ok": false, "state": null, "error": "Unsupported save version: %d" % ver}

	var s := GameState.new_game(catalog)
	s.money = maxi(0, int(data.get("money", 800)))
	s.reputation = clampi(int(data.get("reputation", 0)), 0, 10)
	if data.has("clock") and data["clock"] is Dictionary:
		s.clock = GameClock.from_dict(data["clock"])
	if data.has("inventory") and data["inventory"] is Dictionary:
		s.inventory = Inventory.from_dict(data["inventory"])
	if data.has("store") and data["store"] is Dictionary:
		s.store = Store.from_dict(data["store"])
	if data.has("newspaper") and data["newspaper"] is Dictionary:
		s.newspaper = Newspaper.from_dict(data["newspaper"])
	if data.has("cars") and data["cars"] is Array and data["cars"].size() > 0:
		s.cars.clear()
		for item in data["cars"]:
			if item is Dictionary:
				s.cars.append(OwnedCar.from_dict(item, catalog))
	if s.cars.is_empty():
		var starter := OwnedCar.create("Pippin Pup", CarAssembly.stock(catalog, "pippin_pup"))
		s.cars = [starter]
	s.active_car_uid = int(data.get("active_car_uid", s.cars[0].uid))
	# Ensure active_car_uid points to an existing car
	var found_active := false
	for c in s.cars:
		if c.uid == s.active_car_uid:
			found_active = true
			break
	if not found_active:
		s.active_car_uid = s.cars[0].uid

	if data.has("ladder") and data["ladder"] is Dictionary:
		s.ladder = RivalLadder.from_dict(data["ladder"])
	s.hints_enabled = bool(data.get("hints_enabled", true))

	s.current_job = {}
	if data.has("current_job") and data["current_job"] is Dictionary and not data["current_job"].is_empty():
		var jd: Dictionary = data["current_job"]
		if jd.has("car") and jd["car"] is Dictionary:
			s.current_job = {
				"job_id": str(jd.get("job_id", "")),
				"customer": str(jd.get("customer", "")),
				"complaint": str(jd.get("complaint", "")),
				"fault": str(jd.get("fault", "")),
				"base_pay": int(jd.get("base_pay", 80)),
				"hours_spent": float(jd.get("hours_spent", 0.0)),
				"car": CarAssembly.from_dict(jd["car"], catalog),
			}

	return {"ok": true, "state": s, "error": ""}
