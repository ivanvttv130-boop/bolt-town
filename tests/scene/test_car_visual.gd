extends GutTest

var catalog: PartCatalog

func before_each():
	catalog = PartCatalog.load_default()

func test_placeholder_used_when_no_glb():
	var missing := CarVisual.load_car("car_without_custom_model", catalog)
	add_child_autofree(missing)
	assert_eq(str(missing.get_child(0).name), "car_car_without_custom_model")
	var placeholder := PlaceholderCarBuilder.build("pippin_pup", catalog)
	add_child_autofree(placeholder)
	assert_eq(str(placeholder.name), "car_pippin_pup")

	for id in ["pippin_pup", "comet_coupe"]:
		var path: String = "res://assets/cars/%s/%s.glb" % [id, id]
		var cv := CarVisual.load_car(id, catalog)
		add_child_autofree(cv)
		if ResourceLoader.exists(path):
			assert_eq(cv.get_child(0).scene_file_path, path, "%s should load its imported model" % id)
		else:
			assert_eq(str(cv.get_child(0).name), "car_%s" % id)

func test_imported_surface_material_can_be_recoloured():
	var raw := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.name = "part_body"
	mi.mesh = BoxMesh.new()
	var paint := StandardMaterial3D.new()
	paint.resource_name = "body_paint"
	paint.albedo_color = Color.RED
	mi.set_surface_override_material(0, paint)
	raw.add_child(mi)
	var cv := CarVisual.from_node(raw, catalog)
	add_child_autofree(cv)
	cv.set_body_colour(Color.BLUE)
	assert_eq((mi.get_active_material(0) as StandardMaterial3D).albedo_color, Color.BLUE)
	assert_eq(paint.albedo_color, Color.RED)

func test_every_slot_has_a_part_node():
	for car_id in ["pippin_pup", "comet_coupe"]:
		var cv := CarVisual.load_car(car_id, catalog)
		add_child_autofree(cv)
		for slot in PartCatalog.all_slots():
			assert_not_null(cv.part_node(slot), "Car %s missing part_node for %s" % [car_id, slot])

func test_bolt_counts_match_part_data():
	var cv := CarVisual.load_car("pippin_pup", catalog)
	add_child_autofree(cv)
	var carb_bolts := cv.bolt_nodes("carburettor")
	assert_eq(carb_bolts.size(), 4)
	assert_eq(carb_bolts[0].name, "bolt_carburettor_01")
	assert_eq(carb_bolts[3].name, "bolt_carburettor_04")
	assert_eq(cv.bolt_nodes("intake_manifold").size(), 6)
	for s in PartCatalog.TYRE_SLOTS:
		assert_eq(cv.bolt_nodes(s).size(), 4)

func test_carb_connections_present():
	var cv := CarVisual.load_car("pippin_pup", catalog)
	add_child_autofree(cv)
	var conns := cv.connection_nodes("carburettor")
	assert_true(conns.has("fuel_hose"))
	assert_true(conns.has("throttle_linkage"))

func test_driver_camera_marker_present():
	var cv := CarVisual.load_car("pippin_pup", catalog)
	add_child_autofree(cv)
	var marker := cv.find_child("cam_driver", true, false)
	assert_not_null(marker)

func test_apply_assembly_hides_removed_part():
	var cv := CarVisual.load_car("pippin_pup", catalog)
	add_child_autofree(cv)
	var a := CarAssembly.stock(catalog, "pippin_pup")
	for i in range(4):
		a.loosen_fastener("carburettor", i)
	a.disconnect_line("carburettor", "fuel_hose")
	a.disconnect_line("carburettor", "throttle_linkage")
	a.lift_part("carburettor")
	cv.apply_assembly(a)
	assert_false(cv.part_node("carburettor").visible)

func test_missing_bolt_empty_falls_back_with_warning():
	var raw := PlaceholderCarBuilder.build("pippin_pup", catalog)
	var b3 := raw.find_child("bolt_carburettor_03", true, false)
	assert_not_null(b3)
	b3.get_parent().remove_child(b3)
	b3.free()
	var cv := CarVisual.from_node(raw, catalog)
	add_child_autofree(cv)
	assert_eq(cv.bolt_nodes("carburettor").size(), 4)
	var found := false
	for w in cv.warnings:
		if w.contains("bolt_carburettor_03"):
			found = true
	assert_true(found, "Expected warning naming bolt_carburettor_03, got: %s" % str(cv.warnings))

func test_duplicate_suffix_reported():
	var raw := PlaceholderCarBuilder.build("pippin_pup", catalog)
	var b := raw.find_child("bolt_tyre_fl_01", true, false)
	assert_not_null(b)
	b.name = "bolt_tyre_fl_01_001"
	var cv := CarVisual.from_node(raw, catalog)
	add_child_autofree(cv)
	var found := false
	for w in cv.warnings:
		if w.contains("bolt_tyre_fl_01_001"):
			found = true
	assert_true(found, "Expected warning naming bolt_tyre_fl_01_001, got: %s" % str(cv.warnings))
