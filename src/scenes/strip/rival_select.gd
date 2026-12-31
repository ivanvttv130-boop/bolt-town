class_name RivalSelect
extends PanelContainer

signal test_pass_chosen
signal rival_chosen(rival_id: String)

var _box: VBoxContainer

func _ready() -> void:
	custom_minimum_size = Vector2(300, 0)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#1d2633ee")
	st.border_color = Color("#ffd166")
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.set_content_margin_all(18)
	add_theme_stylebox_override("panel", st)

	_box = ResponsiveUI.dialog_box(self, 600.0)

func populate(ladder: RivalLadder) -> void:
	for c in _box.get_children():
		c.queue_free()

	var title := Label.new()
	title.text = "BOLT TOWN DRAG STRIP — Choose Your Run"
	ResponsiveUI.title(title, 36)
	title.add_theme_color_override("font_color", Color("#ffd166"))
	_box.add_child(title)

	var test_btn := Button.new()
	test_btn.text = "Solo Test Pass (Practice Launch & Shifting)"
	test_btn.custom_minimum_size = Vector2(160, 64)
	test_btn.pressed.connect(func(): test_pass_chosen.emit())
	_box.add_child(test_btn)

	if ladder != null:
		for r in ladder.rivals():
			var rid := r.id
			var badge := " [BEATEN Lv.%d]" % r.upgrade_level if r.beaten else " [STOCK CUP]"
			var b := Button.new()
			b.text = "Race %s%s\n%s" % [r.name, badge, r.personality]
			b.custom_minimum_size = Vector2(160, 64)
			b.pressed.connect(func(): rival_chosen.emit(rid))
			_box.add_child(b)
