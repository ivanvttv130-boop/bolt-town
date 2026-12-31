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
	_refresh()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#1b2430")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)

	_offer_panel = VBoxContainer.new()
	_offer_panel.position = Vector2(60, 40)
	_offer_panel.size = Vector2(1160, 620)
	_offer_panel.add_theme_constant_override("separation", 16)
	add_child(_offer_panel)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	_offer_panel.add_child(top)

	var back := Button.new()
	back.text = "Back to Town"
	back.custom_minimum_size = Vector2(140, 48)
	back.pressed.connect(func(): Game.go_to("hub"))
	top.add_child(back)

	var title := Label.new()
	title.text = "REPAIR BAY — Customer Jobs"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("#7bed9f"))
	top.add_child(title)

	_info_lbl = Label.new()
	_info_lbl.add_theme_font_size_override("font_size", 20)
	_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_offer_panel.add_child(_info_lbl)

	var accept_btn := Button.new()
	accept_btn.name = "AcceptJob"
	accept_btn.text = "Accept Job & Roll Car Into Bay"
	accept_btn.custom_minimum_size = Vector2(300, 56)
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
	_work_bar.position = Vector2(12, 10)
	_work_bar.size = Vector2(700, 52)
	_work_bar.add_theme_constant_override("separation", 10)
	_work_bar.visible = false
	overlay_layer.add_child(_work_bar)

	var cancel_btn := Button.new()
	cancel_btn.text = "Leave Bay"
	cancel_btn.custom_minimum_size = Vector2(120, 48)
	cancel_btn.pressed.connect(func(): Game.go_to("hub"))
	_work_bar.add_child(cancel_btn)

	var finish_btn := Button.new()
	finish_btn.name = "FinishJob"
	finish_btn.text = "Finish Job & Collect Pay"
	finish_btn.custom_minimum_size = Vector2(220, 48)
	finish_btn.pressed.connect(func(): finish_job())
	_work_bar.add_child(finish_btn)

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

	_offer_panel.visible = false
	_work_bar.visible = true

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
	_offer_panel.visible = true
	_status_lbl.text = "Job complete! Earned $%d%s. Reputation: %d/10." % [
		int(res.pay),
		" + $%d tip" % int(res.tip) if int(res.tip) > 0 else "",
		Game.state.reputation
	]
	_refresh()
	return res
