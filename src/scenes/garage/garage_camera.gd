class_name GarageCamera
extends Camera3D

var target: Vector3 = Vector3(0.0, 0.9, -0.3)
var yaw: float = -0.65
var pitch: float = 0.38
var distance: float = 4.6
var framing_distance: float = 1.0
var framing_shift: float = 0.0

func _ready() -> void:
	_update_transform()

func set_framing(dist_factor: float, shift: float) -> void:
	framing_distance = dist_factor
	framing_shift = shift
	if is_inside_tree():
		_update_transform()

func orbit(delta: Vector2) -> void:
	yaw -= delta.x * 0.008
	pitch = clampf(pitch + delta.y * 0.008, 0.08, 1.35)
	_update_transform()

func zoom(factor: float) -> void:
	if factor <= 0.0:
		return
	distance = clampf(distance / factor, 1.6, 8.5)
	_update_transform()

func focus_on(pos: Vector3, dist: float = 2.6) -> void:
	target = pos
	distance = clampf(dist, 1.6, 8.5)
	_update_transform()

func _update_transform() -> void:
	var d := distance * framing_distance
	var offset := Vector3(
		cos(pitch) * sin(yaw) * d,
		sin(pitch) * d,
		cos(pitch) * cos(yaw) * d
	)
	position = target + offset
	look_at(target, Vector3.UP)
	var angle := atan(2.0 * framing_shift * tan(deg_to_rad(fov) * 0.5))
	rotate_object_local(Vector3.RIGHT, -angle)
