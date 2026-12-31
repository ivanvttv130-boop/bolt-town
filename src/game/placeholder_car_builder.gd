class_name PlaceholderCarBuilder
extends RefCounted

static func _make_mat(col: Color, mat_name: String = "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.55
	m.metallic = 0.12
	if mat_name != "":
		m.resource_name = mat_name
	return m

static func _make_box(mesh_name: String, size: Vector3, pos: Vector3, col: Color, mat_name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.position = pos
	mi.material_override = _make_mat(col, mat_name)
	return mi

static func _make_cyl(mesh_name: String, radius: float, height: float, pos: Vector3, col: Color, rot_z: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 16
	mi.mesh = cyl
	mi.position = pos
	mi.rotation.z = rot_z
	mi.material_override = _make_mat(col)
	return mi

static func _add_bolt(parent: Node3D, bolt_name: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = bolt_name
	n.position = pos
	parent.add_child(n)
	return n

static func build(car_id: String, _catalog: PartCatalog) -> Node3D:
	var is_comet := car_id == "comet_coupe"
	var body_col := Color("#e05246") if not is_comet else Color("#3b7dd8")
	var length := 3.6 if not is_comet else 4.1
	var width := 1.65 if not is_comet else 1.75

	var root := Node3D.new()
	root.name = "car_%s" % car_id

	# Body (lower tub + chunky retro cabin as child mesh)
	var body := _make_box("part_body", Vector3(width, 0.62, length), Vector3(0.0, 0.62, 0.0), body_col, "body_paint")
	var cabin := _make_box("cabin_mesh", Vector3(width * 0.82, 0.58, length * 0.44), Vector3(0.0, 0.55, 0.35), body_col, "body_paint")
	body.add_child(cabin)
	var windshield := _make_box("windshield", Vector3(width * 0.78, 0.42, 0.08), Vector3(0.0, 0.54, -length * 0.22 + 0.35), Color("#9bd4f5"))
	body.add_child(windshield)
	root.add_child(body)

	# Bumpers
	var bumpers := _make_box("part_bumpers", Vector3(width * 1.04, 0.16, 0.20), Vector3(0.0, 0.38, -length * 0.52), Color("#d8dde6"))
	var rear_bumper := _make_box("rear_bumper", Vector3(width * 1.04, 0.16, 0.20), Vector3(0.0, 0.0, length * 1.04), Color("#d8dde6"))
	bumpers.add_child(rear_bumper)
	root.add_child(bumpers)

	# Fixed engine & drivetrain blocks
	var engine_z := -length * 0.28
	root.add_child(_make_box("part_engine_block", Vector3(0.65, 0.42, 0.75), Vector3(0.0, 0.72, engine_z), Color("#5a6270")))
	root.add_child(_make_box("part_heads", Vector3(0.72, 0.18, 0.72), Vector3(0.0, 0.98, engine_z), Color("#8a94a6")))
	root.add_child(_make_box("part_ignition_wires", Vector3(0.55, 0.08, 0.55), Vector3(0.0, 1.08, engine_z), Color("#f0a830")))
	root.add_child(_make_box("part_headers", Vector3(0.92, 0.16, 0.62), Vector3(0.0, 0.74, engine_z), Color("#7a6855")))
	root.add_child(_make_box("part_clutch", Vector3(0.35, 0.30, 0.22), Vector3(0.0, 0.55, engine_z + 0.55), Color("#6a707a")))
	root.add_child(_make_box("part_gearbox", Vector3(0.38, 0.32, 0.58), Vector3(0.0, 0.52, engine_z + 0.95), Color("#7e8694")))
	root.add_child(_make_box("part_differential", Vector3(0.45, 0.32, 0.35), Vector3(0.0, 0.40, length * 0.32), Color("#4e545e")))
	root.add_child(_make_box("part_rear_suspension", Vector3(width * 0.85, 0.14, 0.28), Vector3(0.0, 0.45, length * 0.32), Color("#d96b27")))

	# Removable: Intake Manifold (sits visibly on top of heads, protruding through chunky hood scoop)
	var intake := _make_box("part_intake_manifold", Vector3(0.56, 0.18, 0.62), Vector3(0.0, 1.14, engine_z), Color("#b8c2d1"))
	root.add_child(intake)
	var intake_bolt_offsets := [
		Vector3(-0.24, 0.11, -0.24), Vector3(0.24, 0.11, -0.24),
		Vector3(-0.24, 0.11, 0.0),   Vector3(0.24, 0.11, 0.0),
		Vector3(-0.24, 0.11, 0.24),  Vector3(0.24, 0.11, 0.24),
	]
	for i in range(intake_bolt_offsets.size()):
		_add_bolt(intake, "bolt_intake_manifold_%02d" % (i + 1), intake_bolt_offsets[i])

	# Removable: Carburettor (sits on top of intake manifold)
	var carb := _make_box("part_carburettor", Vector3(0.34, 0.22, 0.34), Vector3(0.0, 1.34, engine_z), Color("#f2c14e"))
	root.add_child(carb)
	var carb_bolt_offsets := [
		Vector3(-0.14, 0.12, -0.14), Vector3(0.14, 0.12, -0.14),
		Vector3(-0.14, 0.12, 0.14),  Vector3(0.14, 0.12, 0.14),
	]
	for i in range(carb_bolt_offsets.size()):
		_add_bolt(carb, "bolt_carburettor_%02d" % (i + 1), carb_bolt_offsets[i])
	_add_bolt(carb, "conn_carburettor_fuel_hose", Vector3(-0.20, 0.0, 0.0))
	_add_bolt(carb, "conn_carburettor_throttle_linkage", Vector3(0.20, 0.0, 0.0))

	# Removable: Four chunky cartoon tyres
	var wheel_x := width * 0.52
	var front_z := -length * 0.32
	var rear_z := length * 0.32
	var tyre_specs := {
		"tyre_fl": {"pos": Vector3(-wheel_x, 0.32, front_z), "r": 0.32, "side": -1.0},
		"tyre_fr": {"pos": Vector3(wheel_x, 0.32, front_z),  "r": 0.32, "side": 1.0},
		"tyre_rl": {"pos": Vector3(-wheel_x, 0.38, rear_z),  "r": 0.38, "side": -1.0},
		"tyre_rr": {"pos": Vector3(wheel_x, 0.38, rear_z),   "r": 0.38, "side": 1.0},
	}
	for slot in tyre_specs:
		var spec: Dictionary = tyre_specs[slot]
		var r: float = spec.r
		var side: float = spec.side
		var tyre := _make_cyl("part_%s" % slot, r, 0.28, spec.pos, Color("#26282e"), PI * 0.5)
		var hub := _make_cyl("hub_%s" % slot, r * 0.52, 0.30, Vector3.ZERO, Color("#d4dbe6"), 0.0)
		tyre.add_child(hub)
		root.add_child(tyre)
		var lug_r := r * 0.32
		var lug_y := -0.16 * side
		var angles := [0.0, PI * 0.5, PI, PI * 1.5]
		for i in range(4):
			var ang: float = angles[i]
			_add_bolt(tyre, "bolt_%s_%02d" % [slot, i + 1], Vector3(cos(ang) * lug_r, lug_y, sin(ang) * lug_r))

	# Markers: cam_driver, jack_front, jack_rear
	var cam_driver := Node3D.new()
	cam_driver.name = "cam_driver"
	cam_driver.position = Vector3(-0.32, 1.24, 0.20)
	root.add_child(cam_driver)

	var jack_front := Node3D.new()
	jack_front.name = "jack_front"
	jack_front.position = Vector3(0.0, 0.20, front_z)
	root.add_child(jack_front)

	var jack_rear := Node3D.new()
	jack_rear.name = "jack_rear"
	jack_rear.position = Vector3(0.0, 0.20, rear_z)
	root.add_child(jack_rear)

	return root
