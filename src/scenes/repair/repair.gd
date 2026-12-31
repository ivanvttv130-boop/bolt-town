extends Control

var _jobs := RepairJobs.new()
var current_job: Dictionary = {}
var _job_start_hour: float = 0.0
var _garage_host: Node3D = null
var _offer_panel: VBoxContainer
var _work_bar: HBoxContainer
var _info_lbl: Label
var _status_lbl: Label

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_build_ui()
	get_viewport().size_changed.connect(_layout_work_bar)
	_layout_work_bar()
	_refresh()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#1b2430")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)

	_offer_panel = ResponsiveUI.page_scroll(self)
	_offer_panel.add_theme_constant_override("separation", 16)

	var top := ResponsiveUI.responsive_row(_offer_panel, 12, 900.0)

	var back := Button.new()
	back.text = "Back to Town"
	back.custom_minimum_size = Vector2(140, 64)
	back.pressed.connect(func(): Game.go_to("hub"))
	top.add_child(back)

	var title := Label.new()
	title.text = "REPAIR BAY — Customer Jobs"
	ResponsiveUI.title(title, 36)
	title.add_theme_color_override("font_color", Color("#7bed9f"))
	top.add_child(title)

	_info_lbl = Label.new()
	_info_lbl.add_theme_font_size_override("font_size", 20)
	_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_offer_panel.add_child(_info_lbl)

	var accept_btn := Button.new()
	accept_btn.name = "AcceptJob"
	accept_btn.text = "Accept Job & Roll Car Into Bay"
	accept_btn.custom_minimum_size = Vector2(140, 64)
	accept_btn.pressed.connect(accept_job)
	_offer_panel.add_child(accept_btn)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 18)
	_status_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	_offer_panel.add_child(_status_lbl)

	# Overlay bar shown while working on customer's car in embedded garage
	var overlay_layer := CanvasLayer.new()
	overlay_layer.layer = 10
	add_child(overlay_layer)

	_work_bar = HBoxContainer.new()
	_work_bar.position = Vector2(8, 8)
	_work_bar.size = Vector2(700, 64)
	_work_bar.add_theme_constant_override("separation", 10)
	_work_bar.visible = false
	overlay_layer.add_child(_work_bar)

	var cancel_btn := Button.new()
	cancel_btn.text = "Leave Bay"
	cancel_btn.set_meta("no_wrap", true)
	cancel_btn.autowrap_mode = TextServer.AUTOWRAP_OFF
	cancel_btn.custom_minimum_size = Vector2(100, 64)
	cancel_btn.pressed.connect(func(): Game.go_to("hub"))
	_work_bar.add_child(cancel_btn)

	var money := Label.new()
	money.name = "RepairMoney"
	money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	money.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	money.add_theme_color_override("font_color", Color("#ffd166"))
	money.add_theme_color_override("font_outline_color", Color("#211a17"))
	money.add_theme_constant_override("outline_size", 6)
	_work_bar.add_child(money)

	var finish_btn := Button.new()
	finish_btn.name = "FinishJob"
	finish_btn.text = "Finish Job & Collect Pay"
	finish_btn.custom_minimum_size = Vector2(120, 64)
	finish_btn.pressed.connect(func(): finish_job())
	_work_bar.add_child(finish_btn)

func _layout_work_bar() -> void:
	var s := get_viewport().get_visible_rect().size
	var w := minf(s.x - 16.0, 760.0)
	_work_bar.position = Vector2((s.x - w) * 0.5, 8)
	_work_bar.size = Vector2(w, 64)
	_work_bar.add_theme_constant_override("separation", 6)
	for child in _work_bar.get_children():
		(child as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var finish := _work_bar.get_node("FinishJob") as Button
	var cancel := _work_bar.get_child(0) as Button
	cancel.text = "Leave" if s.x < 560.0 else "Leave Bay"
	finish.text = "Finish & Pay" if s.x < 400.0 else ("Finish & Get Paid" if s.x < 560.0 else "Finish Job & Collect Pay")
	(_work_bar.get_node("RepairMoney") as Label).text = "$%d" % (Game.state.money if Game.state != null else 0)
	if s.x < 400.0:
		finish.text = "Finish & Pay"
	for b in [cancel, finish]:
		b.set_meta("no_wrap", true)
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		for state in ["normal", "hover", "pressed", "disabled"]:
			var theme_res: Theme = load(ResponsiveUI.THEME_PATH)
			var st := theme_res.get_stylebox(state, "Button").duplicate() as StyleBox
			st.content_margin_left = 6
			st.content_margin_right = 6
			b.add_theme_stylebox_override(state, st)

func _refresh() -> void:
	if Game.state == null:
		return
	var offer := _jobs.offer_for_day(Game.state.clock.day, Game.state.reputation, Game.catalog)
	_info_lbl.text = "Customer: %s\nComplaint: \"%s\"\nBase Pay: $%d (+ $20 quick-job tip if done within 2 hours)" % [
		str(offer.customer), str(offer.complaint), int(offer.base_pay)
	]

func accept_job() -> void:
	if Game.state == null:
		return
	current_job = _jobs.offer_for_day(Game.state.clock.day, Game.state.reputation, Game.catalog)
	_job_start_hour = Game.state.clock.hour
	Game.state.current_job = current_job

	_set_offer_visible(false)
	_work_bar.visible = true
	_layout_work_bar()

	if _garage_host != null:
		_garage_host.queue_free()
	var g_scene: PackedScene = load("res://src/scenes/garage/garage.tscn")
	_garage_host = g_scene.instantiate()
	add_child(_garage_host)
	_garage_host.set_customer_assembly(current_job.car)
	_garage_host.last_message = "Customer says: \"%s\"" % str(current_job.complaint)
	_garage_host._refresh_ui()

func finish_job() -> Dictionary:
	if current_job.is_empty():
		return {"ok": false, "pay": 0, "tip": 0, "reputation": Game.state.reputation}
	var hours := maxf(0.5, absf(Game.state.clock.hour - _job_start_hour) + 0.5)
	var res := _jobs.complete(current_job, hours, Game.state.reputation, Game.catalog)
	if not res.ok:
		if _garage_host != null:
			_garage_host.last_message = "Not fixed yet! Check the dyno/symptoms for loose bolts or unplugged lines."
			_garage_host._refresh_ui()
		return res
	Game.state.money += int(res.pay) + int(res.tip)
	Game.state.reputation = int(res.reputation)
	Game.state.clock.advance_hours(1.0)
	Game.state.current_job = {}
	current_job = {}
	Game.autosave()

	if _garage_host != null:
		_garage_host.queue_free()
		_garage_host = null
	_work_bar.visible = false
	_set_offer_visible(true)
	_status_lbl.text = "Job complete! Earned $%d%s. Reputation: %d/10." % [
		int(res.pay),
		" + $%d tip" % int(res.tip) if int(res.tip) > 0 else "",
		Game.state.reputation
	]
	_refresh()
	return res

func _set_offer_visible(show_offer: bool) -> void:
	_offer_panel.visible = show_offer
	var parent := _offer_panel.get_parent()
	while parent != null and parent != self:
		if parent is ScrollContainer:
			(parent as ScrollContainer).visible = show_offer
			break
		parent = parent.get_parent()
	var bg := get_child(0)
	if bg is ColorRect:
		(bg as ColorRect).visible = show_offer
