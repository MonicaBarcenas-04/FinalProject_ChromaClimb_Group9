extends Node2D
class_name UmbraTide

const TILE_SIZE := 64.0
const FLAME_TEXTURE := preload("res://pics/hazards/umbra_flame.png")
const FLAME_SCALE := 0.5
const FLAME_OVERLAP := 0.25
const FLAME_BODY_DEPTH := 840.0 + 8192.0
const PLAYABLE_HALF_WIDTH := 1800.0

@export_range(0.1, 2.0, 0.01) var umbra_speed := 0.45
@export var start_y := 1600.0
@export var reset_checkpoint_offset_tiles := 8.0

var rising := false
var checkpoints_reached := 0
var checkpoint_top_y := INF
var base_x := 960.0
var elapsed := 0.0

var _flames: Array[Sprite2D] = []
var _flame_base_positions: Array[Vector2] = []
var _flame_row_indices: Array[int] = []
var _particles: Array[CPUParticles2D] = []
var _gradient_fill: Sprite2D
var _particles_visible := false
var _reduced_flashing_cache := false

func _ready() -> void:
	z_index = 6
	position = Vector2(base_x, start_y)
	_build_body()
	_build_particles()
	_reduced_flashing_cache = PhaseClock.reduced_flashing
	_apply_accessibility_particle_settings(true)
	set_process(true)

func _build_body() -> void:
	_gradient_fill = Sprite2D.new()
	_gradient_fill.name = "UmbraVioletGradientFill"
	_gradient_fill.texture = _make_body_gradient()
	_gradient_fill.centered = false
	_gradient_fill.position = Vector2(-PLAYABLE_HALF_WIDTH, 840.0)
	_gradient_fill.scale = Vector2(PLAYABLE_HALF_WIDTH * 2.0, 1.0)
	_gradient_fill.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_gradient_fill)

	var texture_size := FLAME_TEXTURE.get_size()
	var sprite_width := texture_size.x * FLAME_SCALE
	var step_x := sprite_width * (1.0 - FLAME_OVERLAP)
	var first_x := -PLAYABLE_HALF_WIDTH
	var sprite_count := int(ceil(PLAYABLE_HALF_WIDTH * 2.0 / step_x)) + 1
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var row_y := [-72.0, 200.0, 472.0, 744.0]
	var row_modulate := [
		Color(1.0, 1.0, 1.0, 0.72),
		Color(0.78, 0.57, 0.95, 0.58),
		Color(0.59, 0.40, 0.79, 0.45),
		Color(0.39, 0.26, 0.59, 0.34)
	]
	for row in range(row_y.size()):
		var row_offset := rng.randf_range(-18.0, 18.0)
		for index in range(sprite_count):
			var flame := Sprite2D.new()
			flame.name = "UmbraFlame_r%d_%d" % [row, index]
			flame.texture = FLAME_TEXTURE
			flame.scale = Vector2.ONE * FLAME_SCALE
			var base_position := Vector2(
				first_x + index * step_x + row_offset + rng.randf_range(-12.0, 12.0),
				row_y[row] + rng.randf_range(-9.0, 9.0)
			)
			flame.position = base_position
			flame.flip_h = rng.randf() < 0.5
			flame.modulate = row_modulate[row]
			flame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			add_child(flame)
			_flames.append(flame)
			_flame_base_positions.append(base_position)
			_flame_row_indices.append(row)

func _make_body_gradient() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color("#2A0A4A", 0.90))
	gradient.set_color(1, Color("#120626", 0.95))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 1
	texture.height = 8192
	texture.fill = GradientTexture2D.FILL_LINEAR
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	return texture

func _build_particles() -> void:
	var soft_dot := _make_soft_radial_texture()
	var diamond := _make_diamond_texture()
	var rising_ramp := _make_particle_ramp("#6B5B8C", 0.0, 0.68, 0.0)
	var ember_ramp := _make_particle_ramp("#C77DFF", 0.0, 0.78, 0.0)
	var falling_ramp := _make_particle_ramp("#6B5B8C", 0.0, 0.30, 0.0)

	var rising_ash := _new_particle_system("RisingAsh", soft_dot, rising_ramp, 40, 2.6)
	rising_ash.position = Vector2(0.0, -42.0)
	rising_ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rising_ash.emission_rect_extents = Vector2(PLAYABLE_HALF_WIDTH - 20.0, 54.0)
	rising_ash.direction = Vector2(0.0, -1.0)
	rising_ash.spread = 34.0
	rising_ash.gravity = Vector2(0.0, -2.0)
	rising_ash.initial_velocity_min = 20.0
	rising_ash.initial_velocity_max = 38.0
	rising_ash.tangential_accel_min = -3.0
	rising_ash.tangential_accel_max = 3.0
	rising_ash.damping_min = 0.5
	rising_ash.damping_max = 2.0
	rising_ash.scale_amount_min = 0.12
	rising_ash.scale_amount_max = 0.30
	_add_particle_system(rising_ash)

	var embers := _new_particle_system("VioletEmbers", diamond, ember_ramp, 10, 1.15)
	embers.position = Vector2(0.0, -30.0)
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(PLAYABLE_HALF_WIDTH - 24.0, 40.0)
	embers.direction = Vector2(0.0, -1.0)
	embers.spread = 28.0
	embers.gravity = Vector2(0.0, -4.0)
	embers.initial_velocity_min = 44.0
	embers.initial_velocity_max = 74.0
	embers.tangential_accel_min = -2.0
	embers.tangential_accel_max = 2.0
	embers.scale_amount_min = 0.12
	embers.scale_amount_max = 0.33
	_add_particle_system(embers)

	var falling_ash := _new_particle_system("FallingAsh", diamond, falling_ramp, 25, 3.0)
	falling_ash.position = Vector2(0.0, 1390.0)
	falling_ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	falling_ash.emission_rect_extents = Vector2(PLAYABLE_HALF_WIDTH - 35.0, 540.0)
	falling_ash.direction = Vector2(0.0, 1.0)
	falling_ash.spread = 22.0
	falling_ash.gravity = Vector2(0.0, 3.0)
	falling_ash.initial_velocity_min = 7.0
	falling_ash.initial_velocity_max = 17.0
	falling_ash.tangential_accel_min = -1.5
	falling_ash.tangential_accel_max = 1.5
	falling_ash.damping_min = 0.0
	falling_ash.damping_max = 1.0
	falling_ash.scale_amount_min = 0.24
	falling_ash.scale_amount_max = 0.52
	_add_particle_system(falling_ash)

func _new_particle_system(
	particle_name: String,
	particle_texture: Texture2D,
	ramp: GradientTexture1D,
	particle_amount: int,
	particle_lifetime: float
) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.name = particle_name
	particles.amount = particle_amount
	particles.lifetime = particle_lifetime
	particles.one_shot = false
	particles.emitting = false
	particles.local_coords = true
	particles.texture = particle_texture
	particles.color_ramp = ramp.gradient
	particles.color = Color.WHITE
	particles.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(particles)
	return particles

func _add_particle_system(particles: CPUParticles2D) -> void:
	_particles.append(particles)

func _make_soft_radial_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 0.88))
	gradient.add_point(0.46, Color(1.0, 1.0, 1.0, 0.48))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 32
	texture.height = 32
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	return texture

func _make_diamond_texture() -> ImageTexture:
	var size := 9
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var diamond_polygon := PackedVector2Array([
		Vector2(4.5, 0.0), Vector2(9.0, 4.5),
		Vector2(4.5, 9.0), Vector2(0.0, 4.5)
	])
	for y in range(size):
		for x in range(size):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), diamond_polygon):
				image.set_pixel(x, y, Color.WHITE)
	var texture := ImageTexture.create_from_image(image)
	return texture

func _make_particle_ramp(color_hex: String, edge_alpha: float, peak_alpha: float, tail_alpha: float) -> GradientTexture1D:
	var color := Color(color_hex)
	var gradient := Gradient.new()
	gradient.set_color(0, Color(color.r, color.g, color.b, edge_alpha))
	gradient.add_point(0.16, Color(color.r, color.g, color.b, peak_alpha))
	gradient.add_point(0.72, Color(color.r, color.g, color.b, lerpf(peak_alpha, tail_alpha, 0.55)))
	gradient.set_color(1, Color(color.r, color.g, color.b, tail_alpha))
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	texture.width = 64
	return texture

func _process(delta: float) -> void:
	var level := get_parent()
	if is_instance_valid(level) and bool(level.get("is_finishing")):
		_set_particle_activity(false)
		return
	_update_accessibility_settings()
	_update_particle_visibility()
	if not rising or get_tree().paused:
		return
	elapsed += delta
	var requested_speed := umbra_speed * pow(1.1, float(checkpoints_reached)) * TILE_SIZE
	var safe_speed := minf(requested_speed, TILE_SIZE * 0.75)
	position.y -= safe_speed * delta
	if is_finite(checkpoint_top_y):
		position.y = maxf(position.y, checkpoint_top_y - 6.0 * TILE_SIZE)
	position.x = base_x + sin(elapsed * _sway_speed()) * 7.0
	for index in range(_flames.size()):
		var row := _flame_row_indices[index]
		var sway_amount := 3.0 if not PhaseClock.reduced_flashing else 1.5
		_flames[index].position = _flame_base_positions[index] + Vector2(
			sin(elapsed * _sway_speed() + index) * 4.0,
			sin(elapsed * _sway_speed() * 2.0 + index * 0.8) * sway_amount
		)

func _sway_speed() -> float:
	return 0.22 if not PhaseClock.reduced_flashing else 0.11

func _update_accessibility_settings() -> void:
	if _reduced_flashing_cache == PhaseClock.reduced_flashing:
		return
	_reduced_flashing_cache = PhaseClock.reduced_flashing
	_apply_accessibility_particle_settings(true)

func _apply_accessibility_particle_settings(reset: bool) -> void:
	if _particles.size() != 3:
		return
	var reduced := PhaseClock.reduced_flashing
	_particles[0].amount = 20 if reduced else 40
	# CPUParticles2D requires amount >= 1; disabling emission removes embers
	# entirely while retaining a valid particle node.
	_particles[1].amount = 1 if reduced else 10
	_particles[1].emitting = false if reduced else _particles_visible
	_particles[2].amount = 13 if reduced else 25
	for particles in _particles:
		particles.speed_scale = 0.65 if reduced else 1.0
	if reset:
		_reset_particle_nodes()
		_set_particle_activity(_particles_visible)

func _update_particle_visibility() -> void:
	var camera := get_viewport().get_camera_2d()
	if not rising or not is_instance_valid(camera):
		_set_particle_activity(false)
		return
	var viewport_height := get_viewport_rect().size.y / maxf(camera.zoom.y, 0.001)
	var camera_center_y := camera.get_screen_center_position().y
	var camera_top := camera_center_y - viewport_height * 0.5
	var camera_bottom := camera_center_y + viewport_height * 0.5
	var visual_top := global_position.y - 254.0
	var visual_bottom := global_position.y + FLAME_BODY_DEPTH
	var wall_visible := visual_top <= camera_bottom and visual_bottom >= camera_top
	var edge_too_far_below := global_position.y > camera_bottom + 254.0
	_set_particle_activity(wall_visible and not edge_too_far_below)

func _set_particle_activity(enabled: bool) -> void:
	if _particles_visible == enabled:
		for index in range(_particles.size()):
			_particles[index].emitting = enabled and not (index == 1 and PhaseClock.reduced_flashing)
		return
	_particles_visible = enabled
	for index in range(_particles.size()):
		var particles := _particles[index]
		if index == 1 and PhaseClock.reduced_flashing:
			particles.emitting = false
			continue
		if enabled:
			particles.restart()
			particles.emitting = true
		else:
			particles.emitting = false
			particles.restart()
			particles.emitting = false

func _reset_particle_nodes() -> void:
	for particles in _particles:
		particles.emitting = false
		particles.restart()
		particles.emitting = false

func reset_particles() -> void:
	_reset_particle_nodes()
	_particles_visible = false
	_update_particle_visibility()

func start_rising() -> void:
	rising = true
	_update_particle_visibility()

func note_checkpoint(top_y: float) -> void:
	checkpoints_reached += 1
	checkpoint_top_y = top_y

func set_checkpoint_top(top_y: float) -> void:
	checkpoint_top_y = top_y

func reset_below_checkpoint(p_checkpoint_top_y: float) -> void:
	position.y = p_checkpoint_top_y + reset_checkpoint_offset_tiles * TILE_SIZE
	rising = true
	elapsed = 0.0
	reset_particles()

func reset_to_start() -> void:
	position = Vector2(base_x, start_y)
	checkpoints_reached = 0
	checkpoint_top_y = INF
	elapsed = 0.0
	rising = false
	reset_particles()

func reaches_feet(feet_y: float) -> bool:
	return rising and feet_y >= global_position.y
