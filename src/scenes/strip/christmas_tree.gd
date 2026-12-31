class_name ChristmasTree
extends PanelContainer

signal green_lit

var elapsed: float = 0.0
var running: bool = false
var amber_count: int = 0
var is_green: bool = false
var is_red: bool = false

var world_bulbs: Array[MeshInstance3D] = []
var _bulbs: Array[Panel] = []
var _green_bulb: Panel
var _red_bulb: Panel

func _ready() -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#11161f")
	st.set_corner_radius_all(8)
	st.set_content_margin_all(10)
	add_theme_stylebox_override("panel", st)

	var v: BoxContainer = BoxContainer.new()
	v.name = "Lights"
	v.vertical = true
	v.add_theme_constant_override("separation", 6)
	add_child(v)

	for _i in range(3):
		var b: Panel = _new_bulb()
		b.custom_minimum_size = Vector2(28, 28)
		_set_color(b, Color("#3a321a"))
		v.add_child(b)
		_bulbs.append(b)

	_green_bulb = _new_bulb()
	_green_bulb.custom_minimum_size = Vector2(28, 28)
	_set_color(_green_bulb, Color("#173a22"))
	v.add_child(_green_bulb)

	_red_bulb = _new_bulb()
	_red_bulb.custom_minimum_size = Vector2(28, 28)
	_set_color(_red_bulb, Color("#3d1818"))
	v.add_child(_red_bulb)

func reset() -> void:
	elapsed = 0.0
	running = false
	amber_count = 0
	is_green = false
	is_red = false
	_update_visuals()

func start_sequence() -> void:
	reset()
	running = true

func mark_foul() -> void:
	is_red = true
	_update_visuals()

func advance(dt: float) -> void:
	if not running or dt <= 0.0:
		return
	var was_green := is_green
	elapsed += dt
	amber_count = clampi(int(floor((elapsed + 0.0001) / 0.5)), 0, 3)
	if elapsed + 0.0001 >= 2.0:
		is_green = true
		if not was_green:
			green_lit.emit()
	_update_visuals()

func time_since_green() -> float:
	return elapsed - 2.0

func _update_visuals() -> void:
	for i in range(_bulbs.size()):
		_set_color(_bulbs[i], Color("#ffbe2e") if i < amber_count else Color("#3a321a"))
	if _green_bulb != null:
		_set_color(_green_bulb, Color("#38e54d") if is_green else Color("#173a22"))
	if _red_bulb != null:
		_set_color(_red_bulb, Color("#ff3b3b") if is_red else Color("#3d1818"))
	for i in range(world_bulbs.size()):
		var col := Color("#302b28")
		var lit := false
		if i < 3:
			lit = i < amber_count
			col = Color("#ffbe2e") if lit else Color("#49391b")
		elif i == 3:
			lit = is_green
			col = Color("#38e54d") if lit else Color("#173a22")
		else:
			lit = is_red
			col = Color("#ff3b3b") if lit else Color("#3d1818")
		var m := world_bulbs[i].material_override as StandardMaterial3D
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		m.albedo_color = col
		m.emission_enabled = lit
		m.emission = col
		m.emission_energy_multiplier = 3.0 if lit else 0.0

func _new_bulb() -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.set_corner_radius_all(20)
	st.border_color = Color("#49443c")
	st.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", st)
	return p

func _set_color(p: Panel, col: Color) -> void:
	(p.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = col

func set_horizontal(horizontal: bool) -> void:
	var v := get_node_or_null("Lights") as BoxContainer
	if v != null and v.vertical == horizontal:
		v.vertical = not horizontal
		reset_size()
