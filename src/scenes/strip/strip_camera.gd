class_name StripCamera
extends Camera3D

var mode: String = "chase" # "chase" or "driver"

func toggle() -> void:
	mode = "driver" if mode == "chase" else "chase"

func update_for_car(car_visual: CarVisual) -> void:
	if car_visual == null:
		return
	if mode == "driver":
		global_transform = car_visual.driver_camera_transform()
	else:
		var base_pos := car_visual.global_position
		global_position = base_pos + Vector3(0.0, 2.35, 6.2)
		look_at(base_pos + Vector3(0.0, 0.9, -8.0), Vector3.UP)
