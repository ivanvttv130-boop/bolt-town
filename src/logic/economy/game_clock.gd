class_name GameClock
extends RefCounted

const DAY_NAMES: Array[String] = [
	"Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"
]

var day: int = 1
var hour: float = 8.0

func advance_hours(h: float) -> void:
	if h <= 0.0:
		return
	hour += h
	if hour >= 22.0:
		day += 1
		hour = 8.0

func sleep_until_morning() -> void:
	day += 1
	hour = 8.0

func day_name() -> String:
	var idx := posmod(day - 1, DAY_NAMES.size())
	return DAY_NAMES[idx]

func is_night() -> bool:
	return hour >= 19.0

func formatted_time() -> String:
	var whole_h := int(floor(hour))
	var mins := int(round((hour - float(whole_h)) * 60.0))
	if mins >= 60:
		whole_h += 1
		mins = 0
	return "%02d:%02d" % [whole_h, mins]

func to_dict() -> Dictionary:
	return {"day": day, "hour": hour}

static func from_dict(d: Dictionary) -> GameClock:
	var c := GameClock.new()
	c.day = maxi(1, int(d.get("day", 1)))
	c.hour = clampf(float(d.get("hour", 8.0)), 0.0, 23.99)
	return c
