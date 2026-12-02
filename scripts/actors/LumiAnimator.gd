extends Node2D

const IDLE_MOTION := false
const WALK_BOUNCE_PX := 0
const JUMP_SQUASH := 0.05
const LAND_SQUASH := 0.06
const WALK_START_SPEED := 20.0
const PLAYER_HEIGHT := 71.24
const CLEAN_IDLE_OPAQUE_HEIGHT := 189.0
const PLAYER_SPRITE_SCALE := PLAYER_HEIGHT / CLEAN_IDLE_OPAQUE_HEIGHT
const SPRITE_OFFSET := Vector2(-88.0, -248.0)

@onready var player := get_parent() as ChromaPlayer
@onready var sprite: AnimatedSprite2D = $Sprite
@onready var attunement_visual: Sprite2D = $Attunement

var _current_animation := ""
var _idle_elapsed := 0.0
var _air_time := 0.0
var _max_fall_speed := 0.0
var _landing_time := 0.0
var _was_on_floor := false
var _jump_squash_time := 0.0
var _land_squash_time := 0.0
var _land_squash_strength := 0.0
var _afterimage_elapsed := 0.0
var _afterimage_cursor := 0
var _afterimages: Array[Sprite2D] = []
var _afterimage_times: Array[float] = []
var _trail_params: Dictionary = {}
var _trail_lifetime := 0.15
var _trail_interval := 0.03
var _trail_opacity := 0.22
var _trail_offset_y := 4.0
var _trail_scale := 1.0
var _trail_particle_count := 4
var _trail_item_id := "default_trail"
var _trail_line: Line2D
var _trail_line_remaining := 0.0
var _was_dashing := false
var _dust: CPUParticles2D
var _win_requested := false
var _debug_trail_override: Dictionary = {}

func _ready() -> void:
	sprite.centered = false
	sprite.offset = SPRITE_OFFSET
	sprite.scale = Vector2.ONE * PLAYER_SPRITE_SCALE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_was_on_floor = player.is_on_floor()
	player.jump_started.connect(_on_jump_started)
	player.attunement_changed.connect(_on_attunement_changed)
	PlayerData.cosmetics_changed.connect(_on_cosmetics_changed)
	_on_attunement_changed(player.attuned_color)
	_load_trail_settings()
	_create_effects()
	_set_animation("idle")

func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return

	_snap_visual_to_pixels()
	_update_facing()
	_update_afterimages(delta)
	_update_air_and_landing(delta)

	var on_floor := player.is_on_floor()
	var desired := _choose_animation(on_floor, delta)
	_set_animation(desired)
	if desired == "walk":
		var speed_ratio := clampf(absf(player.velocity.x) / ChromaPlayer.MOVE_SPEED, 0.0, 1.0)
		sprite.speed_scale = lerpf(0.9, 1.15, speed_ratio)
	else:
		sprite.speed_scale = 1.0

	_update_squash(delta, desired)
	_was_on_floor = on_floor

func play_win() -> void:
	_win_requested = true
	_set_animation("win")
	_clear_afterimages()
	_dust.emitting = false

func play_hurt() -> void:
	pass

func play_respawn() -> void:
	pass

func _on_jump_started() -> void:
	_air_time = 0.0
	_max_fall_speed = 0.0
	_landing_time = 0.0
	_jump_squash_time = JUMP_SQUASH
	_idle_elapsed = 0.0
	_set_animation("jump")

func _on_attunement_changed(color_name: String) -> void:
	attunement_visual.modulate = Palette.get_color(color_name)
	_update_trail_line_gradient()

func _choose_animation(on_floor: bool, delta: float) -> String:
	if _win_requested:
		return "win"
	if player.dash_timer > 0.0:
		return "dash"

	if not on_floor:
		if player.velocity.y > 40.0:
			return "fall"
		if player.velocity.y < 0.0:
			return "jump"
		if _current_animation == "jump" or _current_animation == "fall":
			return _current_animation
		return "jump"

	if _landing_time > 0.0:
		_landing_time = maxf(0.0, _landing_time - delta)
		return "land"

	if absf(player.velocity.x) >= WALK_START_SPEED:
		_idle_elapsed = 0.0
		return "walk"

	_idle_elapsed += delta
	if _idle_elapsed >= 0.08:
		return "idle"
	if _current_animation != "idle":
		return _current_animation
	return "idle"

func _update_air_and_landing(delta: float) -> void:
	var on_floor := player.is_on_floor()
	if not on_floor:
		_idle_elapsed = 0.0
		_air_time += delta
		_max_fall_speed = maxf(_max_fall_speed, maxf(player.velocity.y, 0.0))
	elif not _was_on_floor:
		if _air_time > 0.2:
			_landing_time = 0.1
			_land_squash_time = LAND_SQUASH
			_land_squash_strength = clampf(_max_fall_speed / ChromaPlayer.MAX_FALL_SPEED, 0.0, 1.0)
			_emit_landing_dust()
		_air_time = 0.0
		_max_fall_speed = 0.0

func _update_squash(delta: float, desired: String) -> void:
	if desired == "idle":
		scale = Vector2.ONE
		rotation = 0.0
		position = Vector2.ZERO
		_clear_afterimages()
		return

	var squash := Vector2.ONE
	if _jump_squash_time > 0.0:
		var amount := _jump_squash_time / JUMP_SQUASH
		squash = Vector2.ONE.lerp(Vector2(1.05, 0.95), amount)
		_jump_squash_time = maxf(0.0, _jump_squash_time - delta)
	elif _land_squash_time > 0.0:
		var amount := (_land_squash_time / LAND_SQUASH) * _land_squash_strength
		squash = Vector2.ONE.lerp(Vector2(1.08, 0.94), amount)
		_land_squash_time = maxf(0.0, _land_squash_time - delta)
	scale = squash
	rotation = 0.0
	position = Vector2.ZERO

func _update_facing() -> void:
	var left_pressed := Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A)
	var right_pressed := Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D)
	if left_pressed == right_pressed:
		return
	sprite.flip_h = left_pressed
	attunement_visual.flip_h = left_pressed

func _snap_visual_to_pixels() -> void:
	global_position = global_position.round()

func _set_animation(animation_name: String) -> void:
	if _current_animation == animation_name:
		return
	if not sprite.sprite_frames.has_animation(animation_name):
		return
	_current_animation = animation_name
	sprite.play(animation_name)

func _create_effects() -> void:
	_trail_line = Line2D.new()
	_trail_line.name = "CosmeticDashTrail"
	_trail_line.top_level = true
	_trail_line.z_index = -1
	_trail_line.width = 10.0
	_trail_line.antialiased = true
	_trail_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_trail_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	_trail_line.visible = false
	add_child(_trail_line)
	_update_trail_line_gradient()

	_dust = CPUParticles2D.new()
	_dust.name = "LandingDust"
	_dust.z_index = -1
	_dust.amount = 4
	_dust.lifetime = 0.08
	_dust.one_shot = true
	_dust.emitting = false
	_dust.explosiveness = 1.0
	_dust.direction = Vector2(0.0, -1.0)
	_dust.spread = 45.0
	_dust.initial_velocity_min = 18.0
	_dust.initial_velocity_max = 42.0
	_dust.gravity = Vector2(0.0, 90.0)
	_dust.scale_amount_min = 0.12
	_dust.scale_amount_max = 0.2
	_dust.color = Color(0.96, 0.9, 0.78, 0.4)
	add_child(_dust)

func _create_afterimage(index: int) -> void:
	var afterimage := Sprite2D.new()
	afterimage.name = "DashAfterimage%d" % index
	afterimage.centered = false
	afterimage.offset = SPRITE_OFFSET
	afterimage.scale = Vector2.ONE * PLAYER_SPRITE_SCALE
	afterimage.top_level = true
	afterimage.visible = false
	afterimage.z_index = -1
	afterimage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(afterimage)
	_afterimages.append(afterimage)
	_afterimage_times.append(0.0)

func _load_trail_settings() -> void:
	var item := _debug_trail_override if not _debug_trail_override.is_empty() else PlayerData.get_equipped_cosmetic("dash_trail")
	if item.is_empty():
		item = CosmeticCatalog.get_default_item("dash_trail")
	_trail_item_id = String(item.get("id", "default_trail"))
	_trail_params = item.get("params", {}).duplicate(true)
	_trail_particle_count = clampi(int(_trail_params.get("particle_count", player.dash_trail_afterimage_count)), 1, 8)
	_trail_lifetime = clampf(float(_trail_params.get("lifetime", player.dash_trail_lifetime)), 0.05, 0.3)
	_trail_interval = clampf(float(_trail_params.get("interval", player.dash_trail_interval)), 0.02, 0.15)
	_trail_opacity = clampf(float(_trail_params.get("opacity", player.dash_trail_opacity)), 0.0, 1.0)
	_trail_offset_y = clampf(float(_trail_params.get("offset_y", player.dash_trail_offset_y_px)), 0.0, 20.0)
	_trail_scale = clampf(float(_trail_params.get("scale", 1.0)), 0.5, 1.5)
	_ensure_afterimage_count()
	if is_instance_valid(_trail_line):
		_trail_line.width = 10.0 * _trail_scale
		_update_trail_line_gradient()

func _ensure_afterimage_count() -> void:
	while _afterimages.size() > _trail_particle_count:
		var removed: Sprite2D = _afterimages.pop_back() as Sprite2D
		_afterimage_times.pop_back()
		removed.queue_free()
	while _afterimages.size() < _trail_particle_count:
		_create_afterimage(_afterimages.size())
	_afterimage_cursor = 0 if _afterimages.is_empty() else _afterimage_cursor % _afterimages.size()

func _on_cosmetics_changed(category_id: String, _item_id: String) -> void:
	if category_id == "dash_trail" and _debug_trail_override.is_empty():
		_load_trail_settings()
		_clear_afterimages()

func set_debug_trail_preview(item: Dictionary) -> void:
	_debug_trail_override = item.duplicate(true)
	_load_trail_settings()
	_clear_afterimages()

func _trail_color() -> Color:
	if String(_trail_params.get("color_mode", "fixed")) == "attuned":
		return Palette.get_color(player.attuned_color)
	return Color(String(_trail_params.get("color", "#FFFFFF")))

func _update_trail_line_gradient() -> void:
	if not is_instance_valid(_trail_line):
		return
	var gradient := Gradient.new()
	var transparent_color := _trail_color()
	transparent_color.a = 0.0
	var trail_color := _trail_color()
	trail_color.a = _trail_opacity
	gradient.set_color(0, transparent_color)
	gradient.set_color(1, trail_color)
	_trail_line.gradient = gradient

func _emit_landing_dust() -> void:
	_dust.emitting = true
	_dust.restart()

func _update_afterimages(delta: float) -> void:
	var dash_active := player.dash_timer > 0.0
	if dash_active and not _was_dashing:
		_trail_line.clear_points()
		_trail_line_remaining = 0.0
		_trail_line.modulate.a = 1.0
		_trail_line.visible = _trail_item_id != "default_trail"
	elif not dash_active and _was_dashing and _trail_item_id != "default_trail":
		_trail_line_remaining = _trail_lifetime
	_was_dashing = dash_active
	if dash_active:
		_afterimage_elapsed += delta
		if _trail_item_id != "default_trail":
			_append_trail_line_point()
		if _afterimage_elapsed >= _trail_interval:
			_afterimage_elapsed = 0.0
			_spawn_afterimage()
	else:
		_afterimage_elapsed = 0.0
		if _trail_line.visible:
			_trail_line_remaining = maxf(0.0, _trail_line_remaining - delta)
			_trail_line.modulate.a = _trail_line_remaining / maxf(_trail_lifetime, 0.01)
			if _trail_line_remaining <= 0.0:
				_trail_line.visible = false
				_trail_line.clear_points()

	for index in range(_afterimage_times.size()):
		if _afterimage_times[index] <= 0.0:
			continue
		_afterimage_times[index] = maxf(0.0, _afterimage_times[index] - delta)
		var alpha := _trail_opacity * (_afterimage_times[index] / _trail_lifetime)
		var tint := _trail_color()
		tint.a = alpha
		_afterimages[index].modulate = tint
		_afterimages[index].visible = _afterimage_times[index] > 0.0

func _spawn_afterimage() -> void:
	var index := _afterimage_cursor
	var afterimage := _afterimages[index]
	_afterimage_cursor = (_afterimage_cursor + 1) % _afterimages.size()
	afterimage.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	afterimage.offset = sprite.offset
	afterimage.flip_h = sprite.flip_h
	afterimage.global_transform = sprite.global_transform
	afterimage.global_position += Vector2(0.0, _trail_offset_y)
	afterimage.scale = sprite.scale * _trail_scale
	var tint := _trail_color()
	tint.a = _trail_opacity
	afterimage.modulate = tint
	afterimage.visible = true
	_afterimage_times[index] = _trail_lifetime

func _append_trail_line_point() -> void:
	var frame_texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if frame_texture == null:
		return
	var frame_center := sprite.offset + frame_texture.get_size() * 0.5
	var point := sprite.to_global(frame_center)
	var points := _trail_line.points
	points.append(point)
	while points.size() > 14:
		points.remove_at(0)
	_trail_line.points = points

func _clear_afterimages() -> void:
	for index in range(_afterimage_times.size()):
		_afterimage_times[index] = 0.0
		_afterimages[index].visible = false
