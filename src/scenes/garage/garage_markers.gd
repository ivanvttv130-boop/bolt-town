class_name GarageMarkers
extends Node3D

# Garage-only markers. The race scenes keep their original car appearance.
const GREEN := Color("#39e878")
const ORANGE := Color("#ff9b24")
const BLUE := Color("#42cfff")
const PINK := Color("#ff72c8")

var car: CarVisual
var camera: Camera3D
var selected: String = "carburettor"
var markers: Array[Dictionary] = []
var part_bounds: Dictionary = {}
var _time: float = 0.0
var _homes: Dictionary = {}
var _part_tweens: Dictionary = {}
var _ghosts: Dictionary = {}
var _bonnets: Dictionary = {}
var _lift_marker: Node3D
var _can_lift: bool = false

func setup(p_car: CarVisual, p_camera: Camera3D) -> void:
	car = p_car
	camera = p_camera
	name = "GarageMarkers"
	car.add_child(self)
	for slot in PartCatalog.REMOVABLE_SLOTS:
		var p := car.part_node(slot)
		_homes[slot] = p.transform
		part_bounds[slot] = _bounds(p)
	for slot in PartCatalog.REMOVABLE_SLOTS:
		var bolts := car.bolt_nodes(slot)
		for i in range(bolts.size()):
			_create_marker(slot, bolts[i], i, "")
		var conns := car.connection_nodes(slot)
		for cid in conns:
			_create_marker(slot, conns[cid], -1, str(cid))
	for n in car.find_children("*", "Node3D", true, false):
		var nm := String(n.name).to_lower()
		if nm in ["part_bonnet", "part_hood", "bonnet", "hood"]:
			_bonnets[n] = n.visible
	_build_lift_marker()

func _meshes(p: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var nodes: Array[Node] = [p]
	nodes.append_array(p.find_children("*", "MeshInstance3D", true, false))
	for n in nodes:
		if n is MeshInstance3D and n.mesh != null and not String(n.name) in ["bolt_visual", "conn_visual"]:
			out.append(n)
	return out

func _local(n: Node3D) -> Transform3D:
	# Relative to the car root, independent of whether the jack is raised.
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != car._root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t

func _bounds(p: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for mi in _meshes(p):
		var b: AABB = _local(mi) * mi.mesh.get_aabb()
		if first:
			result = b
			first = false
		else:
			result = result.merge(b)
	return result

func centre(slot: String) -> Vector3:
	var b: AABB = part_bounds[slot]
	return car._root.global_transform * b.get_center()

func _outside(slot: String, origin: Vector3, dir: Vector3) -> float:
	var farthest := 0.0
	var start := origin + dir * 0.002
	var end := origin + dir * 1.5
	for mi in _meshes(car.part_node(slot)):
		var t := _local(mi)
		var inv := t.affine_inverse()
		var faces := mi.mesh.get_faces()
		var a := inv * start
		var b := inv * end
		for i in range(0, faces.size(), 3):
			var hit = Geometry3D.segment_intersects_triangle(a, b, faces[i], faces[i + 1], faces[i + 2])
			if hit != null:
				farthest = maxf(farthest, ((t * (hit as Vector3)) - origin).dot(dir))
	return farthest

func _material(col: Color, priority: int = 2, billboard: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.no_depth_test = true
	m.render_priority = priority
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	# The parent marker already faces the camera.
	return m

func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _create_marker(slot: String, anchor: Node3D, index: int, conn: String) -> void:
	var b: AABB = part_bounds[slot]
	var origin: Vector3 = _local(anchor).origin
	var tyre := PartCatalog.TYRE_SLOTS.has(slot)
	var natural := Vector3.UP
	if tyre:
		natural = Vector3(-1.0 if b.get_center().x < 0.0 else 1.0, 0, 0)
	elif conn != "":
		natural = Vector3(-1.0 if origin.x <= b.get_center().x else 1.0, 0, 0)

	# Use the documented +Z axis when the exporter follows the convention.
	# The current Blender cars export unrotated empties, so infer their outward side.
	var axis := _local(anchor).basis.z.normalized()
	var dir := natural
	if axis.dot(natural) > 0.5:
		dir = axis

	var pos := origin + dir * (_outside(slot, origin, dir) + 0.025)
	var spread := false
	if tyre:
		var radial := origin - b.get_center()
		radial.x = 0.0
		if radial.length() > 0.001:
			pos += radial.normalized() * maxf(0.0, 0.17 - radial.length())
		var outer: float = b.position.x if natural.x < 0.0 else b.end.x
		if (outer - pos.x) * natural.x > -0.025:
			pos.x = outer + natural.x * 0.025
	elif conn != "":
		# Connections sit on either side, above the engine and away from the bolts.
		var side := -1.0 if origin.x <= b.get_center().x else 1.0
		var c := b.get_center()
		pos = Vector3(c.x + side * (b.size.x * 0.5 + 0.115), c.y, c.z)
	else:
		# Air cleaners and blowers overhang the carburettor mounting bolts.
		var c := b.get_center()
		if slot == "carburettor" and pos.y - origin.y > 0.07:
			var radial := Vector3(origin.x - c.x, 0, origin.z - c.z)
			var sx := -1.0 if radial.x < 0.0 else 1.0
			var sz := -1.0 if radial.z < 0.0 else 1.0
			pos = Vector3(c.x + sx * (b.size.x * 0.5 + 0.005), c.y + b.size.y * 0.25, c.z + sz * (b.size.z * 0.5 + 0.005))
			spread = true
		else:
			pos.y = maxf(pos.y, origin.y + 0.025)

	var p := car.part_node(slot)
	var holder := Node3D.new()
	holder.name = "marker_" + String(anchor.name)
	p.add_child(holder)
	var parent_t := _local(p)
	holder.position = parent_t.affine_inverse() * pos

	var visual := Node3D.new()
	holder.add_child(visual)
	visual.top_level = true

	var dark := _material(Color(0.07, 0.06, 0.05, 0.94), 1, true)
	var glow := _material(Color(GREEN, 0.28), 2, true)
	var colmat := _material(GREEN, 3, true)

	var halo := QuadMesh.new()
	halo.size = Vector2(1.38, 1.38)
	var glow_tex := _disc_texture(true)
	glow.albedo_texture = glow_tex
	_add_mesh(visual, halo, glow)

	var back := QuadMesh.new()
	back.size = Vector2(0.98, 0.98)
	dark.albedo_texture = _disc_texture(false)
	_add_mesh(visual, back, dark)

	var ring := TorusMesh.new()
	ring.inner_radius = 0.39
	ring.outer_radius = 0.51
	ring.rings = 32
	ring.ring_segments = 8
	var ring_mat := _material(GREEN, 4)
	var ring_mi := _add_mesh(visual, ring, ring_mat)
	ring_mi.rotation.x = PI * 0.5

	var spin := Node3D.new()
	visual.add_child(spin)
	var head := CylinderMesh.new()
	head.top_radius = 0.34
	head.bottom_radius = 0.34
	head.height = 0.08
	head.radial_segments = 12 if conn != "" else 6
	var head_mi := _add_mesh(spin, head, colmat)
	head_mi.rotation.x = PI * 0.5

	var label := Label3D.new()
	label.text = str(index + 1)
	if conn == "fuel_hose":
		label.text = "F"
	elif conn == "throttle_linkage":
		label.text = "T"
	elif conn != "":
		label.text = conn.substr(0, 1).to_upper()
	label.font_size = 64
	label.pixel_size = 0.009
	label.outline_size = 0
	label.modulate = Color("#17201c")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 6
	label.outline_render_priority = 5
	label.shaded = false
	visual.add_child(label)

	var wrench := Node3D.new()
	visual.add_child(wrench)
	var wm := _material(Color("#f4f4ee"), 5)
	var handle := BoxMesh.new()
	handle.size = Vector3(0.20, 1.15, 0.08)
	var h := _add_mesh(wrench, handle, wm)
	h.position = Vector3(0.65, -0.55, 0)
	h.rotation.z = 0.85
	var jaw := TorusMesh.new()
	jaw.inner_radius = 0.43
	jaw.outer_radius = 0.62
	jaw.rings = 16
	jaw.ring_segments = 6
	var j := _add_mesh(wrench, jaw, wm)
	j.rotation.x = PI * 0.5
	wrench.visible = false

	# A short stem connects a displaced marker to its actual fastening point.
	if pos.distance_to(origin) > 0.09 or spread:
		var stem := MeshInstance3D.new()
		var arr := ImmediateMesh.new()
		arr.surface_begin(Mesh.PRIMITIVE_LINES)
		arr.surface_add_vertex(Vector3.ZERO)
		arr.surface_add_vertex(holder.global_basis.inverse() * (car._root.global_basis * (origin - pos)))
		arr.surface_end()
		stem.mesh = arr
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.albedo_color = Color(1, 1, 1, 0.8)
		stem.material_override = sm
		stem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(stem)

	markers.append({
		"slot": slot, "index": index, "conn": conn, "anchor": anchor,
		"holder": holder, "visual": visual, "spin": spin, "wrench": wrench,
		"material": colmat, "ring": ring_mat, "glow": glow, "label": label,
		"dir": dir, "home": holder.position, "tight": true, "hint": false,
		"tween": null, "anim": 0.0
	})

static var _disc: Texture2D
static var _halo: Texture2D

func _disc_texture(soft: bool) -> Texture2D:
	if soft and _halo != null:
		return _halo
	if not soft and _disc != null:
		return _disc
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var r := Vector2((x + 0.5) / 32.0 - 1.0, (y + 0.5) / 32.0 - 1.0).length()
			var alpha := clampf((1.0 - r) * 32.0, 0.0, 1.0)
			if soft:
				alpha = pow(clampf(1.0 - r, 0.0, 1.0), 1.6)
			img.set_pixel(x, y, Color(1, 1, 1, alpha))
	var tex := ImageTexture.create_from_image(img)
	if soft:
		_halo = tex
	else:
		_disc = tex
	return tex

func _build_lift_marker() -> void:
	_lift_marker = Node3D.new()
	add_child(_lift_marker)
	var l := Label3D.new()
	l.text = "Tap part to lift"
	l.font_size = 48
	l.pixel_size = 0.008
	l.outline_size = 12
	l.modulate = Color("#fff6e5")
	l.outline_modulate = Color("#241c1a")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 8
	l.outline_render_priority = 7
	l.fixed_size = true
	l.pixel_size = 0.00075
	_lift_marker.add_child(l)
	_lift_marker.visible = false

func sync(a: CarAssembly, slot: String, hint: Dictionary, hints_on: bool, overview: bool = false) -> void:
	selected = slot
	for s in PartCatalog.REMOVABLE_SLOTS:
		for old in car._bolt_meshes.get(s, []):
			(old as MeshInstance3D).visible = false
		for old in car._conn_meshes.get(s, {}).values():
			(old as MeshInstance3D).visible = false
	for m in markers:
		var s: String = m.slot
		var ip: InstalledPart = a.slots.get(s, null)
		var show := ip != null and s == slot and not overview
		(m.holder as Node3D).visible = show
		(m.visual as Node3D).visible = show
		if ip != null:
			var tight := bool(ip.fasteners_tight[m.index]) if m.conn == "" else bool(ip.connections_made.get(m.conn, false))
			m.tight = tight
		var col := GREEN if m.tight else ORANGE
		if m.conn != "":
			col = BLUE if m.tight else PINK
		(m.material as StandardMaterial3D).albedo_color = col
		(m.ring as StandardMaterial3D).albedo_color = col
		(m.glow as StandardMaterial3D).albedo_color = Color(col, 0.65)
		m.hint = false
		if hints_on and str(hint.get("slot", "")) == s:
			if m.conn == "":
				m.hint = str(hint.get("action", "")) in ["loosen", "tighten"] and int(hint.get("index", -1)) == int(m.index)
			else:
				m.hint = str(hint.get("action", "")) in ["connect", "disconnect"] and str(hint.get("connection", "")) == str(m.conn)
	_can_lift = not overview and a.can_lift(slot)
	_lift_marker.visible = _can_lift
	for bonnet in _bonnets:
		if is_instance_valid(bonnet):
			bonnet.visible = bool(_bonnets[bonnet]) and (overview or PartCatalog.TYRE_SLOTS.has(slot))
	_update_visuals()

func find_marker(slot: String, index: int, conn: String = "") -> Dictionary:
	for m in markers:
		if m.slot == slot and int(m.index) == index and str(m.conn) == conn:
			return m
	return {}

func animate(slot: String, index: int, conn: String = "") -> void:
	var m := find_marker(slot, index, conn)
	if m.is_empty():
		return
	m["animating"] = true
	m.anim = 0.0
	(m.wrench as Node3D).visible = conn == ""

func _process(delta: float) -> void:
	_time += delta
	for m in markers:
		if bool(m.get("animating", false)):
			m.anim = float(m.anim) + delta / 0.32
			if float(m.anim) >= 1.0:
				m.anim = 0.0
				m.animating = false
				(m.wrench as Node3D).visible = false
	_update_visuals()

func _exit_tree() -> void:
	for tw in _part_tweens.values():
		if tw != null and (tw as Tween).is_valid():
			(tw as Tween).kill()
	_part_tweens.clear()
	_ghosts.clear()

func _update_visuals() -> void:
	if camera == null or not is_instance_valid(car) or not car.is_inside_tree():
		return
	var vp := camera.get_viewport().get_visible_rect().size
	var tan_half := tan(deg_to_rad(camera.fov) * 0.5)
	for m in markers:
		var visual: Node3D = m.visual
		if not visual.visible:
			continue
		var holder: Node3D = m.holder
		var depth := maxf(0.1, -(camera.global_transform.affine_inverse() * holder.global_position).z)
		var world_per_px := 2.0 * depth * tan_half / maxf(1.0, vp.y)
		if camera.keep_aspect == Camera3D.KEEP_WIDTH:
			world_per_px = 2.0 * depth * tan_half / maxf(1.0, vp.x)
		var pulse := 0.5 + 0.5 * sin(_time * 6.0)
		var px := 43.0 if not m.hint else 47.0 + pulse * 9.0
		var anim: float = m.anim
		var wave := sin(anim * PI)
		var out: Vector3 = (car._root.global_basis * (m.dir as Vector3)).normalized()
		var offset := out * world_per_px * wave * (30.0 if m.conn != "" else 12.0)
		# Tighten the marker toward the camera slightly to keep its layers together.
		visual.global_transform = Transform3D(camera.global_basis.orthonormalized().scaled(Vector3.ONE * px * world_per_px), holder.global_position + offset)
		var direction := -1.0 if m.tight else 1.0
		(m.spin as Node3D).rotation.z = direction * anim * TAU
		(m.wrench as Node3D).rotation.z = direction * wave * 1.4
		var base: Color = (m.material as StandardMaterial3D).albedo_color
		var ring_col := base
		if m.hint:
			ring_col = base.lerp(Color("#fff27a"), pulse)
		(m.ring as StandardMaterial3D).albedo_color = ring_col
		(m.glow as StandardMaterial3D).albedo_color = Color(ring_col, 0.45 + (0.5 * pulse if m.hint else 0.0))
	if _lift_marker != null and _can_lift:
		var b: AABB = part_bounds[selected]
		var p := b.get_center()
		p.y = b.position.y - 0.16 if PartCatalog.TYRE_SLOTS.has(selected) else b.end.y + 0.16
		_lift_marker.global_position = car._root.global_transform * p

func pick(pos: Vector2, radius: float = 48.0) -> Dictionary:
	var best: Dictionary = {}
	var best_d := INF
	var radius2 := radius
	for m in markers:
		var v: Node3D = m.visual
		if not v.visible or not (m.holder as Node3D).is_visible_in_tree():
			continue
		var w := (m.holder as Node3D).global_position
		if camera.is_position_behind(w):
			continue
		var d := camera.unproject_position(w).distance_to(pos)
		if d <= radius2 and d < best_d:
			best_d = d
			best = m
	return best

func part_hit(slot: String, pos: Vector2, tolerance: float = 48.0) -> bool:
	var p := car.part_node(slot)
	if p == null or not p.visible:
		return false
	var from := camera.project_ray_origin(pos)
	var to := from + camera.project_ray_normal(pos) * 100.0
	for mi in _meshes(p):
		if not mi.is_visible_in_tree():
			continue
		var inv := mi.global_transform.affine_inverse()
		if mi.mesh.get_aabb().grow(0.02).intersects_segment(inv * from, inv * to) != null:
			return true
	var c := centre(slot)
	return not camera.is_position_behind(c) and camera.unproject_position(c).distance_to(pos) <= tolerance

func _reset_part(slot: String) -> void:
	if _part_tweens.has(slot):
		var tw: Tween = _part_tweens[slot]
		if tw != null and tw.is_valid():
			tw.kill()
		_part_tweens.erase(slot)
	car.part_node(slot).transform = _homes[slot]
	if _ghosts.has(slot):
		if is_instance_valid(_ghosts[slot]):
			(_ghosts[slot] as Node).queue_free()
		_ghosts.erase(slot)

func animate_remove(slot: String, bench_position: Vector3) -> void:
	_reset_part(slot)
	var p := car.part_node(slot)
	var ghost := Node3D.new()
	ghost.name = "Removing_" + slot
	get_parent().add_child(ghost)
	ghost.global_transform = p.global_transform
	for mi in _meshes(p):
		var copy := MeshInstance3D.new()
		copy.mesh = mi.mesh
		copy.material_override = mi.material_override
		for s in range(mi.mesh.get_surface_count()):
			copy.set_surface_override_material(s, mi.get_surface_override_material(s))
		ghost.add_child(copy)
		copy.global_transform = mi.global_transform
	_ghosts[slot] = ghost
	var start := ghost.global_position
	var lifted := start + Vector3(0, 0.45, 0)
	if PartCatalog.TYRE_SLOTS.has(slot):
		var b: AABB = part_bounds[slot]
		lifted += Vector3(-0.45 if b.get_center().x < 0 else 0.45, 0, 0)
	var tw := create_tween()
	_part_tweens[slot] = tw
	tw.tween_property(ghost, "global_position", lifted, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ghost, "global_position", bench_position, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		ghost.queue_free()
		_ghosts.erase(slot)
		_part_tweens.erase(slot)
	)

func animate_fit(slot: String) -> void:
	_reset_part(slot)
	var p := car.part_node(slot)
	var home: Transform3D = _homes[slot]
	var offset := Vector3(0, 0.65, 0)
	if PartCatalog.TYRE_SLOTS.has(slot):
		var b: AABB = part_bounds[slot]
		offset = Vector3(-0.55 if b.get_center().x < 0 else 0.55, 0.25, 0)
	p.global_position = p.global_position + offset
	var start := p.position
	var tw := create_tween()
	_part_tweens[slot] = tw
	tw.tween_property(p, "position", home.origin, 0.42).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	p.position = start
