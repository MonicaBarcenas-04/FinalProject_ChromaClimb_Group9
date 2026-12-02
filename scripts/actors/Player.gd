extends CharacterBody2D
class_name ChromaPlayer

signal attunement_changed(color_name: String)
signal jump_started
signal dash_used

const MOVE_SPEED: float = 480.0
const GRAVITY: float = 2280.0
const MAX_FALL_SPEED: float = 1320.0
const JUMP_VELOCITY: float = -980.0
const JUMP_RELEASE_MOD: float = 0.5
const COLOR_COOLDOWN: float = 0.10
const WORLD_UNITS_PER_TILE := 60.0
const COLOR_ACTION_ALIASES := {
	"red": ["color_red", "attune_red", "red"],
	"yellow": ["color_yellow", "attune_yellow", "yellow"],
	"blue": ["color_blue", "attune_blue", "blue"],
}
const BLEND_ACTION_COLORS := {
	"attune_orange": "orange",
	"attune_green": "green",
	"attune_purple": "purple",
}

@export_group("Dash")
@export_range(1.5, 3.2, 0.1) var dash_distance_tiles := 3.0
@export_range(0.10, 0.16, 0.01) var dash_duration := 0.15
@export_range(0.0, 0.04, 0.001) var dash_ease_in_time := 0.01
@export_range(1.0, 22.0, 0.1) var dash_max_speed_tiles_per_second := 22.0
@export_range(0.0, 0.15, 0.01) var dash_hang_time := 0.06
@export_range(3, 4, 1) var dash_trail_afterimage_count := 4
@export_range(0.05, 0.3, 0.01) var dash_trail_lifetime := 0.15
@export_range(0.02, 0.15, 0.01) var dash_trail_interval := 0.03
@export_range(0.0, 1.0, 0.01) var dash_trail_opacity := 0.22
@export_range(0.0, 20.0, 0.5) var dash_trail_offset_y_px := 4.0
@export_range(0.05, 0.5, 0.01) var blend_chord_window := 0.15

var attuned_color := "red"
var allow_blended_colors := true
var color_cooldown: float = 0.0
var color_cooldown_duration: float = COLOR_COOLDOWN
var air_dash_ready := true
var dash_timer: float = 0.0
var dash_elapsed := 0.0
var dash_hang_timer: float = 0.0
var jump_buffer: float = 0.0
var coyote_timer: float = 0.0
var dash_was_pressed := false
var _floor2_forced_fall := false
var _dash_burst_speed := 0.0
var _color_input_clock := 0.0
var _color_keys_down: Dictionary = {}
var _first_chord_color := ""
var _first_chord_time := -1.0
var _chord_lock_active := false
var _pending_color_name := ""

func request_floor2_forced_fall() -> void:
	_floor2_forced_fall = true

func cancel_floor2_forced_fall() -> void:
	_floor2_forced_fall = false

func reset_for_checkpoint_respawn(default_color: String) -> void:
	velocity = Vector2.ZERO
	air_dash_ready = true
	dash_timer = 0.0
	dash_elapsed = 0.0
	dash_hang_timer = 0.0
	jump_buffer = 0.0
	coyote_timer = 0.0
	dash_was_pressed = false
	cancel_floor2_forced_fall()
	reset_color_attunement(default_color)

func reset_color_attunement(default_color: String) -> void:
	color_cooldown = 0.0
	_color_keys_down.clear()
	_first_chord_color = ""
	_first_chord_time = -1.0
	_chord_lock_active = false
	_pending_color_name = ""
	if attuned_color != default_color.to_lower():
		attuned_color = default_color.to_lower()
		attunement_changed.emit(attuned_color)

func _ready() -> void:
	set_meta("kind", "player")
	modulate = Color.WHITE

func _physics_process(delta: float) -> void:
	_color_input_clock += delta
	var forced_fall_pending := _floor2_forced_fall
	var on_floor := is_on_floor() and not forced_fall_pending
	var dash_active_at_start := dash_timer > 0.0
	var dash_hang_active_at_start := dash_hang_timer > 0.0
	color_cooldown = max(0.0, color_cooldown - delta)
	if color_cooldown <= 0.0 and not _pending_color_name.is_empty():
		var pending_color := _pending_color_name
		_pending_color_name = ""
		switch_color(pending_color)
	if forced_fall_pending:
		coyote_timer = 0.0
	elif on_floor:
		coyote_timer = 0.10
	else:
		coyote_timer = max(0.0, coyote_timer - delta)
	jump_buffer = max(0.0, jump_buffer - delta)

	var input_x := Input.get_axis("ui_left", "ui_right")
	if Input.is_key_pressed(KEY_A):
		input_x -= 1.0
	if Input.is_key_pressed(KEY_D):
		input_x += 1.0
	input_x = clampf(input_x, -1.0, 1.0)
	if abs(input_x) > 0.2:
		var target_speed := (MOVE_SPEED if on_floor else 420.0) * input_x
		velocity.x = move_toward(velocity.x, target_speed, (1300.0 if on_floor else 900.0) * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)

	if not on_floor and not forced_fall_pending and not dash_active_at_start \
			and not dash_hang_active_at_start:
		velocity.y = min(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)

	if Input.is_action_just_pressed("ui_accept"):
		jump_buffer = 0.10

	if on_floor and jump_buffer > 0.0:
		velocity.y = JUMP_VELOCITY
		jump_buffer = 0.0
		jump_started.emit()
		AudioManager.play_sfx("jump")
	elif not on_floor and not forced_fall_pending and coyote_timer > 0.0 and jump_buffer > 0.0:
		velocity.y = JUMP_VELOCITY
		jump_buffer = 0.0
		coyote_timer = 0.0
		jump_started.emit()
		AudioManager.play_sfx("jump")

	if not dash_active_at_start and not dash_hang_active_at_start \
			and not Input.is_action_pressed("ui_accept") and velocity.y < 0.0:
		velocity.y += GRAVITY * JUMP_RELEASE_MOD * delta

	if on_floor and not dash_active_at_start:
		air_dash_ready = true

	var dash_pressed := Input.is_key_pressed(KEY_SHIFT)
	if dash_pressed and not dash_was_pressed and air_dash_ready:
		_begin_dash()
	dash_was_pressed = dash_pressed

	if not allow_blended_colors:
		_poll_primary_color_input()
	var force_fall_now := _floor2_forced_fall
	_floor2_forced_fall = false
	var saved_floor_snap_length := floor_snap_length
	var floor_snap_was_disabled := false
	if force_fall_now and dash_timer <= 0.0 and dash_hang_timer <= 0.0:
		coyote_timer = 0.0
		velocity.y = min(maxf(velocity.y, 0.0) + GRAVITY * delta, MAX_FALL_SPEED)
		floor_snap_length = 0.0
		floor_snap_was_disabled = true
	elif forced_fall_pending and is_on_floor() and dash_timer <= 0.0 \
			and dash_hang_timer <= 0.0:
		coyote_timer = 0.10

	var dash_step := minf(delta, dash_timer)
	if dash_step > 0.0:
		velocity.y = -_dash_average_speed(dash_elapsed, dash_step) \
			* (dash_step / delta) * WORLD_UNITS_PER_TILE
	elif dash_hang_active_at_start:
		velocity.y = 0.0

	move_and_slide()
	if dash_step > 0.0:
		if is_on_ceiling():
			dash_timer = 0.0
			dash_elapsed = 0.0
			velocity.y = 0.0
			dash_hang_timer = dash_hang_time
		else:
			dash_elapsed += dash_step
			dash_timer = maxf(0.0, dash_timer - dash_step)
			if dash_timer <= 0.000001:
				dash_timer = 0.0
				velocity.y = 0.0
				dash_hang_timer = dash_hang_time
	elif dash_hang_active_at_start:
		dash_hang_timer = maxf(0.0, dash_hang_timer - delta)
	if floor_snap_was_disabled:
		floor_snap_length = saved_floor_snap_length

func _begin_dash() -> void:
	_configure_dash_curve()
	dash_timer = maxf(0.01, dash_duration)
	dash_elapsed = 0.0
	dash_hang_timer = 0.0
	velocity.y = 0.0
	air_dash_ready = false
	AudioManager.play_sfx("dash")
	dash_used.emit()

func _configure_dash_curve() -> void:
	var duration := maxf(0.01, dash_duration)
	var ease_in := clampf(dash_ease_in_time, 0.0, duration)
	var effective_duration := maxf(duration - ease_in * 0.5, 0.001)
	_dash_burst_speed = minf(
		dash_distance_tiles / effective_duration,
		clampf(dash_max_speed_tiles_per_second, 0.1, 22.0)
	)

func _dash_average_speed(start_time: float, step: float) -> float:
	if step <= 0.0:
		return 0.0
	var duration := maxf(0.01, dash_duration)
	var ease_in := minf(dash_ease_in_time, duration)
	var start_time_clamped := clampf(start_time, 0.0, duration)
	var end_time_clamped := clampf(start_time + step, 0.0, duration)
	var start_distance := _dash_distance_at_time(start_time_clamped, ease_in)
	var end_distance := _dash_distance_at_time(end_time_clamped, ease_in)
	return (end_distance - start_distance) / step

func _dash_distance_at_time(time: float, ease_in: float) -> float:
	if ease_in <= 0.0 or time >= ease_in:
		return _dash_burst_speed * (time - ease_in * 0.5)
	return _dash_burst_speed * time * time / (2.0 * ease_in)

func _input(event: InputEvent) -> void:
	if not allow_blended_colors:
		return
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	var dedicated_blend := _blend_color_for_event(event)
	if not dedicated_blend.is_empty():
		if event.is_pressed():
			_on_dedicated_blend_pressed(dedicated_blend)
		return
	if not event is InputEventKey:
		return
	var color_name := _color_for_key_event(event as InputEventKey)
	if color_name.is_empty():
		return
	if event.pressed:
		_on_color_key_pressed(color_name)
	else:
		_on_color_key_released(color_name)

func _blend_color_for_event(event: InputEvent) -> String:
	for action_name in BLEND_ACTION_COLORS:
		if InputMap.has_action(action_name) and event.is_action(action_name):
			return String(BLEND_ACTION_COLORS[action_name])
	return ""

func _on_dedicated_blend_pressed(color_name: String) -> void:
	# The latest dedicated blend press wins over any in-progress primary chord.
	_chord_lock_active = false
	switch_color(color_name)

func _color_for_key_event(event: InputEventKey) -> String:
	for color_name in COLOR_ACTION_ALIASES:
		for action_name in COLOR_ACTION_ALIASES[color_name]:
			if InputMap.has_action(action_name) and event.is_action(action_name):
				return color_name
	var keycode := event.keycode if event.keycode != KEY_NONE else event.physical_keycode
	match keycode:
		KEY_J:
			return "red"
		KEY_K:
			return "yellow"
		KEY_L:
			return "blue"
	return ""

func _on_color_key_pressed(color_name: String) -> void:
	if _color_keys_down.has(color_name):
		return
	_color_keys_down[color_name] = true
	if _chord_lock_active:
		return
	if allow_blended_colors and not _first_chord_color.is_empty() \
			and bool(_color_keys_down.get(_first_chord_color, false)) \
			and _color_input_clock - _first_chord_time <= blend_chord_window:
		var blended_color := Palette.blend_key(_first_chord_color, color_name)
		_first_chord_color = ""
		_first_chord_time = -1.0
		_chord_lock_active = true
		switch_color(blended_color)
		return
	switch_color(color_name)
	if allow_blended_colors:
		_first_chord_color = color_name
		_first_chord_time = _color_input_clock
	else:
		_first_chord_color = ""
		_first_chord_time = -1.0

func _on_color_key_released(color_name: String) -> void:
	_color_keys_down.erase(color_name)
	if _chord_lock_active:
		if _color_keys_down.is_empty():
			_chord_lock_active = false
			_first_chord_color = ""
			_first_chord_time = -1.0
		return
	if color_name == _first_chord_color:
		_first_chord_color = ""
		_first_chord_time = -1.0

func _poll_primary_color_input() -> void:
	var pressed := []
	if Input.is_key_pressed(KEY_J):
		pressed.append("red")
	if Input.is_key_pressed(KEY_K):
		pressed.append("yellow")
	if Input.is_key_pressed(KEY_L):
		pressed.append("blue")
	if pressed.size() == 1:
		switch_color(pressed[0])

func switch_color(next_color: String) -> void:
	var normalized_color := next_color.to_lower()
	if color_cooldown > 0.0:
		_pending_color_name = normalized_color
		return
	_pending_color_name = ""
	if attuned_color == normalized_color:
		return
	attuned_color = normalized_color
	color_cooldown = color_cooldown_duration
	attunement_changed.emit(attuned_color)
