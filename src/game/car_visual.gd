class_name CarVisual
extends Node3D

var car_id: String = ""
var warnings: Array[String] = []
var _root: Node3D = null
var _part_nodes: Dictionary = {}
var _bolt_nodes: Dictionary = {}
var _conn_nodes: Dictionary = {}
var _cam_driver: Node3D = null
var _bolt_meshes: Dictionary = {}
var _conn_meshes: Dictionary = {}

static func load_car(p_car_id: String, catalog: PartCatalog) -> CarVisual:
	var glb_path := "res://assets/cars/%s/%s.glb" % [p_car_id, p_car_id]
	var raw_root: Node3D = null
	if ResourceLoader.exists(glb_path):
		var packed := ResourceLoader.load(glb_path)
		if packed is PackedScene:
			var inst: Node = (packed as PackedScene).instantiate()
			if inst is Node3D:
				raw_root = inst
			elif inst != null:
				inst.free()
	# Support a GLB that has not been imported yet when running from the project.
	if raw_root == null and FileAccess.file_exists(glb_path):
		var doc := GLTFDocument.new()
		var gltf_state := GLTFState.new()
		if doc.append_from_file(glb_path, gltf_state) == OK:
			var generated := doc.generate_scene(gltf_state)
			if generated is Node3D:
				raw_root = generated
			elif generated != null:
				generated.free()
	if raw_root == null:
		raw_root = PlaceholderCarBuilder.build(p_car_id, catalog)
	var cv := from_node(raw_root, catalog, p_car_id)
	cv.car_id = p_car_id
	return cv

static func from_node(root: Node3D, catalog: PartCatalog, p_car_id: String = "") -> CarVisual:
	var cv := CarVisual.new()
	cv.car_id = p_car_id
	cv._root = root
	cv.add_child(root)
	cv._index_and_validate(catalog)
	return cv

func _collect_all(node: Node, out: Array[Node]) -> void:
	out.append(node)
	for child in node.get_children():
		_collect_all(child, out)

func _index_and_validate(catalog: PartCatalog) -> void:
	warnings.clear()
	_part_nodes.clear()
	_bolt_nodes.clear()
	_conn_nodes.clear()

	var all_nodes: Array[Node] = []
	_collect_all(_root, all_nodes)

	var dup_regex := RegEx.new()
	dup_regex.compile("(\\.\\d{3}|_\\d{3})$")

	var by_name: Dictionary = {}
	for n in all_nodes:
		var nm: String = String(n.name)
		by_name[nm] = n
		if dup_regex.search(nm) != null:
			warnings.append("Duplicate Blender suffix on node '%s'" % nm)

	# Index part nodes (with placeholder fallback if missing)
	for slot in PartCatalog.all_slots():
		var expected_name := "part_%s" % slot
		var found = by_name.get(expected_name, null)
		if found is Node3D:
			_part_nodes[slot] = found
		else:
			warnings.append("Missing part mesh '%s'; using fallback placeholder." % expected_name)
			var fb := MeshInstance3D.new()
			fb.name = expected_name
			var bm := BoxMesh.new()
			bm.size = Vector3(0.3, 0.2, 0.3)
			fb.mesh = bm
			_root.add_child(fb)
			_part_nodes[slot] = fb

	# Index bolt nodes & connection nodes for removable slots
	var car_def := catalog.get_car(car_id) if car_id != "" else catalog.get_car("pippin_pup")
	if car_def == null:
		car_def = catalog.get_car("pippin_pup")

	for slot in PartCatalog.REMOVABLE_SLOTS:
		var stock_part_id: String = car_def.stock_parts.get(slot, "") if car_def != null else ""
		var def := catalog.get_part(stock_part_id)
		var f_count := def.fastener_count if def != null else 0
		var bolts: Array[Node3D] = []
		var pnode: Node3D = _part_nodes[slot]
		for i in range(f_count):
			var bname := "bolt_%s_%02d" % [slot, i + 1]
			var bnode = by_name.get(bname, null)
			if bnode is Node3D:
				bolts.append(bnode)
			else:
				warnings.append("Missing bolt point '%s'; generated fallback." % bname)
				var fb_b := Node3D.new()
				fb_b.name = bname
				var ang := float(i) * TAU / maxf(1.0, float(f_count))
				fb_b.position = Vector3(cos(ang) * 0.16, 0.12, sin(ang) * 0.16)
				pnode.add_child(fb_b)
				bolts.append(fb_b)
		_bolt_nodes[slot] = bolts

		var conns: Dictionary = {}
		if def != null:
			for conn_id in def.connection_ids:
				var cname := "conn_%s_%s" % [slot, conn_id]
				var cnode = by_name.get(cname, null)
				if cnode is Node3D:
					conns[conn_id] = cnode
				else:
					warnings.append("Missing connection point '%s'; generated fallback." % cname)
					var fb_c := Node3D.new()
					fb_c.name = cname
					fb_c.position = Vector3(0.22, 0.0, 0.0)
					pnode.add_child(fb_c)
					conns[conn_id] = fb_c
		_conn_nodes[slot] = conns

	# Driver camera marker
	var cam = by_name.get("cam_driver", null)
	if cam is Node3D:
		_cam_driver = cam
	else:
		warnings.append("Missing 'cam_driver' marker; generated fallback.")
		_cam_driver = Node3D.new()
		_cam_driver.name = "cam_driver"
		_cam_driver.position = Vector3(-0.32, 1.24, 0.20)
		_root.add_child(_cam_driver)

	_attach_interactive_indicators()

func _attach_interactive_indicators() -> void:
	for slot in _bolt_nodes:
		var bolts: Array = _bolt_nodes[slot]
		var meshes: Array = []
		for i in range(bolts.size()):
			var b: Node3D = bolts[i]
			var mi := MeshInstance3D.new()
			mi.name = "bolt_visual"
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.042
			cyl.bottom_radius = 0.042
			cyl.height = 0.055
			cyl.radial_segments = 6
			mi.mesh = cyl
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color("#e0e6f0")
			mat.metallic = 0.5
			mat.roughness = 0.3
			mi.material_override = mat
			b.add_child(mi)
			meshes.append(mi)
		_bolt_meshes[slot] = meshes

	for slot in _conn_nodes:
		var conns: Dictionary = _conn_nodes[slot]
		var cmeshes: Dictionary = {}
		for cid in conns:
			var c: Node3D = conns[cid]
			var mi := MeshInstance3D.new()
			mi.name = "conn_visual"
			var sph := SphereMesh.new()
			sph.radius = 0.055
			sph.height = 0.11
			mi.mesh = sph
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color("#45d46e")
			mi.material_override = mat
			c.add_child(mi)
			cmeshes[cid] = mi
		_conn_meshes[slot] = cmeshes

func part_node(slot: String) -> Node3D:
	return _part_nodes.get(slot, null)

func bolt_nodes(slot: String) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var arr = _bolt_nodes.get(slot, [])
	for b in arr:
		if b is Node3D:
			out.append(b)
	return out

func connection_nodes(slot: String) -> Dictionary:
	return _conn_nodes.get(slot, {})

func driver_camera_transform() -> Transform3D:
	if _cam_driver != null:
		return _cam_driver.global_transform if is_inside_tree() else _cam_driver.transform
	return Transform3D(Basis.IDENTITY, Vector3(-0.32, 1.24, 0.20))

func apply_assembly(a: CarAssembly) -> void:
	if a == null:
		return
	for slot in _part_nodes:
		var pnode: Node3D = _part_nodes[slot]
		var ip: InstalledPart = a.slots.get(slot, null)
		pnode.visible = (ip != null)
		if ip != null:
			if _bolt_meshes.has(slot):
				var meshes: Array = _bolt_meshes[slot]
				for i in range(mini(meshes.size(), ip.fasteners_tight.size())):
					var mi: MeshInstance3D = meshes[i]
					var mat: StandardMaterial3D = mi.material_override
					if ip.fasteners_tight[i]:
						mat.albedo_color = Color("#d8e0ec")
						mi.position.y = 0.0
					else:
						mat.albedo_color = Color("#ff8a3d")
						mi.position.y = 0.045
			if _conn_meshes.has(slot):
				var cmeshes: Dictionary = _conn_meshes[slot]
				for cid in cmeshes:
					var mi: MeshInstance3D = cmeshes[cid]
					var mat: StandardMaterial3D = mi.material_override
					var made: bool = bool(ip.connections_made.get(cid, false))
					mat.albedo_color = Color("#45d46e") if made else Color("#ff5252")

	if _root != null:
		_root.position.y = 0.22 if a.jack_raised else 0.0

func set_hint_highlight(slot: String, bolt_index: int, conn_id: String) -> void:
	for s in _bolt_meshes:
		for mi in _bolt_meshes[s]:
			var mat: StandardMaterial3D = mi.material_override
			mat.emission_enabled = false
	for s in _conn_meshes:
		for cid in _conn_meshes[s]:
			var mat: StandardMaterial3D = _conn_meshes[s][cid].material_override
			mat.emission_enabled = false

	if slot == "":
		return
	if bolt_index >= 0 and _bolt_meshes.has(slot):
		var arr: Array = _bolt_meshes[slot]
		if bolt_index < arr.size():
			var mat: StandardMaterial3D = arr[bolt_index].material_override
			mat.emission_enabled = true
			mat.emission = Color("#ffe047")
			mat.emission_energy_multiplier = 2.0
	elif conn_id != "" and _conn_meshes.has(slot) and _conn_meshes[slot].has(conn_id):
		var mat: StandardMaterial3D = _conn_meshes[slot][conn_id].material_override
		mat.emission_enabled = true
		mat.emission = Color("#ffe047")
		mat.emission_energy_multiplier = 2.0

func _is_body_paint(m: Material) -> bool:
	if not (m is BaseMaterial3D):
		return false
	var n := m.resource_name.to_lower()
	return n == "body_paint" or n.begins_with("body_paint.") or n.begins_with("body_paint_")

func set_body_colour(c: Color) -> void:
	var all_nodes: Array[Node] = []
	_collect_all(_root, all_nodes)
	for n in all_nodes:
		if n is MeshInstance3D:
			var mi: MeshInstance3D = n
			if mi.material_override != null:
				if _is_body_paint(mi.material_override):
					var dup := mi.material_override.duplicate() as BaseMaterial3D
					dup.albedo_color = c
					mi.material_override = dup
			elif mi.mesh != null:
				# Imported glTF models store their materials on mesh surfaces.
				for surface in range(mi.mesh.get_surface_count()):
					var active := mi.get_active_material(surface)
					if _is_body_paint(active):
						var dup := active.duplicate() as BaseMaterial3D
						dup.albedo_color = c
						mi.set_surface_override_material(surface, dup)
