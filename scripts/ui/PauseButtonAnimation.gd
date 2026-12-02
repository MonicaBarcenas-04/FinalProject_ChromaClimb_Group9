extends Node

const BUTTON_NAMES := ["Resume", "Restart", "TowerMap", "Settings", "Quit"]
const HOVER_SCALE := Vector2(1.04, 1.04)
const FRAME_ASPECT := 768.0 / 813.0
const BASE_PANEL_WIDTH := 806.4
const BASE_BUTTON_SIZE := Vector2(400.0, 68.0)
const BASE_SEPARATION := 18.0

var button_tweens: Dictionary = {}
var _buttons: Array[Button] = []
var _panel: Control
var _button_column: VBoxContainer
var _title: Label

func _ready() -> void:
	set_process_unhandled_key_input(true)
	_panel = get_node_or_null("CenterContainer/Panel") as Control
	if not is_instance_valid(_panel):
		_panel = get_node_or_null("Panel") as Control
	if is_instance_valid(_panel):
		_button_column = _panel.get_node_or_null("ButtonColumn") as VBoxContainer
		_title = _panel.get_node_or_null("Title") as Label
	else:
		_button_column = get_node_or_null("ButtonColumn") as VBoxContainer
		_title = get_node_or_null("Title") as Label

	for button_name in BUTTON_NAMES:
		var button := get_node_or_null(button_name) as Button
		if button == null:
			button = get_node_or_null("ButtonColumn/" + button_name) as Button
		if button == null:
			button = get_node_or_null("Panel/ButtonColumn/" + button_name) as Button
		if button == null:
			button = get_node_or_null("Panel/" + button_name) as Button
		if button == null:
			button = get_node_or_null("CenterContainer/Panel/ButtonColumn/" + button_name) as Button
		if button == null:
			push_error("Pause overlay is missing button '%s'." % button_name)
			continue
		_buttons.append(button)
		_prepare_button(button)

	_update_layout()
	get_viewport().size_changed.connect(_update_layout)
	call_deferred("_focus_resume")

func _prepare_button(button: Button) -> void:
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.pivot_offset = button.size * 0.5
	button.resized.connect(_update_button_pivot.bind(button))
	for child_name in ["ButtonArt", "FocusGlow", "Highlight", "Title", "Subtitle", "Background", "LockIcon"]:
		var decoration := button.get_node_or_null(child_name) as Control
		if is_instance_valid(decoration):
			decoration.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if child_name == "FocusGlow":
				decoration.visible = false
	var button_title := button.get_node_or_null("Title") as Label
	if is_instance_valid(button_title):
		button_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		button_title.mouse_filter = Control.MOUSE_FILTER_IGNORE

	button.mouse_entered.connect(_animate_hover.bind(button, true))
	button.mouse_exited.connect(_animate_hover.bind(button, false))
	button.focus_entered.connect(_animate_hover.bind(button, true))
	button.focus_exited.connect(_animate_hover.bind(button, false))
	_animate_entrance(button, _buttons.size() - 1)

func _update_layout() -> void:
	if not is_instance_valid(_button_column):
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var window_size := Vector2(get_tree().root.size)
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0 or window_size.x <= 0.0 or window_size.y <= 0.0:
		return
	var screen_scale := window_size / viewport_size
	var aspect := window_size.x / window_size.y
	var width_ratio := 0.92 if aspect < 1.0 else 0.42
	var panel_width_px := minf(
		window_size.x * width_ratio,
		window_size.y * 0.88 * FRAME_ASPECT
	)
	var panel_width_logical := panel_width_px / maxf(screen_scale.x, 0.001)
	var content_scale := panel_width_logical / BASE_PANEL_WIDTH

	if is_instance_valid(_panel):
		var panel_height_logical := (panel_width_px / FRAME_ASPECT) / maxf(screen_scale.y, 0.001)
		_panel.custom_minimum_size = Vector2(panel_width_logical, panel_height_logical)
		var center_container := _panel.get_parent() as CenterContainer
		if is_instance_valid(center_container):
			center_container.queue_sort()
		if is_instance_valid(_title):
			_title.add_theme_font_size_override("font_size", maxi(18, roundi(42.0 * content_scale)))
	else:
		if is_instance_valid(_title):
			_title.add_theme_font_size_override("font_size", maxi(18, roundi(48.0 * content_scale)))

	_button_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_button_column.add_theme_constant_override(
		"separation", maxi(8, roundi(BASE_SEPARATION * content_scale))
	)
	var button_size := BASE_BUTTON_SIZE * content_scale
	for button in _buttons:
		button.custom_minimum_size = button_size
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var button_title := button.get_node_or_null("Title") as Label
		if is_instance_valid(button_title):
			button_title.add_theme_font_size_override("font_size", maxi(12, roundi(22.0 * content_scale)))
	_update_focus_neighbors()

func _update_focus_neighbors() -> void:
	if _buttons.is_empty():
		return
	for index in range(_buttons.size()):
		var button := _buttons[index]
		var previous := _buttons[(index - 1 + _buttons.size()) % _buttons.size()]
		var next := _buttons[(index + 1) % _buttons.size()]
		button.focus_neighbor_top = button.get_path_to(previous)
		button.focus_neighbor_bottom = button.get_path_to(next)

func _update_button_pivot(button: Control) -> void:
	button.pivot_offset = button.size * 0.5

func _focus_resume() -> void:
	if not _buttons.is_empty() and is_instance_valid(_buttons[0]):
		_buttons[0].grab_focus()

func _animate_entrance(button: Button, index: int) -> void:
	button.modulate.a = 0.0
	button.scale = Vector2(0.96, 0.96)
	var tween := button.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_interval(index * 0.07)
	tween.set_parallel(true)
	tween.tween_property(button, "modulate:a", 1.0, 0.18)
	tween.tween_property(button, "scale", Vector2.ONE, 0.24) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _animate_hover(button: Button, is_hovered: bool) -> void:
	if button_tweens.has(button):
		var previous_tween: Tween = button_tweens[button]
		if previous_tween.is_valid():
			previous_tween.kill()
	var glow := button.get_node_or_null("FocusGlow") as Control
	if is_instance_valid(glow):
		glow.visible = is_hovered
	var tween := button.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(
		button, "scale", HOVER_SCALE if is_hovered else Vector2.ONE, 0.12
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	button_tweens[button] = tween

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key_event := event as InputEventKey
	var is_pause_key := key_event.keycode == KEY_ESCAPE or key_event.keycode == KEY_PAUSE
	if InputMap.has_action("pause") and key_event.is_action_pressed("pause"):
		is_pause_key = true
	if InputMap.has_action("ui_cancel") and key_event.is_action_pressed("ui_cancel"):
		is_pause_key = true
	if not is_pause_key or _buttons.is_empty():
		return
	_buttons[0].emit_signal("pressed")
	get_viewport().set_input_as_handled()
