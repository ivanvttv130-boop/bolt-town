class_name PlaceholderCarBuilder
extends RefCounted

static var _mats: Dictionary = {}

static func _make_mat(col: Color, mat_name: String = "") -> StandardMaterial3D:
	var key := col.to_html()
	if mat_name == "" and _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.32
	m.metallic_specular = 0.35
	m.metallic = 0.08
	m.rim_enabled = true
	m.rim = 0.08
	m.rim_tint = 0.6
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if mat_name != "":
		m.resource_name = mat_name
	else:
		_mats[key] = m
	return m

static func _make_box(mesh_name: String, size: Vector3, pos: Vector3, col: Color, mat_name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	mi.mesh = SceneArt.rounded_mesh(size)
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
	cyl.radial_segments = 40
	cyl.rings = 1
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

	# Rounded retro body; keep the original part origins for gameplay.
	var body := _make_box("part_body", Vector3(width, 0.62, length), Vector3(0.0, 0.62, 0.0), body_col, "body_paint")
	var paint := body.material_override as Material
	var cabin := _make_box("cabin_mesh", Vector3(width * 0.80, 0.60, length * 0.43), Vector3(0.0, 0.55, 0.35), body_col, "body_paint")
	cabin.material_override = paint
	body.add_child(cabin)
	var front := -length * 0.5
	var rear := length * 0.5
	var glass := Color("#294653")
	var chrome := Color("#dce2e8")
	var dark := Color("#29282b")
	var cream := Color("#fff0cf")

	var cabin_front := 0.35 - length * 0.43 * 0.5
	var cabin_rear := 0.35 + length * 0.43 * 0.5
	SceneArt.add(cabin, "round", Vector3(width * 0.65, 0.39, 0.045), Vector3(0, 0.01, cabin_front - 0.35 + 0.005), glass, "glass", Vector3.ZERO, "windshield")
	SceneArt.add(cabin, "round", Vector3(width * 0.63, 0.36, 0.045), Vector3(0, 0.01, cabin_rear - 0.35 - 0.005), glass, "glass")
	for side in [-1.0, 1.0]:
		var sx: float = side
		for wi in range(2):
			var zc := -length * 0.085 if wi == 0 else length * 0.09
			SceneArt.add(cabin, "round", Vector3(0.045, 0.37, length * 0.15), Vector3(sx * width * 0.40, 0.015, zc), glass, "glass")
		# Rounded fenders over the wheels.
		for wi in range(2):
			var wz := front * 0.64 if wi == 0 else rear * 0.64
			var fender := SceneArt.add(body, "sphere", Vector3(0.52, 0.42, 1.08 if wi == 0 else 1.20), Vector3(sx * width * 0.47, 0.02 if wi == 0 else 0.10, wz), body_col, "gloss")
			fender.material_override = paint
		SceneArt.add(body, "round", Vector3(0.24, 0.09, length * 0.34), Vector3(sx * width * 0.51, -0.25, 0.05), dark, "rubber")
		SceneArt.rod(body, Vector3(sx * (width * 0.5 + 0.005), -0.04, -length * 0.16), Vector3(sx * (width * 0.5 + 0.005), -0.04, length * 0.17), 0.035, chrome, "chrome")
		SceneArt.add(body, "round", Vector3(0.09, 0.045, 0.18), Vector3(sx * (width * 0.5 + 0.025), 0.16, 0.48), chrome, "chrome")
		SceneArt.rod(body, Vector3(sx * width * 0.39, 0.34, -0.22), Vector3(sx * width * 0.57, 0.43, -0.22), 0.035, chrome, "chrome")
		SceneArt.add(body, "sphere", Vector3(0.16, 0.12, 0.07), Vector3(sx * width * 0.58, 0.46, -0.22), chrome, "chrome")

		# Round headlamps and rear lamps.
		SceneArt.add(body, "cyl", Vector3(0.34, 0.12, 0.34), Vector3(sx * width * 0.33, 0.02, front + 0.015), chrome, "chrome", Vector3(90, 0, 0))
		SceneArt.add(body, "sphere", Vector3(0.26, 0.26, 0.10), Vector3(sx * width * 0.33, 0.02, front - 0.055), Color("#fff1bb"), "glow")
		SceneArt.add(body, "cyl", Vector3(0.25, 0.10, 0.25), Vector3(sx * width * 0.33, 0.0, rear - 0.015), chrome, "chrome", Vector3(90, 0, 0))
		SceneArt.add(body, "sphere", Vector3(0.18, 0.18, 0.09), Vector3(sx * width * 0.33, 0.0, rear + 0.045), Color("#b51f1b"), "gloss")

	SceneArt.add(body, "round", Vector3(0.53, 0.43, 0.10), Vector3(0, -0.005, front - 0.005), chrome, "chrome")
	SceneArt.add(body, "round", Vector3(0.44, 0.35, 0.06), Vector3(0, -0.005, front - 0.05), dark)
	for i in range(5):
		SceneArt.add(body, "round", Vector3(0.40, 0.025, 0.035), Vector3(0, -0.12 + float(i) * 0.06, front - 0.085), chrome, "chrome")
	# Cream racing stripes on the roof and rear deck.
	for side in [-1.0, 1.0]:
		SceneArt.add(cabin, "round", Vector3(0.13, 0.018, length * 0.30), Vector3(float(side) * 0.11, 0.302, 0), cream, "gloss")
		SceneArt.add(body, "round", Vector3(0.13, 0.018, 0.65), Vector3(float(side) * 0.11, 0.312, rear - 0.49), cream, "gloss")
	SceneArt.add(body, "round", Vector3(0.46, 0.16, 0.035), Vector3(0, -0.10, rear + 0.005), cream, "gloss")
	root.add_child(body)

	# Rounded chrome bumpers
	var bumpers := _make_box("part_bumpers", Vector3(width * 1.04, 0.16, 0.20), Vector3(0.0, 0.38, -length * 0.52), chrome)
	bumpers.material_override = SceneArt.material(chrome, "chrome")
	var rear_bumper := _make_box("rear_bumper", Vector3(width * 1.04, 0.16, 0.20), Vector3(0.0, 0.0, length * 1.04), chrome)
	rear_bumper.material_override = bumpers.material_override
	bumpers.add_child(rear_bumper)
	for sx in [-0.48, 0.48]:
		SceneArt.add(bumpers, "sphere", Vector3(0.12, 0.25, 0.13), Vector3(float(sx), 0.02, -0.10), chrome, "chrome")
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
	var carb_mesh := CylinderMesh.new()
	carb_mesh.top_radius = 0.21
	carb_mesh.bottom_radius = 0.15
	carb_mesh.height = 0.22
	carb_mesh.radial_segments = 40
	carb.mesh = carb_mesh
	SceneArt.add(carb, "cyl", Vector3(0.44, 0.035, 0.44), Vector3(0, 0.09, 0), Color("#dce2e8"), "chrome")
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
		var tyre := MeshInstance3D.new()
		tyre.name = "part_%s" % slot
		tyre.mesh = SceneArt.tyre_mesh(r, 0.28)
		tyre.position = spec.pos
		tyre.rotation.z = PI * 0.5
		tyre.material_override = SceneArt.material(Color("#282729"), "rubber")
		SceneArt.add(tyre, "cyl", Vector3(r * 1.14, 0.25, r * 1.14), Vector3.ZERO, Color("#242326"), "rubber")
		for face in [-1.0, 1.0]:
			var f: float = face
			SceneArt.add(tyre, "cyl", Vector3(r * 1.27, 0.025, r * 1.27), Vector3(0, f * 0.132, 0), Color("#eee3c8"), "rubber")
			SceneArt.add(tyre, "cyl", Vector3(r * 1.10, 0.035, r * 1.10), Vector3(0, f * 0.140, 0), Color("#dce2e8"), "chrome", Vector3.ZERO, "hub_%s" % slot if f > 0 else "")
			SceneArt.add(tyre, "cyl", Vector3(r * 0.88, 0.036, r * 0.88), Vector3(0, f * 0.143, 0), Color("#45464b"), "gloss")
			for spoke in range(5):
				var a := TAU * float(spoke) / 5.0
				SceneArt.rod(tyre, Vector3(0, f * 0.153, 0), Vector3(cos(a) * r * 0.48, f * 0.153, sin(a) * r * 0.48), r * 0.13, Color("#dce2e8"), "chrome")
			SceneArt.add(tyre, "sphere", Vector3(r * 0.38, 0.07, r * 0.38), Vector3(0, f * 0.15, 0), Color("#dce2e8"), "chrome")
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

	var headers := root.get_node("part_headers") as Node3D
	for sx in [-1.0, 1.0]:
		var x: float = float(sx) * (width * 0.5 + 0.08)
		var local_y := 0.40 - headers.position.y
		var p0 := Vector3(float(sx) * 0.35, 0.0, 0.0)
		var p1 := Vector3(x, local_y + 0.12, 0.15)
		var p2 := Vector3(x, local_y, 0.65)
		var p3 := Vector3(x, local_y, length * 0.5 + 0.12 - headers.position.z)
		SceneArt.rod(headers, p0, p1, 0.075, Color("#dce2e8"), "chrome")
		SceneArt.rod(headers, p1, p2, 0.085, Color("#dce2e8"), "chrome")
		SceneArt.rod(headers, p2, p3, 0.10, Color("#dce2e8"), "chrome")
		for p in [p1, p2]:
			SceneArt.add(headers, "sphere", Vector3.ONE * 0.09, p, Color("#dce2e8"), "chrome")

	return root
