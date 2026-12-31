extends GutTest

var catalog: PartCatalog

func before_each():
	catalog = PartCatalog.load_default()

func test_clock_starts_monday_morning():
	var c := GameClock.new()
	assert_eq(c.day, 1)
	assert_almost_eq(c.hour, 8.0, 0.001)
	assert_eq(c.day_name(), "Monday")
	assert_false(c.is_night())

func test_late_hours_roll_to_next_morning():
	var c := GameClock.new()
	c.advance_hours(15.0)
	assert_eq(c.day, 2)
	assert_almost_eq(c.hour, 8.0, 0.001)
	assert_eq(c.day_name(), "Tuesday")

func test_store_order_delivered_next_morning():
	var c := GameClock.new()
	var inv := Inventory.new()
	var store := Store.new()
	var res := store.buy("carb_sport", 800, c, catalog)
	assert_true(res.ok)
	assert_eq(res.money, 550)
	assert_eq(inv.parts.size(), 0)
	var same_day := store.deliver_due(c, inv)
	assert_eq(same_day.size(), 0)
	c.sleep_until_morning()
	var delivered := store.deliver_due(c, inv)
	assert_eq(delivered.size(), 1)
	assert_eq(delivered[0].part_id, "carb_sport")
	assert_almost_eq(delivered[0].condition, 100.0, 0.001)
	assert_eq(inv.parts.size(), 1)

func test_store_refuses_rare_part():
	var c := GameClock.new()
	var store := Store.new()
	var res := store.buy("carb_twin", 1000, c, catalog)
	assert_false(res.ok)
	assert_eq(res.reason, "trophy_only")
	assert_eq(res.money, 1000)

func test_store_refuses_when_broke():
	var c := GameClock.new()
	var store := Store.new()
	var res := store.buy("tyre_slick", 50, c, catalog)
	assert_false(res.ok)
	assert_eq(res.reason, "not_enough_money")
	assert_eq(res.money, 50)

func test_failed_buy_never_changes_money():
	var c := GameClock.new()
	var store := Store.new()
	var res := store.buy("intake_tunnel", 100, c, catalog)
	assert_false(res.ok)
	assert_eq(res.money, 100)
	assert_gte(res.money, 0)

func test_newspaper_has_three_used_car_ads():
	var np := Newspaper.new()
	var ads := np.ads_for_day(1)
	assert_eq(ads.size(), 3)
	for ad in ads:
		assert_eq(ad.car_id, "pippin_pup")
		assert_gte(ad.asking_price, 150)
		assert_lte(ad.asking_price, 400)
		assert_gte(ad.condition, 30.0)
		assert_lte(ad.condition, 80.0)

func test_newspaper_same_day_same_ads():
	var np := Newspaper.new()
	var a := np.ads_for_day(3)
	var b := np.ads_for_day(3)
	assert_eq(a.size(), b.size())
	for i in range(a.size()):
		assert_eq(a[i].ad_id, b[i].ad_id)
		assert_eq(a[i].asking_price, b[i].asking_price)
		assert_almost_eq(a[i].condition, b[i].condition, 0.001)
		assert_eq(a[i].seller, b[i].seller)

func test_haggle_bands():
	var np := Newspaper.new()
	var ads := np.ads_for_day(1)
	var ad := ads[0]
	var ask: int = ad.asking_price
	var r_acc := np.haggle(ad.ad_id, ceili(ask * 0.90))
	assert_eq(r_acc.result, "accepted")
	var r_cnt := np.haggle(ad.ad_id, roundi(ask * 0.80))
	assert_eq(r_cnt.result, "counter")
	assert_gt(r_cnt.price, roundi(ask * 0.80))
	assert_lt(r_cnt.price, ask)
	var r_rej := np.haggle(ad.ad_id, floori(ask * 0.50))
	assert_eq(r_rej.result, "rejected")

func test_inspect_shows_condition():
	var np := Newspaper.new()
	var ads := np.ads_for_day(2)
	var info := np.inspect(ads[0].ad_id)
	assert_almost_eq(info.condition, ads[0].condition, 0.001)
	assert_eq(info.asking_price, ads[0].asking_price)

func test_buy_used_car_marks_sold_and_sets_condition():
	var np := Newspaper.new()
	var ads := np.ads_for_day(1)
	var ad := ads[0]
	var res := np.buy(ad.ad_id, ad.asking_price, 1000, catalog)
	assert_true(res.ok)
	assert_eq(res.money, 1000 - ad.asking_price)
	assert_not_null(res.car)
	for slot in res.car.assembly.slots:
		var ip: InstalledPart = res.car.assembly.slots[slot]
		if ip != null:
			assert_almost_eq(ip.condition, ad.condition, 0.001)
	var res2 := np.buy(ad.ad_id, ad.asking_price, 1000, catalog)
	assert_false(res2.ok)
	assert_eq(res2.money, 1000)
