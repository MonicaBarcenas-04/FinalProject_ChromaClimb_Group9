extends Control

const MAX_SCALE := 1.0
const INNER_INSETS := Vector4(120.0 / 850.0, 198.0 / 900.0, 105.0 / 850.0, 250.0 / 900.0)
const MENU_BAR_ART_RECT := Rect2(200.0, 701.0, 368.0, 41.0)

@export var main_menu_offset := Vector2.ZERO
@export var frame_path := NodePath("Shell/Frame")
@export var content_margin_path := NodePath("ContentRoot/ContentMargin")
@export var main_menu_bar_path := NodePath("ContentRoot/MainMenuBar")

func _ready() -> void:
	pivot_offset = Vector2(960.0, 540.0)
	_configure_frame_areas()
	get_viewport().size_changed.connect(_fit_design)
	_fit_design()

func _configure_frame_areas() -> void:
	var frame := get_node_or_null(frame_path) as TextureRect
	if frame == null:
		push_error("Settings is missing its frame at %s" % String(frame_path))
		return
	var frame_size := frame.size
	var content := get_node_or_null(content_margin_path) as MarginContainer
	if content == null:
		push_error("Settings is missing its content container at %s" % String(content_margin_path))
	else:
		content.add_theme_constant_override("margin_left", roundi(frame_size.x * INNER_INSETS.x))
		content.add_theme_constant_override("margin_top", roundi(frame_size.y * INNER_INSETS.y))
		content.add_theme_constant_override("margin_right", roundi(frame_size.x * INNER_INSETS.z))
		content.add_theme_constant_override("margin_bottom", roundi(frame_size.y * INNER_INSETS.w))
	var main_menu_bar := get_node_or_null(main_menu_bar_path) as Control
	if main_menu_bar == null:
		push_error("Settings is missing its Main Menu bar at %s" % String(main_menu_bar_path))
		return
	if frame.texture == null:
		push_error("Settings frame texture is missing at %s" % String(frame_path))
		return
	var art_size := frame.texture.get_size()
	if art_size.x <= 0.0 or art_size.y <= 0.0:
		push_error("Settings frame texture has invalid dimensions at %s" % String(frame_path))
		return
	var bar_position_uv := MENU_BAR_ART_RECT.position / art_size
	var bar_size_uv := MENU_BAR_ART_RECT.size / art_size
	main_menu_bar.position = frame_size * bar_position_uv + main_menu_offset
	main_menu_bar.size = frame_size * bar_size_uv

func _fit_design() -> void:
	var viewport_size := get_viewport_rect().size
	var fit := minf(minf(MAX_SCALE, viewport_size.x / 1920.0), viewport_size.y / 1080.0)
	scale = Vector2.ONE * maxf(0.1, fit)
