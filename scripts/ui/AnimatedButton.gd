extends Button
class_name AnimatedButton

signal action_requested

@export var hover_scale := 1.08
@export var press_scale := 0.94
@export var anim_time := 0.12
@export var enable_idle_pulse := false
@export var text_only := false
@export var text_hover_color := TEXT_HOVER_COLOR
@export var focus_on_entrance := false
@export var preserve_disabled_on_entrance := false

const HOVER_MODULATE := Color(1.15, 1.1, 1.0)
const TEXT_HOVER_COLOR := Color("#FFD36B")
const ENTRANCE_DISTANCE := 24.0
const ENTRANCE_TIME := 0.35
const ACTION_DELAY := 0.12
const FOCUS_NAV_ACTIONS: Array[StringName] = [
	&"ui_up",
	&"ui_down",
	&"ui_left",
	&"ui_right",
	&"ui_focus_next",
	&"ui_focus_prev",
]

var _tween: Tween
var _entrance_tween: Tween
var _action_tween: Tween
var _underline: ColorRect
var _base_text_color := Color.WHITE
var _base_scale := Vector2.ONE
var _base_modulate := Color.WHITE
var _normal_style: StyleBox
var _focus_style: StyleBox
var _pressed_style: StyleBox
var _hovered := false
var _focused := false
var _pressed := false
var _focus_visible := false
var _mouse_inside := false
var _action_fired := false
var _entrance_played := false
var _base_offset_top := 0.0
var _base_offset_bottom := 0.0
var _disabled_before_ready := false

func _ready() -> void:
	_disabled_before_ready = disabled
	_base_scale = scale
	_base_modulate = modulate
	_normal_style = get_theme_stylebox("normal")
	_focus_style = get_theme_stylebox("focus")
	_pressed_style = get_theme_stylebox("pressed")
	pivot_offset = size * 0.5
	resized.connect(_on_resized)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)
	pressed.connect(_on_pressed)
	_hovered = _pointer_is_over_button()
	_focused = has_focus()
	_focus_visible = false
	disabled = true
	modulate.a = 0.0
	_apply_focus_style()
	if text_only:
		_base_text_color = get_theme_color("font_color")
		_underline = ColorRect.new()
		_underline.name = "HoverUnderline"
		_underline.color = TEXT_HOVER_COLOR
		_underline.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_underline.set_anchors_preset(Control.PRESET_TOP_LEFT)
		add_child(_underline)
		_update_underline_layout()
	call_deferred("_sync_focus_glow")

func play_entrance(delay: float) -> void:
	if _entrance_played:
		return
	_entrance_played = true
	_base_offset_top = offset_top
	_base_offset_bottom = offset_bottom
	_kill_tween(_entrance_tween)
	disabled = true
	modulate.a = 0.0
	var top_offset := offset_top
	var bottom_offset := offset_bottom
	offset_top = top_offset + ENTRANCE_DISTANCE
	offset_bottom = bottom_offset + ENTRANCE_DISTANCE
	_entrance_tween = create_tween()
	_entrance_tween.tween_interval(delay)
	_entrance_tween.set_parallel()
	_entrance_tween.tween_property(self, "offset_top", top_offset, ENTRANCE_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_entrance_tween.tween_property(self, "offset_bottom", bottom_offset, ENTRANCE_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_entrance_tween.tween_property(self, "modulate:a", _base_modulate.a, ENTRANCE_TIME)
	_entrance_tween.chain().tween_callback(_finish_entrance)

func _finish_entrance() -> void:
	disabled = _disabled_before_ready if preserve_disabled_on_entrance else false
	if focus_on_entrance:
		grab_focus()
	_refresh_interaction_flags()
	_apply_visual_state()
	call_deferred("_sync_focus_glow")

func reset_action_state() -> void:
	_kill_tween(_action_tween)
	_kill_tween(_entrance_tween)
	_kill_tween(_tween)
	_action_fired = false
	_pressed = false
	disabled = false
	if _entrance_played:
		offset_top = _base_offset_top
		offset_bottom = _base_offset_bottom
	scale = _base_scale
	modulate = _base_modulate
	if _underline != null:
		_underline.scale.x = 0.0
	_refresh_interaction_flags()
	_apply_visual_state()
	call_deferred("_sync_focus_glow")

func stop_all_animations() -> void:
	_kill_tween(_tween)
	_kill_tween(_entrance_tween)
	_kill_tween(_action_tween)
	_tween = null
	_entrance_tween = null
	_action_tween = null

func _input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		_focus_visible = false
		_refresh_interaction_flags()
		_apply_visual_state()
		call_deferred("_sync_focus_glow")
		return
	if _is_focus_navigation_input(event):
		_focus_visible = false
		_refresh_interaction_flags()
		_apply_visual_state()
		call_deferred("_show_focus_after_navigation")

func _show_focus_after_navigation() -> void:
	_focused = has_focus()
	_focus_visible = _focused and not disabled
	_refresh_interaction_flags()
	_apply_visual_state()
	_sync_focus_glow()

func _is_focus_navigation_input(event: InputEvent) -> bool:
	for action in FOCUS_NAV_ACTIONS:
		if event.is_action_pressed(action):
			return true
	return false

func _on_resized() -> void:
	pivot_offset = size * 0.5
	_update_underline_layout()

func _update_underline_layout() -> void:
	if _underline == null:
		return
	var font := get_theme_font("font")
	var font_size := get_theme_font_size("font_size")
	var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var underline_width := minf(size.x, text_width + 8.0)
	_underline.size = Vector2(underline_width, 2.0)
	_underline.position = Vector2((size.x - underline_width) * 0.5, (size.y + font_size) * 0.5 + 2.0)
	_underline.pivot_offset = _underline.size * 0.5

func _on_mouse_entered() -> void:
	_mouse_inside = true
	_focus_visible = false
	_refresh_interaction_flags()
	_apply_visual_state()
	call_deferred("_sync_focus_glow")
	_play_hover_sound()

func _on_mouse_exited() -> void:
	_mouse_inside = false
	_refresh_interaction_flags()
	_apply_visual_state()
	call_deferred("_sync_focus_glow")

func _on_focus_entered() -> void:
	_focused = true
	_refresh_interaction_flags()
	_apply_visual_state()
	call_deferred("_sync_focus_glow")
	_play_hover_sound()

func _on_focus_exited() -> void:
	_focused = false
	_focus_visible = false
	_refresh_interaction_flags()
	_apply_visual_state()
	call_deferred("_sync_focus_glow")

func _on_button_down() -> void:
	_pressed = true
	_apply_visual_state()

func _on_button_up() -> void:
	_pressed = false
	_apply_visual_state()

func _on_pressed() -> void:
	if _action_fired:
		return
	_action_fired = true
	disabled = true
	_pressed = false
	_apply_visual_state()
	_kill_tween(_action_tween)
	_action_tween = create_tween()
	_action_tween.tween_interval(ACTION_DELAY)
	_action_tween.tween_callback(func() -> void:
		action_requested.emit()
	)

func _refresh_interaction_flags() -> void:
	_focused = has_focus()
	_hovered = not disabled and (_mouse_inside or is_hovered() or _pointer_is_over_button())
	if not _focused:
		_focus_visible = false

func _pointer_is_over_button() -> bool:
	return is_inside_tree() and is_visible_in_tree() and get_global_rect().has_point(get_global_mouse_position())

func _apply_visual_state() -> void:
	_apply_focus_style()
	add_theme_stylebox_override("pressed", _pressed_style if _pressed else _normal_style)
	if text_only:
		var text_active := not disabled and (_hovered or (_focused and _focus_visible))
		add_theme_color_override("font_color", text_hover_color if text_active else _base_text_color)
	if disabled:
		call_deferred("_sync_focus_glow")
		return
	var target_scale := _base_scale
	var target_modulate := _base_modulate
	var target_state := "IDLE"
	if _pressed:
		target_state = "PRESSED"
		target_scale = _base_scale * 0.96
		target_modulate = _base_modulate * HOVER_MODULATE
	elif _hovered or (_focused and _focus_visible):
		target_state = "HOVER"
		target_scale = _base_scale * 1.05
		target_modulate = _base_modulate * HOVER_MODULATE
	_kill_tween(_tween)
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "scale", target_scale, anim_time) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate", target_modulate, anim_time) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _underline != null:
		_tween.tween_property(_underline, "scale:x", 1.0 if target_state != "IDLE" else 0.0, 0.15) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	call_deferred("_sync_focus_glow")

func _apply_focus_style() -> void:
	if _normal_style == null or _focus_style == null:
		return
	var show_focus_style := not disabled and _focused and _focus_visible
	add_theme_stylebox_override("focus", _focus_style if show_focus_style else _normal_style)

func _sync_focus_glow() -> void:
	var glow := get_node_or_null("FocusGlow") as Control
	if glow == null:
		return
	glow.visible = not disabled and (_hovered or (_focused and _focus_visible))

func _play_hover_sound() -> void:
	pass

func _kill_tween(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
