class_name ChristmasTree
extends PanelContainer

signal green_lit

var elapsed: float = 0.0
var running: bool = false
var amber_count: int = 0
var is_green: bool = false
var is_red: bool = false

var _bulbs: Array[ColorRect] = []
var _green_bulb: ColorRect
var _red_bulb: ColorRect

func _ready() -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#11161f")
	st.set_corner_radius_all(8)
	st.set_content_margin_all(10)
	add_theme_stylebox_override("panel", st)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)

	for _i in range(3):
		var b := ColorRect.new()
		b.custom_minimum_size = Vector2(36, 36)
		b.color = Color("#3a321a")
		v.add_child(b)
		_bulbs.append(b)

	_green_bulb = ColorRect.new()
	_green_bulb.custom_minimum_size = Vector2(36, 36)
	_green_bulb.color = Color("#173a22")
	v.add_child(_green_bulb)

	_red_bulb = ColorRect.new()
	_red_bulb.custom_minimum_size = Vector2(36, 36)
	_red_bulb.color = Color("#3d1818")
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
		_bulbs[i].color = Color("#ffbe2e") if i < amber_count else Color("#3a321a")
	if _green_bulb != null:
		_green_bulb.color = Color("#38e54d") if is_green else Color("#173a22")
	if _red_bulb != null:
		_red_bulb.color = Color("#ff3b3b") if is_red else Color("#3d1818")
