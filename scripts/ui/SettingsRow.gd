extends Control

var _hovered := false
var _focused := false
var _entrance_tween: Tween

func _ready() -> void:
	_connect_focus_signals(self)
	mouse_entered.connect(func():
		_hovered = true
		queue_redraw()
	)
	mouse_exited.connect(func():
		_hovered = false
		queue_redraw()
	)

func play_entrance(delay: float) -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var target_position := position
	var target_alpha := modulate.a
	position = target_position + Vector2(0, 12)
	modulate.a = 0.0
	if _entrance_tween != null and _entrance_tween.is_running():
		_entrance_tween.kill()
	_entrance_tween = create_tween()
	_entrance_tween.tween_interval(delay)
	_entrance_tween.set_parallel()
	_entrance_tween.tween_property(self, "position", target_position, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_entrance_tween.tween_property(self, "modulate:a", target_alpha, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size).grow(-0.5)
	var border := Color("#80623a") if _hovered or _focused else Color("#5c4735")
	var fill := Color("#211a2c", 0.96)
	draw_style_box(_make_panel(fill, border, 2 if _hovered or _focused else 1), rect)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var toggle := _find_toggle(self)
		if toggle != null:
			toggle.button_pressed = not toggle.button_pressed
			accept_event()

func _connect_focus_signals(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			child.focus_entered.connect(func():
				_focused = true
				queue_redraw()
			)
			child.focus_exited.connect(func():
				_focused = false
				queue_redraw()
			)
		_connect_focus_signals(child)

func _find_toggle(node: Node) -> CheckButton:
	if node is CheckButton:
		return node as CheckButton
	for child in node.get_children():
		var toggle := _find_toggle(child)
		if toggle != null:
			return toggle
	return null

func _make_panel(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(10)
	return style

