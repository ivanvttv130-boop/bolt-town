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
var _driver_view: bool = false
var _driver_saved: Array[Dictionary] = []
static var _driver_shader: Shader = null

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
	var was_driver := _driver_view
	set_driver_view(false)
	_apply_body_colour(c)
	if was_driver:
		set_driver_view(true)

func _apply_body_colour(c: Color) -> void:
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

# Closed cartoon cabins hide the road from the driver's seat. Remove only the
# player's cabin from the driver view, leaving the hood and engine visible.
func set_driver_view(enabled: bool) -> void:
	if enabled == _driver_view:
		return
	if not enabled:
		for saved in _driver_saved:
			var mi: MeshInstance3D = saved["mesh"]
			if saved["surface"] == -1:
				mi.material_override = saved["override"]
			else:
				mi.set_surface_override_material(saved["surface"], saved["override"])
		_driver_saved.clear()
		_driver_view = false
		return
	if not is_inside_tree() or not (car_id in ["pippin_pup", "comet_coupe"]):
		return
	var body := part_node("body")
	if body == null:
		return
	var nodes: Array[Node] = []
	_collect_all(body, nodes)
	var has_opaque_glass := false
	for n in nodes:
		if n is MeshInstance3D and n.mesh != null:
			for s in range(n.mesh.get_surface_count()):
				var m: Material = n.get_active_material(s)
				if m != null and m.resource_name == "glass_dark":
					has_opaque_glass = true
	if not has_opaque_glass:
		return
	if _driver_shader == null:
		_driver_shader = Shader.new()
		_driver_shader.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec4 albedo : source_color = vec4(1.0);
uniform float metallic = 0.0;
uniform float roughness = 0.5;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform float cutoff;
uniform bool hide_glass = false;
uniform mat4 to_car;
varying vec3 car_pos;
void vertex() {
	car_pos = (to_car * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (hide_glass || (car_pos.y > cutoff && car_pos.z > -0.65)) {
		discard;
	}
	ALBEDO = albedo.rgb;
	METALLIC = metallic;
	ROUGHNESS = roughness;
	EMISSION = emission_color * emission_energy;
}
"""
	var eye := global_transform.affine_inverse() * driver_camera_transform().origin
	for n in nodes:
		if not (n is MeshInstance3D) or n.mesh == null:
			continue
		var mi: MeshInstance3D = n
		var to_car: Transform3D = _root.global_transform.affine_inverse() * mi.global_transform
		for s in range(mi.mesh.get_surface_count()):
			var src := mi.get_active_material(s) as BaseMaterial3D
			if src == null:
				continue
			var m := ShaderMaterial.new()
			m.shader = _driver_shader
			m.set_shader_parameter("albedo", src.albedo_color)
			m.set_shader_parameter("metallic", src.metallic)
			m.set_shader_parameter("roughness", src.roughness)
			m.set_shader_parameter("emission_color", src.emission)
			m.set_shader_parameter("emission_energy", src.emission_energy_multiplier if src.emission_enabled else 0.0)
			m.set_shader_parameter("cutoff", eye.y - 0.32)
			m.set_shader_parameter("hide_glass", src.resource_name == "glass_dark")
			m.set_shader_parameter("to_car", Projection(to_car))
			if mi.material_override != null:
				_driver_saved.append({"mesh": mi, "surface": -1, "override": mi.material_override})
				mi.material_override = m
				break
			else:
				_driver_saved.append({"mesh": mi, "surface": s, "override": mi.get_surface_override_material(s)})
				mi.set_surface_override_material(s, m)
	_driver_view = true
