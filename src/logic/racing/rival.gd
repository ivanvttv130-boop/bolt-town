class_name Rival
extends RefCounted

var id: String = ""
var name: String = ""
var personality: String = ""
var car_id: String = "comet_coupe"
var colour: Color = Color.RED
var skill: float = 0.5
var condition: float = 100.0
var part_overrides: Dictionary = {}
var upgrade_level: int = 0
var beaten: bool = false

func to_dict() -> Dictionary:
	return {
		"id": id,
		"name": name,
		"personality": personality,
		"car_id": car_id,
		"colour": colour.to_html(false),
		"skill": skill,
		"condition": condition,
		"part_overrides": part_overrides.duplicate(),
		"upgrade_level": upgrade_level,
		"beaten": beaten,
	}

static func from_dict(d: Dictionary) -> Rival:
	var r := Rival.new()
	r.id = str(d.get("id", ""))
	r.name = str(d.get("name", ""))
	r.personality = str(d.get("personality", ""))
	r.car_id = str(d.get("car_id", "comet_coupe"))
	var col_str := str(d.get("colour", "#d94343"))
	r.colour = Color.from_string(col_str, Color.RED)
	r.skill = clampf(float(d.get("skill", 0.5)), 0.0, 1.0)
	r.condition = clampf(float(d.get("condition", 100.0)), 0.0, 100.0)
	var po = d.get("part_overrides", d.get("parts", {}))
	if po is Dictionary:
		r.part_overrides = po.duplicate()
	r.upgrade_level = clampi(int(d.get("upgrade_level", 0)), 0, 3)
	r.beaten = bool(d.get("beaten", false))
	return r
