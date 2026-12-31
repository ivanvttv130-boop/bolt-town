class_name GarageCamera
extends Camera3D

var target: Vector3 = Vector3(0.0, 0.9, -0.3)
var yaw: float = -0.65
var pitch: float = 0.38
var distance: float = 4.6
var framing_distance: float = 1.0
var framing_shift: float = 0.0
var focused: bool = false
var _transitioning: bool = false

var _cur_target: Vector3 = target
var _cur_yaw: float = yaw
var _cur_pitch: float = pitch
var _cur_distance: float = distance

func _ready() -> void:
	near = 0.03
	_update_transform()

func set_framing(dist_factor: float, shift: float) -> void:
	framing_distance = dist_factor
	framing_shift = shift
	if is_inside_tree():
		if _transitioning:
			_apply(_cur_target, _cur_yaw, _cur_pitch, _cur_distance)
		else:
			_update_transform()

func orbit(delta: Vector2) -> void:
	_sync_goal()
	yaw -= delta.x * 0.008
	pitch = clampf(pitch + delta.y * 0.008, 0.08, 1.45)
	_update_transform()

func zoom(factor: float) -> void:
	if factor <= 0.0:
		return
	_sync_goal()
	distance = clampf(distance / factor, 0.55 if focused else 1.6, 8.5)
	_update_transform()

func focus_on(pos: Vector3, dist: float = 2.6, view_yaw: float = -0.65, view_pitch: float = 1.0) -> void:
	focused = true
	target = pos
	distance = dist
	yaw = view_yaw
	pitch = view_pitch
	_transitioning = true

func show_whole_car() -> void:
	focused = false
	target = Vector3(0.0, 0.9, -0.3)
	distance = 4.6
	yaw = -0.65
	pitch = 0.38
	_transitioning = true

func finish_transition() -> void:
	_transitioning = false
	if is_inside_tree():
		_update_transform()

func _sync_goal() -> void:
	if _transitioning:
		target = _cur_target
		yaw = _cur_yaw
		pitch = _cur_pitch
		var f := 1.0 if focused else framing_distance
		distance = _cur_distance / f
		_transitioning = false

func _process(delta: float) -> void:
	if not _transitioning:
		return
	var k := 1.0 - exp(-delta * 7.0)
	var d := distance * (1.0 if focused else framing_distance)
	_cur_target = _cur_target.lerp(target, k)
	_cur_yaw = lerp_angle(_cur_yaw, yaw, k)
	_cur_pitch = lerpf(_cur_pitch, pitch, k)
	_cur_distance = lerpf(_cur_distance, d, k)
	if _cur_target.distance_to(target) < 0.002 and absf(angle_difference(_cur_yaw, yaw)) < 0.002 and absf(_cur_pitch - pitch) < 0.002 and absf(_cur_distance - d) < 0.002:
		finish_transition()
	else:
		_apply(_cur_target, _cur_yaw, _cur_pitch, _cur_distance)

func _update_transform() -> void:
	_cur_target = target
	_cur_yaw = yaw
	_cur_pitch = pitch
	_cur_distance = distance * (1.0 if focused else framing_distance)
	_apply(_cur_target, _cur_yaw, _cur_pitch, _cur_distance)

func _apply(t: Vector3, y: float, p: float, d: float) -> void:
	var offset := Vector3(cos(p) * sin(y) * d, sin(p) * d, cos(p) * cos(y) * d)
	position = t + offset
	look_at(t, Vector3.UP)
	var angle := atan(2.0 * framing_shift * tan(deg_to_rad(fov) * 0.5))
	rotate_object_local(Vector3.RIGHT, -angle)
