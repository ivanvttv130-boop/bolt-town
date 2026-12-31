class_name ManualPanel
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
	add_child(_label)
	show_for_slot("carburettor")

func show_for_slot(slot: String) -> void:
	match slot:
		"carburettor":
			_label.text = "MANUAL – Carburettor:\nRemove: Loosen 4 bolts, unplug fuel hose & throttle linkage, then lift.\nRefit: Intake must be fitted first. Place carb, tighten 4 bolts, plug both lines."
		"intake_manifold":
			_label.text = "MANUAL – Intake Manifold:\nRemove: Take off the carburettor first, loosen 6 bolts, then lift.\nRefit: Place intake, tighten 6 bolts, then refit carburettor."
		_:
			_label.text = "MANUAL – Tyre (%s):\nRemove: Raise the jack, loosen 4 lug bolts, then lift.\nRefit: Place tyre, tighten all 4 lug bolts, lower jack." % slot
