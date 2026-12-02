extends Area2D
class_name LevelExitPortal

signal finish_completed

const DISPLAY_FONT_PATH := "res://assets/fonts/CinzelDecorative-Regular.ttf"

@export var level_complete_hold := 1.5
@export var portal_offset := Vector2.ZERO

@onready var completion_label := $MessageLayer/LevelComplete as Label

var is_finishing := false
var _message_shown := false

func _ready() -> void:
	position += portal_offset
	body_entered.connect(_on_body_entered)
	_configure_completion_label()
	get_viewport().size_changed.connect(_on_viewport_size_changed)

func run_finish_sequence(player: CharacterBody2D) -> void:
	if is_finishing:
		return
	is_finishing = true

	var walk_direction := signf(global_position.x - player.global_position.x)
	if is_zero_approx(walk_direction):
		walk_direction = 1.0
	player.velocity = Vector2(walk_direction * ChromaPlayer.MOVE_SPEED, 0.0)
	var enter_tween := create_tween()
	enter_tween.set_parallel(true)
	enter_tween.tween_property(
		player,
		"global_position",
		Vector2(global_position.x, player.global_position.y),
		0.4
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	enter_tween.tween_property(player, "modulate:a", 0.0, 0.4)
	await enter_tween.finished
	player.velocity = Vector2.ZERO

	var portal_flash := _create_finish_overlay(
		"PortalFlash",
		99,
		Color(1.0, 1.0, 1.0, 0.0)
	)
	var portal_transform := get_global_transform_with_canvas()
	var portal_screen_size := Vector2(150.0, 200.0) * portal_transform.get_scale()
	portal_flash.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	portal_flash.position = portal_transform.origin - portal_screen_size * 0.5
	portal_flash.size = portal_screen_size
	var flash_tween := create_tween()
	flash_tween.tween_property(portal_flash, "color:a", 1.0, 0.25)
	flash_tween.tween_property(portal_flash, "color:a", 0.0, 0.25)
	await flash_tween.finished
	(portal_flash.get_parent() as CanvasLayer).queue_free()

	var label_tween := show_level_complete()
	await label_tween.finished
	if level_complete_hold > 0.0:
		await get_tree().create_timer(level_complete_hold).timeout

	var fade_to_black := _create_finish_overlay(
		"FinishFade",
		101,
		Color(0.0, 0.0, 0.0, 0.0)
	)
	var fade_tween := create_tween()
	fade_tween.set_parallel(true)
	fade_tween.tween_property(fade_to_black, "color:a", 1.0, 0.4)
	fade_tween.tween_property(completion_label, "modulate:a", 0.0, 0.4)
	await fade_tween.finished
	finish_completed.emit()

func show_level_complete() -> Tween:
	if _message_shown:
		return create_tween()
	_message_shown = true
	completion_label.visible = true
	completion_label.modulate = Color.WHITE
	completion_label.modulate.a = 0.0
	completion_label.scale = Vector2.ONE * 0.8
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(completion_label, "modulate:a", 1.0, 0.4)
	tween.tween_property(completion_label, "scale", Vector2.ONE, 0.4) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return tween

func fade_level_complete(duration: float) -> Tween:
	var tween := create_tween()
	tween.tween_property(completion_label, "modulate:a", 0.0, duration)
	return tween

func _create_finish_overlay(name: String, layer: int, overlay_color: Color) -> ColorRect:
	var canvas := CanvasLayer.new()
	canvas.name = name + "Layer"
	canvas.layer = layer
	add_child(canvas)
	var overlay := ColorRect.new()
	overlay.name = name
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.color = overlay_color
	canvas.add_child(overlay)
	return overlay

func _configure_completion_label() -> void:
	var font := load(DISPLAY_FONT_PATH) as Font
	completion_label.text = "LEVEL COMPLETE"
	completion_label.anchor_left = 0.0
	completion_label.anchor_right = 1.0
	completion_label.anchor_top = 0.35
	completion_label.anchor_bottom = 0.35
	completion_label.offset_left = 32.0
	completion_label.offset_right = -32.0
	completion_label.offset_top = -60.0
	completion_label.offset_bottom = 60.0
	completion_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	completion_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	completion_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	completion_label.clip_text = true
	completion_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font != null:
		var font_variation := FontVariation.new()
		font_variation.base_font = font
		font_variation.variation_embolden = 0.7
		completion_label.add_theme_font_override("font", font_variation)
	completion_label.add_theme_color_override("font_color", Color("#FFE9A8"))
	completion_label.add_theme_color_override("font_outline_color", Color("#2A0E4D"))
	completion_label.add_theme_color_override("font_shadow_color", Color("#2A0E4D80"))
	completion_label.add_theme_constant_override("outline_size", 4)
	completion_label.add_theme_constant_override("shadow_offset_x", 0)
	completion_label.add_theme_constant_override("shadow_offset_y", 3)
	completion_label.visible = false
	_on_viewport_size_changed()

func _on_viewport_size_changed() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	completion_label.pivot_offset = Vector2((viewport_size.x - 64.0) * 0.5, 60.0)
	_fit_label_font()

func _fit_label_font() -> void:
	var font := completion_label.get_theme_font("font")
	var available_width := get_viewport().get_visible_rect().size.x - 96.0
	for size in range(56, 27, -1):
		completion_label.add_theme_font_size_override("font_size", size)
		var text_width := font.get_string_size(completion_label.text, HORIZONTAL_ALIGNMENT_CENTER, -1, size).x
		if text_width <= available_width:
			return
	completion_label.add_theme_font_size_override("font_size", 28)

func _on_body_entered(body: Node2D) -> void:
	if is_finishing or body.get_meta("kind", "") != "player":
		return
	var level := get_parent()
	if level == null or not level.has_method("complete_level"):
		push_error("LevelExitPortal requires a parent with complete_level().")
		return
	is_finishing = true
	set_deferred("monitoring", false)
	level.call("complete_level", self)
