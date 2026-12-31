class_name DynoPanel
extends PanelContainer

var _label: Label

func _ready() -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#1e2633ee")
	st.set_corner_radius_all(8)
	st.set_content_margin_all(10)
	add_theme_stylebox_override("panel", st)

	_label = Label.new()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.text = "Tap 'Run Dyno' to measure HP and estimated 1/4-mile time."
	add_child(_label)

func show_result(res: Dictionary) -> void:
	var hp: float = float(res.get("hp", 0.0))
	var et: float = float(res.get("et", 0.0))
	var syms: Array = res.get("symptoms", [])
	var lines: Array[String] = []
	if et > 0.0:
		lines.append("DYNO: %.1f HP  |  Est. 1/4-mi: %.2f s" % [hp, et])
	else:
		lines.append("DYNO: Car cannot run (missing part)")
	if syms.is_empty():
		lines.append("Status: Running clean!")
	else:
		for s in syms:
			lines.append("• " + str(s.get("text", "")))
	_label.text = "\n".join(lines)
