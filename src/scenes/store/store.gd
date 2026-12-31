extends Control

var _money_lbl: Label
var _status_lbl: Label
var _list_box: VBoxContainer
var _buy_buttons: Dictionary = {}
var _last_buy_ms: Dictionary = {}

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_build_ui()
	_refresh()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#122620")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	margin.add_child(v)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	v.add_child(top)

	var back := Button.new()
	back.text = "Back to Town"
	back.custom_minimum_size = Vector2(140, 48)
	back.pressed.connect(func(): Game.go_to("hub"))
	top.add_child(back)

	var title := Label.new()
	title.text = "BOLT-NET RETRO PARTS TERMINAL (Next-Morning Delivery)"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("#7bed9f"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	_money_lbl = Label.new()
	_money_lbl.add_theme_font_size_override("font_size", 22)
	_money_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	top.add_child(_money_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_list_box)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 18)
	_status_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	v.add_child(_status_lbl)

func listed_part_ids() -> Array[String]:
	var ids: Array[String] = []
	for p in Game.catalog.store_listings():
		ids.append(p.id)
	return ids

func buy_button_for(part_id: String) -> Button:
	return _buy_buttons.get(part_id, null)

func press_buy(part_id: String) -> void:
	var now := Time.get_ticks_msec()
	var prev: int = int(_last_buy_ms.get(part_id, -10000))
	if now - prev < 500:
		return
	_last_buy_ms[part_id] = now

	var res := Game.state.store.buy(part_id, Game.state.money, Game.state.clock, Game.catalog)
	if res.ok:
		Game.state.money = res.money
		Game.autosave()
		var def := Game.catalog.get_part(part_id)
		_status_lbl.text = "Ordered %s! Arrives tomorrow morning (Sleep in Town to collect)." % (def.display_name if def != null else part_id)
	else:
		_status_lbl.text = "Could not order: %s" % str(res.reason).replace("_", " ")
	_refresh()

func _refresh() -> void:
	if Game.state == null:
		return
	_money_lbl.text = "$%d" % Game.state.money
	for c in _list_box.get_children():
		c.queue_free()
	_buy_buttons.clear()

	for p in Game.catalog.store_listings():
		var panel := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#1b3a32")
		st.set_corner_radius_all(8)
		st.set_content_margin_all(12)
		panel.add_theme_stylebox_override("panel", st)
		_list_box.add_child(panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		panel.add_child(row)

		var info := Label.new()
		var stat_str := "HP x%.2f" % p.hp_mult if p.kind != "tyre" else "Grip %.2f" % p.grip
		info.text = "%s  (%s)  —  %s  |  $%d  |  Arrives tomorrow morning" % [p.display_name, p.kind.replace("_", " "), stat_str, p.price]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_font_size_override("font_size", 18)
		row.add_child(info)

		var pid := p.id
		var btn := Button.new()
		btn.text = "Buy ($%d)" % p.price
		btn.custom_minimum_size = Vector2(140, 48)
		btn.disabled = Game.state.money < p.price
		btn.pressed.connect(func(): press_buy(pid))
		row.add_child(btn)
		_buy_buttons[pid] = btn
