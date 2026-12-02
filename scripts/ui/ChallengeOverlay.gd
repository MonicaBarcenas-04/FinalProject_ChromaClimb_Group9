extends Control
class_name ChallengeOverlay

signal confirmed(ids: Array)
signal selection_changed(ids: Array)

const IMAGE_SIZE := Vector2(1152.0, 768.0)
const DESIGN_SIZE := Vector2(1536.0, 1024.0)
const TITLE_RECT_FRACTION := Rect2(0.17578125, 0.1002604167, 0.4340277778, 0.0729166667)
const CLOSE_CENTER_FRACTION := Vector2(0.8151041667, 0.13671875)
const ROW_RECTS: Array[Rect2] = [
	Rect2(0.1673177083, 0.212890625, 0.6666666667, 0.1298828125),
	Rect2(0.16796875, 0.359375, 0.666015625, 0.109375),
	Rect2(0.16796875, 0.484375, 0.666015625, 0.109375),
	Rect2(0.16796875, 0.609375, 0.666015625, 0.1083984375),
	Rect2(0.16796875, 0.734375, 0.666015625, 0.1083984375),
]
const ICON_CENTERS_FRACTION: Array[Vector2] = [
	Vector2(0.2005208333, 0.28125),
	Vector2(0.2005208333, 0.419921875),
	Vector2(0.2005208333, 0.54296875),
	Vector2(0.2005208333, 0.6669921875),
	Vector2(0.2005208333, 0.7919921875),
]
const TOGGLE_CENTERS_FRACTION: Array[Vector2] = [
	Vector2(0.8092447917, 0.28125),
	Vector2(0.8092447917, 0.419921875),
	Vector2(0.8092447917, 0.54296875),
	Vector2(0.8092447917, 0.6669921875),
	Vector2(0.8092447917, 0.7919921875),
]
const PANEL_TEXTURE: Texture2D = preload("res://pics/ui/challenges/challenge_panel.png")
const MAX_PANEL_WIDTH_RATIO := 0.75
const MAX_PANEL_HEIGHT_RATIO := 0.88

@export var max_selected := 1

var floor_id := ""
var selected: Array[String] = []
var _closing := false
var _panel_art: Control
var _texture_rect: TextureRect
var _slots: Control
var _title: Label
var _unlock_hint: Label
var _close_button: CloseSlotButton
var _rows: Array[SlotRow] = []
var _display_scale := 1.0

class SlotRow extends Control:
	signal activated(challenge_id: String)

	var challenge_id := ""
	var slot_index := 0
	var selected := false
	var completed := false
	var selectable := true
	var image_scale := 1.0
	var design_scale := 1.0
	var switch_rect := Rect2()
	var check_center := Vector2.ZERO
	var toggle_progress := 0.0
	var _hovered := false
	var _hit_area: Control
	var _toggle_tween: Tween

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(_set_hovered.bind(true))
		mouse_exited.connect(_set_hovered.bind(false))
		_hit_area = Control.new()
		_hit_area.name = "ToggleHitArea"
		_hit_area.mouse_filter = Control.MOUSE_FILTER_STOP
		_hit_area.gui_input.connect(_on_toggle_hit_area_input)
		add_child(_hit_area)
		update_hit_area()

	func update_hit_area() -> void:
		if not is_instance_valid(_hit_area):
			return
		var viewport_size := get_viewport_rect().size
		var window_size := Vector2(get_window().size)
		var screen_scale := window_size / viewport_size
		var minimum_hit_size := Vector2(
			48.0 / maxf(screen_scale.x, 0.001),
			48.0 / maxf(screen_scale.y, 0.001)
		)
		var hit_size := Vector2(
			maxf(switch_rect.size.x, minimum_hit_size.x),
			maxf(switch_rect.size.y, minimum_hit_size.y)
		)
		_hit_area.position = switch_rect.get_center() - hit_size * 0.5
		_hit_area.size = hit_size

	func set_selected_state(is_selected: bool, can_select: bool, animate: bool) -> void:
		selected = is_selected
		selectable = can_select
		var target := 1.0 if selected else 0.0
		if is_instance_valid(_toggle_tween) and _toggle_tween.is_running():
			_toggle_tween.kill()
		if animate and not is_equal_approx(toggle_progress, target):
			_toggle_tween = create_tween()
			_toggle_tween.tween_method(
				_set_toggle_progress, toggle_progress, target, 0.15
			).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		else:
			_set_toggle_progress(target)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		_try_activate(event)

	func _on_toggle_hit_area_input(event: InputEvent) -> void:
		_try_activate(event)

	func _try_activate(event: InputEvent) -> void:
		if not event is InputEventMouseButton:
			return
		var button_event := event as InputEventMouseButton
		if not button_event.pressed or button_event.button_index != MOUSE_BUTTON_LEFT:
			return
		if selectable or selected:
			AudioManager.play_ui_sound("ui_toggle")
			activated.emit(challenge_id)
		accept_event()

	func _set_hovered(value: bool) -> void:
		_hovered = value
		queue_redraw()

	func _set_toggle_progress(value: float) -> void:
		toggle_progress = value
		queue_redraw()

	func _draw() -> void:
		var row_rect := Rect2(Vector2.ZERO, size)
		if _hovered:
			var hover_style := StyleBoxFlat.new()
			hover_style.bg_color = Color(1.0, 1.0, 1.0, 0.06)
			_set_corner_radii(hover_style, maxf(4.0, 10.0 * design_scale))
			draw_style_box(hover_style, row_rect)

		if selected:
			var outline := StyleBoxFlat.new()
			outline.bg_color = Color(1.0, 1.0, 1.0, 0.0)
			var border_width := maxi(1, roundi(3.0 * design_scale))
			outline.set_border_width_all(border_width)
			outline.border_color = Color("#FFD15A")
			outline.shadow_color = Color(1.0, 0.68, 0.12, 0.42)
			outline.shadow_size = maxi(1, roundi(5.0 * design_scale))
			_set_corner_radii(outline, maxf(4.0, 10.0 * design_scale))
			draw_style_box(outline, row_rect)

		if completed:
			_draw_completion_badge()
		_draw_switch()

	func _draw_completion_badge() -> void:
		var radius := maxf(5.0, 10.0 * design_scale)
		draw_circle(check_center, radius, Color("#43A968"))
		draw_arc(check_center, radius, 0.0, TAU, 24, Color("#163823"), maxf(1.0, 1.5 * design_scale), true)
		draw_line(
			check_center + Vector2(-radius * 0.48, 0.0),
			check_center + Vector2(-radius * 0.10, radius * 0.36),
			Color.WHITE,
			maxf(1.0, 2.0 * design_scale),
			true
		)
		draw_line(
			check_center + Vector2(-radius * 0.10, radius * 0.36),
			check_center + Vector2(radius * 0.52, -radius * 0.38),
			Color.WHITE,
			maxf(1.0, 2.0 * design_scale),
			true
		)

	func _draw_switch() -> void:
		var center := switch_rect.get_center()
		var track_size := Vector2(maxf(switch_rect.size.x, 60.0), maxf(switch_rect.size.y, 28.0))
		var track_rect := Rect2(center - track_size * 0.5, track_size)
		var track := StyleBoxFlat.new()
		track.bg_color = Color("#497C47") if selected else Color("#211A28")
		track.border_color = Color("#F0C24B") if selected else Color("#79717E")
		track.set_border_width_all(maxi(1, roundi(2.0 * image_scale)))
		_set_corner_radii(track, track_rect.size.y * 0.5)
		draw_style_box(track, track_rect)

		var knob_radius := track_rect.size.y * 0.34
		var padding := maxf(3.0, track_rect.size.x * 0.06)
		var left_x := track_rect.position.x + knob_radius + padding
		var right_x := track_rect.end.x - knob_radius - padding
		var knob_center := Vector2(lerpf(left_x, right_x, toggle_progress), center.y)
		draw_circle(knob_center, knob_radius, Color("#FFD76A") if selected else Color("#B7B5BC"))
		draw_arc(knob_center, knob_radius, 0.0, TAU, 24, Color("#FFF4D6", 0.88), maxf(1.0, image_scale), true)

		var font := get_theme_default_font()
		var caption := "ON" if selected else "OFF"
		var font_size := maxi(8, roundi(15.0 * design_scale))
		var caption_width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		var caption_x := track_rect.position.x + padding if selected else track_rect.end.x - caption_width - padding
		var baseline := center.y + font_size * 0.34
		draw_string(font, Vector2(caption_x, baseline), caption, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color("#FFF3D6"))

	func _set_corner_radii(style: StyleBoxFlat, radius: float) -> void:
		style.corner_radius_top_left = roundi(radius)
		style.corner_radius_top_right = roundi(radius)
		style.corner_radius_bottom_left = roundi(radius)
		style.corner_radius_bottom_right = roundi(radius)

class CloseSlotButton extends Button:
	var design_scale := 1.0
	var _hovered := false
	var _press_tween: Tween

	func _ready() -> void:
		text = ""
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_STOP
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		mouse_entered.connect(_set_hovered.bind(true))
		mouse_exited.connect(_set_hovered.bind(false))
		button_down.connect(_animate_press.bind(true))
		button_up.connect(_animate_press.bind(false))

	func _set_hovered(value: bool) -> void:
		_hovered = value
		queue_redraw()

	func _animate_press(is_pressed: bool) -> void:
		if is_instance_valid(_press_tween) and _press_tween.is_running():
			_press_tween.kill()
		_press_tween = create_tween()
		_press_tween.tween_property(
			self, "scale", Vector2.ONE * (0.9 if is_pressed else 1.0), 0.08
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	func _draw() -> void:
		if _hovered:
			var center := size * 0.5
			var radius := minf(size.x, size.y) * 0.38
			draw_arc(center, radius, 0.0, TAU, 48, Color("#FFD76A", 0.52), maxf(2.0, 3.0 * design_scale), true)
		var font := get_theme_default_font()
		var font_size := maxi(14, roundi(30.0 * design_scale))
		var text_size := font.get_string_size("X", HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
		draw_string(
			font,
			Vector2((size.x - text_size.x) * 0.5, size.y * 0.5 + font_size * 0.34),
			"X",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			font_size,
			Color("#FFD15A")
		)

func setup(p_floor_id: String, p_selected: Array[String]) -> void:
	floor_id = p_floor_id
	selected = p_selected.duplicate()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = true
	set_process_unhandled_key_input(true)

	_panel_art = get_node_or_null("PanelArt") as Control
	_texture_rect = get_node_or_null("PanelArt/TextureRect") as TextureRect
	_slots = get_node_or_null("PanelArt/Slots") as Control
	var dim := get_node_or_null("Dim") as ColorRect
	if not is_instance_valid(dim) or not is_instance_valid(_panel_art) \
		or not is_instance_valid(_texture_rect) or not is_instance_valid(_slots):
		push_error("ChallengeOverlay scene is missing required panel nodes.")
		return

	dim.color = Color("#0B0620", 0.60)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_gui_input)
	_panel_art.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel_art.gui_input.connect(_on_panel_gui_input)
	_texture_rect.texture = PANEL_TEXTURE
	_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_texture_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_create_header_controls()
	_update_layout()
	get_viewport().size_changed.connect(_update_layout)
	resized.connect(_update_layout)
	_refresh_cards()

	_panel_art.pivot_offset = _panel_art.size * 0.5
	_panel_art.scale = Vector2.ONE * 0.92
	modulate.a = 0.0
	call_deferred("_play_open_animation")

func slot_rect(x: float, y: float, width: float, height: float) -> Rect2:
	var scale := _panel_art.size.x / IMAGE_SIZE.x
	return Rect2(Vector2(x, y) * scale, Vector2(width, height) * scale)

func slot_rect_fraction(rect: Rect2) -> Rect2:
	var pixel_rect := Rect2(rect.position * IMAGE_SIZE, rect.size * IMAGE_SIZE)
	return slot_rect(pixel_rect.position.x, pixel_rect.position.y, pixel_rect.size.x, pixel_rect.size.y)

func _create_header_controls() -> void:
	_title = Label.new()
	_title.name = "Title"
	_title.text = "CHALLENGES"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.clip_text = true
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_color_override("font_color", Color("#FFF3D6"))
	_title.add_theme_color_override("font_outline_color", Color("#160A21"))
	_title.add_theme_constant_override("outline_size", 2)
	_slots.add_child(_title)
	_unlock_hint = Label.new()
	_unlock_hint.name = "UnlockHint"
	_unlock_hint.text = "Complete a challenge to unlock the next floor."
	_unlock_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_unlock_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_unlock_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unlock_hint.add_theme_color_override("font_color", Color("#E9C979"))
	_unlock_hint.add_theme_color_override("font_outline_color", Color("#160A21"))
	_unlock_hint.add_theme_constant_override("outline_size", 1)
	_slots.add_child(_unlock_hint)
	_refresh_unlock_hint()

	_close_button = CloseSlotButton.new()
	_close_button.name = "Close"
	_close_button.design_scale = _get_design_scale()
	_close_button.pressed.connect(close_overlay)
	_slots.add_child(_close_button)

func _update_layout() -> void:
	if not is_instance_valid(_panel_art):
		return
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var max_width := viewport_size.x * MAX_PANEL_WIDTH_RATIO
	var max_height := viewport_size.y * MAX_PANEL_HEIGHT_RATIO
	var scale := minf(max_width / IMAGE_SIZE.x, max_height / IMAGE_SIZE.y)
	_panel_art.size = IMAGE_SIZE * scale
	_panel_art.position = (viewport_size - _panel_art.size) * 0.5
	_panel_art.pivot_offset = _panel_art.size * 0.5
	_display_scale = _panel_art.size.x / IMAGE_SIZE.x
	if is_instance_valid(_title):
		_set_control_rect(_title, slot_rect_fraction(TITLE_RECT_FRACTION))
		_title.add_theme_font_size_override("font_size", maxi(14, roundi(44.0 * _get_design_scale())))
		_title.add_theme_constant_override("outline_size", maxi(1, roundi(2.0 * _get_design_scale())))
	if is_instance_valid(_unlock_hint):
		_set_control_rect(_unlock_hint, slot_rect(205.0, 135.0, 660.0, 27.0))
		_unlock_hint.add_theme_font_size_override("font_size", maxi(9, roundi(14.0 * _get_design_scale())))
	if is_instance_valid(_close_button):
		var close_center := CLOSE_CENTER_FRACTION * IMAGE_SIZE
		var desired_rect := slot_rect(close_center.x - 24.0, close_center.y - 24.0, 48.0, 48.0)
		var screen_scale := _get_screen_scale()
		var minimum_hit_size := Vector2(
			48.0 / maxf(screen_scale.x, 0.001),
			48.0 / maxf(screen_scale.y, 0.001)
		)
		var hit_size := Vector2(
			maxf(desired_rect.size.x, minimum_hit_size.x),
			maxf(desired_rect.size.y, minimum_hit_size.y)
		)
		_close_button.position = desired_rect.get_center() - hit_size * 0.5
		_close_button.size = hit_size
		_close_button.pivot_offset = hit_size * 0.5
		_close_button.design_scale = _get_design_scale()
		_close_button.queue_redraw()
	for row in _rows:
		_layout_row(row)

func _layout_row(row: SlotRow) -> void:
	if not is_instance_valid(row):
		return
	var index := row.slot_index
	if index < 0 or index >= ROW_RECTS.size():
		return
	var row_slot := _fraction_rect_to_pixels(ROW_RECTS[index])
	var row_rect := slot_rect(row_slot.position.x, row_slot.position.y, row_slot.size.x, row_slot.size.y)
	row.position = row_rect.position
	row.size = row_rect.size
	row.image_scale = _display_scale
	row.design_scale = _get_design_scale()
	var switch_center := TOGGLE_CENTERS_FRACTION[index] * IMAGE_SIZE * _display_scale
	var switch_size := Vector2(72.0, 33.0) * _display_scale
	row.switch_rect = Rect2(switch_center - row.position - switch_size * 0.5, switch_size)
	row.update_hit_area()
	row.check_center = ICON_CENTERS_FRACTION[index] * IMAGE_SIZE * _display_scale - row.position \
		+ Vector2(18.0, 22.0) * _display_scale
	_layout_row_labels(row, row_slot, index)
	row.queue_redraw()

func _refresh_unlock_hint() -> void:
	if not is_instance_valid(_unlock_hint):
		return
	var floor_index := PlayerData.get_floor_index(floor_id)
	_unlock_hint.visible = floor_index >= 1 and floor_index < 5 \
		and not PlayerData.is_floor_unlocked(floor_index + 1)

func _layout_row_labels(row: SlotRow, row_slot: Rect2, index: int) -> void:
	var image_scale := _display_scale
	var row_height := row_slot.size.y
	var name_label := row.get_node("Name") as Label
	var description_label := row.get_node("Description") as Label
	var fail_label := row.get_node("Fail") as Label
	var status_label := row.get_node("Status") as Label
	var main_x := 270.0 - row_slot.position.x
	var main_width := 465.0
	_set_control_rect(
		name_label,
		_scaled_rect(Rect2(main_x, row_height * 0.11, main_width, row_height * 0.27), image_scale)
	)
	_set_control_rect(
		description_label,
		_scaled_rect(Rect2(main_x, row_height * 0.41, main_width, row_height * 0.23), image_scale)
	)
	_set_control_rect(
		fail_label,
		_scaled_rect(Rect2(main_x, row_height * 0.68, main_width, row_height * 0.22), image_scale)
	)
	var status_x := 750.0 - row_slot.position.x
	_set_control_rect(
		status_label,
		_scaled_rect(Rect2(status_x, row_height * 0.08, 139.0, row_height * 0.84), image_scale)
	)
	var design_scale := _get_design_scale()
	name_label.add_theme_font_size_override("font_size", maxi(9, roundi(28.0 * design_scale)))
	description_label.add_theme_font_size_override("font_size", maxi(8, roundi(20.0 * design_scale)))
	fail_label.add_theme_font_size_override("font_size", maxi(8, roundi(18.0 * design_scale)))
	status_label.add_theme_font_size_override("font_size", maxi(8, roundi(16.0 * design_scale)))
	var outline_size := maxi(1, roundi(2.0 * design_scale))
	for label in [name_label, description_label, fail_label, status_label]:
		label.add_theme_constant_override("outline_size", outline_size)

func _set_control_rect(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size

func _scaled_rect(rect: Rect2, scale: float) -> Rect2:
	return Rect2(rect.position * scale, rect.size * scale)

func _fraction_rect_to_pixels(rect: Rect2) -> Rect2:
	return Rect2(rect.position * IMAGE_SIZE, rect.size * IMAGE_SIZE)

func _get_design_scale() -> float:
	return _display_scale * IMAGE_SIZE.x / DESIGN_SIZE.x

func _get_screen_scale() -> Vector2:
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return Vector2.ONE
	return Vector2(get_window().size) / viewport_size

func _refresh_cards() -> void:
	for row in _rows:
		if is_instance_valid(row):
			row.queue_free()
	_rows.clear()

	var definitions := ChallengeTracker.get_definitions_for_floor(floor_id)
	if definitions.size() != ROW_RECTS.size():
		push_warning(
			"Challenge panel has %d definitions for floor '%s'; it has %d fixed row slots."
			% [definitions.size(), floor_id, ROW_RECTS.size()]
		)
	var shard_total := ChallengeTracker.get_level_shard_total(floor_id)
	var display_count := mini(definitions.size(), ROW_RECTS.size())
	for index in range(display_count):
		var definition := definitions[index]
		var id := String(definition.get("id", ""))
		if id.is_empty():
			push_warning("Skipping challenge without an id for floor '%s'." % floor_id)
			continue
		var saved_record := ChallengeTracker.get_challenge_record(floor_id, id)
		var row := _make_row(definition, id, saved_record, shard_total, index)
		_rows.append(row)
		_slots.add_child(row)
		_layout_row(row)

func _make_row(
	definition: Dictionary,
	id: String,
	saved_record: Dictionary,
	shard_total: int,
	index: int
) -> SlotRow:
	var row := SlotRow.new()
	row.name = "Challenge_" + id
	row.challenge_id = id
	row.slot_index = index
	row.completed = bool(saved_record.get("completed", false))
	row.activated.connect(_on_row_activated)
	var initial_selected := selected.has(id)
	row.set_selected_state(
		initial_selected,
		initial_selected or selected.size() < max_selected,
		false
	)
	var row_slot := _fraction_rect_to_pixels(ROW_RECTS[index])
	var row_rect := slot_rect(row_slot.position.x, row_slot.position.y, row_slot.size.x, row_slot.size.y)
	row.position = row_rect.position
	row.size = row_rect.size
	row.image_scale = _display_scale
	row.design_scale = _get_design_scale()
	var switch_center := TOGGLE_CENTERS_FRACTION[index] * IMAGE_SIZE * _display_scale
	var switch_size := Vector2(72.0, 33.0) * _display_scale
	row.switch_rect = Rect2(switch_center - row.position - switch_size * 0.5, switch_size)
	row.update_hit_area()
	row.check_center = ICON_CENTERS_FRACTION[index] * IMAGE_SIZE * _display_scale - row.position \
		+ Vector2(18.0, 22.0) * _display_scale

	var name_label := _make_row_label(
		"Name", String(definition.get("name", "Challenge")), Color("#FFF3D6")
	)
	var description_label := _make_row_label(
		"Description", String(definition.get("description", "")), Color("#F0E3D0")
	)
	var fail_label := _make_row_label(
		"Fail", "Fail: " + String(definition.get("fail_text", "Challenge failed")), Color("#E6A18E")
	)
	var status_label := _make_row_label(
		"Status",
		_status_text(id, saved_record, shard_total),
		Color("#C8B99D")
	)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if row.completed:
		status_label.add_theme_color_override("font_color", Color("#8DE0A0"))
	for label in [name_label, description_label, fail_label, status_label]:
		row.add_child(label)
	_layout_row_labels(row, row_slot, index)
	return row

func _make_row_label(node_name: String, text: String, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.clip_text = true
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("#100817"))
	return label

func _status_text(id: String, saved_record: Dictionary, shard_total: int) -> String:
	if not bool(saved_record.get("completed", false)):
		return "Not tried"
	var best: Variant = saved_record.get("best", 0)
	var detail := ""
	match id:
		"all_shards":
			detail = "%d / %d Shards" % [int(best), shard_total]
		"s_rank_par":
			var whole_seconds := int(maxf(0.0, float(best)))
			detail = "Best %d:%02d" % [floori(float(whole_seconds) / 60.0), whole_seconds % 60]
		"flawless":
			detail = "%d heart%s lost" % [int(best), "" if int(best) == 1 else "s"]
		"no_dash":
			detail = "No dashes used" if int(best) == 0 else "%d dash used" % int(best)
		"hazard_free":
			detail = "No hazards hit" if int(best) == 0 else "%d hazard hit" % int(best)
		_:
			detail = "Completed"
	return "Completed - " + detail

func _update_row_selection(animate: bool) -> void:
	for row in _rows:
		var is_selected := selected.has(row.challenge_id)
		row.set_selected_state(
			is_selected,
			is_selected or selected.size() < max_selected,
			animate
		)

func _on_row_activated(id: String) -> void:
	if selected.has(id):
		selected.erase(id)
	else:
		if max_selected == 1:
			selected.clear()
		elif selected.size() >= max_selected:
			return
		selected.append(id)
	selection_changed.emit(selected.duplicate())
	_update_row_selection(true)

func _on_dim_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
		and event.button_index == MOUSE_BUTTON_LEFT:
		if not is_inside_tree():
			return
		var viewport := get_viewport()
		if viewport:
			viewport.set_input_as_handled()
		AudioManager.play_ui_sound("ui_back")
		close_overlay()

func _on_panel_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		accept_event()

func _play_open_animation() -> void:
	if not is_inside_tree() or _closing:
		return
	var tween := create_tween()
	tween.set_parallel()
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	tween.tween_property(_panel_art, "scale", Vector2.ONE, 0.2) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func close_overlay() -> void:
	if _closing or not is_inside_tree():
		return
	_closing = true
	set_process_unhandled_key_input(false)
	GameState.set_selection(floor_id, selected)
	confirmed.emit(selected.duplicate())
	var tween := create_tween()
	tween.set_parallel()
	tween.tween_property(self, "modulate:a", 0.0, 0.15)
	tween.tween_property(_panel_art, "scale", Vector2.ONE * 0.92, 0.15)
	await tween.finished
	queue_free()

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_inside_tree():
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key_event := event as InputEventKey
	if key_event.keycode != KEY_ESCAPE and not key_event.is_action_pressed("ui_cancel"):
		return
	AudioManager.play_ui_sound("ui_back")
	var viewport := get_viewport()
	if viewport:
		viewport.set_input_as_handled()
	close_overlay()

func _exit_tree() -> void:
	set_process_unhandled_key_input(false)
