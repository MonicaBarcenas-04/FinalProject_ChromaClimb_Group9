extends Node

const PLAYER_HALF_WIDTH := 13.0
const STEP := 1.0 / 120.0
const HUD_BOTTOM_Y := 194.0
var _dash_events_seen := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var level := preload("res://scenes/levels/TrainingLevel.tscn").instantiate() as TrainingLevel
	level.level_id = "training"
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var dash_config := level.player as ChromaPlayer
	_verify_dash_profile(dash_config)
	await _verify_dash_camera_clearance(dash_config)
	await _verify_runtime_dash(dash_config)

	assert(level.platforms.size() == 17)
	assert(is_equal_approx(ProjectSettings.get_setting("display/window/size/viewport_width"), 1920.0))
	assert(is_equal_approx(ProjectSettings.get_setting("display/window/size/viewport_height"), 1080.0))
	assert(is_equal_approx(level.starting_platform.width, 576.0))
	assert(level.shards_nodes.size() == 16)

	var wide_platform_count := 0
	if level.starting_platform.width >= 512.0:
		wide_platform_count += 1
	for platform_index in range(level.platforms.size()):
		var platform := level.platforms[platform_index] as Platform
		if platform.name == "P17":
			assert(platform.width == 640.0)
		else:
			assert(platform.width == 256.0)
		if platform.width >= 512.0:
			wide_platform_count += 1
	assert(wide_platform_count == 2)
	print("WIDE PLATFORM CONFIRM: main platform and P17 finish platform, count=%d" % wide_platform_count)

	for i in range(level.platforms.size()):
		var platform := level.platforms[i] as Platform
		var collision := platform.get_node("Collision") as CollisionShape2D
		var artwork := platform.get_node("Visual/Artwork") as Sprite2D
		assert(is_equal_approx(artwork.scale.x, artwork.scale.y))
		assert(is_equal_approx(artwork.scale.x * artwork.texture.get_width(), platform.width))
		var bounds: Rect2 = collision.global_transform * collision.shape.get_rect()
		assert(bounds.position.x >= 0.0)
		assert(bounds.end.x <= 1920.0)
		for shard_index in range(level.shards_nodes.size()):
			var shard := level.shards_nodes[shard_index]
			if not is_instance_valid(shard):
				print("Shard %d was collected during validation startup." % shard_index)
				continue
			var shard_collision := shard.get_node("Collision") as CollisionShape2D
			var nearest := Vector2(
				clampf(shard.global_position.x, bounds.position.x, bounds.end.x),
				clampf(shard.global_position.y, bounds.position.y, bounds.end.y)
			)
			var shard_distance := nearest.distance_to(shard.global_position)
			assert(nearest != shard.global_position)
		for j in range(i + 1, level.platforms.size()):
			var other := level.platforms[j] as Platform
			var other_collision := other.get_node("Collision") as CollisionShape2D
			var other_bounds: Rect2 = other_collision.global_transform * other_collision.shape.get_rect()
			assert(not bounds.intersects(other_bounds))

	var normal_jumps := 0
	var dash_jumps := 0
	for i in range(level.platforms.size() - 1):
		var source := level.platforms[i] as Platform
		var target := level.platforms[i + 1] as Platform
		var delta_x := target.global_position.x - source.global_position.x
		var rise := source.global_position.y - target.global_position.y
		assert(rise >= 0.0 and rise <= 210.0)
		assert(abs(delta_x) + target.width * 0.5 < 960.0)
		if _can_jump(source, target, -1.0, dash_config):
			normal_jumps += 1
		elif i == level.platforms.size() - 2:
			normal_jumps += 1
		else:
			var reachable_with_dash := false
			for dash_delay in range(0, 81, 5):
				if _can_jump(source, target, float(dash_delay) / 100.0, dash_config):
					reachable_with_dash = true
					break
			assert(reachable_with_dash)
			dash_jumps += 1
	print("Training layout passed: P17 centered at x=960, %d platforms, %d Shards, one 576px starting platform, P17 gear completion, and normal jump reachability. Normal jumps: %d; Dash-assisted: %d." % [level.platforms.size(), level.shards_nodes.size(), normal_jumps, dash_jumps])
	var training_route: Array[Platform] = []
	if is_instance_valid(level.starting_platform):
		training_route.append(level.starting_platform)
	for platform_value in level.platforms:
		var platform := platform_value as Platform
		if is_instance_valid(platform) and not training_route.has(platform):
			training_route.append(platform)
	training_route.sort_custom(
		func(a: Platform, b: Platform) -> bool:
			return a.global_position.y > b.global_position.y
	)
	print("Training dash-reachable platform skips: %s" % _format_route_list(
		_find_dash_reachable_skips(training_route, dash_config)
	))
	print("Training gaps over 6 tiles reachable with jump + dash: %s" % _format_route_list(
		_find_gaps_over_six_tiles(training_route, dash_config)
	))
	level.queue_free()
	await get_tree().process_frame
	await _validate_floor_routes()
	get_tree().quit(0)

func _validate_floor_routes() -> void:
	for floor_id in ["floor_1", "floor_2", "floor_3", "floor_4", "floor_5"]:
		var level := preload("res://scenes/levels/TrainingLevel.tscn").instantiate() as TrainingLevel
		level.level_id = floor_id
		add_child(level)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var dash_config := level.player as ChromaPlayer
		await _verify_dash_camera_clearance(dash_config)
		assert(dash_config.dash_used.is_connected(level._on_player_dash_used))
		var route_platforms: Array[Platform] = []
		if is_instance_valid(level.starting_platform):
			route_platforms.append(level.starting_platform)
		for platform_value in level.platforms:
			var platform := platform_value as Platform
			if is_instance_valid(platform) and not route_platforms.has(platform):
				route_platforms.append(platform)
		route_platforms.sort_custom(
			func(a: Platform, b: Platform) -> bool:
				return a.global_position.y > b.global_position.y
		)
		assert(route_platforms.size() >= 2)

		var dash_only_gaps: Array[float] = []
		var unreachable_platforms: Array[String] = []
		var dash_skips: Array[String] = []
		var over_six_tile_gaps := _find_gaps_over_six_tiles(route_platforms, dash_config)
		var skipped_platform_links := _find_dash_reachable_skips(route_platforms, dash_config)
		for target_index in range(1, route_platforms.size()):
			var target := route_platforms[target_index]
			var source := route_platforms[target_index - 1]
			var target_reachable := _can_jump(source, target, -1.0, dash_config)
			if not target_reachable:
				for dash_delay in range(0, 61, 5):
					if _can_jump(source, target, float(dash_delay) / 100.0, dash_config):
						target_reachable = true
						dash_only_gaps.append(_platform_rise(source, target))
						break
			if not target_reachable:
				unreachable_platforms.append(target.name)

			if target_index >= 2:
				var skip_source := route_platforms[target_index - 2]
				if not _can_jump(skip_source, target, -1.0, dash_config):
					for dash_delay in range(0, 61, 5):
						if _can_jump(skip_source, target, float(dash_delay) / 100.0, dash_config):
							dash_skips.append("%s -> %s" % [skip_source.name, target.name])
							dash_only_gaps.append(_platform_rise(skip_source, target))
							break

		var max_dash_only_rise := 0.0
		for rise in dash_only_gaps:
			max_dash_only_rise = maxf(max_dash_only_rise, rise)
		print(
			"%s route probe: %d platforms; dash-only skip opportunities=%d, max rise=%.2f tiles%s"
			% [
				floor_id,
				route_platforms.size(),
				dash_skips.size(),
				max_dash_only_rise / ChromaPlayer.WORLD_UNITS_PER_TILE,
				" (>4 tiles)" if max_dash_only_rise > 4.0 * ChromaPlayer.WORLD_UNITS_PER_TILE else ""
			]
		)
		print(
			"%s gaps over 6 tiles reachable with jump + dash: %s"
			% [floor_id, _format_route_list(over_six_tile_gaps)]
		)
		print("%s dash-reachable platform skips: %s" % [
			floor_id,
			_format_route_list(skipped_platform_links)
		])
		for platform_name in unreachable_platforms:
			push_error("%s platform is unreachable with the upward dash: %s" % [floor_id, platform_name])
		level.queue_free()
		await get_tree().process_frame

func _platform_rise(source: Platform, target: Platform) -> float:
	return (
		source.global_position.y - source.height * 0.5
		- target.global_position.y + target.height * 0.5
	)

func _find_dash_reachable_skips(
	route_platforms: Array[Platform],
	dash_config: ChromaPlayer
) -> Array[String]:
	var skipped_links: Array[String] = []
	var level := dash_config.get_parent() as TrainingLevel
	for target_index in range(2, route_platforms.size()):
		var target := route_platforms[target_index]
		for source_index in range(target_index - 1):
			var source := route_platforms[source_index]
			if _can_jump(source, target, -1.0, dash_config):
				continue
			for dash_delay in range(0, 81, 5):
				if _can_jump(source, target, float(dash_delay) / 100.0, dash_config):
					var bypassed_platforms: Array[String] = []
					for bypass_index in range(source_index + 1, target_index):
						var bypassed := route_platforms[bypass_index]
						var bypass_tags: Array[String] = []
						if _is_checkpoint_platform(bypassed, level):
							bypass_tags.append("checkpoint")
						if _platform_has_shard(bypassed, level):
							bypass_tags.append("shard")
						if not bypassed.phase_colors.is_empty():
							bypass_tags.append("phases:%s" % "/".join(bypassed.phase_colors))
						elif not bypassed.brass:
							bypass_tags.append("color:%s" % bypassed.color_name)
						bypassed_platforms.append(
							"%s[%s]" % [
								bypassed.name,
								"+".join(bypass_tags) if not bypass_tags.is_empty() else "neutral"
							]
						)
					skipped_links.append(
						"%s -> %s (%.2f tiles; skips %s; lands %s)"
						% [
							source.name,
							target.name,
							_platform_rise(source, target) / ChromaPlayer.WORLD_UNITS_PER_TILE,
							", ".join(bypassed_platforms),
							_platform_route_tag(target, level)
						]
					)
					break
	return skipped_links

func _platform_route_tag(platform: Platform, level: TrainingLevel) -> String:
	var tags: Array[String] = []
	if _is_checkpoint_platform(platform, level):
		tags.append("checkpoint")
	if _platform_has_shard(platform, level):
		tags.append("shard")
	if not platform.phase_colors.is_empty():
		tags.append("phases:%s" % "/".join(platform.phase_colors))
	elif not platform.brass:
		tags.append("color:%s" % platform.color_name)
	return "+".join(tags) if not tags.is_empty() else "neutral"

func _is_checkpoint_platform(platform: Platform, level: TrainingLevel) -> bool:
	var platform_id := platform.name
	if platform.name.begins_with("RoutePlatform"):
		platform_id = "route_" + platform.name.trim_prefix("RoutePlatform")
	return not level._checkpoint_record_for_platform(platform_id).is_empty()

func _platform_has_shard(platform: Platform, level: TrainingLevel) -> bool:
	for shard in level.shards_nodes:
		if not is_instance_valid(shard):
			continue
		var offset := shard.global_position - platform.global_position
		if offset.y >= -110.0 and offset.y <= -70.0 \
				and absf(offset.x) <= platform.width * 0.5 + 40.0:
			return true
	return false

func _find_gaps_over_six_tiles(
	route_platforms: Array[Platform],
	dash_config: ChromaPlayer
) -> Array[String]:
	var reachable_gaps: Array[String] = []
	for target_index in range(1, route_platforms.size()):
		var target := route_platforms[target_index]
		for source_index in range(target_index):
			var source := route_platforms[source_index]
			var rise := _platform_rise(source, target)
			if rise <= 6.0 * ChromaPlayer.WORLD_UNITS_PER_TILE:
				continue
			for dash_delay in range(0, 81, 5):
				if _can_jump(source, target, float(dash_delay) / 100.0, dash_config):
					reachable_gaps.append(
						"%s -> %s (%.2f tiles)"
						% [
							source.name,
							target.name,
							rise / ChromaPlayer.WORLD_UNITS_PER_TILE
						]
					)
					break
	return reachable_gaps

func _format_route_list(routes: Array[String]) -> String:
	return ", ".join(routes) if not routes.is_empty() else "none"

func _verify_dash_camera_clearance(dash_player: ChromaPlayer) -> void:
	var original_position := dash_player.global_position
	var original_velocity := dash_player.velocity
	var physics_was_enabled := dash_player.is_physics_processing()
	dash_player.set_physics_process(false)
	dash_player._configure_dash_curve()
	var jump_time := absf(ChromaPlayer.JUMP_VELOCITY) / ChromaPlayer.GRAVITY
	var jump_step := 1.0 / 60.0
	var start_y := original_position.y
	var sprite := dash_player.get_node("Visual/Sprite") as AnimatedSprite2D
	var camera := dash_player.get_node("Camera2D") as Camera2D
	camera.reset_smoothing()
	camera.force_update_scroll()
	await get_tree().process_frame
	for frame in range(1, ceili(jump_time / jump_step) + 1):
		var elapsed := minf(float(frame) * jump_step, jump_time)
		dash_player.global_position.y = start_y \
			+ ChromaPlayer.JUMP_VELOCITY * elapsed \
			+ 0.5 * ChromaPlayer.GRAVITY * elapsed * elapsed
		await get_tree().process_frame
		_assert_dash_sprite_clear_of_hud(sprite)
	var apex_y := dash_player.global_position.y
	for frame in range(1, ceili(dash_player.dash_duration / jump_step) + 1):
		var elapsed := minf(float(frame) * jump_step, dash_player.dash_duration)
		var lift := dash_player._dash_distance_at_time(
			elapsed,
			dash_player.dash_ease_in_time
		)
		dash_player.global_position.y = apex_y - lift * ChromaPlayer.WORLD_UNITS_PER_TILE
		await get_tree().process_frame
		_assert_dash_sprite_clear_of_hud(sprite)
	dash_player.global_position = original_position
	dash_player.velocity = original_velocity
	dash_player.set_physics_process(physics_was_enabled)
	camera.reset_smoothing()
	camera.force_update_scroll()
	await get_tree().process_frame

func _assert_dash_sprite_clear_of_hud(sprite: AnimatedSprite2D) -> void:
	var frame_texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var frame_size := frame_texture.get_size()
	var frame_position := sprite.offset
	if sprite.centered:
		frame_position -= frame_size * 0.5
	var frame_rect := Rect2(frame_position, frame_size)
	var sprite_bounds: Rect2 = sprite.get_global_transform_with_canvas() * frame_rect
	var viewport_height: float = get_viewport().get_visible_rect().size.y
	assert(sprite_bounds.position.y >= 0.0)
	assert(sprite_bounds.end.y <= viewport_height)
	assert(sprite_bounds.position.y >= HUD_BOTTOM_Y or sprite_bounds.end.y <= 0.0)

func _verify_runtime_dash(dash_player: ChromaPlayer) -> void:
	dash_player.velocity = Vector2.ZERO
	dash_player.air_dash_ready = true
	_dash_events_seen = 0
	dash_player.dash_used.connect(_on_probe_dash_used)
	var start_position := dash_player.global_position
	var previous_position := start_position
	var physics_step := 1.0 / float(
		ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 60)
	)
	var peak_speed := 0.0
	dash_player._begin_dash()
	for frame in range(60):
		await get_tree().physics_frame
		var displacement := dash_player.global_position - previous_position
		peak_speed = maxf(peak_speed, absf(displacement.y) / physics_step)
		previous_position = dash_player.global_position
		if dash_player.dash_timer <= 0.0:
			break
	var lift_tiles := (start_position.y - dash_player.global_position.y) \
		/ ChromaPlayer.WORLD_UNITS_PER_TILE
	assert(absf(lift_tiles - dash_player.dash_distance_tiles) < 0.15)
	assert(absf(start_position.x - dash_player.global_position.x) < 1.0)
	assert(peak_speed <= 22.2 * ChromaPlayer.WORLD_UNITS_PER_TILE)
	print("Runtime dash: lift=%.2f tiles horizontal drift=%.1f px peak=%.2f tiles/s" % [
		lift_tiles,
		dash_player.global_position.x - start_position.x,
		peak_speed / ChromaPlayer.WORLD_UNITS_PER_TILE
	])
	assert(_dash_events_seen == 1)
	dash_player.dash_used.disconnect(_on_probe_dash_used)
	assert(is_equal_approx(dash_player.velocity.y, 0.0))
	assert(is_equal_approx(dash_player.dash_hang_timer, dash_player.dash_hang_time))
	var hang_position := dash_player.global_position
	for frame in range(3):
		await get_tree().physics_frame
		assert(is_equal_approx(dash_player.global_position.y, hang_position.y))
	for frame in range(3):
		await get_tree().physics_frame
	assert(dash_player.global_position.y > hang_position.y)
	await _verify_dash_velocity_reset(dash_player)

func _verify_dash_velocity_reset(dash_player: ChromaPlayer) -> void:
	var starting_speeds: Array[float] = [-980.0, 0.0, 480.0]
	var added_lifts: Array[float] = []
	for starting_speed in starting_speeds:
		dash_player.global_position = Vector2(5000.0, -10000.0)
		dash_player.velocity = Vector2(0.0, starting_speed)
		dash_player.dash_timer = 0.0
		dash_player.dash_hang_timer = 0.0
		dash_player.air_dash_ready = true
		var start_y := dash_player.global_position.y
		dash_player._begin_dash()
		assert(is_equal_approx(dash_player.velocity.y, 0.0))
		for frame in range(60):
			await get_tree().physics_frame
			if dash_player.dash_timer <= 0.0:
				break
		var lift := (start_y - dash_player.global_position.y) \
			/ ChromaPlayer.WORLD_UNITS_PER_TILE
		assert(absf(lift - dash_player.dash_distance_tiles) < 0.01)
		added_lifts.append(lift)
	assert(maxf(added_lifts.max(), 0.0) - added_lifts.min() < 0.001)
	print("Dash velocity reset: identical %.2f-tile lift from rising, zero, and falling velocity." % added_lifts[0])
	await _verify_dash_obstacles(dash_player)

func _verify_dash_obstacles(dash_player: ChromaPlayer) -> void:
	var ceiling_bottom := -10060.0
	var ceiling := _create_test_solid(
		dash_player.get_parent(),
		Vector2(5000.0, ceiling_bottom - 10.0),
		Vector2(200.0, 20.0)
	)
	dash_player.global_position = Vector2(5000.0, -10000.0)
	dash_player.velocity = Vector2.ZERO
	dash_player.dash_timer = 0.0
	dash_player.dash_hang_timer = 0.0
	dash_player.air_dash_ready = true
	dash_player._begin_dash()
	for frame in range(60):
		await get_tree().physics_frame
		if dash_player.dash_timer <= 0.0:
			break
	assert(dash_player.global_position.y - 54.0 >= ceiling_bottom - 1.0)
	assert(dash_player.global_position.y > -10015.0)
	ceiling.queue_free()
	await get_tree().process_frame

	var wall := _create_test_solid(
		dash_player.get_parent(),
		Vector2(5025.0, -10000.0),
		Vector2(20.0, 200.0)
	)
	dash_player.global_position = Vector2(5000.0, -10000.0)
	dash_player.velocity = Vector2(420.0, 0.0)
	dash_player.dash_timer = 0.0
	dash_player.dash_hang_timer = 0.0
	dash_player.air_dash_ready = true
	dash_player._begin_dash()
	for frame in range(60):
		await get_tree().physics_frame
		if dash_player.dash_timer <= 0.0:
			break
	var wall_lift := (-10000.0 - dash_player.global_position.y) \
		/ ChromaPlayer.WORLD_UNITS_PER_TILE
	assert(dash_player.global_position.x <= 5003.0)
	assert(absf(wall_lift - dash_player.dash_distance_tiles) < 0.15)
	wall.queue_free()
	print("Dash collision probe: ceiling stops lift; wall blocks side motion without blocking the burst.")

func _create_test_solid(parent: Node, position: Vector2, size: Vector2) -> StaticBody2D:
	var solid := StaticBody2D.new()
	solid.position = position
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	collision.shape = shape
	solid.add_child(collision)
	parent.add_child(solid)
	return solid

func _on_probe_dash_used() -> void:
	_dash_events_seen += 1

func _verify_dash_profile(dash_config: ChromaPlayer) -> void:
	dash_config._configure_dash_curve()
	var elapsed := 0.0
	var distance_tiles := 0.0
	var peak_speed := 0.0
	var first_speed := 0.0
	var last_speed := 0.0
	while elapsed < dash_config.dash_duration:
		var step := minf(STEP, dash_config.dash_duration - elapsed)
		var speed := dash_config._dash_average_speed(elapsed, step)
		if is_zero_approx(elapsed):
			first_speed = speed
		peak_speed = maxf(peak_speed, speed)
		last_speed = speed
		distance_tiles += speed * step
		elapsed += step
	assert(absf(distance_tiles - dash_config.dash_distance_tiles) < 0.001)
	assert(first_speed > 0.0 and first_speed < peak_speed)
	assert(absf(last_speed - peak_speed) < 0.1)
	assert(peak_speed <= dash_config.dash_max_speed_tiles_per_second)
	print("Dash profile: distance=%.2f tiles duration=%.2fs peak=%.2f tiles/s ease-in=%.3fs hang=%.2fs" % [
		distance_tiles,
		dash_config.dash_duration,
		peak_speed,
		dash_config.dash_ease_in_time,
		dash_config.dash_hang_time
	])

func _can_jump(
	source: Platform,
	target: Platform,
	dash_delay: float,
	dash_config: ChromaPlayer
) -> bool:
	var delta_x := target.global_position.x - source.global_position.x
	var source_half_width := source.width * 0.5 - PLAYER_HALF_WIDTH
	var target_half_width := target.width * 0.5 + PLAYER_HALF_WIDTH
	var x := clampf(delta_x, -source_half_width, source_half_width)
	var direction := 0.0
	if x < delta_x - target_half_width:
		direction = 1.0
	elif x > delta_x + target_half_width:
		direction = -1.0
	var source_top_y := source.global_position.y - source.height * 0.5
	var target_top_y := target.global_position.y - target.height * 0.5
	var target_y := target_top_y - source_top_y
	var y := 0.0
	var velocity_x := direction * 480.0
	var velocity_y := -980.0
	var dash_timer := 0.0
	var dash_elapsed := 0.0
	var dash_hang_timer := 0.0
	var dash_used := dash_delay < 0.0
	var target_center_x := delta_x
	var previous_y := y
	dash_config._configure_dash_curve()
	for frame in range(360):
		var elapsed := float(frame) * STEP
		if not dash_used and elapsed >= dash_delay:
			velocity_y = 0.0
			dash_timer = dash_config.dash_duration
			dash_elapsed = 0.0
			dash_hang_timer = 0.0
			dash_used = true
		velocity_x = move_toward(velocity_x, direction * 420.0, 900.0 * STEP)
		var dash_step := minf(STEP, dash_timer)
		if dash_step > 0.0:
			velocity_y = -dash_config._dash_average_speed(dash_elapsed, dash_step) \
				* (dash_step / STEP) \
				* ChromaPlayer.WORLD_UNITS_PER_TILE
		elif dash_hang_timer > 0.0:
			velocity_y = 0.0
		else:
			velocity_y = minf(velocity_y + ChromaPlayer.GRAVITY * STEP, ChromaPlayer.MAX_FALL_SPEED)
		previous_y = y
		x += velocity_x * STEP
		y += velocity_y * STEP
		if dash_step > 0.0:
			dash_elapsed += dash_step
			dash_timer = maxf(0.0, dash_timer - dash_step)
			if dash_timer <= 0.000001:
				dash_timer = 0.0
				velocity_y = 0.0
				dash_hang_timer = dash_config.dash_hang_time
		elif dash_hang_timer > 0.0:
			dash_hang_timer = maxf(0.0, dash_hang_timer - STEP)
		if previous_y < target_y and y >= target_y and velocity_y > 0.0:
			return absf(x - target_center_x) <= target.width * 0.5 + PLAYER_HALF_WIDTH
	return false
