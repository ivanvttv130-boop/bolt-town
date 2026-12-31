extends GutTest

var catalog: PartCatalog
var ladder: RivalLadder

func before_each():
	catalog = PartCatalog.load_default()
	ladder = RivalLadder.stock_class()

func test_three_stock_rivals():
	var rs := ladder.rivals()
	assert_eq(rs.size(), 3)
	var names: Array[String] = []
	for r in rs:
		names.append(r.name)
		assert_eq(r.car_id, "comet_coupe")
	assert_eq(names, ["Mabel Quick", "Otto Spanner", "Pip Dash"])

func test_rivals_get_faster_up_the_ladder():
	var m := ladder.simulate_rival_run("mabel", catalog)
	var o := ladder.simulate_rival_run("otto", catalog)
	var p := ladder.simulate_rival_run("pip", catalog)
	assert_gt(m.quarter_mile_time, o.quarter_mile_time, "Mabel %.3f should be slower than Otto %.3f" % [m.quarter_mile_time, o.quarter_mile_time])
	assert_gt(o.quarter_mile_time, p.quarter_mile_time, "Otto %.3f should be slower than Pip %.3f" % [o.quarter_mile_time, p.quarter_mile_time])

func test_stock_pippin_beats_mabel_but_not_pip():
	var a := CarAssembly.stock(catalog, "pippin_pup")
	var car := catalog.get_car("pippin_pup")
	var player := QuarterMileSim.run(CarSetup.from_assembly(a, catalog), RunInputs.ideal(car))
	var mabel := ladder.simulate_rival_run("mabel", catalog)
	var pip := ladder.simulate_rival_run("pip", catalog)
	assert_lt(player.quarter_mile_time, mabel.quarter_mile_time, "Stock Pippin (%.3f) should beat Mabel (%.3f)" % [player.quarter_mile_time, mabel.quarter_mile_time])
	assert_gt(player.quarter_mile_time, pip.quarter_mile_time, "Stock Pippin (%.3f) should lose to Pip (%.3f)" % [player.quarter_mile_time, pip.quarter_mile_time])

func test_first_win_awards_trophy_and_rare_part():
	var inv := Inventory.new()
	var rival_run := ladder.simulate_rival_run("mabel", catalog)
	var player := RunResult.new()
	player.finished = true
	player.jumped = false
	player.quarter_mile_time = rival_run.quarter_mile_time - 0.5
	var res := ladder.resolve_race("mabel", player, rival_run, inv)
	assert_true(res.won)
	assert_eq(res.reason, "won")
	assert_eq(res.trophy, "Stock Cup – Mabel Quick")
	assert_true(res.first_trophy)
	assert_not_null(res.rare_part)
	assert_eq(res.rare_part.part_id, "carb_twin")
	assert_eq(inv.parts.size(), 1)
	assert_eq(ladder.trophies.size(), 1)

func test_second_win_no_duplicate_reward():
	var inv := Inventory.new()
	var rival_run := ladder.simulate_rival_run("mabel", catalog)
	var player := RunResult.new()
	player.finished = true
	player.jumped = false
	player.quarter_mile_time = rival_run.quarter_mile_time - 0.5
	ladder.resolve_race("mabel", player, rival_run, inv)
	var res2 := ladder.resolve_race("mabel", player, rival_run, inv)
	assert_true(res2.won)
	assert_eq(res2.trophy, "")
	assert_null(res2.rare_part)
	assert_false(res2.first_trophy)
	assert_eq(inv.parts.size(), 1)
	assert_eq(ladder.trophies.size(), 1)

func test_jumped_start_loses():
	var inv := Inventory.new()
	var rival_run := ladder.simulate_rival_run("mabel", catalog)
	var player := RunResult.new()
	player.finished = true
	player.jumped = true
	player.quarter_mile_time = 10.0
	var res := ladder.resolve_race("mabel", player, rival_run, inv)
	assert_false(res.won)
	assert_eq(res.reason, "jumped")
	assert_eq(ladder.trophies.size(), 0)
	assert_eq(inv.parts.size(), 0)

func test_loss_costs_nothing():
	var inv := Inventory.new()
	var rival_run := ladder.simulate_rival_run("pip", catalog)
	var player := RunResult.new()
	player.finished = true
	player.jumped = false
	player.quarter_mile_time = rival_run.quarter_mile_time + 2.0
	var res := ladder.resolve_race("pip", player, rival_run, inv)
	assert_false(res.won)
	assert_eq(res.reason, "slower")
	assert_eq(ladder.trophies.size(), 0)
	assert_eq(inv.parts.size(), 0)

func test_beaten_rival_upgrades_for_rematch():
	var inv := Inventory.new()
	var before_hp := ladder.rival_setup("mabel", catalog).hp
	var rival_run := ladder.simulate_rival_run("mabel", catalog)
	var player := RunResult.new()
	player.finished = true
	player.jumped = false
	player.quarter_mile_time = rival_run.quarter_mile_time - 0.5
	ladder.resolve_race("mabel", player, rival_run, inv)
	var mabel: Rival = ladder.rivals()[0]
	assert_eq(mabel.upgrade_level, 1)
	var after_hp := ladder.rival_setup("mabel", catalog).hp
	assert_almost_eq(after_hp, before_hp * 1.03, 0.2)
