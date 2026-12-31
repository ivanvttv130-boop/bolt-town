class_name Newspaper
extends RefCounted

const SELLERS: Array[String] = [
	"Barnaby Sprocket",
	"Greta Gasket",
	"Wally Wrench",
	"Nora Camshaft",
	"Percy Piston",
	"Dotty Dipstick",
	"Hector Hubcap",
	"Bessie Bumper",
	"Artie Axle",
]

var _sold_ids: Dictionary = {}
var _ad_cache: Dictionary = {}

func _generate_day_ads(day: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(day * 7919 + 1337)
	var ads: Array[Dictionary] = []
	for i in range(3):
		var ad_id := "day_%d_ad_%d" % [day, i]
		var seller_idx := (day * 3 + i) % SELLERS.size()
		var cond := float(rng.randi_range(30, 80))
		var base_price := int(round(150.0 + ((cond - 30.0) / 50.0) * 200.0 + float(rng.randi_range(-20, 45))))
		var asking := clampi(base_price, 150, 400)
		var ad := {
			"ad_id": ad_id,
			"car_id": "pippin_pup",
			"seller": SELLERS[seller_idx],
			"asking_price": asking,
			"condition": cond,
			"sold": _sold_ids.has(ad_id),
		}
		_ad_cache[ad_id] = ad
		ads.append(ad)
	return ads

func ads_for_day(day: int) -> Array[Dictionary]:
	return _generate_day_ads(day)

func _find_ad(ad_id: String) -> Dictionary:
	if _ad_cache.has(ad_id):
		var ad: Dictionary = _ad_cache[ad_id]
		ad["sold"] = _sold_ids.has(ad_id)
		return ad
	# Parse day_X_ad_Y if not cached yet
	var parts := ad_id.split("_")
	if parts.size() == 4 and parts[0] == "day":
		var d := int(parts[1])
		_generate_day_ads(d)
		if _ad_cache.has(ad_id):
			var ad: Dictionary = _ad_cache[ad_id]
			ad["sold"] = _sold_ids.has(ad_id)
			return ad
	return {}

func inspect(ad_id: String) -> Dictionary:
	var ad := _find_ad(ad_id)
	if ad.is_empty():
		return {}
	return ad.duplicate()

func haggle(ad_id: String, offer: int) -> Dictionary:
	var ad := _find_ad(ad_id)
	if ad.is_empty() or bool(ad.get("sold", false)):
		return {"result": "rejected", "price": 0}
	var asking: int = int(ad.asking_price)
	if offer <= 0:
		return {"result": "rejected", "price": asking}
	var ratio := float(offer) / float(asking)
	if ratio >= 0.90:
		return {"result": "accepted", "price": offer}
	elif ratio >= 0.70:
		var counter := int(round((float(offer) + float(asking)) * 0.5))
		return {"result": "counter", "price": counter}
	else:
		return {"result": "rejected", "price": asking}

func buy(ad_id: String, price: int, money: int, catalog: PartCatalog) -> Dictionary:
	var ad := _find_ad(ad_id)
	if ad.is_empty():
		return {"ok": false, "money": money, "car": null, "reason": "unknown_ad"}
	if _sold_ids.has(ad_id):
		return {"ok": false, "money": money, "car": null, "reason": "already_sold"}
	if price < 0 or money < price:
		return {"ok": false, "money": money, "car": null, "reason": "not_enough_money"}
	_sold_ids[ad_id] = true
	ad["sold"] = true
	var asm := CarAssembly.stock(catalog, str(ad.car_id), float(ad.condition))
	var nickname := "%s's Pippin" % str(ad.seller).split(" ")[0]
	var car := OwnedCar.create(nickname, asm)
	return {"ok": true, "money": money - price, "car": car, "reason": ""}

func to_dict() -> Dictionary:
	return {"sold_ids": _sold_ids.keys()}

static func from_dict(d: Dictionary) -> Newspaper:
	var np := Newspaper.new()
	var arr = d.get("sold_ids", [])
	if arr is Array:
		for id in arr:
			np._sold_ids[str(id)] = true
	return np
