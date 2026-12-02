extends Node2D
class_name TowerBackdrop

@export var area_name := "gearworks"
@export var gearworks_color := Color("#2A1A12")
@export var floor_2_color := Color("#111337")
@export var floor_3_color := Color("#171741")
@export var floor_4_color := Color("#17133C")
@export var floor_5_color := Color("#160D3A")
@export_range(0.0, 1.0, 0.01) var floor1_dim_alpha := 0.55
@export_range(0.0, 1.0, 0.01) var floor2_dim_alpha := 0.48
@export_range(1.0, 1.2, 0.01) var floor2_cover_scale := 1.14
@export_range(0.0, 1.0, 0.01) var bg_overlay_alpha := 0.50
@export_range(0.0, 0.5, 0.01) var bg_vignette_alpha := 0.25
@export_range(0.0, 1.0, 0.01) var floor4_dim_alpha := 0.52
@export_range(1.0, 1.2, 0.01) var floor4_cover_scale := 1.14

const FLOOR1_PARALLAX_SCALE := 0.1
const FLOOR1_CLIMB_HEIGHT := 60.0 * 64.0
const FLOOR2_PARALLAX_SCALE := 0.1
const FLOOR4_PARALLAX_SCALE := 0.1
const FLOOR5_PARALLAX_SCALE := 0.1

var floor1_image: TextureRect
var floor1_camera_origin_y := 0.0
var floor1_camera_origin_set := false
var floor1_background_origin_y := 0.0
var floor1_background_scroll_range := 0.0
var floor2_image: TextureRect
var floor2_background_root: Control
var floor2_climb_distance := 0.0
var floor2_camera_origin_y := 0.0
var floor2_camera_origin_set := false
var floor2_background_origin_y := 0.0
var floor2_background_scroll_range := 0.0
var floor3_image: TextureRect
var floor3_background_root: Control
var floor3_climb_distance := 0.0
var floor3_camera_origin_y := 0.0
var floor3_camera_origin_set := false
var floor3_background_scroll_range := 0.0
var floor4_image: TextureRect
var floor4_background_root: Control
var floor4_climb_distance := 0.0
var floor4_camera_origin_y := 0.0
var floor4_camera_origin_set := false
var floor4_background_scroll_range := 0.0
var floor5_image: TextureRect
var floor5_background_root: Control
var floor5_climb_distance := 0.0
var floor5_camera_origin_y := 0.0
var floor5_camera_origin_set := false
var floor5_background_scroll_range := 0.0

func _ready() -> void:
	var is_training := area_name == "training"
	var is_floor_1 := area_name == "gearworks" or area_name == "floor_1"
	(get_node("TrainingBackground") as CanvasLayer).visible = is_training
	(get_node("Floor1Background") as CanvasLayer).visible = is_floor_1
	for node_name in ["Background", "LeftShade", "RightShade", "CenterShade", "LeftWall", "RightWall", "Pattern"]:
		(get_node(node_name) as CanvasItem).visible = not is_training and not is_floor_1
	var background := get_node("Background") as Polygon2D
	match area_name:
		"floor_2":
			background.color = floor_2_color
		"floor_3":
			background.color = floor_3_color
		"floor_4":
			background.color = floor_4_color
		"floor_5":
			background.color = floor_5_color
		_:
			background.color = gearworks_color
	(get_node("Stars") as Sprite2D).visible = area_name in ["floor_2", "floor_3", "floor_4", "floor_5"]
	(get_node("ApexDial") as Sprite2D).visible = area_name == "floor_5"
	if is_floor_1:
		_configure_floor1_background()

func _process(_delta: float) -> void:
	_update_floor2_background_scroll()
	_update_floor3_background_scroll()
	_update_floor4_background_scroll()
	_update_floor5_background_scroll()
	if not is_instance_valid(floor1_image):
		return
	var camera := get_viewport().get_camera_2d()
	if not is_instance_valid(camera):
		return
	var camera_y := camera.get_screen_center_position().y
	if not floor1_camera_origin_set:
		floor1_camera_origin_y = camera_y
		floor1_camera_origin_set = true
	var scroll := clampf(
		(floor1_camera_origin_y - camera_y) * FLOOR1_PARALLAX_SCALE,
		0.0,
		floor1_background_scroll_range
	)
	floor1_image.position.y = floor1_background_origin_y + scroll

func configure_floor2_background(texture_path: String, climb_distance: float) -> void:
	if area_name != "floor_2":
		return
	if texture_path.is_empty():
		push_error("Floor 2 background path is empty.")
		return
	var texture := load(texture_path) as Texture2D
	if texture == null:
		push_error("Could not load Floor 2 background texture: %s" % texture_path)
		return

	_hide_floor2_world_backdrop()
	floor2_climb_distance = maxf(0.0, climb_distance)
	var background_layer := CanvasLayer.new()
	background_layer.name = "Floor2Background"
	background_layer.layer = -10
	background_layer.follow_viewport_enabled = false
	add_child(background_layer)

	floor2_background_root = Control.new()
	floor2_background_root.name = "Viewport"
	floor2_background_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	floor2_background_root.clip_contents = true
	floor2_background_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background_layer.add_child(floor2_background_root)

	floor2_image = TextureRect.new()
	floor2_image.name = "Image"
	floor2_image.texture = texture
	floor2_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor2_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	floor2_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	floor2_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor2_image.material = _create_floor2_background_material()
	floor2_background_root.add_child(floor2_image)

	var dim_overlay := ColorRect.new()
	dim_overlay.name = "DimOverlay"
	dim_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_overlay.color = Color("#0B0620", floor2_dim_alpha)
	dim_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor2_background_root.add_child(dim_overlay)

	floor2_background_root.resized.connect(_update_floor2_background_layout)
	_update_floor2_background_layout()

func _hide_floor2_world_backdrop() -> void:
	for node_name in [
		"Background", "LeftShade", "RightShade", "CenterShade",
		"LeftWall", "RightWall", "Pattern", "Stars"
	]:
		var backdrop_node := get_node_or_null(node_name) as CanvasItem
		if is_instance_valid(backdrop_node):
			backdrop_node.visible = false

func configure_floor3_background(texture: Texture2D, climb_distance: float) -> void:
	if area_name != "floor_3":
		return
	if texture == null:
		push_error("Floor 3 background texture is missing: res://pics/Celestial_Sky_Palace_Ruins.png")
		return
	_hide_floor3_world_backdrop()
	floor3_climb_distance = maxf(0.0, climb_distance)
	var background_layer := CanvasLayer.new()
	background_layer.name = "Floor3BackgroundLayer"
	background_layer.layer = -10
	background_layer.follow_viewport_enabled = false
	add_child(background_layer)
	floor3_background_root = Control.new()
	floor3_background_root.name = "Viewport"
	floor3_background_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	floor3_background_root.clip_contents = true
	floor3_background_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background_layer.add_child(floor3_background_root)
	floor3_image = TextureRect.new()
	floor3_image.name = "SkyPalaceImage"
	floor3_image.texture = texture
	floor3_image.modulate = Color.WHITE
	floor3_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor3_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	floor3_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	floor3_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor3_background_root.add_child(floor3_image)
	var dim_overlay := ColorRect.new()
	dim_overlay.name = "TwilightOverlay"
	dim_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_overlay.color = Color("#1B1040", bg_overlay_alpha)
	dim_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor3_background_root.add_child(dim_overlay)
	var vignette := ColorRect.new()
	vignette.name = "VignetteOverlay"
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.color = Color.WHITE
	vignette.material = _create_floor3_vignette_material()
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor3_background_root.add_child(vignette)
	floor3_background_root.resized.connect(_update_floor3_background_layout)
	_update_floor3_background_layout()

func _hide_floor3_world_backdrop() -> void:
	for node_name in [
		"Background", "LeftShade", "RightShade", "CenterShade",
		"LeftWall", "RightWall", "Pattern", "Stars", "ApexDial"
	]:
		var backdrop_node := get_node_or_null(node_name)
		if is_instance_valid(backdrop_node):
			backdrop_node.queue_free()

func configure_floor4_background(texture_path: String, climb_distance: float) -> void:
	if area_name != "floor_4":
		return
	if texture_path.is_empty():
		push_error("Floor 4 background path is empty; keeping the existing Floor 4 backdrop.")
		return
	var texture := load(texture_path) as Texture2D
	if texture == null:
		push_error("Could not load Floor 4 background texture '%s'; keeping the existing Floor 4 backdrop." % texture_path)
		return
	_hide_floor4_world_backdrop()
	floor4_climb_distance = maxf(0.0, climb_distance)
	var background_layer := CanvasLayer.new()
	background_layer.name = "Floor4BackgroundLayer"
	background_layer.layer = -10
	background_layer.follow_viewport_enabled = false
	add_child(background_layer)
	floor4_background_root = Control.new()
	floor4_background_root.name = "Viewport"
	floor4_background_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	floor4_background_root.clip_contents = true
	floor4_background_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background_layer.add_child(floor4_background_root)
	floor4_image = TextureRect.new()
	floor4_image.name = "ChimeChamberImage"
	floor4_image.texture = texture
	floor4_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor4_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	floor4_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	floor4_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor4_image.material = _create_floor4_background_material()
	floor4_background_root.add_child(floor4_image)
	var dim_overlay := ColorRect.new()
	dim_overlay.name = "DimOverlay"
	dim_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_overlay.color = Color("#0B0620", floor4_dim_alpha)
	dim_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor4_background_root.add_child(dim_overlay)
	floor4_background_root.resized.connect(_update_floor4_background_layout)
	_update_floor4_background_layout()

func _hide_floor4_world_backdrop() -> void:
	for node_name in [
		"Background", "LeftShade", "RightShade", "CenterShade",
		"LeftWall", "RightWall", "Pattern", "Stars", "ApexDial"
	]:
		var backdrop_node := get_node_or_null(node_name) as CanvasItem
		if is_instance_valid(backdrop_node):
			backdrop_node.visible = false

func configure_floor5_background(
	texture_path: String,
	climb_distance: float,
	texture_override: Texture2D = null
) -> void:
	if area_name != "floor_5":
		return
	var texture := texture_override
	if texture == null and not texture_path.is_empty():
		texture = load(texture_path) as Texture2D
	if texture == null:
		push_error("Could not load Floor 5 background texture: %s" % texture_path)
		return
	_hide_floor5_world_backdrop()
	floor5_climb_distance = maxf(0.0, climb_distance)
	var background_layer := CanvasLayer.new()
	background_layer.name = "Floor5BackgroundLayer"
	background_layer.layer = -10
	background_layer.follow_viewport_enabled = false
	add_child(background_layer)
	floor5_background_root = Control.new()
	floor5_background_root.name = "Viewport"
	floor5_background_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	floor5_background_root.clip_contents = true
	floor5_background_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background_layer.add_child(floor5_background_root)
	floor5_image = TextureRect.new()
	floor5_image.name = "AstralRuinsImage"
	floor5_image.texture = texture
	floor5_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	floor5_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor5_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	floor5_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	floor5_image.modulate = Color(0.9, 0.9, 0.95, 1.0)
	floor5_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor5_background_root.add_child(floor5_image)
	floor5_background_root.resized.connect(_update_floor5_background_layout)
	_update_floor5_background_layout()

func _hide_floor5_world_backdrop() -> void:
	for node_name in [
		"Background", "LeftShade", "RightShade", "CenterShade",
		"LeftWall", "RightWall", "Pattern", "Stars", "ApexDial",
		"TrainingBackground", "Floor1Background"
	]:
		var backdrop_node := get_node_or_null(node_name)
		if backdrop_node is CanvasItem:
			(backdrop_node as CanvasItem).visible = false
		if is_instance_valid(backdrop_node):
			backdrop_node.queue_free()

func _update_floor4_background_layout() -> void:
	if not is_instance_valid(floor4_image) or not is_instance_valid(floor4_background_root):
		return
	var viewport_size := floor4_background_root.size
	var texture_size := floor4_image.texture.get_size()
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0 or texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return
	var cover_scale := maxf(
		viewport_size.x / texture_size.x,
		viewport_size.y / texture_size.y
	) * floor4_cover_scale
	var image_size := texture_size * cover_scale
	floor4_image.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	floor4_image.size = image_size
	# Anchor at the top initially; the source image's bottom ledge starts below the viewport.
	floor4_image.position = Vector2((viewport_size.x - image_size.x) * 0.5, 0.0)
	floor4_background_scroll_range = minf(
		floor4_climb_distance * FLOOR4_PARALLAX_SCALE,
		maxf(0.0, image_size.y - viewport_size.y)
	)
	floor4_camera_origin_set = false

func _update_floor4_background_scroll() -> void:
	if not is_instance_valid(floor4_image):
		return
	var camera := get_viewport().get_camera_2d()
	if not is_instance_valid(camera):
		return
	var camera_y := camera.get_screen_center_position().y
	if not floor4_camera_origin_set:
		floor4_camera_origin_y = camera_y
		floor4_camera_origin_set = true
	var scroll := clampf(
		(floor4_camera_origin_y - camera_y) * FLOOR4_PARALLAX_SCALE,
		0.0,
		floor4_background_scroll_range
	)
	floor4_image.position.y = -scroll

func _update_floor5_background_layout() -> void:
	if not is_instance_valid(floor5_image) or not is_instance_valid(floor5_background_root):
		return
	var viewport_size := floor5_background_root.size
	var texture_size := floor5_image.texture.get_size()
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0 or texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return
	floor5_background_scroll_range = floor5_climb_distance * FLOOR5_PARALLAX_SCALE
	var image_height := viewport_size.y + floor5_background_scroll_range
	var cover_scale := maxf(viewport_size.x / texture_size.x, image_height / texture_size.y)
	var image_size := texture_size * cover_scale
	floor5_background_scroll_range = minf(
		floor5_background_scroll_range,
		maxf(0.0, image_size.y - viewport_size.y)
	)
	floor5_image.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	floor5_image.size = image_size
	# The image extends by the full parallax range above the viewport, so the
	# viewport remains covered from the first frame through the final scroll.
	floor5_image.position = Vector2((viewport_size.x - image_size.x) * 0.5, -floor5_background_scroll_range)
	floor5_camera_origin_set = false

func _update_floor5_background_scroll() -> void:
	if not is_instance_valid(floor5_image):
		return
	var camera := get_viewport().get_camera_2d()
	if not is_instance_valid(camera):
		return
	var camera_y := camera.get_screen_center_position().y
	if not floor5_camera_origin_set:
		floor5_camera_origin_y = camera_y
		floor5_camera_origin_set = true
	var scroll := clampf(
		(floor5_camera_origin_y - camera_y) * FLOOR5_PARALLAX_SCALE,
		0.0,
		floor5_background_scroll_range
	)
	floor5_image.position.y = -floor5_background_scroll_range + scroll

func _create_floor4_background_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float desaturation = 0.24;
uniform float brightness = 0.88;
uniform float highlight_dim = 0.72;
uniform float bottom_fade_start = 0.78;

void fragment() {
	vec4 pixel = texture(TEXTURE, UV) * COLOR;
	float luminance = dot(pixel.rgb, vec3(0.299, 0.587, 0.114));
	pixel.rgb = mix(pixel.rgb, vec3(luminance), desaturation);
	float glow_amount = smoothstep(0.48, 0.86, luminance);
	pixel.rgb *= mix(1.0, highlight_dim, glow_amount) * brightness;
	float bottom_amount = smoothstep(bottom_fade_start, 0.94, UV.y);
	pixel.rgb = mix(pixel.rgb, vec3(0.043, 0.024, 0.12), bottom_amount * 0.82);
	pixel.a = 1.0;
	COLOR = pixel;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _update_floor3_background_layout() -> void:
	if not is_instance_valid(floor3_image) or not is_instance_valid(floor3_background_root):
		return
	var viewport_size := floor3_background_root.size
	var texture_size := floor3_image.texture.get_size()
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0 or texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return
	floor3_background_scroll_range = floor3_climb_distance * 0.1
	var cover_scale := maxf(
		viewport_size.x / texture_size.x,
		(viewport_size.y + floor3_background_scroll_range) / texture_size.y
	)
	var image_size := texture_size * cover_scale
	floor3_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	floor3_image.offset_left = (viewport_size.x - image_size.x) * 0.5
	floor3_image.offset_top = 0.0
	floor3_image.offset_right = (image_size.x - viewport_size.x) * 0.5
	floor3_image.offset_bottom = image_size.y - viewport_size.y

func _update_floor3_background_scroll() -> void:
	if not is_instance_valid(floor3_image):
		return
	var active_camera := get_viewport().get_camera_2d()
	if not is_instance_valid(active_camera):
		return
	var camera_y := active_camera.get_screen_center_position().y
	if not floor3_camera_origin_set:
		floor3_camera_origin_y = camera_y
		floor3_camera_origin_set = true
	var scroll := clampf(
		(floor3_camera_origin_y - camera_y) * 0.1,
		0.0,
		floor3_background_scroll_range
	)
	floor3_image.position.y = -scroll

func _create_floor3_vignette_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float vignette_alpha = 0.25;

void fragment() {
	vec2 centered_uv = SCREEN_UV - vec2(0.5);
	float edge_amount = smoothstep(0.14, 0.36, length(centered_uv));
	COLOR = vec4(vec3(0.105, 0.063, 0.251), edge_amount * vignette_alpha);
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("vignette_alpha", bg_vignette_alpha)
	return material

func _update_floor2_background_layout() -> void:
	if not is_instance_valid(floor2_image) or not is_instance_valid(floor2_background_root):
		return
	var viewport_size := floor2_background_root.size
	var texture_size := floor2_image.texture.get_size()
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var cover_scale := maxf(
		viewport_size.x / texture_size.x,
		viewport_size.y / texture_size.y
	) * floor2_cover_scale
	var image_size := texture_size * cover_scale
	floor2_image.size = image_size
	floor2_image.position = (viewport_size - image_size) * 0.5
	floor2_background_origin_y = floor2_image.position.y
	floor2_background_scroll_range = minf(
		floor2_climb_distance * FLOOR2_PARALLAX_SCALE,
		maxf(0.0, (image_size.y - viewport_size.y) * 0.5)
	)

func _update_floor2_background_scroll() -> void:
	if not is_instance_valid(floor2_image):
		return
	var camera := get_viewport().get_camera_2d()
	if not is_instance_valid(camera):
		return
	var camera_y := camera.get_screen_center_position().y
	if not floor2_camera_origin_set:
		floor2_camera_origin_y = camera_y
		floor2_camera_origin_set = true
	var progress := 0.0
	if floor2_climb_distance > 0.0:
		progress = clampf(
			(floor2_camera_origin_y - camera_y) / floor2_climb_distance,
			0.0,
			1.0
		)
	floor2_image.position.y = floor2_background_origin_y - floor2_background_scroll_range * progress

func _configure_floor1_background() -> void:
	var background_layer := get_node("Floor1Background") as CanvasLayer
	var image := get_node("Floor1Background/Image") as TextureRect
	for node_name in [
		"Background", "LeftShade", "RightShade", "CenterShade",
		"LeftWall", "RightWall", "Pattern", "Stars", "ApexDial",
		"TrainingBackground"
	]:
		var old_background := get_node_or_null(node_name)
		if old_background != null:
			old_background.queue_free()
	background_layer.layer = -10
	background_layer.follow_viewport_enabled = false
	image.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.modulate = Color.WHITE
	image.clip_contents = false
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if image.texture == null:
		push_error("Gearworks background texture is missing.")
		return
	var viewport_size := get_viewport_rect().size
	var texture_size := image.texture.get_size()
	var texture_aspect := texture_size.x / texture_size.y
	floor1_background_scroll_range = FLOOR1_CLIMB_HEIGHT * FLOOR1_PARALLAX_SCALE
	var image_height := viewport_size.y + floor1_background_scroll_range
	var image_width := image_height * texture_aspect
	if image_width < viewport_size.x:
		image_width = viewport_size.x
		image_height = image_width / texture_aspect
	image.position = Vector2(
		(viewport_size.x - image_width) * 0.5,
		-floor1_background_scroll_range
	)
	image.size = Vector2(image_width, image_height)
	floor1_image = image
	floor1_background_origin_y = image.position.y
	image.material = _create_floor1_background_material()

	var dim_layer := CanvasLayer.new()
	dim_layer.name = "Floor1DimLayer"
	dim_layer.layer = -9
	add_child(dim_layer)
	var dim := ColorRect.new()
	dim.name = "Floor1DimOverlay"
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color("#0B0620", floor1_dim_alpha)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim_layer.add_child(dim)

func _create_floor1_background_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float desaturation = 0.16;
uniform float contrast = 0.94;

void fragment() {
	vec4 sample_color = texture(TEXTURE, UV) * COLOR;
	float luminance = dot(sample_color.rgb, vec3(0.299, 0.587, 0.114));
	sample_color.rgb = mix(sample_color.rgb, vec3(luminance), desaturation);
	sample_color.rgb = (sample_color.rgb - vec3(0.5)) * contrast + vec3(0.5);
	sample_color.a = 1.0;
	COLOR = sample_color;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _create_floor2_background_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float desaturation = 0.28;
uniform float contrast = 0.94;

void fragment() {
	vec4 sample_color = texture(TEXTURE, UV) * COLOR;
	float luminance = dot(sample_color.rgb, vec3(0.299, 0.587, 0.114));
	sample_color.rgb = mix(sample_color.rgb, vec3(luminance), desaturation);
	sample_color.rgb = (sample_color.rgb - vec3(0.5)) * contrast + vec3(0.5);
	sample_color.a = 1.0;
	COLOR = sample_color;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material
