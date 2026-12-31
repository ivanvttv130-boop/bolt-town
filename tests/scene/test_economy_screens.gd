extends GutTest

const TEST_SAVE_DIR := "user://test_econ_screens"

func _clean_dir(path: String) -> void:
	var abs_p := ProjectSettings.globalize_path(path)
	if DirAccess.dir_exists_absolute(abs_p):
		var d := DirAccess.open(abs_p)
		if d != null:
			d.list_dir_begin()
			var f := d.get_next()
			while f != "":
				if f != "." and f != "..":
					var child := abs_p.path_join(f)
					if d.current_is_dir():
						_clean_dir(child)
					else:
						DirAccess.remove_absolute(child)
				f = d.get_next()
			d.list_dir_end()
		DirAccess.remove_absolute(abs_p)

func before_each():
	_clean_dir(TEST_SAVE_DIR)
	Game.storage = SaveStorage.new(Game.catalog, TEST_SAVE_DIR)
	Game.new_game()

func after_each():
	_clean_dir(TEST_SAVE_DIR)

func test_store_lists_seven_parts_no_rare():
	var packed: PackedScene = load("res://src/scenes/store/store.tscn")
	var s: Control = packed.instantiate()
	add_child_autofree(s)
	var ids: Array[String] = s.listed_part_ids()
	assert_eq(ids.size(), 7)
	assert_false(ids.has("carb_twin"))

func test_store_buy_once_per_double_press():
	var packed: PackedScene = load("res://src/scenes/store/store.tscn")
	var s: Control = packed.instantiate()
	add_child_autofree(s)
	s.press_buy("carb_sport")
	s.press_buy("carb_sport")
	assert_eq(Game.state.store.pending.size(), 1, "Double press within 0.5s must order once")
	assert_eq(Game.state.money, 800 - 250)

func test_store_buy_disabled_when_broke():
	Game.state.money = 10
	var packed: PackedScene = load("res://src/scenes/store/store.tscn")
	var s: Control = packed.instantiate()
	add_child_autofree(s)
	var btn: Button = s.buy_button_for("carb_sport")
	assert_not_null(btn)
	assert_true(btn.disabled)

func test_newspaper_shows_three_ads():
	var packed: PackedScene = load("res://src/scenes/newspaper/newspaper.tscn")
	var np: Control = packed.instantiate()
	add_child_autofree(np)
	var ads: Array[Dictionary] = np.current_ads()
	assert_eq(ads.size(), 3)

func test_newspaper_buy_adds_car():
	var packed: PackedScene = load("res://src/scenes/newspaper/newspaper.tscn")
	var np: Control = packed.instantiate()
	add_child_autofree(np)
	var ads: Array[Dictionary] = np.current_ads()
	var before_cars := Game.state.cars.size()
	np.buy_ad(ads[0].ad_id, int(ads[0].asking_price))
	assert_eq(Game.state.cars.size(), before_cars + 1)

func test_repair_job_flow_pays():
	var packed: PackedScene = load("res://src/scenes/repair/repair.tscn")
	var r: Control = packed.instantiate()
	add_child_autofree(r)
	var money_before := Game.state.money
	var rep_before := Game.state.reputation
	r.accept_job()
	var car: CarAssembly = r.current_job.car
	var carb: InstalledPart = car.slots["carburettor"]
	for i in range(carb.fasteners_tight.size()):
		if not carb.fasteners_tight[i]:
			car.tighten_fastener("carburettor", i)
	for k in carb.connections_made:
		if not carb.connections_made[k]:
			car.connect_line("carburettor", k)
	var res: Dictionary = r.finish_job()
	assert_true(res.ok)
	assert_gt(Game.state.money, money_before)
	assert_eq(Game.state.reputation, rep_before + 1)
