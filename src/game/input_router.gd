class_name InputRouter
extends Node

signal throttle_changed(held: bool)
signal shift_pressed
signal camera_toggle_pressed
signal tap(screen_pos: Vector2)
signal drag(delta: Vector2)
signal pinch(factor: float)

const TAP_MAX_DIST := 14.0

var _dragging: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _moved: bool = false
var _touches: Dictionary = {}
var _prev_pinch_dist: float = 0.0
var _throttle_held: bool = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("throttle"):
		_set_throttle(true)
	elif event.is_action_released("throttle"):
		_set_throttle(false)
	elif event.is_action_pressed("shift"):
		shift_pressed.emit()
	elif event.is_action_pressed("camera_toggle"):
		camera_toggle_pressed.emit()

	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			_touches[st.index] = st.position
			if _touches.size() == 1:
				_press_pos = st.position
				_moved = false
				_dragging = true
			elif _touches.size() == 2:
				_prev_pinch_dist = _touch_distance()
				_moved = true
		else:
			var was_single := _touches.size() == 1
			_touches.erase(st.index)
			if was_single and not _moved and st.position.distance_to(_press_pos) <= TAP_MAX_DIST:
				tap.emit(st.position)
			if _touches.size() < 2:
				_prev_pinch_dist = 0.0
			if _touches.is_empty():
				_dragging = false
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		_touches[sd.index] = sd.position
		if _touches.size() == 1:
			if sd.position.distance_to(_press_pos) > TAP_MAX_DIST:
				_moved = true
			drag.emit(sd.relative)
		elif _touches.size() >= 2:
			var dist := _touch_distance()
			if _prev_pinch_dist > 1.0 and dist > 1.0:
				pinch.emit(dist / _prev_pinch_dist)
			_prev_pinch_dist = dist
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press_pos = mb.position
				_moved = false
				_dragging = true
			else:
				if _dragging and not _moved and mb.position.distance_to(_press_pos) <= TAP_MAX_DIST:
					tap.emit(mb.position)
				_dragging = false
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			pinch.emit(1.12)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			pinch.emit(0.89)
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _dragging:
			if mm.position.distance_to(_press_pos) > TAP_MAX_DIST:
				_moved = true
			drag.emit(mm.relative)

func _touch_distance() -> float:
	var vals := _touches.values()
	if vals.size() < 2:
		return 0.0
	return (vals[0] as Vector2).distance_to(vals[1] as Vector2)

func _set_throttle(held: bool) -> void:
	if held != _throttle_held:
		_throttle_held = held
		throttle_changed.emit(held)
