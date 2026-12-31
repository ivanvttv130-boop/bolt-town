extends GutTest

func test_engine_is_godot_4_8():
	var info := Engine.get_version_info()
	assert_eq(info.major, 4, "Engine major version should be 4")
	assert_gte(info.minor, 8, "Engine minor version should be >= 8")
