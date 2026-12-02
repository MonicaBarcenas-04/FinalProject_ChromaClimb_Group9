extends CheckButton

const OFF_COLOR := Color("#33283a")
const ON_COLOR := Color("#7d5b28")
const BORDER := Color("#c29a57")
const KNOB := Color("#f5e8c8")

var _tween: Tween

func _ready() -> void:
	custom_minimum_size = Vector2(86, 38)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	toggled.connect(func(_value: bool):
		if _tween != null and _tween.is_running():
			_tween.kill()
		_tween = create_tween()
		_tween.tween_property(self, "modulate", Color(1.12, 1.06, 0.92), 0.08)
		_tween.tween_property(self, "modulate", Color.WHITE, 0.14)
		queue_redraw()
	)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	queue_redraw()

func _draw() -> void:
	var track := Rect2(2, 5, size.x - 4, size.y - 10)
	var box := StyleBoxFlat.new()
	box.bg_color = ON_COLOR if button_pressed else OFF_COLOR
	box.border_color = BORDER if has_focus() or is_hovered() else Color("#76624b")
	box.set_border_width_all(2 if has_focus() or is_hovered() else 1)
	box.set_corner_radius_all(14)
	draw_style_box(box, track)
	var knob_x := size.x - 22.0 if button_pressed else 22.0
	draw_circle(Vector2(knob_x, size.y * 0.5), 11.0, KNOB)
	var label_x := 7.0 if button_pressed else size.x - 42.0
	draw_string(get_theme_default_font(), Vector2(label_x, size.y * 0.5 + 4), "ON" if button_pressed else "OFF", HORIZONTAL_ALIGNMENT_CENTER, 35, 10, Color("#fff0cf"))

func set_initial_state(value: bool) -> void:
	set_pressed_no_signal(value)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not has_focus():
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		button_pressed = not button_pressed
		accept_event()

