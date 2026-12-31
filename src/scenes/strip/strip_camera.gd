class_name StripCamera
extends Camera3D

var mode: String = "chase" # "chase" or "driver"
var portrait: bool = false

func toggle() -> void:
	mode = "driver" if mode == "chase" else "chase"

var _view_car: CarVisual = null

func update_for_car(car_visual: CarVisual) -> void:
	if is_instance_valid(_view_car) and _view_car != car_visual:
		_view_car.set_driver_view(false)
	_view_car = car_visual
	if car_visual == null:
		return
	car_visual.set_driver_view(mode == "driver")
	far = 650.0
	if mode == "driver":
		global_transform = car_visual.driver_camera_transform()
		fov = 100.0 if portrait else 75.0
	else:
		var base_pos := car_visual.global_position
		if portrait:
			# Wider, slightly higher view keeps both lanes visible on a portrait phone.
			keep_aspect = Camera3D.KEEP_WIDTH
			fov = 70.0
			global_position = base_pos + Vector3(2.0, 3.2, 7.6)
			look_at(base_pos + Vector3(2.0, 1.2, -10.0), Vector3.UP)
		else:
			keep_aspect = Camera3D.KEEP_HEIGHT
			fov = 75.0
			global_position = base_pos + Vector3(0.0, 2.35, 6.2)
			look_at(base_pos + Vector3(0.0, 0.9, -8.0), Vector3.UP)
	if mode == "driver":
		keep_aspect = Camera3D.KEEP_HEIGHT
