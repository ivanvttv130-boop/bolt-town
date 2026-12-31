class_name ResponsiveUI
extends RefCounted

const THEME_PATH := "res://src/scenes/ui/shared_theme.tres"

# One logical unit is one CSS pixel on phones. Large screens scale up.
static func logical_size(css: Vector2) -> Vector2i:
	if css.x < 1.0 or css.y < 1.0:
		return Vector2i(1280, 720)
	var s := 1.0
	if css.y > css.x:
		if css.x > 700.0:
			s = minf(css.x / 700.0, 1.6)
	elif css.x >= 1100.0 and css.y >= 650.0:
		s = maxf(1.0, minf(css.x / 1280.0, css.y / 720.0))
	return Vector2i(maxi(1, roundi(css.x / s)), maxi(1, roundi(css.y / s)))

static func is_compact(n: Node) -> bool:
	var s := n.get_viewport().get_visible_rect().size
	return s.x < 1000.0 or s.y < 560.0

static func is_narrow(n: Node) -> bool:
	return n.get_viewport().get_visible_rect().size.x < 760.0

static func place(c: Control, x: float, y: float, w: float, h: float) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.custom_minimum_size = Vector2(64, 64) if c is BaseButton else Vector2.ZERO
	c.position = Vector2(x, y)
	c.size = Vector2(maxf(1.0, w), maxf(1.0, h))

static func vertical_scroll() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.scroll_deadzone = 12
	return s

static func panel_style(col: Color = Color("#241c1af2"), radius: int = 12) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = col
	st.set_corner_radius_all(radius)
	st.set_content_margin_all(10)
	return st

static func fit_dialog(d: Control, max_width: float = 560.0) -> void:
	if not is_instance_valid(d) or not d.is_inside_tree():
		return
	var s := d.get_viewport().get_visible_rect().size
	var w := minf(max_width, s.x - 24.0)
	var min_dialog := Vector2(maxf(200.0, w), 0.0)
	if d.custom_minimum_size != min_dialog:
		d.custom_minimum_size = min_dialog
	var inner = d.get_node_or_null("DialogScroll")
	if inner is ScrollContainer:
		var sc := inner as ScrollContainer
		var content := sc.get_child(0) as Control
		var max_h := maxf(160.0, s.y - 110.0)
		var wanted := content.get_combined_minimum_size().y
		var next := Vector2(0.0, minf(max_h, maxf(64.0, wanted)))
		if sc.custom_minimum_size != next:
			sc.custom_minimum_size = next
	var desired := d.get_combined_minimum_size()
	if not d.size.is_equal_approx(desired):
		d.reset_size()

static func dialog_box(d: PanelContainer, max_width: float = 560.0) -> VBoxContainer:
	var sc := vertical_scroll()
	sc.name = "DialogScroll"
	d.add_child(sc)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	sc.add_child(box)
	var callback := fit_dialog_id.bind(d.get_instance_id(), max_width)
	_watch_resize(d, callback)
	var watcher: Node = d.get_meta("responsive_watcher")
	box.minimum_size_changed.connect(Callable(watcher, "refresh"), CONNECT_DEFERRED)
	Callable(watcher, "refresh").call_deferred()
	return box

static func page_scroll(parent: Control) -> VBoxContainer:
	var sc := vertical_scroll()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(sc)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var page_adjust := _adjust_page.bind(margin.get_instance_id())
	var initial_margin := 12 if is_narrow(parent) else 24
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, initial_margin)
	_watch_resize(parent, page_adjust)
	sc.add_child(margin)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	margin.add_child(v)
	return v

static func responsive_row(parent: Node, separation: int = 10, stack_below: float = 760.0) -> BoxContainer:
	var row := BoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", separation)
	parent.add_child(row)
	var adjust := _adjust_row.bind(row.get_instance_id(), stack_below)
	adjust.call()
	_watch_resize(row, adjust)
	return row

static func _watch_resize(owner: Node, callback: Callable) -> void:
	var watcher := Node.new()
	watcher.name = "ResponsiveWatcher"
	watcher.set_script(load("res://src/game/responsive_watcher.gd"))
	watcher.set("callback", callback)
	owner.add_child(watcher)
	owner.get_viewport().size_changed.connect(Callable(watcher, "refresh"))
	owner.set_meta("responsive_watcher", watcher)

static func fit_dialog_id(id: int, max_width: float) -> void:
	if is_instance_id_valid(id):
		fit_dialog(instance_from_id(id) as Control, max_width)

static func _adjust_page(id: int) -> void:
	if is_instance_id_valid(id):
		var margin := instance_from_id(id) as MarginContainer
		if margin.is_inside_tree():
			var m := 12 if is_narrow(margin) else 24
			for side in ["left", "right", "top", "bottom"]:
				margin.add_theme_constant_override("margin_" + side, m)

static func _adjust_row(id: int, stack_below: float) -> void:
	if is_instance_id_valid(id):
		var row := instance_from_id(id) as BoxContainer
		if row.is_inside_tree():
			row.vertical = row.get_viewport().get_visible_rect().size.x < stack_below

static func title(l: Label, size: int = 36) -> void:
	l.theme_type_variation = &"TitleLabel"
	l.add_theme_font_size_override("font_size", size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

static func apply_control(c: Control) -> void:
	if c is ScrollContainer:
		(c as ScrollContainer).horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if c is Label:
		var l := c as Label
		_min_font(l)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if l.get_parent() is BoxContainer and not (l.get_parent() as BoxContainer).vertical:
			if (l.size_flags_horizontal & Control.SIZE_EXPAND) == 0:
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif c is BaseButton:
		var b := c as BaseButton
		b.custom_minimum_size = b.custom_minimum_size.max(Vector2(64, 64))
		_min_font(b)
		if b is Button and not (b is OptionButton) and not b.has_meta("no_wrap"):
			(b as Button).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if b is OptionButton:
			var ob := b as OptionButton
			ob.fit_to_longest_item = false
			ob.get_popup().add_theme_font_size_override("font_size", 18)
			ob.get_popup().add_theme_constant_override("v_separation", 40)
	elif c is SpinBox or c is LineEdit:
		c.custom_minimum_size = c.custom_minimum_size.max(Vector2(64, 64))
		_min_font(c)
	elif c is TextEdit:
		_min_font(c, "normal_font_size")
	elif c is ScrollBar:
		if c is VScrollBar:
			c.custom_minimum_size.x = 14
	# Let touch drags that start on a control reach its scroll container.
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			if not (c is ScrollBar) and c.mouse_filter == Control.MOUSE_FILTER_STOP and not (c is TextEdit) and not (c is LineEdit):
				c.mouse_filter = Control.MOUSE_FILTER_PASS
			break
		p = p.get_parent()

static func _min_font(c: Control, item: String = "font_size") -> void:
	if c.get_theme_font_size(item) < 18:
		c.add_theme_font_size_override(item, 18)

static func _style(bg: Color, border: Color, radius: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 18
	t.set_color("font_color", "Label", Color("#fff6e5"))
	t.set_constant("line_spacing", "Label", 2)
	var bold := FontVariation.new()
	bold.variation_embolden = 0.65
	t.set_type_variation(&"TitleLabel", &"Label")
	t.set_font_size("font_size", "TitleLabel", 36)
	t.set_font("font", "TitleLabel", bold)
	t.set_color("font_color", "TitleLabel", Color("#ffd166"))

	var normal := _style(Color("#3d514f"), Color("#71877c"))
	var hover := _style(Color("#4d6661"), Color("#ffd166"))
	var pressed := _style(Color("#a94e25"), Color("#ffcf70"))
	var disabled := _style(Color("#343633"), Color("#4b4d48"))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color("#ffe08a")
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(12)
	for kind in ["Button", "OptionButton"]:
		t.set_stylebox("normal", kind, normal)
		t.set_stylebox("hover", kind, hover)
		t.set_stylebox("pressed", kind, pressed)
		t.set_stylebox("hover_pressed", kind, pressed)
		t.set_stylebox("disabled", kind, disabled)
		t.set_stylebox("focus", kind, focus)
		t.set_font_size("font_size", kind, 18)
		for col in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			t.set_color(col, kind, Color("#fff8e8"))
		t.set_color("font_disabled_color", kind, Color("#c2bdb0"))
	t.set_stylebox("panel", "PanelContainer", panel_style())
	t.set_stylebox("panel", "Panel", panel_style())
	var field := _style(Color("#171c22"), Color("#8c8170"), 8)
	for kind in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", kind, field)
		t.set_stylebox("focus", kind, focus)
		t.set_color("font_color", kind, Color("#fff6e5"))
	t.set_font_size("font_size", "LineEdit", 18)
	t.set_font_size("normal_font_size", "TextEdit", 18)
	t.set_font_size("font_size", "CheckButton", 18)
	t.set_font_size("font_size", "CheckBox", 18)
	t.set_font_size("font_size", "PopupMenu", 18)
	t.set_constant("v_separation", "PopupMenu", 40)
	t.set_stylebox("panel", "PopupMenu", panel_style())
	t.set_color("font_color", "PopupMenu", Color("#fff6e5"))
	t.set_constant("separation", "VBoxContainer", 8)
	t.set_constant("separation", "HBoxContainer", 8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.08, 0.1, 0.85)
	bg.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#f0a43c")
	fill.set_corner_radius_all(6)
	t.set_stylebox("background", "ProgressBar", bg)
	t.set_stylebox("fill", "ProgressBar", fill)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color("#d9b88c")
	grab.set_corner_radius_all(6)
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", grab)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab)
	t.set_stylebox("scroll", "VScrollBar", bg)
	return t
