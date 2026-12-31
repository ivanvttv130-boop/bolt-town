class_name RunInputs
extends RefCounted

var launch_rpm: float = 3500.0
var reaction_time: float = 0.0
var shift_rpms: Array[float] = []

static func ideal(car: CarDefinition) -> RunInputs:
	var inp := RunInputs.new()
	inp.launch_rpm = 3500.0
	inp.reaction_time = 0.0
	inp.shift_rpms.clear()
	var count := maxi(1, car.gear_ratios.size() - 1)
	for _i in range(count):
		inp.shift_rpms.append(car.shift_light_rpm)
	return inp
