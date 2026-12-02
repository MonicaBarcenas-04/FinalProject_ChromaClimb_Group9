extends Area2D
class_name CheckpointGear

signal activated(checkpoint_id: String, position: Vector2)

const DISPLAY_FONT_PATH := "res://assets/fonts/CinzelDecorative-Regular.ttf"

@export var checkpoint_id := "checkpoint"
@export var checkpoint_order := 0
@export var activation_delay := 1.5
@export var gear_offset := Vector2.ZERO
var supporting_platform: Platform
var activated_once := false
var rotation_angle := 0.0
var glow: Polygon2D
var checkpoint_toast: Label
var activation_elapsed := 0.0
var fast_spin := false
@onready var visual := get_node("Visual") as Sprite2D

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	z_index = 4
	if visual.texture != null:
		var gear_scale := 112.0 / float(maxf(
			visual.texture.get_width(),
			visual.texture.get_height()
		))
		visual.scale = Vector2.ONE * gear_scale
	_setup_checkpoint_effects()

func _process(delta: float) -> void:
	var speed := 15.0 if not fast_spin else 180.0
	rotation_angle += deg_to_rad(speed) * delta
	visual.rotation = rotation_angle
	if is_instance_valid(glow):
		var low_alpha := 0.18 if not activated_once else 0.28
		var high_alpha := 0.26 if not activated_once else 0.38
		glow.modulate.a = lerpf(low_alpha, high_alpha, (sin(Time.get_ticks_msec() * 0.00314159) + 1.0) * 0.5)
	if fast_spin:
		activation_elapsed += delta
		if activation_elapsed >= 0.55:
			fast_spin = false
			rotation_angle = 0.0

func get_visual_size() -> Vector2:
	if visual.texture == null:
		return Vector2.ZERO
	var texture_image := visual.texture.get_image()
	if texture_image != null and not texture_image.is_empty():
		var visible_rect := texture_image.get_used_rect()
		if visible_rect.size != Vector2i.ZERO:
			return Vector2(visible_rect.size) * visual.scale.abs()
	return Vector2(visual.texture.get_size()) * visual.scale.abs()

func _setup_checkpoint_effects() -> void:
	glow = Polygon2D.new()
	glow.name = "CheckpointGlow"
	glow.color = Color(1.0, 0.72, 0.20, 0.22)
	var glow_points: PackedVector2Array = []
	for i in range(32):
		var angle := TAU * float(i) / 32.0
		glow_points.append(Vector2(cos(angle), sin(angle)) * 70.0)
	glow.polygon = glow_points
	glow.z_index = -1
	add_child(glow)

func _on_body_entered(body: Node2D) -> void:
	if body.get_meta("kind", "") == "player" and not activated_once:
		activated_once = true
		fast_spin = true
		activation_elapsed = 0.0
		_show_checkpoint_toast()
		if body.has_method("restore_heart"):
			body.call("restore_heart")
		AudioManager.play_sfx("checkpoint")
		UIDiagnostics.debug_log("CHECKPOINT TOUCH node=%s groups=%s completion_call=none" % [
			name, str(get_groups())
		])
		if activation_delay > 0.0:
			await get_tree().create_timer(activation_delay).timeout
			if not is_inside_tree():
				return
		activated.emit(checkpoint_id, global_position + Vector2(0, 42))

func _show_checkpoint_toast() -> void:
	checkpoint_toast = Label.new()
	checkpoint_toast.name = "CheckpointToast"
	checkpoint_toast.text = "CHECKPOINT"
	checkpoint_toast.position = Vector2(-200.0, -156.0)
	checkpoint_toast.size = Vector2(400.0, 58.0)
	checkpoint_toast.pivot_offset = checkpoint_toast.size * 0.5
	checkpoint_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	checkpoint_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	checkpoint_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	checkpoint_toast.add_theme_color_override("font_color", Color("#FFE9A8"))
	checkpoint_toast.add_theme_color_override("font_outline_color", Color("#2A0E4D"))
	checkpoint_toast.add_theme_color_override("font_shadow_color", Color("#2A0E4D80"))
	checkpoint_toast.add_theme_constant_override("outline_size", 4)
	checkpoint_toast.add_theme_constant_override("shadow_offset_x", 0)
	checkpoint_toast.add_theme_constant_override("shadow_offset_y", 3)
	var font := load(DISPLAY_FONT_PATH) as Font
	if font == null:
		push_error("Checkpoint toast font is missing: " + DISPLAY_FONT_PATH)
		return
	var font_variation := FontVariation.new()
	font_variation.base_font = font
	font_variation.variation_embolden = 0.7
	checkpoint_toast.add_theme_font_override("font", font_variation)
	checkpoint_toast.add_theme_font_size_override("font_size", 32)
	checkpoint_toast.scale = Vector2(0.8, 0.8)
	checkpoint_toast.z_index = 20
	add_child(checkpoint_toast)
	UIDiagnostics.debug_log("CHECKPOINT TOAST FONT %s" % DISPLAY_FONT_PATH)
	var tween := create_tween()
	tween.tween_property(checkpoint_toast, "scale", Vector2(1.06, 1.06), 0.18) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(checkpoint_toast, "scale", Vector2.ONE, 0.06)
	tween.tween_interval(0.65)
	tween.tween_property(checkpoint_toast, "modulate:a", 0.0, 0.35)
	tween.tween_callback(checkpoint_toast.queue_free)

