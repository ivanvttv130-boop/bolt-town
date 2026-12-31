class_name TimeslipPanel
extends PanelContainer

signal race_again_requested
signal back_requested

var _label: Label
var _summary: String = ""

func _ready() -> void:
	custom_minimum_size = Vector2(440, 320)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#f7f1e3")
	st.border_color = Color("#2c3e50")
	st.set_border_width_all(3)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(18)
	add_theme_stylebox_override("panel", st)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	add_child(v)

	var title := Label.new()
	title.text = "BOLT TOWN DRAGWAY — TIMESLIP"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#1e272e"))
	v.add_child(title)

	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 17)
	_label.add_theme_color_override("font_color", Color("#1e272e"))
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_label)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)

	var again := Button.new()
	again.text = "Run Again"
	again.custom_minimum_size = Vector2(150, 48)
	again.pressed.connect(func(): race_again_requested.emit())
	row.add_child(again)

	var back := Button.new()
	back.text = "Back to Town"
	back.custom_minimum_size = Vector2(150, 48)
	back.pressed.connect(func(): back_requested.emit())
	row.add_child(back)

func show_timeslip(r: RunResult, outcome: Dictionary) -> void:
	var lines: Array[String] = []
	lines.append("Reaction Time: %.2f s%s" % [r.reaction_time, " (JUMPED!)" if r.jumped else ""])
	lines.append("Elapsed Time (ET): %.2f s" % r.elapsed_time)
	lines.append("Quarter-Mile Total: %.2f s" % r.quarter_mile_time)
	lines.append("Top Speed: %.1f km/h" % r.top_speed_kmh)
	lines.append("Launch: %s  |  Perfect Shifts: %d" % [r.launch_quality.capitalize(), r.perfect_shifts])
	if not outcome.is_empty():
		if bool(outcome.get("won", false)):
			lines.append("")
			lines.append("RESULT: YOU WON!")
			var trophy: String = str(outcome.get("trophy", ""))
			if trophy != "":
				lines.append("Trophy Earned: %s" % trophy)
			if outcome.get("rare_part", null) != null:
				lines.append("Rare Part Awarded: Twin-Choke Trophy Carb (in Inventory!)")
		else:
			var reason := str(outcome.get("reason", "slower"))
			lines.append("")
			if reason == "jumped":
				lines.append("RESULT: Jumped the start! Try waiting for the green light.")
			else:
				lines.append("RESULT: Rival was faster this time. Hit the garage and tune up!")
	_summary = "\n".join(lines)
	if _label != null:
		_label.text = _summary

func summary_text() -> String:
	return _summary
