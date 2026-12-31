class_name RunResult
extends RefCounted

var reaction_time: float = 0.0
var elapsed_time: float = 0.0
var quarter_mile_time: float = 0.0
var top_speed_kmh: float = 0.0
var jumped: bool = false
var launch_quality: String = "good"
var perfect_shifts: int = 0
var overrev_seconds: float = 0.0
var finished: bool = false

func to_dict() -> Dictionary:
	return {
		"reaction_time": reaction_time,
		"elapsed_time": elapsed_time,
		"quarter_mile_time": quarter_mile_time,
		"top_speed_kmh": top_speed_kmh,
		"jumped": jumped,
		"launch_quality": launch_quality,
		"perfect_shifts": perfect_shifts,
		"overrev_seconds": overrev_seconds,
		"finished": finished,
	}
