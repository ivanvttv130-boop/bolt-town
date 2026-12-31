extends Control

var _money_lbl: Label
var _status_lbl: Label
var _ads_box: VBoxContainer
var _agreed_prices: Dictionary = {}
var _last_buy_ms: Dictionary = {}

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_build_ui()
	_refresh()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#2b2620")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)

	var v := ResponsiveUI.page_scroll(self)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	v.add_child(top)

	var back := Button.new()
	back.text = "Back to Town"
	back.autowrap_mode = TextServer.AUTOWRAP_OFF
	back.set_meta("no_wrap", true)
	back.custom_minimum_size = Vector2(140, 64)
	back.pressed.connect(func(): Game.go_to("hub"))
	top.add_child(back)

	var title := Label.new()
	title.text = "THE BOLT TOWN GAZETTE — Used Cars"
	ResponsiveUI.title(title, 36)
	title.add_theme_color_override("font_color", Color("#f5e6c8"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(title)

	_money_lbl = Label.new()
	_money_lbl.add_theme_font_size_override("font_size", 22)
	_money_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	_money_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_money_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_money_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_money_lbl)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 18)
	_status_lbl.add_theme_color_override("font_color", Color("#ffd166"))
	v.add_child(_status_lbl)

	_ads_box = VBoxContainer.new()
	_ads_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ads_box.add_theme_constant_override("separation", 12)
	v.add_child(_ads_box)


func current_ads() -> Array[Dictionary]:
	if Game.state == null:
		return []
	return Game.state.newspaper.ads_for_day(Game.state.clock.day)

func buy_ad(ad_id: String, price: int) -> void:
	var now := Time.get_ticks_msec()
	var prev: int = int(_last_buy_ms.get(ad_id, -10000))
	if now - prev < 500:
		return
	_last_buy_ms[ad_id] = now

	var res := Game.state.newspaper.buy(ad_id, price, Game.state.money, Game.catalog)
	if res.ok:
		Game.state.money = res.money
		Game.state.cars.append(res.car)
		Game.autosave()
		_status_lbl.text = "Bought %s for $%d! Pick it in the Garage." % [res.car.nickname, price]
	else:
		_status_lbl.text = "Could not buy: %s" % str(res.reason).replace("_", " ")
	_refresh()

func _refresh() -> void:
	if Game.state == null:
		return
	_money_lbl.text = "$%d" % Game.state.money
	for c in _ads_box.get_children():
		c.queue_free()

	for ad in current_ads():
		var ad_id: String = str(ad.ad_id)
		var asking: int = int(ad.asking_price)
		var sold: bool = bool(ad.sold)
		var active_price: int = int(_agreed_prices.get(ad_id, asking))

		var panel := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#3c352d")
		st.set_corner_radius_all(8)
		st.set_content_margin_all(14)
		panel.add_theme_stylebox_override("panel", st)
		_ads_box.add_child(panel)

		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		panel.add_child(row)

		var lbl := Label.new()
		lbl.text = "Pippin Pup — Seller: %s  |  Asking: $%d%s" % [
			str(ad.seller),
			asking,
			"  [SOLD]" if sold else ("  (Agreed: $%d)" % active_price if active_price != asking else "")
		]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 18)
		row.add_child(lbl)

		var actions := HFlowContainer.new()
		actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_theme_constant_override("h_separation", 10)
		actions.add_theme_constant_override("v_separation", 10)
		row.add_child(actions)

		var inspect_btn := Button.new()
		inspect_btn.text = "Inspect"
		inspect_btn.custom_minimum_size = Vector2(100, 64)
		inspect_btn.pressed.connect(func():
			var info := Game.state.newspaper.inspect(ad_id)
			_status_lbl.text = "Inspection (%s): Condition ~%d%%, Asking $%d." % [str(info.seller), int(round(float(info.condition))), int(info.asking_price)]
		)
		actions.add_child(inspect_btn)

		var offer_box := SpinBox.new()
		offer_box.min_value = 50
		offer_box.max_value = asking
		offer_box.value = maxi(50, int(round(asking * 0.85)))
		offer_box.custom_minimum_size = Vector2(110, 64)
		offer_box.editable = not sold
		var offer_row := HBoxContainer.new()
		actions.add_child(offer_row)
		var minus := Button.new()
		minus.text = "−"
		minus.accessibility_name = "Lower offer by $10"
		minus.custom_minimum_size = Vector2(64, 64)
		minus.disabled = sold
		minus.pressed.connect(func(): offer_box.value -= 10)
		var plus := Button.new()
		plus.text = "+"
		plus.accessibility_name = "Raise offer by $10"
		plus.custom_minimum_size = Vector2(64, 64)
		plus.disabled = sold
		plus.pressed.connect(func(): offer_box.value += 10)
		offer_row.add_child(minus)
		offer_row.add_child(offer_box)
		offer_row.add_child(plus)

		var haggle_btn := Button.new()
		haggle_btn.text = "Haggle"
		haggle_btn.custom_minimum_size = Vector2(100, 64)
		haggle_btn.disabled = sold
		haggle_btn.pressed.connect(func():
			var h := Game.state.newspaper.haggle(ad_id, int(offer_box.value))
			match h.result:
				"accepted":
					_agreed_prices[ad_id] = int(h.price)
					_status_lbl.text = "Deal! %s accepted $%d." % [str(ad.seller), int(h.price)]
				"counter":
					_agreed_prices[ad_id] = int(h.price)
					_status_lbl.text = "%s counters at $%d." % [str(ad.seller), int(h.price)]
				_:
					_status_lbl.text = "%s laughed off $%d. Try closer to $%d." % [str(ad.seller), int(offer_box.value), asking]
			_refresh()
		)
		actions.add_child(haggle_btn)

		var buy_btn := Button.new()
		buy_btn.text = "Sold" if sold else "Buy ($%d)" % active_price
		buy_btn.custom_minimum_size = Vector2(130, 64)
		buy_btn.disabled = sold or Game.state.money < active_price
		buy_btn.pressed.connect(func(): buy_ad(ad_id, active_price))
		actions.add_child(buy_btn)
