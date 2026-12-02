extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/levels/Main.tscn")
const IDS: Array[String] = ["training", "floor_1", "floor_2", "floor_3", "floor_4", "floor_5"]

var main_node: Node
var baseline: Dictionary = {}
var challenge_baseline := Rect2()
var saved_selections: Dictionary = {}
var saved_unlocked: Array = []
var test_viewport: SubViewport

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var requested_size := OS.get_environment("BRIEFING_PROBE_SIZE").split("x")
	var viewport_size := Vector2(1920.0, 1080.0)
	if requested_size.size() == 2:
		viewport_size = Vector2(float(requested_size[0]), float(requested_size[1]))
	var viewport_container := SubViewportContainer.new()
	viewport_container.name = "TestViewportContainer"
	viewport_container.position = Vector2.ZERO
	viewport_container.size = viewport_size
	viewport_container.stretch = false
	add_child(viewport_container)
	test_viewport = SubViewport.new()
	test_viewport.name = "TestViewport"
	test_viewport.size = Vector2i(viewport_size)
	test_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_container.add_child(test_viewport)
	main_node = MAIN_SCENE.instantiate()
	test_viewport.add_child(main_node)
	await get_tree().process_frame
	saved_unlocked = PlayerData.unlocked_floors.duplicate()
	for floor_id in IDS.slice(1):
		if not PlayerData.unlocked_floors.has(floor_id):
			PlayerData.unlocked_floors.append(floor_id)
	main_node.show_tower_map()
	await _settle()
	for floor_id in IDS:
		if floor_id != "training":
			saved_selections[floor_id] = GameState.get_selection(floor_id)
		var button_name := "Training" if floor_id == "training" else "Floor%d" % int(floor_id.trim_prefix("floor_"))
		var map_button := main_node.current_screen.get_node("FloorButtons/" + button_name) as Button
		assert(is_instance_valid(map_button) and not map_button.disabled)
		map_button.pressed.emit()
		await _settle()
		var briefing := main_node.current_screen as TrainingBriefing
		assert(is_instance_valid(briefing))
		assert(briefing._level_id == floor_id)
		assert(briefing._start_scene_available)
		assert(not briefing.start_button.disabled)
		assert(briefing.goals.get_child_count() == 3)
		var rects := _capture_rects(briefing)
		if floor_id == "training":
			baseline = rects
			assert(briefing.title_label.text == "TRAINING LEVEL: WINDING STAIRS")
			assert(briefing.intro_label.text == TrainingBriefing.INTRO_TEXT)
			assert(briefing.goals.get_child(1).get_node("Plate/Label").text == "COLLECT 16 SHARDS")
			assert(not is_instance_valid(briefing.challenges_button))
		else:
			for key in ["card", "title", "intro", "goal_0_plate", "goal_0_label", "goal_1_plate", "goal_1_label", "goal_2_plate", "goal_2_label", "how", "start", "back"]:
				assert(_rects_equal(rects[key], baseline[key]), "%s geometry changed on %s" % [key, floor_id])
			if floor_id == "floor_1":
				challenge_baseline = _rect(briefing.challenges_button)
			else:
				assert(_rects_equal(_rect(briefing.challenges_button), challenge_baseline), "Challenges geometry changed on %s" % floor_id)
		assert(briefing.goals.get_child(0).get_node("Icon").texture != null)
		assert(briefing.goals.get_child(1).get_node("Icon").texture != null)
		assert(briefing.goals.get_child(2).get_node("Icon").texture != null)
		if floor_id == "floor_2":
			assert(briefing.goals.get_child(2).get_node("Plate/Label").text.contains("7"))
		if floor_id == "floor_3":
			assert(briefing.goals.get_child(2).get_node("Plate/Label").text.contains("16"))
		briefing.open_how()
		await get_tree().create_timer(0.25).timeout
		assert(briefing.how_open and briefing.overlay.visible)
		briefing.close_how()
		await get_tree().create_timer(0.25).timeout
		assert(not briefing.how_open)
		if floor_id != "training":
			briefing.open_challenge_overlay()
			await _settle()
			assert(briefing.challenge_overlay_open)
			if floor_id == "floor_1":
				briefing.challenge_overlay._on_row_activated("all_shards")
				assert(GameState.get_selection(floor_id).has("all_shards"))
			await briefing.challenge_overlay.close_overlay()
			await _settle()
			assert(not briefing.challenge_overlay_open)
		briefing._back()
		await _settle()
		assert(main_node.screen_name == "tower_map")
		print("BRIEFING PROBE PASS id=%s rects=%s" % [floor_id, str(rects)])

	for floor_id in IDS.slice(1):
		main_node.selected_floor = floor_id
		main_node.start_selected_level()
		await _settle()
		assert(main_node.screen_name == "training")
		assert(main_node.current_screen.level_id == floor_id)
		if floor_id == "floor_1":
			assert(GameState.active_challenges.has("all_shards"))
		main_node.show_tower_map()
		await _settle()
		assert(main_node.screen_name == "tower_map")

	for floor_id in saved_selections:
		GameState.set_selection(floor_id, saved_selections[floor_id])
	PlayerData.unlocked_floors = saved_unlocked
	print("BRIEFING PROBE ALL PASS viewport=%s" % str(test_viewport.get_visible_rect().size))
	get_tree().quit()

func _settle() -> void:
	for _frame in range(35):
		await get_tree().process_frame

func _capture_rects(briefing: TrainingBriefing) -> Dictionary:
	var result := {
		"card": _rect(briefing.card),
		"title": _rect(briefing.title_label),
		"intro": _rect(briefing.intro_label),
		"how": _rect(briefing.how_button),
		"start": _rect(briefing.start_button),
		"back": _rect(briefing.back_button)
	}
	for index in range(briefing.goals.get_child_count()):
		var column := briefing.goals.get_child(index)
		result["goal_%d_plate" % index] = _rect(column.get_node("Plate"))
		result["goal_%d_label" % index] = _rect(column.get_node("Plate/Label"))
	return result

func _rect(control: Control) -> Rect2:
	return control.get_global_rect()

func _rects_equal(left: Rect2, right: Rect2) -> bool:
	return left.position.distance_to(right.position) < 1.0 and left.size.distance_to(right.size) < 1.0
