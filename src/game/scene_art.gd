class_name SceneArt
extends RefCounted

static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}

static func material(col: Color, kind: String = "matte") -> StandardMaterial3D:
	var key := col.to_html() + "|" + kind
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.78
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	match kind:
		"gloss":
			m.roughness = 0.27
			m.metallic = 0.22
			m.rim_enabled = true
			m.rim = 0.08
			m.rim_tint = 0.65
		"chrome":
			m.roughness = 0.18
			m.metallic = 0.88
			m.rim_enabled = true
			m.rim = 0.15
		"glass":
			m.roughness = 0.12
			m.metallic = 0.35
		"rubber":
			m.roughness = 0.88
		"glow":
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = 1.1
			m.roughness = 0.3
	_materials[key] = m
	return m

static func c(hex: String) -> Color:
	return Color(hex)

static func _axis(half: float, radius: float) -> Array[float]:
	return [-half, -half + radius * 0.35, -half + radius, half - radius, half - radius * 0.35, half]

static func rounded_mesh(size: Vector3) -> ArrayMesh:
	var key := "round" + str(size)
	if _meshes.has(key):
		return _meshes[key]
	var h := size * 0.5
	var radius := minf(minf(h.x, h.y), h.z) * 0.72
	radius = minf(radius, 0.32)
	var samples: Array = [_axis(h.x, radius), _axis(h.y, radius), _axis(h.z, radius)]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var inner := h - Vector3.ONE * radius
	for axis in range(3):
		var ua := (axis + 1) % 3
		var va := (axis + 2) % 3
		for sign_i in [-1.0, 1.0]:
			var start := verts.size()
			var us: Array = samples[ua]
			var vs: Array = samples[va]
			for i in range(us.size()):
				for j in range(vs.size()):
					var p := Vector3.ZERO
					p[axis] = h[axis] * float(sign_i)
					p[ua] = us[i]
					p[va] = vs[j]
					var core := Vector3(clampf(p.x, -inner.x, inner.x), clampf(p.y, -inner.y, inner.y), clampf(p.z, -inner.z, inner.z))
					var n := p - core
					if n.length_squared() < 0.0000001:
						n = Vector3.ZERO
						n[axis] = float(sign_i)
					n = n.normalized()
					verts.append(core + n * radius)
					norms.append(n)
					uvs.append(Vector2(p[ua], p[va]))
			for i in range(us.size() - 1):
				for j in range(vs.size() - 1):
					var a := start + i * vs.size() + j
					var b := a + vs.size()
					var d := a + 1
					var e := b + 1
					_triangle(verts, norms, indices, a, b, e)
					_triangle(verts, norms, indices, a, e, d)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_meshes[key] = mesh
	return mesh

static func _triangle(v: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array, a: int, b: int, d: int) -> void:
	var cross := (v[b] - v[a]).cross(v[d] - v[a])
	if cross.length_squared() < 0.000000000001:
		return
	# Godot uses clockwise winding for front faces.
	if cross.dot(n[a] + n[b] + n[d]) > 0.0:
		idx.append_array(PackedInt32Array([a, d, b]))
	else:
		idx.append_array(PackedInt32Array([a, b, d]))

static func tyre_mesh(radius: float, width: float) -> ArrayMesh:
	var key := "tyre%.3f_%.3f" % [radius, width]
	if _meshes.has(key):
		return _meshes[key]
	# Closed cross-section revolved around the Y axis: (radius, axial position).
	var w := width * 0.5
	var profile: Array[Vector2] = []
	var sections := 16
	var major := radius * 0.76
	for i in range(sections):
		var a := TAU * float(i) / float(sections)
		var ca := cos(a)
		var sa := sin(a)
		# Squarish superellipse gives a broad tread and rounded shoulders.
		var x := signf(ca) * pow(absf(ca), 0.65)
		var y := signf(sa) * pow(absf(sa), 0.65)
		profile.append(Vector2(major + x * radius * 0.24, y * w))
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var segments := 40
	for i in range(segments + 1):
		var a := TAU * float(i) / float(segments)
		for j in range(sections + 1):
			var p := profile[j % sections]
			var prev := profile[(j - 1 + sections) % sections]
			var next := profile[(j + 1) % sections]
			var tangent := next - prev
			var nr := Vector2(tangent.y, -tangent.x).normalized()
			verts.append(Vector3(cos(a) * p.x, p.y, sin(a) * p.x))
			norms.append(Vector3(cos(a) * nr.x, nr.y, sin(a) * nr.x))
			uvs.append(Vector2(float(i) / segments, float(j) / sections))
	for i in range(segments):
		for j in range(sections):
			var a := i * (sections + 1) + j
			var b := a + sections + 1
			_triangle(verts, norms, idx, a, b, b + 1)
			_triangle(verts, norms, idx, a, b + 1, a + 1)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_meshes[key] = mesh
	return mesh

static func shape(kind: String, size: Vector3) -> Mesh:
	if kind == "round":
		return rounded_mesh(size)
	var key := kind + str(size)
	if _meshes.has(key):
		return _meshes[key]
	var m: Mesh
	match kind:
		"box":
			var b := BoxMesh.new()
			b.size = size
			m = b
		"cyl":
			var cy := CylinderMesh.new()
			cy.top_radius = 0.5
			cy.bottom_radius = 0.5
			cy.height = 1.0
			cy.radial_segments = 32
			cy.rings = 1
			m = cy
		"cone":
			var co := CylinderMesh.new()
			co.top_radius = 0.28
			co.bottom_radius = 0.5
			co.height = 1.0
			co.radial_segments = 32
			co.rings = 1
			m = co
		"sphere", "cloud":
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.0
			s.radial_segments = 24 if kind == "sphere" else 16
			s.rings = 12 if kind == "sphere" else 8
			m = s
		"capsule":
			var ca := CapsuleMesh.new()
			ca.radius = 0.5
			ca.height = 1.0
			ca.radial_segments = 24
			ca.rings = 8
			m = ca
	_meshes[key] = m
	return m

static func add(parent: Node3D, kind: String, size: Vector3, pos: Vector3, col: Color, finish: String = "matte", rot: Vector3 = Vector3.ZERO, node_name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if node_name != "":
		mi.name = node_name
	mi.mesh = shape(kind, size)
	mi.position = pos
	mi.rotation_degrees = rot
	if kind != "box" and kind != "round":
		mi.scale = size
	mi.material_override = material(col, finish)
	if finish == "glow" or kind == "cloud":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func rod(parent: Node3D, a: Vector3, b: Vector3, diameter: float, col: Color, finish: String = "matte") -> MeshInstance3D:
	var d := b - a
	var mi := add(parent, "cyl", Vector3(diameter, maxf(d.length(), 0.001), diameter), (a + b) * 0.5, col, finish)
	if d.length_squared() > 0.000001:
		var up := d.normalized()
		if absf(up.dot(Vector3.UP)) < 0.9999:
			mi.quaternion = Quaternion(Vector3.UP, up)
		elif up.y < 0.0:
			mi.rotation.x = PI
	return mi

static func group(parent: Node3D, node_name: String, pos: Vector3 = Vector3.ZERO, rot_y: float = 0.0) -> Node3D:
	var g := Node3D.new()
	g.name = node_name
	g.position = pos
	g.rotation_degrees.y = rot_y
	parent.add_child(g)
	return g

static func label(parent: Node3D, text: String, pos: Vector3, col: Color, pixel: float = 0.008, rot_y: float = 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.rotation_degrees.y = rot_y
	l.font_size = 64
	l.pixel_size = pixel
	l.modulate = col
	l.outline_size = 8
	l.double_sided = false
	l.outline_modulate = Color("#302320")
	parent.add_child(l)
	return l

static func textured(kind: String, col: Color, repeats: Vector3) -> StandardMaterial3D:
	var key := "tex_" + kind + col.to_html() + str(repeats)
	if _materials.has(key):
		return _materials[key]
	var w := 128
	var img := Image.create(w, w, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1937
	for y in range(w):
		for x in range(w):
			var v := 1.0
			var noise := rng.randf_range(-1.0, 1.0)
			match kind:
				"floor":
					var tx := x / 64
					var ty := y / 64
					v = 0.96 if (tx + ty) % 2 == 0 else 1.03
					v += noise * 0.055
					if x % 64 < 2 or y % 64 < 2:
						v *= 0.76
				"asphalt":
					v = 0.94 + noise * 0.13
					if noise > 0.88:
						v += 0.12
				"wood":
					v = 0.94 + 0.055 * sin(float(y) * 0.23 + sin(float(x) * TAU / 128.0) * 2.0) + noise * 0.025
					if y % 32 < 2:
						v *= 0.72
				"pegboard":
					var dx := (x % 16) - 8
					var dy := (y % 16) - 8
					v = 0.30 if dx * dx + dy * dy < 5 else 1.0 + noise * 0.025
				"grass":
					v = 0.94 + noise * 0.08 + 0.025 * sin(float(x + y) * TAU / 128.0)
			img.set_pixel(x, y, Color(clampf(col.r * v, 0, 1), clampf(col.g * v, 0, 1), clampf(col.b * v, 0, 1)))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.82 if kind != "asphalt" else 0.9
	m.uv1_scale = repeats
	_materials[key] = m
	return m

static func floor_plane(parent: Node3D, size: Vector2, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = size
	mi.mesh = p
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

static func lighting(parent: Node3D, sunset: bool) -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	if sunset:
		sky_mat.sky_top_color = Color("#443c78")
		sky_mat.sky_horizon_color = Color("#f6a06c")
		sky_mat.sky_curve = 0.12
		sky_mat.ground_bottom_color = Color("#594039")
		sky_mat.ground_horizon_color = Color("#d98760")
		sky_mat.sun_angle_max = 20.0
	else:
		sky_mat.sky_top_color = Color("#6596b5")
		sky_mat.sky_horizon_color = Color("#f3d6ad")
		sky_mat.ground_bottom_color = Color("#66503d")
		sky_mat.ground_horizon_color = Color("#c9a47d")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#d8b9c9") if sunset else Color("#f3dfc4")
	e.ambient_light_energy = 0.38 if sunset else 0.36
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.0
	e.tonemap_white = 1.2
	e.glow_enabled = true
	e.glow_intensity = 0.2
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.1
	if sunset:
		e.fog_enabled = true
		e.fog_mode = Environment.FOG_MODE_DEPTH
		e.fog_light_color = Color("#d99980")
		e.fog_depth_begin = 70.0
		e.fog_depth_end = 330.0
		e.fog_depth_curve = 1.0
		e.fog_density = 0.55
		e.fog_sky_affect = 0.0
	var env := WorldEnvironment.new()
	env.name = "SceneEnvironment"
	env.environment = e
	parent.add_child(env)

	var sun := DirectionalLight3D.new()
	sun.name = "WarmKeyLight"
	sun.rotation_degrees = Vector3(-32, -38, 0) if sunset else Vector3(-52, -35, 0)
	sun.light_color = Color("#ffc58f") if sunset else Color("#ffe1b5")
	sun.light_energy = 0.78
	sun.shadow_enabled = true
	sun.light_angular_distance = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 48.0 if sunset else 22.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	parent.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.name = "CoolFillLight"
	fill.rotation_degrees = Vector3(-28, 140, 0)
	fill.light_color = Color("#b7c7ff")
	fill.light_energy = 0.20
	fill.shadow_enabled = false
	parent.add_child(fill)

# Combine static decoration into one surface per material to reduce mobile draw calls.
static func bake(g: Node3D) -> void:
	var batches: Dictionary = {}
	for child in g.get_children():
		if child is MeshInstance3D and child.get_child_count() == 0:
			var mi := child as MeshInstance3D
			var mat := mi.material_override
			if mat == null or mi.mesh == null:
				continue
			var casts := mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var key := str(mat.get_instance_id()) + ("_s" if casts else "_n")
			if not batches.has(key):
				batches[key] = {"mat": mat, "casts": casts, "v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "i": PackedInt32Array()}
			var batch: Dictionary = batches[key]
			var arrays := mi.mesh.surface_get_arrays(0)
			var src_v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var src_n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var src_uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var tr := mi.transform
			var normal_basis := tr.basis.inverse().transposed()
			var offset: int = batch.v.size()
			for k in range(src_v.size()):
				batch.v.append(tr * src_v[k])
				batch.n.append((normal_basis * src_n[k]).normalized())
				batch.uv.append(src_uv[k] if k < src_uv.size() else Vector2.ZERO)
			if arrays[Mesh.ARRAY_INDEX] != null and (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
				var src_i: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				for k in src_i:
					batch.i.append(offset + k)
			else:
				for k in range(src_v.size()):
					batch.i.append(offset + k)
			g.remove_child(mi)
			mi.free()
	for key in batches:
		var batch: Dictionary = batches[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = batch.v
		arrays[Mesh.ARRAY_NORMAL] = batch.n
		arrays[Mesh.ARRAY_TEX_UV] = batch.uv
		arrays[Mesh.ARRAY_INDEX] = batch.i
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var out := MeshInstance3D.new()
		out.name = "MergedDecor"
		out.mesh = mesh
		out.material_override = batch.mat
		if not batch.casts:
			out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(out)
