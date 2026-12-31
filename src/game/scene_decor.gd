class_name SceneDecor
extends RefCounted

const WOOD := Color("#b96f38")
const WOOD_DARK := Color("#754625")
const TEAL := Color("#286b67")
const TEAL_DARK := Color("#1d514f")
const SILVER := Color("#d4d8d8")
const DARK := Color("#302b29")
const RED := Color("#c94d32")
const CREAM := Color("#f4dfb5")
const GOLD := Color("#e8b345")

static func tyre_stack(p: Node3D, pos: Vector3, count: int = 3) -> void:
	for i in range(count):
		var t := MeshInstance3D.new()
		t.mesh = SceneArt.tyre_mesh(0.39, 0.25)
		t.material_override = SceneArt.material(DARK, "rubber")
		t.position = pos + Vector3(0.025 * float(i % 2), 0.13 + float(i) * 0.25, 0)
		p.add_child(t)
		SceneArt.add(p, "cyl", Vector3(0.43, 0.025, 0.43), t.position + Vector3(0, -0.04, 0), Color("#211e1c"))

static func trophy(p: Node3D, pos: Vector3, s: float) -> void:
	SceneArt.add(p, "round", Vector3(0.28, 0.09, 0.23) * s, pos + Vector3(0, 0.045, 0) * s, WOOD_DARK)
	SceneArt.add(p, "cyl", Vector3(0.20, 0.05, 0.20) * s, pos + Vector3(0, 0.115, 0) * s, GOLD, "chrome")
	SceneArt.add(p, "cyl", Vector3(0.06, 0.16, 0.06) * s, pos + Vector3(0, 0.21, 0) * s, GOLD, "chrome")
	SceneArt.add(p, "cone", Vector3(0.32, 0.30, 0.32) * s, pos + Vector3(0, 0.40, 0) * s, GOLD, "chrome", Vector3(180, 0, 0))
	SceneArt.add(p, "cyl", Vector3(0.35, 0.04, 0.35) * s, pos + Vector3(0, 0.55, 0) * s, GOLD, "chrome")
	var torus := _torus(0.075, 0.105)
	for side in [-1.0, 1.0]:
		var h := MeshInstance3D.new()
		h.mesh = torus
		h.material_override = SceneArt.material(GOLD, "chrome")
		h.position = pos + Vector3(float(side) * 0.18, 0.42, 0) * s
		h.rotation_degrees.x = 90
		h.scale = Vector3.ONE * s
		p.add_child(h)

static var _tori: Dictionary = {}
static func _torus(inner: float, outer: float) -> TorusMesh:
	var key := str(inner) + "_" + str(outer)
	if not _tori.has(key):
		var t := TorusMesh.new()
		t.inner_radius = inner
		t.outer_radius = outer
		t.rings = 24
		t.ring_segments = 8
		_tori[key] = t
	return _tori[key]

static func plant(p: Node3D, pos: Vector3) -> void:
	SceneArt.add(p, "cone", Vector3(0.28, 0.30, 0.28), pos + Vector3(0, 0.15, 0), Color("#a85f38"), "matte", Vector3(180, 0, 0))
	for i in range(7):
		var a := float(i) * 2.4
		var leaf := SceneArt.add(p, "sphere", Vector3(0.13, 0.38, 0.08), pos + Vector3(cos(a) * 0.12, 0.43, sin(a) * 0.12), Color("#4d7540"))
		leaf.rotation = Vector3(sin(a) * 0.6, -a, -cos(a) * 0.6)

static func wall(root: Node3D, name: String, pos: Vector3, rot: float, width: float) -> Node3D:
	var w := SceneArt.group(root, name, pos, rot)
	w.set_meta("garage_wall", true)
	var panel := SceneArt.add(w, "box", Vector3(width, 4.6, 0.14), Vector3(0, 2.3, -0.07), WOOD)
	panel.material_override = SceneArt.textured("wood", Color("#b9824c"), Vector3(0.45, 0.8, 1))
	# Rounded boxes use metre-based UVs; plain boxes use normalized UVs.
	panel.mesh = SceneArt.rounded_mesh(Vector3(width, 4.6, 0.14))
	SceneArt.add(w, "round", Vector3(width, 0.18, 0.20), Vector3(0, 0.09, 0.02), TEAL_DARK)
	SceneArt.add(w, "round", Vector3(width, 0.22, 0.24), Vector3(0, 4.48, 0.02), WOOD_DARK)
	for i in range(int(width / 2.4) + 1):
		var x := -width * 0.5 + float(i) * width / float(int(width / 2.4))
		SceneArt.add(w, "round", Vector3(0.13, 4.5, 0.16), Vector3(x, 2.25, 0.01), WOOD_DARK)
	return w

static func garage(root: Node3D) -> void:
	SceneArt.lighting(root, false)
	var floor := SceneArt.floor_plane(root, Vector2(13, 12), Vector3(0, 0, 0.5), SceneArt.textured("floor", Color("#8c7964"), Vector3(6.5, 6, 1)))
	floor.name = "GarageFloor"
	var base := SceneArt.group(root, "GarageDetails")

	# Work area painted on the floor, with rounded corners suggested by corner marks.
	for x in [-2.0, 2.0]:
		for z in [-2.8, 2.8]:
			_flat(base, SceneArt.add(base, "round", Vector3(0.65, 0.018, 0.09), Vector3(x - signf(x) * 0.28, 0.012, z), CREAM))
			_flat(base, SceneArt.add(base, "round", Vector3(0.09, 0.018, 0.65), Vector3(x, 0.012, z - signf(z) * 0.28), CREAM))
	SceneArt.add(base, "round", Vector3(2.35, 0.10, 4.8), Vector3(0, -0.035, 0), Color("#454341"))
	for z in [-2.15, 2.15]:
		SceneArt.add(base, "cyl", Vector3(0.10, 2.1, 0.10), Vector3(0, 0.08, z), Color("#77736c"), "chrome", Vector3(0, 0, 90))

	var back := wall(root, "BackWall", Vector3(0, 0, -4.5), 0, 13)
	var right := wall(root, "RightWall", Vector3(6.5, 0, 0.5), -90, 12)
	var left := wall(root, "LeftWall", Vector3(-6.5, 0, 0.5), 90, 12)
	var front := wall(root, "FrontWall", Vector3(0, 0, 5.5), 180, 13)

	# Pegboard with wrenches and screwdrivers.
	SceneArt.add(back, "round", Vector3(3.6, 1.95, 0.10), Vector3(-1.65, 2.35, 0.10), WOOD_DARK)
	var peg := SceneArt.add(back, "round", Vector3(3.44, 1.79, 0.08), Vector3(-1.65, 2.35, 0.16), TEAL)
	peg.material_override = SceneArt.textured("pegboard", TEAL, Vector3(4, 4, 1))
	for i in range(7):
		var x := -3.05 + float(i) * 0.45
		var h := 0.95 - float(i % 3) * 0.13
		var y := 2.55
		SceneArt.rod(back, Vector3(x, y - h * 0.5, 0.25), Vector3(x, y + h * 0.5, 0.25), 0.055, SILVER, "chrome")
		for end in [-1.0, 1.0]:
			var ey: float = y + end * h * 0.5
			SceneArt.add(back, "sphere", Vector3(0.17, 0.17, 0.055), Vector3(x, ey, 0.25), SILVER, "chrome")
			SceneArt.add(back, "round", Vector3(0.075, 0.11, 0.025), Vector3(x, ey + end * 0.035, 0.28), TEAL)
		if i % 2 == 0:
			SceneArt.add(back, "sphere", Vector3(0.09, 0.19, 0.09), Vector3(x, 1.64, 0.27), RED if i % 4 == 0 else Color("#33302d"), "gloss")
			SceneArt.rod(back, Vector3(x, 1.73, 0.27), Vector3(x, 1.90, 0.27), 0.025, SILVER, "chrome")
	SceneArt.add(back, "round", Vector3(3.0, 0.65, 0.04), Vector3(-1.65, 1.64, 0.205), TEAL)

	workbench(back, Vector3(-1.65, 0, 0.60))

	# Trophy shelf
	SceneArt.add(back, "round", Vector3(3.35, 0.13, 0.65), Vector3(2.35, 2.15, 0.36), WOOD)
	for x in [1.05, 3.65]:
		SceneArt.add(back, "round", Vector3(0.12, 0.42, 0.14), Vector3(x, 1.90, 0.12), WOOD_DARK)
		SceneArt.rod(back, Vector3(x, 1.72, 0.12), Vector3(x, 2.07, 0.60), 0.08, WOOD_DARK)
	plant(back, Vector3(1.05, 2.22, 0.36))
	trophy(back, Vector3(1.85, 2.22, 0.36), 1.15)
	trophy(back, Vector3(2.65, 2.22, 0.36), 0.85)
	trophy(back, Vector3(3.35, 2.22, 0.36), 1.0)
	SceneArt.add(back, "round", Vector3(2.5, 0.55, 0.08), Vector3(2.35, 3.65, 0.08), TEAL_DARK)
	SceneArt.label(back, "BOLT TOWN GARAGE", Vector3(2.35, 3.65, 0.14), CREAM, 0.006)

	tyre_stack(back, Vector3(1.55, 0, 0.65), 3)
	tyre_stack(back, Vector3(2.48, 0, 0.62), 2)
	# Spare tyre leaning against the wall
	var spare := SceneArt.add(back, "sphere", Vector3.ONE * 0.1, Vector3.ZERO, DARK)
	spare.mesh = SceneArt.tyre_mesh(0.39, 0.25)
	spare.scale = Vector3.ONE
	spare.position = Vector3(4.25, 0.41, 0.30)
	spare.rotation_degrees.x = 78

	# Oil drums
	for i in range(3):
		var col: Color = [RED, TEAL, Color("#d39a3c")][i]
		var pos := Vector3(3.45 + float(i) * 0.72, 0.0, 0.85 + float(i % 2) * 0.15)
		if i == 0:
			pos.x = 3.35
		SceneArt.add(back, "cyl", Vector3(0.58, 0.95, 0.58), pos + Vector3(0, 0.475, 0), col, "gloss")
		for y in [0.06, 0.32, 0.66, 0.91]:
			SceneArt.add(back, "cyl", Vector3(0.61, 0.045, 0.61), pos + Vector3(0, y, 0), col.darkened(0.25), "gloss")
		SceneArt.add(back, "cyl", Vector3(0.12, 0.025, 0.12), pos + Vector3(0.12, 0.96, 0.06), SILVER, "chrome")

	# Hanging pendant lamp
	SceneArt.rod(back, Vector3(0.25, 4.55, 1.65), Vector3(0.25, 3.65, 1.65), 0.035, DARK)
	SceneArt.add(back, "cone", Vector3(1.05, 0.42, 1.05), Vector3(0.25, 3.52, 1.65), Color("#3c3b32"), "gloss")
	SceneArt.add(back, "cyl", Vector3(1.0, 0.035, 1.0), Vector3(0.25, 3.31, 1.65), Color("#e7b96e"), "gloss")
	SceneArt.add(back, "sphere", Vector3(0.30, 0.30, 0.30), Vector3(0.25, 3.25, 1.65), Color("#fff0bd"), "glow")
	var lamp := OmniLight3D.new()
	lamp.name = "WorkbenchLamp"
	lamp.position = Vector3(0.25, 3.05, 1.9)
	lamp.light_color = Color("#ffc77e")
	lamp.light_energy = 0.55
	lamp.omni_range = 7.0
	lamp.shadow_enabled = false
	back.add_child(lamp)

	# Side wall windows and storage shelves.
	for z in [-2.5, 2.5]:
		SceneArt.add(right, "round", Vector3(2.4, 1.65, 0.14), Vector3(z, 2.75, 0.08), WOOD_DARK)
		SceneArt.add(right, "round", Vector3(2.18, 1.43, 0.08), Vector3(z, 2.75, 0.16), Color("#a9d0cf"), "glass")
		SceneArt.add(right, "round", Vector3(0.08, 1.45, 0.08), Vector3(z, 2.75, 0.22), CREAM)
		SceneArt.add(right, "round", Vector3(2.2, 0.08, 0.08), Vector3(z, 2.75, 0.22), CREAM)
		SceneArt.add(right, "round", Vector3(2.6, 0.10, 0.38), Vector3(z, 1.91, 0.20), WOOD)
	for level in range(3):
		var y := 0.25 + float(level) * 0.72
		SceneArt.add(right, "round", Vector3(2.6, 0.09, 0.65), Vector3(0, y, 0.42), WOOD)
		for k in range(4):
			var x := -0.93 + float(k) * 0.61
			var col: Color = [RED, TEAL, GOLD, CREAM][(k + level) % 4]
			SceneArt.add(right, "round", Vector3(0.43, 0.38 + float(k % 2) * 0.12, 0.43), Vector3(x, y + 0.24 + float(k % 2) * 0.06, 0.43), col, "gloss")
	for x in [-1.3, 1.3]:
		SceneArt.rod(right, Vector3(x, 0, 0.70), Vector3(x, 2.0, 0.70), 0.07, TEAL_DARK)

	workbench(left, Vector3(0, 0, 0.65))
	tyre_stack(left, Vector3(3.3, 0, 0.7), 3)

	# Roll-up door on the front wall.
	SceneArt.add(front, "round", Vector3(5.2, 3.5, 0.12), Vector3(0, 1.75, 0.06), TEAL_DARK)
	for i in range(12):
		SceneArt.add(front, "round", Vector3(4.9, 0.25, 0.10), Vector3(0, 0.16 + float(i) * 0.28, 0.14), TEAL)
	SceneArt.add(front, "round", Vector3(0.8, 0.07, 0.08), Vector3(0, 1.0, 0.23), SILVER, "chrome")

	# Red jack stand and toolbox on the floor.
	var jack := SceneArt.group(root, "JackStand", Vector3(-1.65, 0, -1.65), 20)
	for sx in [-1.0, 1.0]:
		SceneArt.rod(jack, Vector3(float(sx) * 0.25, 0.03, 0), Vector3(0, 0.55, 0), 0.08, RED, "gloss")
		SceneArt.add(jack, "round", Vector3(0.10, 0.06, 0.48), Vector3(float(sx) * 0.25, 0.03, 0), RED, "gloss")
	SceneArt.add(jack, "round", Vector3(0.32, 0.07, 0.12), Vector3(0, 0.57, 0), SILVER, "chrome")
	SceneArt.add(base, "round", Vector3(0.75, 0.38, 0.38), Vector3(2.0, 0.20, 2.3), RED, "gloss")
	SceneArt.add(base, "round", Vector3(0.78, 0.06, 0.40), Vector3(2.0, 0.34, 2.3), RED.darkened(0.2), "gloss")
	SceneArt.rod(base, Vector3(1.85, 0.47, 2.3), Vector3(2.15, 0.47, 2.3), 0.055, DARK)

	for g in [base, back, right, left, front, jack]:
		SceneArt.bake(g)

static func _flat(p: Node3D, mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func workbench(p: Node3D, pos: Vector3) -> void:
	SceneArt.add(p, "round", Vector3(3.4, 0.14, 0.95), pos + Vector3(0, 1.00, 0), WOOD)
	SceneArt.add(p, "round", Vector3(3.2, 0.84, 0.76), pos + Vector3(0, 0.50, 0), TEAL_DARK)
	for col in range(3):
		for row in range(2):
			var x := -1.04 + float(col) * 1.04
			var y := 0.29 + float(row) * 0.40
			SceneArt.add(p, "round", Vector3(0.96, 0.34, 0.08), pos + Vector3(x, y, 0.40), TEAL, "gloss")
			SceneArt.add(p, "round", Vector3(0.30, 0.055, 0.07), pos + Vector3(x, y + 0.04, 0.47), WOOD)
	SceneArt.add(p, "round", Vector3(0.65, 0.28, 0.32), pos + Vector3(-0.95, 1.21, 0), RED, "gloss")
	SceneArt.rod(p, pos + Vector3(-1.08, 1.43, 0), pos + Vector3(-0.82, 1.43, 0), 0.05, DARK)
	SceneArt.rod(p, pos + Vector3(-1.08, 1.34, 0), pos + Vector3(-1.08, 1.43, 0), 0.04, DARK)
	SceneArt.rod(p, pos + Vector3(-0.82, 1.34, 0), pos + Vector3(-0.82, 1.43, 0), 0.04, DARK)
	SceneArt.add(p, "round", Vector3(0.30, 0.16, 0.38), pos + Vector3(1.15, 1.15, 0.20), TEAL_DARK, "gloss")
	SceneArt.add(p, "round", Vector3(0.38, 0.16, 0.12), pos + Vector3(1.15, 1.29, 0.08), SILVER, "chrome")
	SceneArt.rod(p, pos + Vector3(0.93, 1.23, 0.43), pos + Vector3(1.37, 1.23, 0.43), 0.035, SILVER, "chrome")
	for i in range(3):
		SceneArt.add(p, "cyl", Vector3(0.16, 0.25, 0.16), pos + Vector3(-0.25 + float(i) * 0.23, 1.195, -0.22), [GOLD, TEAL, CREAM][i], "gloss")
	SceneArt.rod(p, pos + Vector3(-0.3, 1.10, 0.22), pos + Vector3(0.35, 1.10, 0.10), 0.055, SILVER, "chrome")

static func update_garage_walls(root: Node3D, cam: Camera3D) -> void:
	if cam == null:
		return
	for child in root.get_children():
		if child is Node3D and child.has_meta("garage_wall"):
			var w := child as Node3D
			var local := w.to_local(cam.global_position)
			w.visible = local.z > 0.15

static func strip(root: Node3D, christmas: ChristmasTree) -> void:
	SceneArt.lighting(root, true)
	var base := SceneArt.group(root, "StripDetails")
	SceneArt.floor_plane(root, Vector2(180, 600), Vector3(0, -0.03, -220), SceneArt.textured("grass", Color("#78804a"), Vector3(45, 150, 1)))
	var road := SceneArt.floor_plane(root, Vector2(12, 520), Vector3(0, 0, -220), SceneArt.textured("asphalt", Color("#4c4546"), Vector3(4, 173, 1)))
	road.name = "Asphalt"

	# Build in sections so offscreen geometry can be culled.
	for section in range(13):
		var g := SceneArt.group(root, "TrackSection%d" % section)
		var z0 := 40.0 - float(section) * 40.0
		for side in [-1.0, 1.0]:
			var sx: float = side
			_line(g, Vector3(0.16, 0.018, 40), Vector3(sx * 5.65, 0.012, z0 - 20), CREAM)
			_line(g, Vector3(0.07, 0.018, 40), Vector3(sx * 4.35, 0.012, z0 - 20), Color("#c9bca7"))
		for k in range(4):
			var z := z0 - float(k) * 10.0 - 3.0
			_line(g, Vector3(0.16, 0.02, 4.5), Vector3(0, 0.014, z), CREAM)
		for k in range(8):
			var z := z0 - float(k) * 5.0 - 2.5
			for side in [-1.0, 1.0]:
				var sx: float = side
				var col := RED if k % 2 == 0 else CREAM
				var barrier := SceneArt.add(g, "round", Vector3(0.45, 0.78, 4.85), Vector3(sx * 6.65, 0.39, z), col, "gloss")
				barrier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				SceneArt.add(g, "cyl", Vector3(0.10, 1.0, 0.10), Vector3(sx * 7.15, 0.80, z - 2.5), WOOD_DARK).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for side in [-1.0, 1.0]:
			SceneArt.add(g, "box", Vector3(0.09, 0.09, 40), Vector3(float(side) * 7.15, 1.20, z0 - 20), CREAM).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		SceneArt.bake(g)

	# Starting line, staging marks and finish line.
	_line(base, Vector3(11.7, 0.022, 0.38), Vector3(0, 0.018, -2.35), CREAM)
	for sx in [-2.2, 2.2]:
		for z in [-2.95, -3.35]:
			_line(base, Vector3(3.4, 0.022, 0.12), Vector3(sx, 0.018, z), GOLD)
		for dx in [-0.85, 0.85]:
			for k in range(5):
				_line(base, Vector3(0.28, 0.012, 1.8), Vector3(sx + dx, 0.008, 1.5 + float(k) * 2.0), Color(0.25, 0.22, 0.22).lerp(Color("#4c4546"), float(k) * 0.16))
	for row in range(2):
		for col in range(20):
			_line(base, Vector3(0.59, 0.024, 0.55), Vector3(-5.605 + float(col) * 0.59, 0.02, -402.336 + float(row) * 0.55), CREAM if (row + col) % 2 == 0 else DARK)

	# Finish gantry
	for sx in [-6.5, 6.5]:
		SceneArt.add(base, "cyl", Vector3(0.40, 5.2, 0.40), Vector3(sx, 2.6, -402.336), TEAL, "gloss")
	SceneArt.add(base, "round", Vector3(13.8, 1.1, 0.5), Vector3(0, 5.0, -402.336), RED, "gloss")
	SceneArt.label(base, "BOLT TOWN  •  FINISH", Vector3(0, 5.0, -402.07), CREAM, 0.012)

	# Distance boards
	for metres in [100, 200, 300]:
		for sx in [-7.5, 7.5]:
			SceneArt.rod(base, Vector3(sx, 0, -float(metres)), Vector3(sx, 1.6, -float(metres)), 0.10, WOOD_DARK)
			SceneArt.add(base, "round", Vector3(1.35, 0.75, 0.12), Vector3(sx, 1.75, -float(metres)), TEAL, "gloss")
			SceneArt.label(base, "%d m" % metres, Vector3(sx, 1.75, -float(metres) + 0.08), CREAM, 0.009)

	# Physical Christmas tree, synchronised with the starting-light HUD.
	var signal_node := SceneArt.group(root, "StartingLights", Vector3(0, 0, -8.5))
	SceneArt.add(signal_node, "cyl", Vector3(0.85, 0.20, 0.85), Vector3(0, 0.10, 0), DARK)
	SceneArt.add(signal_node, "cyl", Vector3(0.16, 2.0, 0.16), Vector3(0, 1.0, 0), DARK, "gloss")
	SceneArt.add(signal_node, "round", Vector3(0.62, 2.55, 0.38), Vector3(0, 2.85, 0), Color("#292927"), "gloss")
	SceneArt.add(signal_node, "sphere", Vector3(0.64, 0.32, 0.40), Vector3(0, 4.12, 0), Color("#292927"), "gloss")
	var bulbs: Array[MeshInstance3D] = []
	for i in range(5):
		var y := 3.80 - float(i) * 0.46
		SceneArt.add(signal_node, "cyl", Vector3(0.44, 0.12, 0.44), Vector3(0, y, 0.20), Color("#45413a"), "gloss", Vector3(90, 0, 0))
		SceneArt.add(signal_node, "sphere", Vector3(0.50, 0.10, 0.28), Vector3(0, y + 0.20, 0.28), DARK)
		var bulb := SceneArt.add(signal_node, "sphere", Vector3(0.34, 0.34, 0.16), Vector3(0, y, 0.30), DARK)
		bulb.name = "Bulb%d" % i
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = DARK
		bulb.material_override = m
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bulbs.append(bulb)
	# Keep animated bulbs outside the baked group.
	var animated := SceneArt.group(signal_node, "AnimatedBulbs")
	for b in bulbs:
		signal_node.remove_child(b)
		animated.add_child(b)
	SceneArt.bake(signal_node)
	if christmas != null:
		christmas.world_bulbs = bulbs
		christmas._update_visuals()

	grandstand(root, Vector3(-8.3, 0, -13), 90, 24, 11)
	grandstand(root, Vector3(8.3, 0, -23), -90, 24, 23)
	grandstand(root, Vector3(-8.3, 0, -65), 90, 28, 37)
	grandstand(root, Vector3(8.3, 0, -85), -90, 28, 49)
	grandstand(root, Vector3(-8.3, 0, -120), 90, 28, 61)

	# Pennants and string lights across the track.
	for z in [-32.0, -110.0]:
		_festoon(base, z)

	# Rounded trees, hills and clouds.
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var scenery := SceneArt.group(root, "Scenery")
	for i in range(70):
		var sx := -1.0 if i % 2 == 0 else 1.0
		var x := sx * rng.randf_range(20.0, 48.0)
		var z := rng.randf_range(-420.0, 35.0)
		var h := rng.randf_range(3.0, 6.5)
		SceneArt.add(scenery, "cyl", Vector3(0.45, h * 0.6, 0.45), Vector3(x, h * 0.3, z), Color("#5c4436"))
		var leaf: Color = [Color("#4d5940"), Color("#5b6141"), Color("#6b5d43")][i % 3]
		SceneArt.add(scenery, "cloud", Vector3(h * 0.72, h * 0.65, h * 0.65), Vector3(x, h * 0.75, z), leaf)
		SceneArt.add(scenery, "cloud", Vector3(h * 0.48, h * 0.50, h * 0.48), Vector3(x + 0.8, h * 0.95, z + 0.3), leaf.lightened(0.08))
	for i in range(18):
		var sx := -1.0 if i % 2 == 0 else 1.0
		SceneArt.add(scenery, "cloud", Vector3(rng.randf_range(35, 65), rng.randf_range(15, 32), 70), Vector3(sx * rng.randf_range(55, 85), -2, 30 - float(i / 2) * 52), Color("#806277"))
	for i in range(5):
		SceneArt.add(scenery, "cloud", Vector3(85, 25 + float(i % 2) * 12, 35), Vector3(-150 + float(i) * 75, -3, -460), Color("#8d6578"))

	for i in range(22):
		var center := Vector3(rng.randf_range(-150, 150), rng.randf_range(28, 75), rng.randf_range(-330, -65))
		if i < 8:
			center = Vector3((-1.0 if i % 2 == 0 else 1.0) * rng.randf_range(8, 90), rng.randf_range(24, 58), -125 - float(i) * 12)
		var scale_c := rng.randf_range(0.8, 1.7)
		for k in range(4):
			var cloud := SceneArt.add(scenery, "cloud", Vector3(12, 5.5 + float(k % 2) * 3, 5) * scale_c, center + Vector3((float(k) - 1.5) * 6.0, float(k % 2) * 2.0, 0) * scale_c, Color("#d98e83"))
			var cm := SceneArt.material(Color("#d98e83"))
			cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			cloud.material_override = cm
	SceneArt.bake(base)
	SceneArt.bake(scenery)

static func _line(p: Node3D, size: Vector3, pos: Vector3, col: Color) -> void:
	var mi := SceneArt.add(p, "box", size, pos, col)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func grandstand(root: Node3D, pos: Vector3, rot: float, length: float, seed_value: int) -> void:
	var g := SceneArt.group(root, "Grandstand", pos, rot)
	# Local -Z goes away from the track; the front faces local +Z.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var crowd: Array[Color] = [Color("#d9653d"), Color("#e9bd62"), Color("#ead9b8"), Color("#397e79"), Color("#a84545"), Color("#596a91")]
	SceneArt.add(g, "round", Vector3(length, 0.8, 0.6), Vector3(0, 0.4, -0.3), Color("#b9a083"))
	for row in range(5):
		var h := 0.8 + float(row) * 0.65
		var z := -1.0 - float(row) * 1.25
		SceneArt.add(g, "box", Vector3(length, h, 1.25), Vector3(0, h * 0.5, z), Color("#8b6248") if row % 2 == 0 else Color("#9d7050"))
		SceneArt.add(g, "box", Vector3(length, 0.12, 0.48), Vector3(0, h + 0.06, z), RED if row % 2 == 0 else TEAL)
		var count := int(length / 0.85)
		for k in range(count):
			if rng.randf() < 0.12:
				continue
			var x := -length * 0.5 + 0.45 + float(k) * 0.85
			var col := crowd[rng.randi_range(0, crowd.size() - 1)]
			var skin: Color = [Color("#e8b58c"), Color("#b97e57"), Color("#f1cba5"), Color("#80543e")][rng.randi_range(0, 3)]
			_person(g, Vector3(x + rng.randf_range(-0.08, 0.08), h + 0.12, z), col, skin)
	SceneArt.add(g, "box", Vector3(length, 4.3, 0.2), Vector3(0, 2.15, -7.25), WOOD_DARK)
	for k in range(5):
		var x := -length * 0.5 + float(k) * length / 4.0
		SceneArt.rod(g, Vector3(x, 0, -7.1), Vector3(x, 6.5, -7.1), 0.20, WOOD_DARK)
		SceneArt.rod(g, Vector3(x, 0, 0.0), Vector3(x, 6.1, 0.0), 0.17, RED.darkened(0.25))
		SceneArt.rod(g, Vector3(x, 5.1, 0), Vector3(x, 6.1, -1.2), 0.10, WOOD_DARK)
	SceneArt.add(g, "round", Vector3(length + 0.8, 0.25, 8.6), Vector3(0, 6.35, -3.5), RED, "gloss", Vector3(-3, 0, 0))
	SceneArt.add(g, "round", Vector3(length + 0.9, 0.65, 0.20), Vector3(0, 6.02, 0.78), CREAM, "gloss")
	SceneArt.rod(g, Vector3(-length * 0.5, 1.45, 0.05), Vector3(length * 0.5, 1.45, 0.05), 0.08, CREAM)
	for k in range(int(length)):
		SceneArt.add(g, "sphere", Vector3.ONE * 0.12, Vector3(-length * 0.5 + 0.5 + float(k), 5.65, 0.85), Color("#ffe0a0"), "glow")
	SceneArt.label(g, "BOLT TOWN DRAGWAY", Vector3(0, 6.02, 0.91), RED.darkened(0.35), 0.009)
	SceneArt.bake(g)

static var _crowd_body: SphereMesh
static func _person(p: Node3D, pos: Vector3, col: Color, skin: Color) -> void:
	if _crowd_body == null:
		_crowd_body = SphereMesh.new()
		_crowd_body.radius = 0.5
		_crowd_body.height = 1.0
		_crowd_body.radial_segments = 8
		_crowd_body.rings = 4
	for i in range(2):
		var mi := MeshInstance3D.new()
		mi.mesh = _crowd_body
		mi.position = pos + (Vector3(0, 0.27, 0) if i == 0 else Vector3(0, 0.65, 0))
		mi.scale = Vector3(0.43, 0.55, 0.32) if i == 0 else Vector3(0.25, 0.28, 0.25)
		mi.material_override = SceneArt.material(col if i == 0 else skin)
		p.add_child(mi)

static func _festoon(p: Node3D, z: float) -> void:
	for sx in [-7.4, 7.4]:
		SceneArt.rod(p, Vector3(sx, 0, z), Vector3(sx, 6.5, z), 0.15, WOOD_DARK)
	var prev := Vector3(-7.4, 6.4, z)
	for i in range(1, 21):
		var t := float(i) / 20.0
		var x := lerpf(-7.4, 7.4, t)
		var y := 6.4 - sin(t * PI) * 1.0
		var next := Vector3(x, y, z)
		SceneArt.rod(p, prev, next, 0.035, DARK)
		SceneArt.add(p, "sphere", Vector3.ONE * 0.16, next + Vector3(0, -0.12, 0), Color("#ffdda0"), "glow")
		if i % 2 == 0:
			var col: Color = [RED, GOLD, TEAL, CREAM][(i / 2) % 4]
			SceneArt.add(p, "cone", Vector3(0.42, 0.55, 0.06), next + Vector3(0, -0.40, 0), col, "matte", Vector3(180, 0, 0))
		prev = next
