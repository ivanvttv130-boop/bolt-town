extends GutTest

const TEST_SAVE_DIR := "user://test_hub_saves"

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
	elif FileAccess.file_exists(abs_p):
		DirAccess.remove_absolute(abs_p)

func before_each():
	_clean_dir(TEST_SAVE_DIR)
	Game.storage = SaveStorage.new(Game.catalog, TEST_SAVE_DIR)
	Game.new_game()

func after_each():
	_clean_dir(TEST_SAVE_DIR)

func _load_hub() -> Control:
	var packed: PackedScene = load("res://src/scenes/hub/hub.tscn")
	var hub: Control = packed.instantiate()
	add_child_autofree(hub)
	return hub

func test_hub_has_all_destinations():
	var hub := _load_hub()
	for btn_name in ["GoGarage", "GoStore", "GoNewspaper", "GoRepair", "GoStrip", "Sleep"]:
		var btn := hub.find_child(btn_name, true, false)
		assert_not_null(btn, "Hub missing button %s" % btn_name)

func test_new_game_then_continue():
	Game.new_game()
	Game.state.money = 1234
	Game.autosave()
	Game.state.money = 0
	assert_true(Game.continue_game())
	assert_eq(Game.state.money, 1234)

func test_sleep_delivers_orders():
	var hub := _load_hub()
	var res := Game.state.store.buy("carb_sport", Game.state.money, Game.state.clock, Game.catalog)
	assert_true(res.ok)
	Game.state.money = res.money
	var day_before := Game.state.clock.day
	hub.on_sleep_pressed()
	assert_eq(Game.state.clock.day, day_before + 1)
	assert_eq(Game.state.inventory.parts.size(), 1)
	assert_eq(Game.state.inventory.parts[0].part_id, "carb_sport")

func test_import_invalid_keeps_state():
	Game.state.money = 654
	var res := Game.import_save("junk not json")
	assert_false(res.ok)
	assert_eq(Game.state.money, 654)

func test_save_failure_emits_signal():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEST_SAVE_DIR))
	var blocked := TEST_SAVE_DIR.path_join("blocked")
	var f := FileAccess.open(blocked, FileAccess.WRITE)
	f.store_string("file")
	f.close()
	Game.storage = SaveStorage.new(Game.catalog, blocked)
	watch_signals(Game)
	Game.autosave()
	assert_signal_emitted(Game, "save_failed")

func test_buttons_are_touch_sized():
	var hub := _load_hub()
	var stack: Array[Node] = [hub]
	var checked := 0
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is Button:
			var b: Button = n
			assert_gte(b.custom_minimum_size.x, 48.0, "Button %s width < 48" % b.name)
			assert_gte(b.custom_minimum_size.y, 48.0, "Button %s height < 48" % b.name)
			checked += 1
		for c in n.get_children():
			stack.append(c)
	assert_gte(checked, 6)

func test_tiles_show_images_and_readable_labels():
	var hub := _load_hub()
	var expected := {
		"GoGarage": ["tile_garage.jpg", "Garage", "Wrench, Dyno & Trophies"],
		"GoStrip": ["tile_strip.jpg", "Drag Strip", "Test Pass & Rivals"],
		"GoStore": ["tile_store.jpg", "Online Store", "New Parts (Next Day)"],
		"GoNewspaper": ["tile_paper.jpg", "Morning Paper", "Used Cars & Haggling"],
		"GoRepair": ["tile_repair.jpg", "Repair Bay", "Customer Jobs ($)"],
		"Sleep": ["tile_sleep.jpg", "Sleep Until Morning", "Deliver Orders"],
	}
	for node_name in expected:
		var b: Button = hub.find_child(node_name, true, false)
		assert_not_null(b)
		var img: TextureRect = b.get_node_or_null("TileImage")
		var title: Label = b.get_node_or_null("LabelBar/Text/Title")
		var sub: Label = b.get_node_or_null("LabelBar/Text/Subtitle")
		assert_not_null(img, "%s should have an image" % node_name)
		assert_not_null(title, "%s should have a title" % node_name)
		assert_not_null(sub, "%s should have a subtitle" % node_name)
		if img == null or title == null or sub == null:
			continue
		assert_not_null(img.texture)
		if img.texture != null:
			assert_eq(img.texture.resource_path, "res://assets/ui/hub/" + expected[node_name][0])
		assert_eq(img.stretch_mode, TextureRect.STRETCH_KEEP_ASPECT_COVERED)
		assert_eq(img.mouse_filter, Control.MOUSE_FILTER_IGNORE)
		assert_eq(title.text, expected[node_name][1])
		assert_eq(sub.text, expected[node_name][2])
		assert_gte(title.get_theme_font_size("font_size"), 34)
		assert_gt(b.pressed.get_connections().size(), 0)
