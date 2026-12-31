extends GutTest

const DIR := "user://test_responsive_saves"

func before_each():
	Game.storage = SaveStorage.new(Game.catalog, DIR)
	Game.new_game()

func after_each():
	for f in ["bolt_town_save.json", "bolt_town_save.bak.json", "bolt_town_save.tmp.json"]:
		var p := ProjectSettings.globalize_path(DIR.path_join(f))
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

func _check(n: Node, screen: String) -> void:
	if n is BaseButton:
		var b := n as BaseButton
		assert_gte(b.custom_minimum_size.x, 64.0, "%s button %s width" % [screen, b.text])
		assert_gte(b.custom_minimum_size.y, 64.0, "%s button %s height" % [screen, b.text])
	if (n is Label or n is Button) and String(n.get("text")) != "":
		assert_gte((n as Control).get_theme_font_size("font_size"), 17, "%s text '%s'" % [screen, n.get("text")])
	for c in n.get_children():
		_check(c, screen)

func test_phone_viewport_uses_css_pixels():
	assert_eq(ResponsiveUI.logical_size(Vector2(400, 833)), Vector2i(400, 833))
	assert_eq(ResponsiveUI.logical_size(Vector2(844, 390)), Vector2i(844, 390))
	assert_eq(ResponsiveUI.logical_size(Vector2(1280, 720)), Vector2i(1280, 720))
	var theme: Theme = load("res://src/scenes/ui/shared_theme.tres")
	assert_not_null(theme)
	assert_gte(theme.default_font_size, 17)

func test_all_screens_have_readable_text_and_touch_targets():
	for screen in ["hub", "garage", "store", "newspaper", "repair", "strip"]:
		var inst: Node = (load(Game.SCENES[screen]) as PackedScene).instantiate()
		add_child_autofree(inst)
		_check(inst, screen)

func test_rendering_and_scenes_have_lighting():
	assert_gte(int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")), 1)
	assert_eq(str(ProjectSettings.get_setting("display/window/stretch/mode")), "canvas_items")
	assert_eq(str(ProjectSettings.get_setting("display/window/stretch/aspect")), "expand")
	for screen in ["garage", "strip"]:
		var inst: Node = (load(Game.SCENES[screen]) as PackedScene).instantiate()
		add_child_autofree(inst)
		var envs := inst.find_children("*", "WorldEnvironment", true, false)
		var lights := inst.find_children("*", "DirectionalLight3D", true, false)
		assert_eq(envs.size(), 1)
		assert_gte(lights.size(), 2)
		if envs.size() > 0:
			var e: Environment = envs[0].environment
			assert_not_null(e.sky)
			assert_eq(e.fog_enabled, screen == "strip")
