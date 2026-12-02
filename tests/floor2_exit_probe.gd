extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var level := preload("res://scenes/levels/TrainingLevel.tscn").instantiate() as TrainingLevel
	level.level_id = "floor_2"
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	var finish := level.get_node("FinishPlatform") as Platform
	var finish_collision := finish.get_node("Collision") as CollisionShape2D
	var finish_shape := finish_collision.shape as RectangleShape2D
	var portal := level.get_node("ExitPane") as LevelExitPortal
	var portal_collision := portal.get_node("Collision") as CollisionShape2D
	var portal_shape := portal_collision.shape as RectangleShape2D
	var route79 := level.get_node("RoutePlatform79") as Platform
	var gear := level.get_node("Floor2ApproachCheckpointGear") as CheckpointGear

	assert(is_equal_approx(finish.position.x, 960.0))
	assert(is_equal_approx(finish.width, 512.0))
	assert(is_equal_approx(finish.height, 32.0))
	assert(finish.brass and finish.phase_colors.is_empty())
	assert(not finish.floor2_safety_enabled)
	assert(finish.floor1_stained_glass_style)
	assert(is_equal_approx(finish_shape.size.x, 512.0))
	assert(is_equal_approx(finish_shape.size.y, 32.0))
	assert(finish_collision.one_way_collision)
	assert(finish.is_solid_for("red") and finish.is_solid_for("yellow") and finish.is_solid_for("blue"))
	assert(is_equal_approx(finish.floor1_artwork.modulate.a, 1.0))
	level._on_attunement_changed("blue")
	level._on_beat_changed(PhaseClock.beat_index + 1)
	assert(finish.brass and finish.phase_colors.is_empty())
	assert(is_equal_approx(finish.floor1_artwork.modulate.a, 1.0))

	assert(portal.scene_file_path == "res://scenes/LevelExitPortal.tscn")
	assert(portal.body_entered.is_connected(Callable(portal, "_on_body_entered")))
	assert(level.has_method("complete_level"))
	assert(is_equal_approx(portal.position.x, finish.position.x + 192.0))
	var finish_top := finish.global_position.y - finish.height * 0.5
	assert(is_equal_approx(portal.position.y + 100.0, finish_top))
	assert(portal.z_index == 4 and level.player.z_index == 5)
	assert(is_equal_approx(portal_shape.size.x, 112.0))
	assert(is_equal_approx(portal_shape.size.y, 200.0))

	var player := level.player as ChromaPlayer
	var camera := player.get_node("Camera2D") as Camera2D
	var physics_was_enabled := player.is_physics_processing()
	player.set_physics_process(false)
	player.global_position = Vector2(finish.position.x, finish_top)
	camera.reset_smoothing()
	camera.force_update_scroll()
	await get_tree().process_frame
	var portal_canvas := portal.get_global_transform_with_canvas()
	var portal_screen_bounds := Rect2(
		portal_canvas * Vector2(-86.0, -111.0),
		Vector2(172.0, 222.0) * portal_canvas.get_scale()
	)
	var finish_canvas := finish.get_global_transform_with_canvas()
	var finish_screen_bounds := Rect2(
		finish_canvas * Vector2(-finish.width * 0.5, -finish.height * 0.5),
		Vector2(finish.width, finish.height) * finish_canvas.get_scale()
	)
	var viewport_bounds := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	assert(viewport_bounds.encloses(portal_screen_bounds))
	var hud_ui := level.hud.get_node("UI") as Control
	for control_name in ["LeftPanel", "CenterPanel", "RightPanel", "ChallengePill"]:
		var hud_panel := hud_ui.get_node(control_name) as Control
		assert(not portal_screen_bounds.intersects(hud_panel.get_global_rect()))
		assert(not finish_screen_bounds.intersects(hud_panel.get_global_rect()))
	var window_size := DisplayServer.window_get_size()
	print("Floor 2 viewport check: window=%dx%d viewport=%dx%d; exit and portal clear of HUD." % [
		window_size.x,
		window_size.y,
		int(viewport_bounds.size.x),
		int(viewport_bounds.size.y)
	])
	player.set_physics_process(physics_was_enabled)

	assert(route79.floor2_safety_enabled)
	assert(route79.color_name == "red" and not route79.brass)
	assert(gear.checkpoint_id == "floor_exit")
	assert(gear.checkpoint_order == 7)
	assert(gear.supporting_platform == route79)
	assert(is_equal_approx(gear.global_position.x, 1120.0))
	assert(is_equal_approx(gear.global_position.y, route79.global_position.y + 3.0))
	assert(level.shards_nodes.size() == 7)
	var relocated_shard: ColorCollectible
	for shard_value in level.shards_nodes:
		var shard := shard_value as ColorCollectible
		if is_equal_approx(shard.global_position.x, 880.0):
			relocated_shard = shard
			break
	assert(is_instance_valid(relocated_shard))
	assert(relocated_shard.color_name == "red")
	assert(is_equal_approx(relocated_shard.global_position.y, route79.global_position.y - 82.0))
	var shard_visual_bounds := Rect2(
		relocated_shard.global_position + Vector2(-27.15, -54.3),
		Vector2(54.3, 108.6)
	)
	var portal_visual_bounds := Rect2(
		portal.global_position + Vector2(-86.0, -111.0),
		Vector2(172.0, 222.0)
	)
	var gear_glow_bounds := Rect2(
		gear.global_position - Vector2(70.0, 70.0),
		Vector2(140.0, 140.0)
	)
	assert(not shard_visual_bounds.intersects(portal_visual_bounds))
	assert(not gear_glow_bounds.intersects(portal_visual_bounds))
	assert(not shard_visual_bounds.intersects(gear_glow_bounds))

	level._on_checkpoint_activated("floor_exit", gear.global_position + Vector2(0, 42))
	assert(level.current_checkpoint_order == 7)
	assert(level.current_checkpoint_platform == route79)
	level.respawn_at_checkpoint()
	var route_collision := route79.get_node("Collision") as CollisionShape2D
	var route_bounds: Rect2 = route_collision.global_transform * route_collision.shape.get_rect()
	assert(is_equal_approx(level.player.global_position.y, route_bounds.position.y))
	assert(level.player.global_position.x >= route_bounds.position.x + 13.0)
	assert(level.player.global_position.x <= route_bounds.end.x - 13.0)
	print("Floor 2 exit probe: finish=512x32 brass, portal +192/-100, final checkpoint respawns on RoutePlatform79, 7 shards.")
	level.queue_free()
	await get_tree().process_frame
	get_tree().quit(0)
