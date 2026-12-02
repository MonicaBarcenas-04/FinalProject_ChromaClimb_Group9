extends Node2D
class_name TrainingLevel

signal return_to_menu
signal main_menu_requested
signal restart_requested(level_id: String)
signal change_challenges_requested(level_id: String)
signal level_completed(run_score: int, run_shards: int, run_time: float, challenge_results: Dictionary)

@export var music: AudioStream
@export var bank_on_collect := false

const TILE := 64.0
const STEP_Y := 128.0
const OFFSET_X := 180.0
const PLATFORM_W := 256.0
const SHARD_OFFSET := 72.0
const CENTER_X := 960.0
const FLOOR3_CENTER_X := 967.0
const FLOOR4_CENTER_X := 967.0
const SCREEN_CENTER_X := CENTER_X
const TRAINING_GROUND_TOP_Y := 900.0
const FLOOR1_PLATFORM_COUNT := 30
const FLOOR1_GROUND_TOP_Y := 900.0
const FLOOR1_LEFT_X := 780.0
const FLOOR1_RIGHT_X := 1140.0
const FLOOR1_PLATFORM_STEP_Y := 2.5 * TILE
const FLOOR1_SHARD_OFFSET := 1.2 * TILE
const FLOOR1_PLATFORM_HEIGHT := PlatformSpec.COLLISION_TOP_THICKNESS_PX
const FLOOR1_CAMERA_PLAYER_SCREEN_FRACTION := 0.70
const TRAINING_PLATFORM_ENTRIES := [
	{"id": "P1", "side": "right", "height": 128, "width": PLATFORM_W, "type": "red"},
	{"id": "P2", "side": "left", "height": 256, "width": PLATFORM_W, "type": "blue"},
	{"id": "P3", "side": "right", "height": 384, "width": PLATFORM_W, "type": "yellow"},
	{"id": "P4", "side": "left", "height": 512, "width": PLATFORM_W, "type": "red"},
	{"id": "P5", "side": "right", "height": 640, "width": PLATFORM_W, "type": "blue"},
	{"id": "P6", "side": "left", "height": 768, "width": PLATFORM_W, "type": "yellow"},
	{"id": "P7", "side": "right", "height": 896, "width": PLATFORM_W, "type": "red"},
	{"id": "P8", "side": "left", "height": 1024, "width": PLATFORM_W, "type": "blue"},
	{"id": "P9", "side": "right", "height": 1152, "width": PLATFORM_W, "type": "yellow"},
	{"id": "P10", "side": "left", "height": 1280, "width": PLATFORM_W, "type": "red"},
	{"id": "P11", "side": "right", "height": 1408, "width": PLATFORM_W, "type": "blue"},
	{"id": "P12", "side": "left", "height": 1536, "width": PLATFORM_W, "type": "yellow"},
	{"id": "P13", "side": "right", "height": 1664, "width": PLATFORM_W, "type": "red"},
	{"id": "P14", "side": "left", "height": 1792, "width": PLATFORM_W, "type": "blue"},
	{"id": "P15", "side": "right", "height": 1920, "width": PLATFORM_W, "type": "yellow"},
	{"id": "P16", "side": "left", "height": 2048, "width": PLATFORM_W, "type": "red"},
	{"id": "P17", "side": "center", "height": 2176, "width": 640, "type": "brass"},
]
const HEIGHT_METER_BOTTOM := 910.0
const HEIGHT_METER_RANGE := 738.0
const START_X := 480.0
const START_Y := 1080.0
const PLAYER_SCENE := preload("res://scenes/actors/Player.tscn")
const PLATFORM_SCENE := preload("res://scenes/world/Platform.tscn")
const COLOR_PLATFORM_SCENE := preload("res://scenes/ColorPlatform.tscn")
const COLLECTIBLE_SCENE := preload("res://scenes/world/Collectible.tscn")
const CHECKPOINT_SCENE := preload("res://scenes/world/Checkpoint.tscn")
const HAZARD_SCENE := preload("res://scenes/world/Hazard.tscn")
const PENDULUM_BLADE_SCENE := preload("res://scenes/world/PendulumBlade.tscn")
const BLACK_GLASS_SCENE := preload("res://scenes/world/BlackGlass.tscn")
const LEVEL_EXIT_PORTAL_SCENE := preload("res://scenes/LevelExitPortal.tscn")
const GAME_OVER_FRAME := preload("res://pics/ui/game_over_frame.png")
const GAME_OVER_FONT := preload("res://assets/fonts/CinzelDecorative-Regular.ttf")
const GAME_OVER_BUTTON_SCENE := preload("res://scenes/ui/MenuButton.tscn")
const GAME_OVER_BUTTON_SCRIPT := preload("res://scripts/ui/AnimatedButton.gd")
const LEVELS := {
	"training": {
		"title": "TRAINING LEVEL  ·  WINDING STAIRS",
		"objective": "LEARN THE CLIMBING CONTROLS",
		"height": 32.0,
		"beat": 2.0,
		"json": "res://data/levels/training.json"
	},
	"floor_1": {
		"title": "FLOOR 1  ·  GEARWORKS BASE",
		"objective": "REACH THE TOP OF THE GEARWORKS",
		"height": 75.0,
		"beat": 2.0,
		"json": "res://data/levels/floor_1.json"
	},
	"floor_2": {
		"title": "FLOOR 2  ·  PENDULUM HALL",
		"objective": "CLIMB PAST THE PENDULUMS",
		"height": 80.0,
		"beat": 1.6,
		"json": "res://data/levels/floor_2.json"
	},
	"floor_3": {
		"title": "FLOOR 3  ·  GALLERY OF GLASS",
		"objective": "BLEND COLORS TO REACH THE TOP",
		"height": 100.0,
		"beat": 1.4,
		"json": "res://data/levels/floor_3.json"
	},
	"floor_4": {
		"title": "FLOOR 4  ·  CHIME CHAMBER",
		"objective": "JUMP OR DASH OVER THE CHIME SHOCKWAVES",
		"height": 110.0,
		"beat": 1.2,
		"json": "res://data/levels/floor_4.json"
	},
	"floor_5": {
		"title": "FLOOR 5  ·  THE APEX DIAL",
		"objective": "OUTCLIMB THE UMBRA TO THE APEX DIAL",
		"height": 120.0,
		"beat": 1.0,
		"json": "res://data/levels/floor_5.json"
	},
}

var level_id := "training"
@export var total_shards := 30
@export var level_complete_hold := 1.5
@export var background_texture: Texture2D
@export var checkpoint_fall_threshold_tiles: Dictionary = {
	"floor_1": 6.0,
	"floor_2": 6.0,
	"floor_3": 6.0,
	"floor_4": 6.0,
	"floor_5": 6.0,
}
@export_range(8.0, 40.0, 1.0) var safety_floor_catch_depth_tiles := 20.0
var level_title := ""
var player: CharacterBody2D
var camera: Camera2D
var backdrop: TowerBackdrop
var hud: CanvasLayer
var platforms: Array = []
var checkpoint_records: Array[Dictionary] = []
var black_glass_nodes: Array[BlackGlass] = []
var shards_nodes: Array[Area2D] = []
var checkpoint_position := Vector2(840.0, 887.0)
var current_checkpoint_id := "start"
var current_checkpoint_order := 0
var current_checkpoint_platform: Platform
var current_checkpoint_gear_x := INF
var current_checkpoint_platform_top_y := INF
var start_y := 887.0
var score := 0
var par_time := 0.0
var phase_beat_length := 2.0
var floor2_rules: Dictionary = {}
var per_platform_switching := false
var platform_switch_data: Dictionary = {}
var platform_color_overrides: Dictionary = {}
var switch_color_hold_beats := 1
var paused := false
var phase_connection: Callable
var quit_confirm_layer: CanvasLayer
var hud_timer: Label
var hud_timer_hint: Label
var hud_score: Label
var hud_height: Label
var hud_shards: Label
var hud_objective: Label
var hud_stage: Label
var hud_challenge_shards: Label
var tutorial_label: Label
var height_fill: ColorRect
var color_icons: Array[Panel] = []
var starting_platform: Platform
var floor2_start_spawn_marker: Marker2D
var checkpoint_safety_catch_y := INF
var respawn_invulnerability_remaining := 0.0
var training_p17: Platform
var last_training_respawn_position := Vector2.ZERO
var highest_camera_y := INF
var run_started := false
var is_finishing := false
var previous_debug_collisions_hint := false
var floor1_debug_enabled := false
var floor1_reachability_failures: Array[int] = []
var floor2_attune_buffer_color := ""
var floor2_attune_buffer_remaining := 0.0
var floor2_falls_by_section: Dictionary = {}
var floor2_debug_label: Label
var floor2_prism_label: Label
var floor3_prism_platform: Platform
var floor2_debug_used := false
var floor2_debug_invulnerable := false
var floor2_pendulum_debug := false
var floor5_umbra: Node2D
var floor5_umbra_warning: ColorRect
var floor5_umbra_flash: ColorRect
var floor5_crumbling_heights: Array[int] = []

func _ready() -> void:
	var level: Dictionary = LEVELS.get(level_id, LEVELS["training"])
	level_title = String(level["title"])
	run_started = false
	is_finishing = false
	phase_beat_length = float(level["beat"])
	floor2_rules.clear()
	floor2_attune_buffer_color = ""
	floor2_attune_buffer_remaining = 0.0
	floor2_falls_by_section.clear()
	floor2_debug_used = false
	floor2_debug_invulnerable = false
	floor2_pendulum_debug = false
	checkpoint_records.clear()
	current_checkpoint_id = "start"
	current_checkpoint_order = 0
	current_checkpoint_platform = null
	current_checkpoint_gear_x = INF
	current_checkpoint_platform_top_y = INF
	respawn_invulnerability_remaining = 0.0
	set_process_unhandled_key_input(true)
	start_y = TRAINING_GROUND_TOP_Y if level_id == "training" \
		else FLOOR1_GROUND_TOP_Y if level_id in ["floor_1", "floor_3", "floor_4"] else START_Y - TILE * 3.0
	var starting_center_x := FLOOR3_CENTER_X if level_id == "floor_3" else FLOOR4_CENTER_X if level_id == "floor_4" else SCREEN_CENTER_X
	checkpoint_position = Vector2(starting_center_x, start_y - 13.0) if level_id in ["floor_1", "floor_3", "floor_4"] \
		else Vector2(START_X + 7.0 * TILE, start_y - 13.0)
	if level_id == "floor_1":
		previous_debug_collisions_hint = get_tree().debug_collisions_hint
		UIDiagnostics.debug_log("GEARWORKS debug_collisions_hint before=%s" % str(previous_debug_collisions_hint))
		get_tree().debug_collisions_hint = false
		UIDiagnostics.debug_log("GEARWORKS debug_collisions_hint after=%s" % str(get_tree().debug_collisions_hint))
	PhaseClock.active = not uses_jump_start_timer()
	_build_backdrop()
	_load_level_data(String(level["json"]))
	if level_id == "floor_5":
		_build_floor5_umbra()
	_build_player()
	call_deferred("_position_lumi_on_start_platform")
	var shard_total := shards_nodes.size()
	var start_timer_immediately := level_id != "training" and not uses_jump_start_timer()
	ChallengeTracker.start_level(level_id, shard_total, par_time, start_timer_immediately)
	ChallengeTracker.set_checkpoint(checkpoint_position.y)
	_build_hud(level)
	PhaseClock.reset(phase_beat_length)
	phase_connection = _on_beat_changed
	if level_id != "training":
		ChallengeManager.start_level(level_id, shards_nodes.size())
		if not ChallengeManager.challenge_failed.is_connected(_on_challenge_failed):
			ChallengeManager.challenge_failed.connect(_on_challenge_failed)
	if not PhaseClock.beat_changed.is_connected(phase_connection):
		PhaseClock.beat_changed.connect(phase_connection)
	_update_all_platforms()
	set_process(true)

func _exit_tree() -> void:
	AudioManager.stop_sfx("shard_collect")
	if phase_connection.is_valid() and PhaseClock.beat_changed.is_connected(phase_connection):
		PhaseClock.beat_changed.disconnect(phase_connection)
	PhaseClock.active = true
	if get_tree() != null:
		if level_id == "floor_1":
			get_tree().debug_collisions_hint = previous_debug_collisions_hint
		get_tree().paused = false
	ChallengeTracker.stop_level()
	if ChallengeManager.challenge_failed.is_connected(_on_challenge_failed):
		ChallengeManager.challenge_failed.disconnect(_on_challenge_failed)

func _process(delta: float) -> void:
	if paused:
		return
	respawn_invulnerability_remaining = maxf(
		0.0,
		respawn_invulnerability_remaining - delta
	)
	if is_finishing:
		if level_id == "floor_1":
			_update_floor1_camera()
		return
	if is_instance_valid(player):
		if level_id == "floor_5":
			_update_floor5_umbra(delta)
		if level_id != "training":
			ChallengeManager.check_timer(ChallengeTracker.current_time())
		if uses_checkpoint_respawn():
			if level_id == "floor_1":
				_update_floor1_camera()
				_update_floor1_top_fade()
			_check_checkpoint_fall()
		else:
			ChallengeTracker.check_flawless(player.global_position.y)
			_update_training_respawn()
			_update_training_top_fade()
			camera.global_position = Vector2(960.0, player.global_position.y - 216.0)
			if player.global_position.y > TRAINING_GROUND_TOP_Y + 220.0:
				_respawn_player_at(last_training_respawn_position, true)
			_update_training_tutorial()
	if level_id in ["floor_2", "floor_3", "floor_4", "floor_5"]:
		_update_floor2_phase_warnings()
	_update_hud()

func _physics_process(delta: float) -> void:
	if level_id not in ["floor_2", "floor_3", "floor_4", "floor_5"] or not is_instance_valid(player) or paused:
		return
	if floor2_attune_buffer_remaining > 0.0:
		if player.color_cooldown <= 0.0 \
				and not floor2_attune_buffer_color.is_empty() \
				and player.attuned_color != floor2_attune_buffer_color:
			player.switch_color(floor2_attune_buffer_color)
		floor2_attune_buffer_remaining = maxf(0.0, floor2_attune_buffer_remaining - delta)
	for platform_value in platforms:
		var platform := platform_value as Platform
		if platform.floor2_safety_enabled:
			platform.update_floor2_safety(delta, player)

func _input(event: InputEvent) -> void:
	if level_id != "floor_2" or not event is InputEventKey or not event.pressed or event.echo:
		return
	var color := _floor2_color_for_input_event(event)
	if not color.is_empty():
		floor2_attune_buffer_color = color
		floor2_attune_buffer_remaining = float(floor2_rules.get("attune_buffer", 0.12))

func _floor2_color_for_input_event(event: InputEventKey) -> String:
	match event.keycode:
		KEY_J:
			return "red"
		KEY_K:
			return "yellow"
		KEY_L:
			return "blue"
	return ""

func _unhandled_key_input(event: InputEvent) -> void:
	if is_finishing:
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F3 and is_instance_valid(player):
		var cosmetic_layers := player.get_node_or_null("Visual/CosmeticLayers")
		if is_instance_valid(cosmetic_layers) and cosmetic_layers.has_method("toggle_debug"):
			cosmetic_layers.call("toggle_debug")
	if level_id == "floor_2" and event.keycode == KEY_F3:
		floor2_pendulum_debug = not floor2_pendulum_debug
		for pendulum_value in get_tree().get_nodes_in_group("floor2_pendulum_blades"):
			if is_instance_valid(pendulum_value) and pendulum_value.has_method("set_debug_visible"):
				pendulum_value.set_debug_visible(floor2_pendulum_debug)
		get_viewport().set_input_as_handled()
		return
	if level_id in ["training", "floor_1"] and event.keycode == KEY_F3:
		floor1_debug_enabled = not floor1_debug_enabled
		queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if level_id == "floor_2" and OS.is_debug_build():
		for shortcut_index in range(1, 6):
			var action := "debug_tp_%d" % shortcut_index
			if event.is_action_pressed(action):
				_mark_floor2_debug_run()
				_debug_teleport_floor2(shortcut_index)
				get_viewport().set_input_as_handled()
				return
		if event.is_action_pressed("debug_god"):
			_mark_floor2_debug_run()
			floor2_debug_invulnerable = not floor2_debug_invulnerable
			_update_floor2_debug_label()
			get_viewport().set_input_as_handled()
			return
	if event.keycode == KEY_ESCAPE or event.keycode == KEY_PAUSE:
		_show_pause_menu()
		get_viewport().set_input_as_handled()

func _mark_floor2_debug_run() -> void:
	if floor2_debug_used:
		return
	floor2_debug_used = true
	ChallengeManager.stop_level()
	_update_floor2_debug_label()

func _update_floor2_debug_label() -> void:
	if not is_instance_valid(floor2_debug_label):
		return
	floor2_debug_label.text = "DEBUG  |  GOD %s" % ("ON" if floor2_debug_invulnerable else "OFF")
	floor2_debug_label.visible = floor2_debug_used

func _debug_teleport_floor2(shortcut_index: int) -> void:
	var target_heights := {
		1: 0.0,
		2: 13.0,
		3: 41.0,
		4: 53.0,
		5: 75.0
	}
	var target_platform := starting_platform if shortcut_index == 1 \
		else _nearest_floor2_platform(float(target_heights.get(shortcut_index, 0.0)))
	if not is_instance_valid(target_platform):
		push_error("Floor 2 debug teleport could not find a safe platform for shortcut %d." % shortcut_index)
		return
	var platform_collision := target_platform.get_node_or_null("Collision") as CollisionShape2D
	var player_collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if platform_collision == null or player_collision == null \
			or platform_collision.shape == null or player_collision.shape == null:
		push_error("Floor 2 debug teleport requires platform and player collision shapes.")
		return
	player.global_position = target_platform.global_position
	var platform_bounds: Rect2 = platform_collision.global_transform * platform_collision.shape.get_rect()
	var player_bounds: Rect2 = player_collision.global_transform * player_collision.shape.get_rect()
	player.global_position += Vector2(
		platform_bounds.get_center().x - player_bounds.get_center().x,
		platform_bounds.position.y - player_bounds.end.y
	)
	player.velocity = Vector2.ZERO
	player.air_dash_ready = true
	var teleport_height := (START_Y - target_platform.global_position.y) / TILE
	current_checkpoint_id = "debug_%d" % int(round(teleport_height))
	current_checkpoint_order = 0
	for record in checkpoint_records:
		if float(record.get("height", INF)) <= teleport_height:
			current_checkpoint_order = maxi(
				current_checkpoint_order,
				int(record.get("order", 0))
			)
	current_checkpoint_platform = target_platform
	current_checkpoint_gear_x = INF
	current_checkpoint_platform_top_y = platform_bounds.position.y
	checkpoint_position = player.global_position
	ChallengeTracker.set_checkpoint(current_checkpoint_platform_top_y)
	_clear_floor2_prism_hint()
	if is_instance_valid(camera):
		var viewport_height := get_viewport_rect().size.y / maxf(camera.zoom.y, 0.001)
		camera.limit_bottom = int(ceilf(player.global_position.y + viewport_height * 0.5))
		camera.global_position = player.global_position
		camera.reset_smoothing()
		camera.force_update_scroll()

func _nearest_floor2_platform(target_height: float) -> Platform:
	var nearest: Platform
	var nearest_distance := INF
	for platform_value in platforms:
		var platform := platform_value as Platform
		if platform == starting_platform:
			continue
		var platform_height := (START_Y - platform.global_position.y) / TILE
		if platform_height >= 80.0:
			continue
		var distance := absf(platform_height - target_height)
		if distance < nearest_distance:
			nearest = platform
			nearest_distance = distance
	return nearest

func _register_floor2_fall() -> void:
	var section_height := maxf(0.0, (START_Y - checkpoint_position.y) / TILE)
	var section_id := int(floor(section_height / 12.0))
	var fall_count := int(floor2_falls_by_section.get(section_id, 0)) + 1
	floor2_falls_by_section[section_id] = fall_count
	if fall_count >= 2:
		_show_floor2_prism_hint()

func _show_floor2_prism_hint() -> void:
	if not is_instance_valid(tutorial_label) or not is_instance_valid(player):
		return
	var nearest: Platform
	var nearest_y := -INF
	for platform_value in platforms:
		var platform := platform_value as Platform
		if platform.brass or platform.global_position.y >= checkpoint_position.y - TILE * 0.5:
			continue
		if platform.global_position.y > nearest_y:
			nearest = platform
			nearest_y = platform.global_position.y
	if not is_instance_valid(nearest):
		tutorial_label.text = "PRISM: Keep your color ready for the next platform."
		return
	var safe_color: String = player.attuned_color if nearest.is_solid_for(player.attuned_color) \
		else nearest.active_color
	var color_name: String = safe_color.capitalize()
	if level_id in ["floor_3", "floor_4", "floor_5"] and safe_color in ["orange", "green", "purple"]:
		var blend_action := "attune_orange" if safe_color == "orange" else \
			"attune_green" if safe_color == "green" else "attune_purple"
		var blend_key := PlayerData.get_blend_binding_label(blend_action)
		if is_instance_valid(floor3_prism_platform) and floor3_prism_platform != nearest:
			floor3_prism_platform.set_prism_hint_glow(false)
		floor3_prism_platform = nearest
		nearest.set_prism_hint_glow(true)
		tutorial_label.text = "PRISM: %s needs %s. Tap %s to attune." % [
			nearest.name, color_name, blend_key
		]
		return
	tutorial_label.text = "PRISM: %s is safe next. Switch to %s." % [
		nearest.name,
		color_name
	]

func _clear_floor2_prism_hint() -> void:
	if is_instance_valid(tutorial_label) and tutorial_label.text.begins_with("PRISM:"):
		tutorial_label.text = ""
	if is_instance_valid(floor3_prism_platform):
		floor3_prism_platform.set_prism_hint_glow(false)
	floor3_prism_platform = null

func _draw() -> void:
	if not floor1_debug_enabled:
		return
	if level_id == "training":
		if is_instance_valid(training_p17):
			var platform_collision := training_p17.get_node("Collision") as CollisionShape2D
			var platform_bounds: Rect2 = platform_collision.global_transform * platform_collision.shape.get_rect()
			var local_platform_bounds := Rect2(
				to_local(platform_bounds.position),
				to_local(platform_bounds.end) - to_local(platform_bounds.position)
			)
			draw_rect(local_platform_bounds, Color("#00E5FF", 0.12), false, 3.0)
			draw_line(
				to_local(platform_bounds.position),
				to_local(Vector2(platform_bounds.end.x, platform_bounds.position.y)),
				Color("#00E5FF"),
				3.0
			)
		for child in get_children():
			if child is LevelExitPortal:
				var trigger := child.get_node("Collision") as CollisionShape2D
				var trigger_bounds: Rect2 = trigger.global_transform * trigger.shape.get_rect()
				var local_trigger_bounds := Rect2(
					to_local(trigger_bounds.position),
					to_local(trigger_bounds.end) - to_local(trigger_bounds.position)
				)
				draw_rect(local_trigger_bounds, Color("#FFEB3B", 0.18), false, 3.0)
		return
	if level_id != "floor_1":
		return
	var route: Array[Platform] = []
	if is_instance_valid(starting_platform):
		route.append(starting_platform)
	for platform_value in platforms:
		route.append(platform_value as Platform)
	for route_index in range(route.size()):
		var platform := route[route_index]
		var bounds := _floor1_collision_rect(platform)
		var failed := floor1_reachability_failures.has(route_index)
		draw_rect(
			bounds,
			Color("#FF3030") if failed else Color("#F5E6C8"),
			false,
			3.0
		)
		if route_index > 0:
			_draw_floor1_jump_arc(
				route[route_index - 1],
				platform,
				failed
			)

func _draw_floor1_jump_arc(from_platform: Platform, to_platform: Platform, failed: bool) -> void:
	var from_bounds := _floor1_collision_rect(from_platform)
	var to_bounds := _floor1_collision_rect(to_platform)
	var direction := signf(to_bounds.get_center().x - from_bounds.get_center().x)
	if is_zero_approx(direction):
		direction = 1.0
	var horizontal_gap := _floor1_horizontal_edge_gap(from_bounds, to_bounds)
	var start_x := from_bounds.get_center().x + direction * from_bounds.size.x * 0.5
	var end_x := start_x + direction * horizontal_gap
	var rise := from_bounds.position.y - to_bounds.position.y
	var max_jump_height := 3.5 * TILE
	var gravity := ChromaPlayer.GRAVITY
	var initial_speed := sqrt(2.0 * gravity * max_jump_height)
	var discriminant := maxf(0.0, initial_speed * initial_speed - 2.0 * gravity * rise)
	var flight_time := (initial_speed + sqrt(discriminant)) / gravity
	var arc_color := Color("#FF3030") if failed else Color("#7DE8FF")
	var previous_point := Vector2(start_x, from_bounds.position.y)
	for segment in range(1, 33):
		var progress := float(segment) / 32.0
		var elapsed := flight_time * progress
		var point := Vector2(
			lerpf(start_x, end_x, progress),
			from_bounds.position.y - initial_speed * elapsed
				+ 0.5 * gravity * elapsed * elapsed
		)
		draw_line(previous_point, point, arc_color, 4.0, true)
		previous_point = point

func _update_floor1_camera() -> void:
	if not is_instance_valid(camera) or not is_instance_valid(player):
		return
	var viewport_height := get_viewport_rect().size.y / maxf(camera.zoom.y, 0.001)
	var player_screen_offset := (FLOOR1_CAMERA_PLAYER_SCREEN_FRACTION - 0.5) * viewport_height
	var target_y := player.global_position.y - player_screen_offset
	camera.global_position = Vector2(SCREEN_CENTER_X, target_y)

func _build_backdrop() -> void:
	backdrop = preload("res://scenes/world/TowerBackdrop.tscn").instantiate() as TowerBackdrop
	if level_id == "training":
		backdrop.area_name = "training"
	elif level_id == "floor_1":
		backdrop.area_name = "gearworks"
	else:
		backdrop.area_name = level_id
	add_child(backdrop)

func _build_player() -> void:
	player = PLAYER_SCENE.instantiate() as CharacterBody2D
	player.name = "Lumi"
	player.position = checkpoint_position
	player.z_index = 5
	if level_id == "floor_1":
		player.attuned_color = "red"
	elif level_id == "floor_2":
		player.color_cooldown_duration = float(floor2_rules.get("attune_cooldown", ChromaPlayer.COLOR_COOLDOWN))
	player.allow_blended_colors = level_id in ["floor_3", "floor_4", "floor_5"]
	player.connect("attunement_changed", _on_attunement_changed)
	if uses_checkpoint_respawn():
		player.dash_used.connect(_on_player_dash_used)
	if level_id == "training":
		player.jump_started.connect(start_training_timer)
	elif uses_jump_start_timer():
		player.jump_started.connect(_start_run_on_first_jump)
	add_child(player)
	camera = player.get_node("Camera2D") as Camera2D
	if level_id == "training":
		camera.limit_left = 0
		camera.limit_right = 1920
		camera.limit_bottom = 1200
		camera.limit_top = -2000
		camera.offset = Vector2(0.0, 24.0)
		camera.position_smoothing_enabled = false
	elif level_id == "floor_1":
		camera.limit_left = 0
		camera.limit_right = 1920
		camera.limit_bottom = 1200
		camera.limit_top = -4300
		camera.offset = Vector2.ZERO
		camera.position_smoothing_enabled = false
	elif level_id == "floor_2":
		camera.offset = Vector2.ZERO

func start_training_timer() -> void:
	if level_id == "training":
		ChallengeTracker.start_timer()

func uses_jump_start_timer() -> bool:
	return level_id in ["floor_1", "floor_2", "floor_3", "floor_4", "floor_5"]

func uses_checkpoint_respawn() -> bool:
	return level_id in ["floor_1", "floor_2", "floor_3", "floor_4", "floor_5"]

func _on_player_dash_used() -> void:
	if uses_checkpoint_respawn():
		ChallengeManager.report_dash_used()

func _start_run_on_first_jump() -> void:
	if not uses_jump_start_timer() or run_started:
		return
	run_started = true
	if level_id == "floor_5" and is_instance_valid(floor5_umbra):
		floor5_umbra.call("start_rising")
	if is_instance_valid(player) and player.jump_started.is_connected(_start_run_on_first_jump):
		player.jump_started.disconnect(_start_run_on_first_jump)
	ChallengeTracker.start_timer()
	PhaseClock.active = true
	UIDiagnostics.debug_log("RUN STARTED level=%s elapsed=%.2fs" % [level_id, ChallengeTracker.current_time()])
	if is_instance_valid(hud_timer_hint):
		var fade := create_tween()
		fade.tween_property(hud_timer_hint, "modulate:a", 0.0, 0.35)
		fade.tween_callback(func() -> void:
			if is_instance_valid(hud_timer_hint):
				hud_timer_hint.visible = false
		)

func _resume_phase_clock() -> void:
	PhaseClock.active = not uses_jump_start_timer() or run_started

func _position_lumi_on_start_platform() -> void:
	await get_tree().physics_frame

	if not is_instance_valid(player) or not is_instance_valid(starting_platform):
		push_error("Cannot position Lumi: player or starting platform is missing.")
		return

	var platform_collision := starting_platform.get_node_or_null("Collision") as CollisionShape2D
	var player_collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if platform_collision == null or player_collision == null:
		push_error("Cannot position Lumi: a platform or player collision shape is missing.")
		return
	if platform_collision.shape == null or player_collision.shape == null:
		push_error("Cannot position Lumi: a platform or player collision shape has no shape resource.")
		return

	var platform_bounds: Rect2 = platform_collision.global_transform * platform_collision.shape.get_rect()
	var player_bounds: Rect2 = player_collision.global_transform * player_collision.shape.get_rect()
	player.global_position += Vector2(
		platform_bounds.get_center().x - player_bounds.get_center().x,
		platform_bounds.position.y - player_bounds.end.y
	)
	player.velocity = Vector2.ZERO
	player.air_dash_ready = true

	var start_spawn_position := player.global_position
	if level_id == "floor_2" and is_instance_valid(floor2_start_spawn_marker):
		floor2_start_spawn_marker.global_position = start_spawn_position
		start_spawn_position = floor2_start_spawn_marker.global_position
	checkpoint_position = start_spawn_position
	last_training_respawn_position = start_spawn_position
	current_checkpoint_id = "start"
	current_checkpoint_order = 0
	current_checkpoint_platform = starting_platform
	current_checkpoint_gear_x = INF
	current_checkpoint_platform_top_y = platform_bounds.position.y
	if level_id == "floor_5" and is_instance_valid(floor5_umbra):
		floor5_umbra.call("set_checkpoint_top", current_checkpoint_platform_top_y)
	if uses_checkpoint_respawn():
		checkpoint_safety_catch_y = platform_bounds.end.y \
			+ safety_floor_catch_depth_tiles * TILE
		_create_checkpoint_safety_floor(checkpoint_safety_catch_y)
	ChallengeTracker.set_checkpoint(current_checkpoint_platform_top_y)
	if level_id == "training":
		camera.limit_left = 0
		camera.limit_right = 1920
		camera.limit_bottom = 1200
		camera.limit_top = -2000
		camera.offset = Vector2(0.0, 24.0)
		camera.position_smoothing_enabled = false
		camera.global_position = Vector2(960.0, player.global_position.y - 216.0)
		camera.reset_smoothing()
		camera.force_update_scroll()
	elif level_id == "floor_1":
		camera.limit_left = 0
		camera.limit_right = 1920
		camera.limit_bottom = 1200
		camera.limit_top = -4300
		camera.offset = Vector2.ZERO
		camera.position_smoothing_enabled = false
		var viewport_height := get_viewport_rect().size.y / maxf(camera.zoom.y, 0.001)
		var player_screen_offset := (FLOOR1_CAMERA_PLAYER_SCREEN_FRACTION - 0.5) * viewport_height
		highest_camera_y = player.global_position.y - player_screen_offset
		camera.global_position = Vector2(SCREEN_CENTER_X, highest_camera_y)
		camera.reset_smoothing()
		camera.force_update_scroll()
		_update_all_platforms()
		_update_color_icons(player.attuned_color)
		_update_floor1_top_fade()
	elif level_id == "floor_2":
		camera.limit_left = 0
		camera.limit_right = 1920
		camera.offset = Vector2.ZERO
		camera.position_smoothing_enabled = false
		var viewport_height := get_viewport_rect().size.y / maxf(camera.zoom.y, 0.001)
		var player_screen_offset := (FLOOR1_CAMERA_PLAYER_SCREEN_FRACTION - 0.5) * viewport_height
		var camera_y := player.global_position.y - player_screen_offset
		camera.limit_bottom = int(ceilf(camera_y + viewport_height * 0.5))
		camera.global_position = Vector2(CENTER_X, camera_y)
		camera.reset_smoothing()
		camera.force_update_scroll()
	elif level_id == "floor_5":
		camera.limit_left = 0
		camera.limit_right = 1920
		camera.limit_bottom = 1200
		camera.limit_top = -20000
		camera.offset = Vector2.ZERO
		camera.position_smoothing_enabled = false
		var viewport_height := get_viewport_rect().size.y / maxf(camera.zoom.y, 0.001)
		var player_screen_offset := (FLOOR1_CAMERA_PLAYER_SCREEN_FRACTION - 0.5) * viewport_height
		camera.global_position = Vector2(FLOOR4_CENTER_X, player.global_position.y - player_screen_offset)
		camera.reset_smoothing()
		camera.force_update_scroll()
	await get_tree().process_frame
	if is_instance_valid(camera) and is_instance_valid(player):
		if level_id == "floor_1":
			_validate_floor1_shard_hud_positions()
		var lumi_screen_y := player.get_global_transform_with_canvas().origin.y
		UIDiagnostics.debug_log("CAMERA Lumi global=(%d,%d) Camera2D global=(%d,%d) Lumi screen=(%d,%d)" % [
			int(round(player.global_position.x)),
			int(round(player.global_position.y)),
			int(round(camera.global_position.x)),
			int(round(camera.global_position.y)),
			int(round(player.get_global_transform_with_canvas().origin.x)),
			int(round(lumi_screen_y))
		])
		if level_id == "floor_1":
			var visual := player.get_node("Visual/Sprite") as AnimatedSprite2D
			var visual_screen_position := visual.get_global_transform_with_canvas().origin
			var platform_screen_center := starting_platform.get_global_transform_with_canvas().origin
			var viewport_size := get_viewport_rect().size
			var lumi_visible := visual_screen_position.y >= 0.0 \
				and visual_screen_position.y <= viewport_size.y
			UIDiagnostics.debug_log("GEARWORKS CHECK Lumi_visible=%s sprite_screen=(%d,%d) start_platform_screen_center=(%d,%d)" % [
				str(lumi_visible),
				int(round(visual_screen_position.x)),
				int(round(visual_screen_position.y)),
				int(round(platform_screen_center.x)),
				int(round(platform_screen_center.y))
			])
			if not lumi_visible:
				push_error("Gearworks Lumi is outside the visible viewport at level start.")
	UIDiagnostics.debug_log("MAIN PLATFORM global_position=(%d, %d), top_surface_y=%d, Lumi global_position=(%d, %d)" % [
		int(round(starting_platform.global_position.x)),
		int(round(starting_platform.global_position.y)),
		int(round(platform_bounds.position.y)),
		int(round(player.global_position.x)),
		int(round(player.global_position.y))
	])

func _create_checkpoint_safety_floor(catch_y: float) -> void:
	var safety_floor := Area2D.new()
	safety_floor.name = "CheckpointRespawnSafetyFloor"
	var safety_center_x := FLOOR4_CENTER_X if level_id in ["floor_4", "floor_5"] else SCREEN_CENTER_X
	safety_floor.position = Vector2(safety_center_x, catch_y + 32.0)
	safety_floor.collision_layer = 0
	safety_floor.collision_mask = 1
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(4000.0, 64.0)
	collision.shape = shape
	safety_floor.add_child(collision)
	safety_floor.body_entered.connect(_on_checkpoint_safety_floor_entered)
	add_child(safety_floor)

func _load_level_data(path: String) -> void:
	if level_id == "training":
		par_time = 0.0
		_build_training_layout()
		return
	if not FileAccess.file_exists(path):
		push_error("Missing level data: %s" % path)
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Could not open level data: %s" % path)
		return
	var parser := JSON.new()
	var error := parser.parse(file.get_as_text())
	if error != OK:
		push_error("Invalid level JSON at %s: %s" % [path, parser.get_error_message()])
		return
	if not parser.data is Dictionary:
		push_error("Level data root must be a JSON object: %s" % path)
		return
	var data: Dictionary = parser.data
	per_platform_switching = bool(data.get("per_platform_switching", false))
	floor5_crumbling_heights.clear()
	if level_id == "floor_5":
		for crumble_height in data.get("crumbling_platforms", []):
			floor5_crumbling_heights.append(int(crumble_height))
	var platform_switch_data_value: Variant = data.get("platform_switches", {})
	platform_switch_data = platform_switch_data_value.duplicate(true) \
		if platform_switch_data_value is Dictionary else {}
	var platform_color_overrides_value: Variant = data.get("platform_colors", {})
	platform_color_overrides = platform_color_overrides_value.duplicate(true) \
		if level_id == "floor_4" and platform_color_overrides_value is Dictionary else {}
	var switch_color_hold_seconds := maxf(0.0, float(data.get("switch_color_hold_seconds", 0.0)))
	par_time = maxf(0.0, float(data.get("par_time", 0.0)))
	phase_beat_length = maxf(0.1, float(data.get("beat_length", phase_beat_length)))
	switch_color_hold_beats = maxi(1, ceili(switch_color_hold_seconds / phase_beat_length)) \
		if per_platform_switching else 1
	var checkpoint_data: Variant = data.get("checkpoints", [])
	if not checkpoint_data is Array:
		push_error("Checkpoint data must be an array: %s" % path)
		return
	checkpoint_records.clear()
	for checkpoint_value in checkpoint_data:
		if not checkpoint_value is Dictionary:
			push_error("Checkpoint entries must be objects: %s" % path)
			return
		checkpoint_records.append((checkpoint_value as Dictionary).duplicate(true))
	floor2_rules.clear()
	if level_id == "floor_2":
		var floor2_rules_value: Variant = data.get("attunement_rules", {})
		if floor2_rules_value is Dictionary:
			floor2_rules = (floor2_rules_value as Dictionary).duplicate(true)
	if level_id == "floor_2":
		var main_platform_data: Variant = data.get("main_platform", {})
		if not main_platform_data is Dictionary or (main_platform_data as Dictionary).is_empty():
			push_error("Floor 2 level data requires a main_platform object.")
			return
		_build_floor2_main_platform(main_platform_data)
	if level_id == "floor_5":
		_build_floor5_main_platform()
	if level_id == "floor_2" and is_instance_valid(backdrop):
		var background_path := String(data.get("background", ""))
		var route: Dictionary = data.get("route", {})
		var climb_distance := maxf(
			0.0,
			float(route.get("end", 80.0)) - float(route.get("start", 3.0))
		) * TILE
		backdrop.configure_floor2_background(background_path, climb_distance)
	if level_id == "floor_3" and is_instance_valid(backdrop):
		if background_texture == null:
			background_texture = load("res://pics/Celestial_Sky_Palace_Ruins.png") as Texture2D
		var route: Dictionary = data.get("route", {})
		var climb_distance := maxf(
			0.0,
			float(route.get("end", 100.0)) - float(route.get("start", 3.0))
		) * TILE
		backdrop.configure_floor3_background(background_texture, climb_distance)
	if level_id == "floor_4" and is_instance_valid(backdrop):
		var background_path := String(data.get("background", ""))
		var route: Dictionary = data.get("route", {})
		var climb_distance := maxf(
			0.0,
			float(route.get("end", 110.0)) - float(route.get("start", 3.0))
		) * TILE
		backdrop.configure_floor4_background(background_path, climb_distance)
	if level_id == "floor_5" and is_instance_valid(backdrop):
		var background_path := String(data.get("background", ""))
		var route: Dictionary = data.get("route", {})
		var climb_distance := maxf(
			0.0,
			float(route.get("end", 120.0)) - float(route.get("start", 5.0))
		) * TILE
		backdrop.configure_floor5_background(background_path, climb_distance, background_texture)
	if level_id == "floor_1":
		_build_floor1_layout()
		return
	if data.get("route", {}) is Dictionary and not data.get("route", {}).is_empty():
		_build_authored_route(data["route"])
	for entry in data.get("platforms", []):
		if not entry is Dictionary:
			continue
		var width_tiles := float(entry.get("w", 3.0))
		var height_tiles := float(entry.get("y", 3.0))
		var x_tiles := float(entry.get("x", 0.0))
		var platform := PLATFORM_SCENE.instantiate() as Platform
		platform.position = Vector2(START_X + (x_tiles + width_tiles * 0.5) * TILE, START_Y - height_tiles * TILE)
		platform.setup(
			String(entry.get("color", "red")),
			width_tiles * TILE,
			26.0,
			_string_array(entry.get("phase_colors", [])),
			String(entry.get("color", "")) == "brass"
		)
		add_child(platform)
		platforms.append(platform)

		var checkpoint_id := String(entry.get("checkpoint", ""))
		if not checkpoint_id.is_empty():
			_add_checkpoint(platform.position + Vector2(0, -42), checkpoint_id)

	for entry in data.get("shards", []):
		if entry is Dictionary:
			_add_shard(Vector2(START_X + float(entry.get("x", 0.0)) * TILE, START_Y - float(entry.get("y", 0.0)) * TILE), String(entry.get("color", "yellow")))

	for entry in data.get("sparks", []):
		if entry is Dictionary:
			_add_spark(Vector2(START_X + float(entry.get("x", 0.0)) * TILE, START_Y - float(entry.get("y", 0.0)) * TILE))

	for entry in data.get("hazards", []):
		if entry is Dictionary:
			_add_hazard(entry)

	if not platforms.is_empty() and starting_platform == null:
		starting_platform = platforms[0]

func _build_floor2_main_platform(layout: Dictionary) -> void:
	var platform_height := maxf(26.0, float(layout.get("height", 32.0)))
	var platform_center_y := float(layout.get("center_y", START_Y + 16.0))
	var platform := PLATFORM_SCENE.instantiate() as Platform
	platform.name = "Floor2MainPlatform"
	platform.position = Vector2(CENTER_X, platform_center_y)
	platform.z_index = 2
	platform.setup(
		"brass",
		maxf(180.0, float(layout.get("width", 576.0))),
		platform_height,
		[],
		true
	)
	add_child(platform)
	platform.set_floor1_stained_glass_style()
	platforms.append(platform)
	starting_platform = platform
	start_y = platform_center_y - platform_height * 0.5
	checkpoint_position = Vector2(CENTER_X, start_y)
	floor2_start_spawn_marker = Marker2D.new()
	floor2_start_spawn_marker.name = "Floor2StartSpawn"
	floor2_start_spawn_marker.position = checkpoint_position
	add_child(floor2_start_spawn_marker)

func _build_floor5_main_platform() -> void:
	var floor := PLATFORM_SCENE.instantiate() as Platform
	floor.name = "Floor5MainPlatform"
	floor.position = Vector2(FLOOR4_CENTER_X, FLOOR1_GROUND_TOP_Y + FLOOR1_PLATFORM_HEIGHT * 0.5)
	floor.z_index = 2
	floor.setup("brass", 576.0, FLOOR1_PLATFORM_HEIGHT, [], true)
	floor.set_floor1_stained_glass_style()
	add_child(floor)
	platforms.append(floor)
	starting_platform = floor
	start_y = FLOOR1_GROUND_TOP_Y
	checkpoint_position = Vector2(FLOOR4_CENTER_X, start_y)

func _build_floor5_umbra() -> void:
	var tide_script := load("res://scripts/world/UmbraTide.gd") as Script
	floor5_umbra = tide_script.new() as Node2D
	floor5_umbra.name = "UmbraTide"
	add_child(floor5_umbra)
	var warning_layer := CanvasLayer.new()
	warning_layer.name = "UmbraWarning"
	warning_layer.layer = 1
	add_child(warning_layer)
	floor5_umbra_warning = ColorRect.new()
	floor5_umbra_warning.name = "BottomVignette"
	floor5_umbra_warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor5_umbra_warning.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	floor5_umbra_warning.offset_top = -190.0
	floor5_umbra_warning.offset_bottom = 0.0
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; uniform float intensity = 0.0; void fragment() { float edge = smoothstep(0.0, 1.0, UV.y); COLOR = vec4(0.165, 0.039, 0.290, edge * intensity); }"
	var material := ShaderMaterial.new()
	material.shader = shader
	floor5_umbra_warning.material = material
	warning_layer.add_child(floor5_umbra_warning)
	var flash_layer := CanvasLayer.new()
	flash_layer.name = "UmbraHitFlash"
	flash_layer.layer = 1
	add_child(flash_layer)
	floor5_umbra_flash = ColorRect.new()
	floor5_umbra_flash.name = "DarkFlash"
	floor5_umbra_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	floor5_umbra_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor5_umbra_flash.color = Color("#2A0A4A", 0.0)
	flash_layer.add_child(floor5_umbra_flash)

func _update_floor5_umbra(_delta: float) -> void:
	if not is_instance_valid(floor5_umbra) or not is_instance_valid(player):
		return
	var player_collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if player_collision == null or player_collision.shape == null:
		return
	var player_bounds: Rect2 = player_collision.global_transform * player_collision.shape.get_rect()
	var distance_tiles := maxf(0.0, (floor5_umbra.global_position.y - player_bounds.end.y) / TILE)
	var intensity := clampf((5.0 - distance_tiles) / 5.0, 0.0, 1.0) * 0.42
	var material := floor5_umbra_warning.material as ShaderMaterial
	material.set_shader_parameter("intensity", intensity)
	if not is_finishing and floor5_umbra.call("reaches_feet", player_bounds.end.y):
		floor5_umbra_flash.color.a = 0.34
		var flash_tween := create_tween()
		flash_tween.tween_property(floor5_umbra_flash, "color:a", 0.0, 0.18)
		_on_hazard_triggered("umbra", floor5_umbra.global_position)
		floor5_umbra.call("reset_below_checkpoint", current_checkpoint_platform_top_y)

func _build_floor1_layout() -> void:
	_clear_floor1_layout_nodes()
	_print_training_platform_reference()
	var floor := PLATFORM_SCENE.instantiate() as Platform
	floor.name = "StartingPlatform"
	floor.position = Vector2(SCREEN_CENTER_X, FLOOR1_GROUND_TOP_Y + FLOOR1_PLATFORM_HEIGHT * 0.5)
	floor.z_index = 2
	floor.setup("brass", 576.0, FLOOR1_PLATFORM_HEIGHT, [], true)
	floor.set_floor1_stained_glass_style()
	add_child(floor)
	starting_platform = floor
	platforms.clear()
	shards_nodes.clear()
	var gear_positions: Array[Vector2] = []
	for index in range(FLOOR1_PLATFORM_COUNT):
		var entry := _get_floor1_entry(index + 1)
		var platform_color := String(entry["color"])
		var top_y := float(entry["top_y"])
		var center_x := float(entry["x"])
		var platform_width := float(entry["width"])
		var platform_scene: PackedScene = PLATFORM_SCENE \
			if platform_color == "brass" else COLOR_PLATFORM_SCENE
		var platform := platform_scene.instantiate() as Platform
		platform.name = String(entry["id"])
		platform.position = Vector2(
			center_x,
			top_y + FLOOR1_PLATFORM_HEIGHT * 0.5
		)
		platform.z_index = 2
		platform.setup(
			platform_color,
			platform_width,
			FLOOR1_PLATFORM_HEIGHT,
			[],
			platform_color == "brass"
		)
		if platform_color == "brass":
			platform.set_floor1_stained_glass_style()
		platform.add_to_group("floor1_platforms")
		add_child(platform)
		platforms.append(platform)
		var checkpoint_record := _checkpoint_record_for_platform(String(entry["id"]))
		var checkpoint_id := String(checkpoint_record.get("id", ""))
		if not checkpoint_id.is_empty():
			var gear := _add_checkpoint(
				Vector2(
					float(checkpoint_record.get("x", center_x)),
					float(checkpoint_record.get("y", top_y - 56.0))
				),
				checkpoint_id,
				int(checkpoint_record.get("order", 0)),
				platform
			)
			gear.name = String(entry["id"]) + "CheckpointGear"
			gear_positions.append(gear.position)
		if bool(entry.get("exit", false)):
			_build_floor1_exit(center_x, top_y)

		var shard_position := Vector2(center_x, top_y - FLOOR1_SHARD_OFFSET)
		if not checkpoint_id.is_empty():
			shard_position.x = center_x + 128.0
		if bool(entry.get("exit", false)):
			shard_position.x = center_x + 1.5 * TILE
		var shard_color := platform_color if platform_color != "brass" else "yellow"
		_add_shard(shard_position, shard_color, 4)
		UIDiagnostics.debug_log("  SHARD %-4s (%0.0f, %0.0f)" % [
			String(entry["id"]), shard_position.x, shard_position.y
		])
		if not checkpoint_id.is_empty():
			UIDiagnostics.debug_log("  GEAR  %-4s (%0.0f, %0.0f)" % [
				String(entry["id"]), center_x, top_y - 56.0
			])

	for platform_number in [18, 19, 21, 22]:
		var entry := _get_floor1_entry(platform_number)
		place_black_glass(
			platforms[platform_number - 1] as Platform,
			String(entry["side"])
		)

	UIDiagnostics.debug_log("GEARWORKS SHARDS placed=%d configured=%d; gear_positions=%s" % [
		shards_nodes.size(), FLOOR1_PLATFORM_COUNT, str(gear_positions)
	])
	total_shards = FLOOR1_PLATFORM_COUNT
	_print_floor1_platform_node_inventory()
	_print_floor1_completion_nodes()
	_validate_floor1_black_glass()
	validate_shards()
	validate_platforms()
	_validate_floor1_layout()

func _print_training_platform_reference() -> void:
	var training_entry: Dictionary = TRAINING_PLATFORM_ENTRIES[0]
	var texture := load("res://assets/images/world/PlatformRed.png") as Texture2D
	var training_width := float(training_entry["width"])
	var training_height := PlatformSpec.COLOR_PLATFORM_HEIGHT_PX
	var reference := PLATFORM_SCENE.instantiate() as Platform
	reference.name = "TrainingPlatformReferenceAudit"
	reference.setup("red", training_width, training_height)
	add_child(reference)
	var artwork := reference.get_node("Visual/Artwork") as Sprite2D
	var collision := reference.get_node("Collision") as CollisionShape2D
	var collision_shape := collision.shape as RectangleShape2D
	var visible_width := texture.get_width() * artwork.scale.x
	var visible_height := texture.get_height() * artwork.scale.y
	var reference_template := "TRAINING REFERENCE art=res://assets/images/world/PlatformRed.png " \
		+ "texture=%dx%d sprite_scale=%s sprite_position=%s " \
		+ "collision_size=%s collision_offset=%s " \
		+ "visible_art=%0.0fx%0.2f px (%0.2fx%0.3f tiles) " \
		+ "collision_thickness=%0.0f px (%0.2f tiles)"
	var reference_output := reference_template % [
			texture.get_width(),
			texture.get_height(),
			str(artwork.scale),
			str(artwork.position),
			str(collision_shape.size),
			str(collision.position),
			visible_width,
			visible_height,
			visible_width / TILE,
			visible_height / TILE,
			collision_shape.size.y,
			collision_shape.size.y / TILE
		]
	UIDiagnostics.debug_log(reference_output)
	remove_child(reference)
	reference.free()

func _clear_floor1_layout_nodes() -> void:
	for child in get_children():
		if child is Platform or child is ColorCollectible or child is CheckpointGear \
			or child is LevelExitPortal \
			or child.name == "P30ExitPane" \
			or String(child.name).begins_with("P18BlackGlass") \
			or String(child.name).begins_with("P19BlackGlass") \
			or String(child.name).begins_with("P21BlackGlass") \
			or String(child.name).begins_with("P22BlackGlass"):
			remove_child(child)
			child.queue_free()
	platforms.clear()
	black_glass_nodes.clear()
	shards_nodes.clear()

func _print_floor1_platform_node_inventory() -> void:
	var removed_count := starting_platform.floor1_overlay_nodes_removed
	var node_counts := {
		"ReferenceRect": 0,
		"ColorRect": 0,
		"Panel": 0,
		"Line2D": 0,
		"NinePatchRect": 0,
		"Polygon2D": 0,
		"StyleBoxFlatBorders": 0
	}
	UIDiagnostics.debug_log("GEARWORKS PLATFORM NODE INVENTORY")
	_print_floor1_platform_nodes(starting_platform, starting_platform, node_counts)
	for platform_value in platforms:
		var platform := platform_value as Platform
		removed_count += platform.floor1_overlay_nodes_removed
		_print_floor1_platform_nodes(platform, platform, node_counts)
	UIDiagnostics.debug_log("GEARWORKS NODE TYPES ReferenceRect=%d ColorRect=%d Panel=%d Line2D=%d NinePatchRect=%d Polygon2D=%d StyleBoxFlatBorders=%d" % [
		int(node_counts["ReferenceRect"]),
		int(node_counts["ColorRect"]),
		int(node_counts["Panel"]),
		int(node_counts["Line2D"]),
		int(node_counts["NinePatchRect"]),
		int(node_counts["Polygon2D"]),
		int(node_counts["StyleBoxFlatBorders"])
	])
	UIDiagnostics.debug_log("GEARWORKS RECT DRAW SCRIPT res://scripts/levels/TrainingLevel.gd Floor1DebugOverlay._draw removed")
	UIDiagnostics.debug_log("GEARWORKS RECT OUTLINE SCRIPT res://scripts/world/Platform.gd Visual/Outline Line2D removed per platform")
	UIDiagnostics.debug_log("GEARWORKS NON-PLATFORM RECT DEBUG res://scripts/ui/TrainingBriefing.gd draws UI control bounds only")
	UIDiagnostics.debug_log("GEARWORKS debug_collisions_hint=%s" % str(get_tree().debug_collisions_hint))
	UIDiagnostics.debug_log("NO RECT OVERLAYS nodes_removed=%d" % removed_count)

func _print_floor1_platform_nodes(
	root_platform: Platform,
	parent: Node,
	node_counts: Dictionary
) -> void:
	for child in parent.get_children():
		var node_type := child.get_class()
		if node_type in ["ReferenceRect", "ColorRect", "Panel", "Line2D", "NinePatchRect", "Polygon2D"]:
			node_counts[node_type] = int(node_counts[node_type]) + 1
			UIDiagnostics.debug_log("GEARWORKS NODE %s/%s type=%s visible=%s" % [
				root_platform.name,
				str(root_platform.get_path_to(child)),
				node_type,
				str((child as CanvasItem).is_visible_in_tree())
			])
		if child is Panel:
			var panel_style := (child as Panel).get_theme_stylebox("panel")
			if panel_style is StyleBoxFlat:
				var border := panel_style as StyleBoxFlat
				if border.border_width_left > 0 or border.border_width_top > 0 \
					or border.border_width_right > 0 or border.border_width_bottom > 0:
					node_counts["StyleBoxFlatBorders"] = int(node_counts["StyleBoxFlatBorders"]) + 1
					UIDiagnostics.debug_log("GEARWORKS NODE %s/%s style=StyleBoxFlat border=%s" % [
						root_platform.name, str(root_platform.get_path_to(child)), str(border.border_color)
					])
		_print_floor1_platform_nodes(root_platform, child, node_counts)

func _get_floor1_entry(platform_number: int) -> Dictionary:
	var color := "red"
	var platform_type := "Red"
	var width := PlatformSpec.COLOR_PLATFORM_WIDTH_PX
	var checkpoint_id := ""
	var is_exit := false
	var side := "right" if platform_number % 2 == 1 else "left"
	var checkpoint_record := _checkpoint_record_for_platform("P%d" % platform_number)
	if not checkpoint_record.is_empty():
		color = "brass"
		platform_type = "Checkpoint"
		width = 384.0
		checkpoint_id = String(checkpoint_record.get("id", ""))
	elif platform_number in [12, 20, 27]:
		color = "brass"
		platform_type = "Rest"
	elif platform_number == 30:
		color = "brass"
		platform_type = "Exit"
		width = 512.0
		is_exit = true
	elif platform_number <= 7:
		color = "red"
		platform_type = "Red"
	elif platform_number <= 15:
		color = "red" if platform_number % 2 == 1 else "blue"
		platform_type = "Red/Blue"
	elif platform_number <= 23:
		color = "yellow" if platform_number % 2 == 1 else "blue"
		platform_type = "Yellow/Blue"
	else:
		platform_type = "Three-color"
		match platform_number:
			25, 29:
				color = "red"
			26:
				color = "yellow"
			28:
				color = "blue"
			_:
				color = "brass"
				platform_type = "Rest"
	var center_x := FLOOR1_RIGHT_X if side == "right" else FLOOR1_LEFT_X
	if platform_number == FLOOR1_PLATFORM_COUNT:
		center_x = SCREEN_CENTER_X + 2.5 * TILE
	return {
		"id": "P%d" % platform_number,
		"side": side,
		"x": center_x,
		"top_y": FLOOR1_GROUND_TOP_Y - FLOOR1_PLATFORM_STEP_Y * platform_number,
		"width": width,
		"color": color,
		"type": platform_type,
		"checkpoint": checkpoint_id,
		"exit": is_exit
	}

func _build_floor1_exit(platform_x: float, platform_top_y: float) -> void:
	_build_exit_pane(platform_x, platform_top_y, "P30ExitPane")

func _build_exit_pane(platform_center_x: float, platform_top_y: float, pane_name: String = "ExitPane") -> void:
	var exit_pane := LEVEL_EXIT_PORTAL_SCENE.instantiate() as LevelExitPortal
	exit_pane.name = pane_name
	if level_id == "floor_3":
		# Keep the shared portal scene, glow, animation, and trigger while removing
		# the pane outline and mullion strokes that read as a debug rectangle.
		var portal_visual := exit_pane.get_node("Visual")
		portal_visual.get_node("Pane").free()
		portal_visual.get_node("Mullions").free()
		portal_visual.get_node("Frame").free()
	if level_id == "floor_4":
		var portal_visual := exit_pane.get_node("Visual") as Node2D
		(portal_visual.get_node("PortalGlow") as Line2D).scale.y = 0.9
		(portal_visual.get_node("Mullions") as Line2D).scale.y = 0.98
		(portal_visual.get_node("Frame") as Line2D).scale.y = 0.98
	var portal_height_offset := 100.0
	var portal_horizontal_offset := 117.0 if level_id == "floor_3" else 100.0 if level_id == "floor_4" else 3.0 * TILE
	exit_pane.position = Vector2(
		platform_center_x + portal_horizontal_offset,
		platform_top_y - portal_height_offset
	)
	exit_pane.z_index = 4
	add_child(exit_pane)

func _print_floor1_completion_nodes() -> void:
	if level_id != "floor_1":
		return
	UIDiagnostics.debug_log("FLOOR1 GEAR/CHECKPOINT/EXIT/FINISH NODE AUDIT")
	for child in get_children():
		if child is CheckpointGear or child is LevelExitPortal:
			_print_completion_node_tree(child)
			var script := child.get_script() as Script
			UIDiagnostics.debug_log("FLOOR1 NODE name=%s groups=%s script=%s scene=%s" % [
				child.name,
				str(child.get_groups()),
				script.resource_path if script != null else "<none>",
				child.scene_file_path if not child.scene_file_path.is_empty() else "<runtime>"
			])
			if child is CheckpointGear:
				for connection in child.get_signal_connection_list("activated"):
					var callback := connection["callable"] as Callable
					var receiver := callback.get_object() as Node
					UIDiagnostics.debug_log("FLOOR1 SIGNAL node=%s signal=activated receiver=%s.%s" % [
						child.name,
						receiver.name if receiver != null else "<none>",
						callback.get_method()
					])
	UIDiagnostics.debug_log("FLOOR1 COMPLETE ROUTE P30ExitPane.body_entered -> LevelExitPortal.complete_level -> TrainingLevel.complete_level -> Results")
	UIDiagnostics.debug_log("FLOOR1 CHECKPOINT ROUTE CheckpointGear.activated -> TrainingLevel._on_checkpoint_activated (save only)")

func _print_completion_node_tree(node: Node) -> void:
	var script := node.get_script() as Script
	UIDiagnostics.debug_log("FLOOR1 NODE TREE path=%s name=%s type=%s groups=%s script=%s scene=%s" % [
		str(get_path_to(node)),
		node.name,
		node.get_class(),
		str(node.get_groups()),
		script.resource_path if script != null else "<none>",
		node.scene_file_path if not node.scene_file_path.is_empty() else "<runtime>"
	])
	for child in node.get_children():
		_print_completion_node_tree(child)

func validate_shards() -> void:
	if level_id != "floor_1":
		return
	if shards_nodes.size() != FLOOR1_PLATFORM_COUNT:
		push_error("Gearworks has %d Shards; expected %d" % [
			shards_nodes.size(), FLOOR1_PLATFORM_COUNT
		])

func _validate_floor1_shard_hud_positions() -> void:
	var hud_bottom_y := 194.0
	for shard_value in shards_nodes:
		if not is_instance_valid(shard_value):
			continue
		var shard := shard_value as Area2D
		var screen_position := shard.get_global_transform_with_canvas().origin
		var expected_alpha := clampf((screen_position.y - hud_bottom_y) / 100.0, 0.0, 1.0)
		if not is_equal_approx(shard.modulate.a, expected_alpha):
			push_error("Gearworks Shard fade is incorrect for %s" % shard.name)

func _floor1_collision_rect(platform: Platform) -> Rect2:
	var collision := platform.get_node("Collision") as CollisionShape2D
	return collision.global_transform * collision.shape.get_rect()

func _floor1_horizontal_edge_gap(first: Rect2, second: Rect2) -> float:
	return maxf(0.0, maxf(
		first.position.x - second.end.x,
		second.position.x - first.end.x
	))

func _floor1_jump_route_reachable(from_platform: Platform, to_platform: Platform) -> bool:
	var from_bounds := _floor1_collision_rect(from_platform)
	var to_bounds := _floor1_collision_rect(to_platform)
	var vertical_rise := from_bounds.position.y - to_bounds.position.y
	var max_jump_height := 3.5 * TILE
	if vertical_rise < 0.0 or vertical_rise > max_jump_height:
		return false
	var gravity := ChromaPlayer.GRAVITY
	var initial_speed := sqrt(2.0 * gravity * max_jump_height)
	var discriminant := maxf(
		0.0,
		initial_speed * initial_speed - 2.0 * gravity * vertical_rise
	)
	var descending_time := (initial_speed + sqrt(discriminant)) / gravity
	var maximum_horizontal_distance := 8.0 * TILE * descending_time + 4.0 * TILE
	return _floor1_horizontal_edge_gap(from_bounds, to_bounds) <= maximum_horizontal_distance

func validate_platforms() -> void:
	if level_id != "floor_1":
		return
	floor1_reachability_failures.clear()
	var shaft_left := SCREEN_CENTER_X - 8.0 * TILE
	var shaft_right := SCREEN_CENTER_X + 8.0 * TILE
	var min_center_x := shaft_left + 2.0 * TILE
	var max_center_x := shaft_left + 14.0 * TILE
	var required_edge_clearance := 1.5 * TILE
	var route: Array[Platform] = [starting_platform]
	for platform_value in platforms:
		route.append(platform_value as Platform)
	UIDiagnostics.debug_log("GEARWORKS PLATFORM TABLE index id color x top_y width height")
	for route_index in range(route.size()):
		var platform := route[route_index]
		var bounds := _floor1_collision_rect(platform)
		var color_name := "brass"
		var platform_id := "START"
		if route_index > 0:
			var entry := _get_floor1_entry(route_index)
			color_name = String(entry["color"])
			platform_id = String(entry["id"])
		var collision := platform.get_node("Collision") as CollisionShape2D
		var shape := collision.shape as RectangleShape2D
		UIDiagnostics.debug_log("%2d %-5s %-6s %5.0f %7.1f %5.0f %5.0f" % [
			route_index,
			platform_id,
			color_name,
			bounds.get_center().x,
			bounds.position.y,
			shape.size.x,
			shape.size.y
		])
		if bounds.get_center().x < min_center_x or bounds.get_center().x > max_center_x:
			push_error("Gearworks platform center is outside shaft x=2..14: " + platform_id)
		if bounds.position.x - shaft_left < required_edge_clearance \
			or shaft_right - bounds.end.x < required_edge_clearance:
			push_error("Gearworks platform lacks 1.5 tiles of shaft-edge clearance: " + platform_id)
		if not collision.one_way_collision or collision.position != Vector2.ZERO:
			push_error("Gearworks platform collision settings differ from Training: " + platform_id)
		if not is_equal_approx(shape.size.y, PlatformSpec.COLLISION_TOP_THICKNESS_PX):
			push_error("Gearworks platform collision thickness differs from Training: " + platform_id)
		if route_index > 0 and color_name != "brass" \
			and not is_equal_approx(shape.size.x, PlatformSpec.COLOR_PLATFORM_WIDTH_PX):
			push_error("Gearworks colored platform width differs from Training: " + platform_id)
		if route_index == 0:
			continue

		var previous_platform := route[route_index - 1]
		var previous_bounds := _floor1_collision_rect(previous_platform)
		var vertical_gap := previous_bounds.position.y - bounds.position.y
		if vertical_gap < 2.5 * TILE or vertical_gap > 3.2 * TILE:
			push_warning("Gearworks vertical platform gap is outside 2.5-3.2 tiles before " + platform_id)
		var horizontal_gap := _floor1_horizontal_edge_gap(previous_bounds, bounds)
		if horizontal_gap > 2.0 * TILE:
			push_warning("Gearworks main-path edge gap exceeds 2 tiles before " + platform_id)
		if not _floor1_jump_route_reachable(previous_platform, platform):
			floor1_reachability_failures.append(route_index)
			push_warning("Gearworks jump route is not reachable with a 3.5-tile jump before " + platform_id)
	for first_index in range(route.size()):
		var first_bounds := _floor1_collision_rect(route[first_index])
		for second_index in range(first_index + 1, route.size()):
			if first_bounds.intersects(_floor1_collision_rect(route[second_index])):
				push_error("Gearworks platforms overlap: %s and %s" % [
					route[first_index].name,
					route[second_index].name
				])
	queue_redraw()

func _validate_floor1_layout() -> void:
	if platforms.size() != FLOOR1_PLATFORM_COUNT:
		push_error("Gearworks has %d platforms; expected %d" % [
			platforms.size(), FLOOR1_PLATFORM_COUNT
		])
	if shards_nodes.size() != FLOOR1_PLATFORM_COUNT:
		push_error("Gearworks has %d Shards; expected %d" % [
			shards_nodes.size(), FLOOR1_PLATFORM_COUNT
		])
	if not is_instance_valid(starting_platform) or not is_equal_approx(starting_platform.width, 576.0):
		push_error("Gearworks starting platform must be 576 px wide.")
	else:
		var start_collision := starting_platform.get_node("Collision") as CollisionShape2D
		var start_shape := start_collision.shape as RectangleShape2D
		if not is_equal_approx(start_shape.size.y, FLOOR1_PLATFORM_HEIGHT) \
			or not start_collision.one_way_collision:
			push_error("Gearworks starting platform must be 32 px thick and one-way.")
		UIDiagnostics.debug_log("GEARWORKS START StartingPlatform x=960 top=900 width=576 (wide start confirmed)")

	var previous_top_y := FLOOR1_GROUND_TOP_Y
	var gear_count := 0
	for index in range(platforms.size()):
		var platform := platforms[index] as Platform
		var number := index + 1
		var entry := _get_floor1_entry(number)
		var expected_shard_x := float(entry["x"])
		if bool(entry.get("exit", false)):
			expected_shard_x += 1.5 * TILE
		elif not String(entry["checkpoint"]).is_empty():
			expected_shard_x += 128.0
		var expected_shard_position := Vector2(
			expected_shard_x,
			float(entry["top_y"]) - FLOOR1_SHARD_OFFSET
		)
		var collision := platform.get_node("Collision") as CollisionShape2D
		var shape := collision.shape as RectangleShape2D
		var bounds: Rect2 = collision.global_transform * shape.get_rect()
		if platform.name != "P%d" % number or not platform.is_in_group("floor1_platforms"):
			push_error("Gearworks platform identity/group mismatch at index %d" % index)
		if not is_equal_approx(shape.size.x, float(entry["width"])) \
			or not is_equal_approx(shape.size.y, FLOOR1_PLATFORM_HEIGHT):
			push_error("Gearworks platform collision dimensions are wrong: " + platform.name)
		if not collision.one_way_collision:
			push_error("Gearworks platform is not one-way: " + platform.name)
		if not is_equal_approx(bounds.position.y, float(entry["top_y"])):
			push_error("Gearworks platform top is wrong: " + platform.name)
		var gap := previous_top_y - float(entry["top_y"])
		if not is_equal_approx(gap, FLOOR1_PLATFORM_STEP_Y):
			push_error("Gearworks vertical gap is incorrect before " + platform.name)
		previous_top_y = float(entry["top_y"])

		var shard := shards_nodes[index]
		if not shard.position.is_equal_approx(expected_shard_position):
			push_error("Gearworks Shard position is wrong for " + platform.name)
		UIDiagnostics.debug_log("GEARWORKS SHARD %-4s (%0.0f, %0.0f)" % [
			platform.name, shard.position.x, shard.position.y
		])

		var checkpoint_id := String(entry["checkpoint"])
		if not checkpoint_id.is_empty():
			var gear_name := platform.name + "CheckpointGear"
			var gear := get_node_or_null(gear_name) as CheckpointGear
			if gear == null:
				push_error("Missing Checkpoint Gear for " + platform.name)
			else:
				gear_count += 1
				var expected_gear_position := Vector2(float(entry["x"]), float(entry["top_y"]) - 56.0)
				if not gear.position.is_equal_approx(expected_gear_position):
					push_error("Checkpoint Gear position is wrong for " + platform.name)
				UIDiagnostics.debug_log("GEARWORKS GEAR  %-4s (%0.0f, %0.0f)" % [
					platform.name, gear.position.x, gear.position.y
				])

	for first_index in range(platforms.size()):
		var first := platforms[first_index] as Platform
		var first_collision := first.get_node("Collision") as CollisionShape2D
		var first_bounds: Rect2 = first_collision.global_transform * first_collision.shape.get_rect()
		for second_index in range(first_index + 1, platforms.size()):
			var second := platforms[second_index] as Platform
			var second_collision := second.get_node("Collision") as CollisionShape2D
			var second_bounds: Rect2 = second_collision.global_transform * second_collision.shape.get_rect()
			if first_bounds.intersects(second_bounds):
				push_error("GEARWORKS platforms overlap: %s and %s" % [first.name, second.name])

	var first_platform := platforms[0] as Platform
	var start_bounds := _floor1_collision_rect(starting_platform)
	var first_bounds := _floor1_collision_rect(first_platform)
	var horizontal_gap := maxf(0.0, maxf(
		first_bounds.position.x - start_bounds.end.x,
		start_bounds.position.x - first_bounds.end.x
	))
	var jump_height := pow(absf(ChromaPlayer.JUMP_VELOCITY), 2.0) \
		/ (2.0 * ChromaPlayer.GRAVITY)
	var p1_reachable := is_zero_approx(horizontal_gap) \
		and FLOOR1_PLATFORM_STEP_Y <= jump_height
	UIDiagnostics.debug_log("GEARWORKS CHECK start_width=%d P1_jump_reachable=%s gear_count=%d shards=%d" % [
		int(round(starting_platform.width)), str(p1_reachable), gear_count, shards_nodes.size()
	])
	if not p1_reachable:
		push_error("Gearworks P1 is not reachable with one jump from the starting platform.")
	if gear_count != 3:
		push_error("Gearworks has %d Checkpoint Gears; expected 3" % gear_count)

func _build_training_layout() -> void:
	_audit_training_wide_platforms("BEFORE DELETE")
	_cleanup_training_layout_nodes()
	var floor := PLATFORM_SCENE.instantiate() as Platform
	floor.position = Vector2(SCREEN_CENTER_X, TRAINING_GROUND_TOP_Y + 16.0)
	floor.setup("brass", 576.0, 32.0, [], true)
	add_child(floor)
	starting_platform = floor
	last_training_respawn_position = Vector2(SCREEN_CENTER_X, TRAINING_GROUND_TOP_Y)


	UIDiagnostics.debug_log("MAIN PLATFORM global_position=(%d, %d), top_surface_y=%d, width=%d" % [
		int(round(floor.global_position.x)),
		int(round(floor.global_position.y)),
		int(round(TRAINING_GROUND_TOP_Y)),
		int(floor.width)
	])

	UIDiagnostics.debug_log("Training Winding Stairs platforms:")
	for entry in TRAINING_PLATFORM_ENTRIES:
		var height: float = float(entry["height"])
		var width: float = float(entry["width"])
		var center_x: float = SCREEN_CENTER_X
		if String(entry["side"]) == "left":
			center_x = SCREEN_CENTER_X - OFFSET_X
		elif String(entry["side"]) == "right":
			center_x = SCREEN_CENTER_X + OFFSET_X
		var top_y := TRAINING_GROUND_TOP_Y - height
		var platform := PLATFORM_SCENE.instantiate() as Platform
		platform.name = String(entry["id"])
		platform.position = Vector2(center_x, top_y + 13.0)
		var platform_type := String(entry["type"])
		var phase_colors: Array[String] = []
		if platform_type == "yellow":
			platform.setup("yellow", width, 32.0, phase_colors, false)
		elif platform_type == "red":
			platform.setup("red", width, 32.0, phase_colors, false)
		elif platform_type == "blue":
			platform.setup("blue", width, 32.0, phase_colors, false)
		else:
			platform.setup("brass", width, 32.0, phase_colors, true)
		platform.add_to_group("zigzag_platforms")
		add_child(platform)
		platforms.append(platform)

		if String(entry["id"]) == "P17":
			platform.set_training_tiled_artwork_style()
			_add_checkpoint(Vector2(center_x - 128.0, top_y - 56.0), "training_p17")
			training_p17 = platform
			var portal := LEVEL_EXIT_PORTAL_SCENE.instantiate() as LevelExitPortal
			portal.name = "TrainingExitPortal"
			var portal_bottom_y := platform.global_position.y - platform.height * 0.5
			portal.position = Vector2(center_x + 208.0, portal_bottom_y - 100.0)
			portal.z_index = 4
			add_child(portal)

		UIDiagnostics.debug_log("%s top=(%d, %d) center=(%d, %d) width=%d type=%s" % [
			String(entry["id"]),
			int(round(center_x)),
			int(round(top_y)),
			int(round(platform.position.x)),
			int(round(platform.position.y)),
			int(width),
			platform_type
		])

	var platform_shard_count := 0
	UIDiagnostics.debug_log("Training Winding Stairs shards:")
	for i in range(16):
		var platform_entry: Dictionary = TRAINING_PLATFORM_ENTRIES[i]
		var platform := platforms[i] as Platform
		var platform_top_y := TRAINING_GROUND_TOP_Y - float(platform_entry["height"])
		var shard_y := platform_top_y - SHARD_OFFSET
		_add_shard(Vector2(platform.position.x, shard_y), "yellow")
		platform_shard_count += 1
		UIDiagnostics.debug_log("S%02d platform=%s position=(%d, %d)" % [platform_shard_count, String(platform_entry["id"]), int(round(platform.position.x)), int(round(shard_y))])

	UIDiagnostics.debug_log("Training Shard count: %d" % platform_shard_count)
	for node in get_children():
		if node is CheckpointGear and node.checkpoint_id == "training_p17":
			var gear_bounds: Rect2 = (node.get_node("Collision") as CollisionShape2D).global_transform * (node.get_node("Collision") as CollisionShape2D).shape.get_rect()
			UIDiagnostics.debug_log("P17 gear global_position=(%d,%d) bottom_y=%d collision=112x112" % [
				int(round(node.global_position.x)),
				int(round(node.global_position.y)),
				int(round(gear_bounds.end.y))
			])
	_validate_training_layout()
	_audit_training_wide_platforms("AFTER DELETE")

func _cleanup_training_layout_nodes() -> void:
	for platform in platforms:
		if is_instance_valid(platform):
			platform.queue_free()
	platforms.clear()
	for shard in shards_nodes:
		if is_instance_valid(shard):
			shard.queue_free()
	shards_nodes.clear()
	for node in get_children():
		if node is Platform and node != starting_platform:
			node.queue_free()
		elif node is ColorCollectible:
			node.queue_free()
		elif node is CheckpointGear:
			node.queue_free()
		elif node is LevelExitPortal:
			node.queue_free()

func _audit_training_wide_platforms(label: String) -> void:
	var wide_platforms: Array = []
	if is_instance_valid(starting_platform) and starting_platform.width >= 512.0:
		wide_platforms.append(starting_platform)
	for platform in platforms:
		if is_instance_valid(platform) and platform is Platform and platform.width >= 512.0:
			wide_platforms.append(platform)

	UIDiagnostics.debug_log("MAIN PLATFORM AUDIT %s: %d wide platform(s)" % [label, wide_platforms.size()])
	for platform in wide_platforms:
		var artwork := platform.get_node("Visual/Artwork") as Sprite2D
		var collision := platform.get_node("Collision") as CollisionShape2D
		UIDiagnostics.debug_log("node=%s parent=%s global=(%d,%d) top_surface_y=%d width=%d scale=(%0.2f,%0.2f) collision=%s" % [
			platform.name,
			platform.get_parent().name,
			int(round(platform.global_position.x)),
			int(round(platform.global_position.y)),
			int(round(platform.global_position.y - platform.height * 0.5)),
			int(round(platform.width)),
			artwork.scale.x,
			artwork.scale.y,
			"present" if is_instance_valid(collision) else "missing"
		])

func _validate_training_layout() -> void:
	UIDiagnostics.debug_log("Training layout table:")
	var previous_top_y := TRAINING_GROUND_TOP_Y
	for i in range(platforms.size()):
		var entry: Dictionary = TRAINING_PLATFORM_ENTRIES[i]
		var platform := platforms[i] as Platform
		var top_y := TRAINING_GROUND_TOP_Y - float(entry["height"])
		var gap := int(round(previous_top_y - top_y))
		if i == 0:
			gap = int(round(TRAINING_GROUND_TOP_Y - top_y))
		UIDiagnostics.debug_log("%s color=%s x=%d top_y=%d gap=%d" % [
			String(entry["id"]),
			String(entry["type"]),
			int(round(platform.global_position.x)),
			int(round(top_y)),
			gap
		])
		previous_top_y = top_y

	for i in range(platforms.size()):
		var platform := platforms[i] as Platform
		var collision := platform.get_node("Collision") as CollisionShape2D
		var bounds: Rect2 = collision.global_transform * collision.shape.get_rect()
		for j in range(i + 1, platforms.size()):
			var other := platforms[j] as Platform
			var other_collision := other.get_node("Collision") as CollisionShape2D
			var other_bounds: Rect2 = other_collision.global_transform * other_collision.shape.get_rect()
			if bounds.intersects(other_bounds):
				push_error("Training overlap: %s intersects %s" % [TRAINING_PLATFORM_ENTRIES[i]["id"], TRAINING_PLATFORM_ENTRIES[j]["id"]])

	for i in range(platforms.size() - 1):
		var source := platforms[i] as Platform
		var target := platforms[i + 1] as Platform
		var source_collision := source.get_node("Collision") as CollisionShape2D
		var target_collision := target.get_node("Collision") as CollisionShape2D
		var source_bounds: Rect2 = source_collision.global_transform * source_collision.shape.get_rect()
		var target_bounds: Rect2 = target_collision.global_transform * target_collision.shape.get_rect()
		var rise := source_bounds.position.y - target_bounds.position.y
		var horizontal_gap := maxf(target_bounds.position.x - source_bounds.end.x, source_bounds.position.x - target_bounds.end.x)
		horizontal_gap = maxf(0.0, horizontal_gap)
		UIDiagnostics.debug_log("%s-%s vertical rise=%d px horizontal gap=%d px" % [
			TRAINING_PLATFORM_ENTRIES[i]["id"],
			TRAINING_PLATFORM_ENTRIES[i + 1]["id"],
			int(round(rise)),
			int(round(horizontal_gap))
		])

	if shards_nodes.size() != 16:
		push_error("Training Shard count is %d, expected 16" % shards_nodes.size())

func _update_training_respawn() -> void:
	if not is_instance_valid(player):
		return
	var player_collision := player.get_node("CollisionShape2D") as CollisionShape2D
	var player_bounds: Rect2 = player_collision.global_transform * player_collision.shape.get_rect()
	var floor_collision := starting_platform.get_node("Collision") as CollisionShape2D
	var floor_bounds: Rect2 = floor_collision.global_transform * floor_collision.shape.get_rect()
	if floor_bounds.has_point(Vector2(player_bounds.get_center().x, player_bounds.end.y + 4.0)):
		last_training_respawn_position = player.global_position

	for i in range(platforms.size()):
		var platform := platforms[i] as Platform
		var collision := platform.get_node("Collision") as CollisionShape2D
		var bounds: Rect2 = collision.global_transform * collision.shape.get_rect()
		if abs(player_bounds.end.y - bounds.position.y) <= 8.0 and bounds.has_point(Vector2(player_bounds.get_center().x, bounds.position.y)):
			last_training_respawn_position = player.global_position

func _update_training_top_fade() -> void:
	var top_panel_bottom_y := 194.0
	var fade_top_y := top_panel_bottom_y - 100.0
	for platform in platforms:
		var screen_pos: Vector2 = platform.get_global_transform_with_canvas().origin
		var alpha := clampf((screen_pos.y - fade_top_y) / 100.0, 0.0, 1.0)
		platform.modulate = Color(1.0, 1.0, 1.0, alpha)
	for shard in shards_nodes:
		if not is_instance_valid(shard):
			continue
		var screen_pos: Vector2 = shard.get_global_transform_with_canvas().origin
		var alpha := clampf((screen_pos.y - fade_top_y) / 100.0, 0.0, 1.0)
		shard.modulate = Color(1.0, 1.0, 1.0, alpha)

func _update_floor1_top_fade() -> void:
	var hud_bottom_y := 194.0
	for platform in platforms:
		var screen_position: Vector2 = platform.get_global_transform_with_canvas().origin
		var alpha := clampf((screen_position.y - hud_bottom_y) / 100.0, 0.0, 1.0)
		platform.modulate = Color(1.0, 1.0, 1.0, alpha)
	for shard in shards_nodes:
		if not is_instance_valid(shard):
			continue
		var screen_position: Vector2 = shard.get_global_transform_with_canvas().origin
		var alpha := clampf((screen_position.y - hud_bottom_y) / 100.0, 0.0, 1.0)
		shard.modulate = Color(1.0, 1.0, 1.0, alpha)

func _update_training_tutorial() -> void:
	if not is_instance_valid(player) or not is_instance_valid(tutorial_label):
		return
	var height_above_floor := TRAINING_GROUND_TOP_Y - player.global_position.y
	if height_above_floor < 80.0:
		tutorial_label.text = "A/D move, Space jumps."
	elif height_above_floor >= 708.0 and height_above_floor < 820.0:
		tutorial_label.text = "Press Red to make red platforms solid."
	elif height_above_floor >= 1220.0 and height_above_floor < 1340.0:
		tutorial_label.text = "Switch to Blue."
	elif height_above_floor >= 1840.0 and height_above_floor < 1960.0:
		tutorial_label.text = "Press Yellow."
	elif player.global_position.x < 960.0 and abs(height_above_floor - 1920.0) < 180.0:
		tutorial_label.text = "Dash is a quick upward burst."
	else:
		tutorial_label.text = ""

func _build_authored_route(route: Dictionary) -> void:
	var start_height := float(route.get("start", 3.0))
	var end_height := float(route.get("end", 60.0))
	var step_height := maxf(1.0, float(route.get("step", 2.0)))
	var columns: Array = route.get("columns", [4, 10, 6, 11])
	var colors: Array = route.get("colors", ["red", "yellow", "blue"])
	var platform_x_overrides: Dictionary = route.get("platform_x_overrides", {})
	var shard_interval := int(route.get("shard_every", 4))
	var centered_columns := bool(route.get("centered_columns", false))
	var onboarding_platform_count := int(floor2_rules.get("onboarding_platform_count", 4))
	var section3_start_index := int(floor2_rules.get("section3_start_index", 10))
	var section2_hold_beats := maxi(1, int(floor2_rules.get("section2_hold_beats", 2)))
	var index := 0
	var height := start_height
	while height < end_height:
		var column := float(columns[index % columns.size()])
		var color_name := String(colors[index % colors.size()])
		var route_platform_id := "route_%d" % int(round(height))
		var omitted_platform_ids: Array = route.get("omitted_platform_ids", [])
		if level_id == "floor_3" and route_platform_id in omitted_platform_ids:
			height += step_height
			index += 1
			continue
		if level_id == "floor_4":
			color_name = String(platform_color_overrides.get(route_platform_id, color_name))
		var phases: Array[String] = []
		if level_id == "floor_2" and bool(route.get("phase_cycle", false)) and colors.size() > 1:
			var next_color := String(colors[(index + 1) % colors.size()])
			if index < onboarding_platform_count:
				phases = [color_name]
			elif index < section3_start_index:
				for _phase_hold in range(section2_hold_beats):
					phases.append(color_name)
				phases.append(next_color)
			else:
				phases = [
					color_name,
					next_color,
					String(colors[(index + 2) % colors.size()])
				]
		elif not per_platform_switching and bool(route.get("phase_cycle", false)) and colors.size() > 2:
			phases = [
				color_name,
				String(colors[(index + 1) % colors.size()]),
				String(colors[(index + 2) % colors.size()])
			]
		var checkpoint_record := _checkpoint_record_for_platform(
			"route_%d" % int(round(height))
		)
		var is_checkpoint := not checkpoint_record.is_empty()
		var is_floor2_exit_checkpoint := level_id == "floor_2" \
			and String(checkpoint_record.get("id", "")) == "floor_exit"
		var is_checkpoint_platform := is_checkpoint and not is_floor2_exit_checkpoint
		var is_spawn_support := index == 0 \
			and level_id in ["floor_3", "floor_4"]
		if is_checkpoint_platform:
			color_name = "brass"
			phases.clear()
		elif is_spawn_support:
			color_name = "brass"
			phases.clear()
		var is_floor2_checkpoint := level_id == "floor_2" and is_checkpoint_platform
		var platform_scene := COLOR_PLATFORM_SCENE if color_name != "brass" else PLATFORM_SCENE
		var platform := platform_scene.instantiate() as Platform
		platform.name = "RoutePlatform%d" % int(round(height))
		var layout_center_x := FLOOR3_CENTER_X if level_id == "floor_3" else FLOOR4_CENTER_X if level_id in ["floor_4", "floor_5"] else CENTER_X
		var platform_x := layout_center_x + column * TILE if centered_columns \
			else START_X + (column + 1.5) * TILE
		if platform_x_overrides.has(route_platform_id):
			platform_x = float(platform_x_overrides[route_platform_id])
		var is_floor3_start := level_id == "floor_3" and is_spawn_support
		var is_floor4_start := level_id == "floor_4" and is_spawn_support
		if is_floor3_start or is_floor4_start:
			platform_x = layout_center_x
		platform.position = Vector2(platform_x, FLOOR1_GROUND_TOP_Y + FLOOR1_PLATFORM_HEIGHT * 0.5) \
			if is_floor3_start or is_floor4_start else Vector2(platform_x, START_Y - height * TILE)
		var platform_width := 576.0 if is_floor3_start or is_floor4_start else 384.0 if is_floor2_checkpoint \
			or (is_checkpoint_platform and level_id in ["floor_3", "floor_4", "floor_5"]) \
			else PlatformSpec.COLOR_PLATFORM_WIDTH_PX
		var platform_height := FLOOR1_PLATFORM_HEIGHT if is_floor2_checkpoint or is_floor3_start \
			or is_floor4_start or (is_checkpoint_platform and level_id in ["floor_3", "floor_4", "floor_5"]) \
			else PlatformSpec.COLOR_PLATFORM_HEIGHT_PX
		platform.setup(
			color_name,
			platform_width,
			platform_height,
			phases,
			color_name == "brass"
		)
		if color_name != "brass":
			platform.z_index = 2
		if level_id == "floor_5" and int(round(height)) in floor5_crumbling_heights:
			platform.enable_floor5_crumbling()
		if per_platform_switching:
			var switch_config: Dictionary = platform_switch_data.get(route_platform_id, {})
			platform.configure_per_platform_switching(
				true,
				bool(switch_config.get("switches", false)),
				_string_array(switch_config.get("color_sequence", [])),
				int(switch_config.get("phase_offset", 0)),
				switch_color_hold_beats
			)
		if is_floor2_checkpoint:
			platform.z_index = 2
			platform.add_to_group("floor2_checkpoint_platforms")
			platform.set_floor1_stained_glass_style()
		elif is_floor3_start or (is_checkpoint_platform and level_id == "floor_3") or is_floor4_start or (is_checkpoint_platform and level_id in ["floor_4", "floor_5"]):
			platform.z_index = 2
			platform.set_floor1_stained_glass_style()
			if level_id in ["floor_4", "floor_5"]:
				platform.set_floor4_colorblind_style()
		elif level_id == "floor_2":
			platform.configure_floor2_safety(
				float(floor2_rules.get("platform_grace", 0.15)),
				float(floor2_rules.get("landing_leniency", 0.15)),
				float(floor2_rules.get("landing_catch_distance", 80.0)),
				float(floor2_rules.get("ghost_saturation", 1.0))
			)
		elif level_id in ["floor_3", "floor_4", "floor_5"]:
			platform.configure_floor2_safety(0.15, 0.15, 80.0, 1.0)
			if level_id == "floor_3":
				platform.set_gallery_floor3_polish()
			elif level_id == "floor_4":
				platform.set_floor4_gallery_style()
			else:
				platform.set_floor4_gallery_style()
				platform.set_floor5_readability_style()
		add_child(platform)
		platforms.append(platform)
		if is_checkpoint:
			if is_floor2_exit_checkpoint:
				_add_shard(Vector2(880.0, platform.position.y - 82.0), color_name)
			else:
				var checkpoint_position := Vector2(
					float(checkpoint_record.get("x", platform.position.x)),
					float(checkpoint_record.get("y", platform.position.y - 42.0))
				)
				var gear := _add_checkpoint(
					checkpoint_position,
					String(checkpoint_record.get("id", "")),
					int(checkpoint_record.get("order", 0)),
					platform
				)
				if is_floor2_checkpoint:
					gear.name = "Floor2CheckpointGear%d" % int(height)
		elif shard_interval > 0 and index % shard_interval == 2:
			var shard_position := platform.position + Vector2(30, -82)
			if level_id == "floor_2" and int(round(height)) == 79:
				shard_position.x = 880.0
			_add_shard(shard_position, color_name)
		if index % 11 == 7:
			_add_spark(platform.position + Vector2(-70, -95))
		height += step_height
		index += 1
	var finish := PLATFORM_SCENE.instantiate() as Platform
	finish.name = "FinishPlatform"
	var finish_column := float(route.get("finish_column", 9.0))
	var finish_center_x := FLOOR3_CENTER_X if level_id == "floor_3" else FLOOR4_CENTER_X if level_id in ["floor_4", "floor_5"] else CENTER_X
	var finish_x := finish_center_x + finish_column * TILE if centered_columns \
		else START_X + 9.0 * TILE
	var finish_color := "brass"
	var finish_phases: Array[String] = []
	var finish_is_neutral := true
	var finish_width := 4.0 * TILE
	var finish_height := 26.0
	if level_id in ["floor_2", "floor_3", "floor_4", "floor_5"]:
		finish_width = 8.0 * TILE
		finish_height = FLOOR1_PLATFORM_HEIGHT
	var finish_y := START_Y - end_height * TILE
	if level_id in ["floor_2", "floor_3", "floor_4", "floor_5"]:
		# Leave the requested 40 px vertical clearance to the final route platform.
		finish_y -= 8.0
	if level_id == "floor_3":
		# Removing the obsolete route_99 checkpoint leaves route_97 as the final
		# colored landing, so bring the finish surface within exactly three tiles.
		finish_y += 8.0
	finish.position = Vector2(finish_x, finish_y)
	finish.setup(finish_color, finish_width, finish_height, finish_phases, finish_is_neutral)
	if level_id in ["floor_2", "floor_3", "floor_4", "floor_5"]:
		finish.z_index = 2
		finish.set_floor1_stained_glass_style()
		if level_id == "floor_4":
			finish.set_floor4_colorblind_style()
		elif level_id == "floor_5":
			finish.set_floor4_gallery_style()
	add_child(finish)
	platforms.append(finish)
	var finish_checkpoint := _checkpoint_record_for_platform("finish")
	if finish_checkpoint.is_empty():
		if level_id != "floor_2":
			push_error("Missing finish checkpoint record for %s." % level_id)
	else:
		_add_checkpoint(
			Vector2(
				float(finish_checkpoint.get("x", finish.position.x)),
				float(finish_checkpoint.get("y", finish.position.y - 42.0))
			),
			String(finish_checkpoint.get("id", "")),
			int(finish_checkpoint.get("order", 0)),
			finish
		)
	_build_exit_pane(finish.position.x, finish.position.y - finish.height * 0.5)
	if level_id == "floor_2":
		var exit_checkpoint := _checkpoint_record_for_platform("route_79")
		var exit_portal := get_node_or_null("ExitPane") as LevelExitPortal
		if not exit_checkpoint.is_empty() and is_instance_valid(exit_portal):
			_add_floor2_exit_checkpoint(finish, exit_portal, exit_checkpoint)

func _add_floor2_exit_checkpoint(
	platform: Platform,
	portal: LevelExitPortal,
	checkpoint_data: Dictionary
) -> void:
	var platform_collision := platform.get_node("Collision") as CollisionShape2D
	var platform_shape := platform_collision.shape as RectangleShape2D
	var platform_rect: Rect2 = platform_collision.global_transform * platform_shape.get_rect()
	var portal_collision := portal.get_node("Collision") as CollisionShape2D
	var portal_shape := portal_collision.shape as RectangleShape2D
	var portal_rect: Rect2 = portal_collision.global_transform * portal_shape.get_rect()
	var checkpoint := CHECKPOINT_SCENE.instantiate() as CheckpointGear
	checkpoint.name = "Floor2ExitCheckpointGear"
	checkpoint.checkpoint_id = String(checkpoint_data.get("id", "floor_exit"))
	checkpoint.checkpoint_order = int(checkpoint_data.get("order", 7))
	checkpoint.activation_delay = 0.0
	checkpoint.supporting_platform = platform
	checkpoint.z_as_relative = false
	checkpoint.activated.connect(_on_checkpoint_activated)
	platform.add_child(checkpoint)

	var gear_size := checkpoint.get_visual_size()
	var platform_left := platform_rect.position.x
	var desired_x := platform_left + platform_rect.size.x * 0.25
	var left_safe_x := platform_left + gear_size.x * 0.5
	var portal_safe_x := portal_rect.position.x - gear_size.x * 0.5 - 2.0 * TILE
	var gear_x := clampf(desired_x, left_safe_x, portal_safe_x)
	var platform_top_y := platform_rect.position.y
	var base_position := Vector2(gear_x, platform_top_y - gear_size.y * 0.5)
	checkpoint.position = platform.to_local(base_position) + checkpoint.gear_offset
	UIDiagnostics.debug_log("FLOOR2 EXIT GEAR platform=%s position=%s size=%s top_y=%.1f portal_left=%.1f clear_gap=%.1f" % [
		platform.name,
		str(checkpoint.global_position),
		str(gear_size),
		platform_top_y,
		portal_rect.position.x,
		portal_rect.position.x - (checkpoint.global_position.x + gear_size.x * 0.5)
	])

func _string_array(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for item in value:
			result.append(String(item))
	return result

func _checkpoint_record_for_platform(platform_id: String) -> Dictionary:
	for record in checkpoint_records:
		if String(record.get("platform_id", "")) == platform_id:
			return record
	return {}

func _build_hud(level: Dictionary) -> void:
	hud = preload("res://scenes/ui/HUD.tscn").instantiate() as CanvasLayer
	add_child(hud)
	ButtonClickAnimation.register(hud)
	var ui := hud.get_node("UI") as Control
	hud_score = ui.get_node("LeftPanel/Score") as Label
	hud_height = ui.get_node("LeftPanel/Height") as Label
	hud_timer = ui.get_node("CenterPanel/Timer") as Label
	hud_objective = ui.get_node("CenterPanel/Objective") as Label
	hud_objective.text = "OBJECTIVE: " + ("LEARN THE CLIMBING CONTROLS" if level_id == "training" else String(level["objective"]))
	hud_shards = ui.get_node("RightPanel/Shards") as Label
	if level_id == "floor_1":
		hud_shards.text = "SHARDS 0 / %d" % shards_nodes.size()
		_configure_floor1_hud(ui)
	elif level_id == "floor_5":
		hud_shards.text = "SHARDS 0 / %d" % shards_nodes.size()
	if uses_jump_start_timer():
		_add_jump_start_hint(ui.get_node("CenterPanel") as Control)
	var quit_button := ui.get_node("Quit") as Button
	quit_button.pressed.connect(_show_quit_confirmation)
	var challenge_pill := ui.get_node("ChallengePill") as Panel
	if level_id == "floor_1":
		challenge_pill.queue_free()
		hud_challenge_shards = null
		UIDiagnostics.debug_log("GEARWORKS HUD shard_counters=1 challenge_progress_removed=true")
	else:
		challenge_pill.visible = level_id != "training"
		hud_challenge_shards = ui.get_node("ChallengePill/ChallengeShards") as Label
	height_fill = ui.get_node("HeightFill") as ColorRect
	height_fill.color = Palette.get_color("red")
	tutorial_label = ui.get_node("TutorialPanel/Tutorial") as Label
	color_icons.clear()
	if level_id in ["floor_3", "floor_4", "floor_5"]:
		tutorial_label.text = "TAP %s / %s / %s TO BLEND (ORANGE / GREEN / PURPLE). HOLDING TWO COLOR BUTTONS ALSO WORKS." % [
			PlayerData.get_blend_keyboard_label("attune_orange"),
			PlayerData.get_blend_keyboard_label("attune_green"),
			PlayerData.get_blend_keyboard_label("attune_purple")
		]
	elif level_id == "floor_1":
		tutorial_label.text = "Collect Shards and climb to the Checkpoint Gears."
	if level_id == "floor_2":
		floor2_debug_label = Label.new()
		floor2_debug_label.name = "Floor2DebugStatus"
		floor2_debug_label.position = Vector2(24.0, 204.0)
		floor2_debug_label.size = Vector2(220.0, 28.0)
		floor2_debug_label.add_theme_font_override("font", hud_timer.get_theme_font("font"))
		floor2_debug_label.add_theme_font_size_override("font_size", 14)
		floor2_debug_label.add_theme_color_override("font_color", Color("#FFC93C"))
		floor2_debug_label.add_theme_color_override("font_outline_color", Color("#1E1825"))
		floor2_debug_label.add_theme_constant_override("outline_size", 3)
		floor2_debug_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		floor2_debug_label.visible = false
		ui.add_child(floor2_debug_label)
	_update_color_icons(player.attuned_color)
	call_deferred("_print_hud_frame_layout")

func _configure_floor1_hud(ui: Control) -> void:
	hud_timer.offset_left = 0.0
	hud_timer.offset_top = -14.0
	hud_timer.offset_right = 592.0
	hud_timer.offset_bottom = 18.0
	hud_timer.add_theme_font_size_override("font_size", 30)
	hud_objective.offset_left = 0.0
	hud_objective.offset_top = 52.0
	hud_objective.offset_right = 592.0
	hud_objective.offset_bottom = 80.0
	hud_objective.add_theme_font_size_override("font_size", 14)
	hud_objective.autowrap_mode = TextServer.AUTOWRAP_OFF

	var center_panel := ui.get_node("CenterPanel") as Control
	_add_floor1_color_icons(center_panel)
	_hide_floor1_empty_hud_panel()

	var right_panel := ui.get_node("RightPanel") as Control
	hud_shards.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	hud_shards.position = Vector2(0.0, 4.0)
	hud_shards.size = Vector2(right_panel.size.x, 34.0)
	hud_shards.add_theme_font_size_override("font_size", 24)
	var dash_status := right_panel.get_node("DashStatus") as Label
	dash_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	dash_status.position = Vector2(0.0, 62.0)
	dash_status.size = Vector2(right_panel.size.x, 30.0)
	dash_status.add_theme_font_size_override("font_size", 18)

	var quit_button := ui.get_node("Quit") as Button
	quit_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	quit_button.position = Vector2(
		right_panel.position.x + (right_panel.size.x - 120.0) * 0.5,
		150.0
	)
	quit_button.size = Vector2(120.0, 44.0)

func _add_jump_start_hint(center_panel: Control) -> void:
	hud_timer_hint = Label.new()
	hud_timer_hint.name = "JumpStartHint"
	hud_timer_hint.text = "JUMP TO START"
	hud_timer_hint.position = Vector2(0.0, 30.0)
	hud_timer_hint.size = Vector2(center_panel.size.x, 20.0)
	hud_timer_hint.add_theme_font_override("font", hud_timer.get_theme_font("font"))
	hud_timer_hint.add_theme_font_size_override("font_size", 12)
	hud_timer_hint.add_theme_color_override("font_color", Color("#F7EED9"))
	hud_timer_hint.add_theme_color_override("font_outline_color", Color("#1E1825"))
	hud_timer_hint.add_theme_constant_override("outline_size", 2)
	hud_timer_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_timer_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_timer_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_panel.add_child(hud_timer_hint)

func _add_floor1_color_icons(center_panel: Control) -> void:
	color_icons.clear()
	var colors := ["red", "yellow", "blue"]
	for index in range(colors.size()):
		var icon := Panel.new()
		icon.name = "Floor1ColorIcon%d" % index
		icon.position = Vector2(516.0 + index * 24.0, 27.0)
		icon.size = Vector2(18.0, 18.0)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var points := PackedVector2Array()
		match index:
			0:
				for point_index in range(24):
					var angle := TAU * float(point_index) / 24.0
					points.append(Vector2(9.0 + cos(angle) * 8.0, 9.0 + sin(angle) * 8.0))
			1:
				points = PackedVector2Array([Vector2(9, 0), Vector2(18, 18), Vector2(0, 18)])
			_:
				points = PackedVector2Array([Vector2(1, 1), Vector2(17, 1), Vector2(17, 17), Vector2(1, 17)])
		var fill := Polygon2D.new()
		fill.polygon = points
		fill.color = Palette.get_color(String(colors[index]))
		icon.add_child(fill)
		var outline := Line2D.new()
		outline.points = points
		outline.closed = true
		outline.width = 2.0
		outline.default_color = Color("#FBF7EF")
		icon.add_child(outline)
		center_panel.add_child(icon)
		color_icons.append(icon)

func _hide_floor1_empty_hud_panel() -> void:
	var frame := hud.get_node("FrameCanvas/Frame") as TextureRect
	var frame_shader := Shader.new()
	frame_shader.code = """
shader_type canvas_item;
void fragment() {
	vec4 pixel = texture(TEXTURE, UV) * COLOR;
	if (UV.x > 0.34 && UV.x < 0.68 && UV.y > 0.08 && UV.y < 0.16) {
		pixel.a = 0.0;
	}
	COLOR = pixel;
}
"""
	var material := ShaderMaterial.new()
	material.shader = frame_shader
	frame.material = material

func _print_hud_frame_layout() -> void:
	if not is_instance_valid(hud):
		return
	var ui := hud.get_node("UI") as Control
	var frame_canvas := hud.get_node("FrameCanvas") as CanvasLayer
	var frame := frame_canvas.get_node("Frame") as TextureRect
	UIDiagnostics.debug_log("FRAME rect=(%d,%d,%d,%d) viewport=(%d,%d)" % [
		int(frame.get_global_rect().position.x),
		int(frame.get_global_rect().position.y),
		int(frame.get_global_rect().size.x),
		int(frame.get_global_rect().size.y),
		int(get_viewport_rect().size.x),
		int(get_viewport_rect().size.y)
	])
	for panel_entry in [
		["LeftPanel", "LeftPanel"],
		["CenterPanel", "CenterPanel"],
		["RightPanel", "RightPanel"],
		["Quit", "Quit"],
		["TutorialPanel", "TutorialPanel"]
	]:
		var panel_name := String(panel_entry[0])
		var panel_path := String(panel_entry[1])
		var panel := ui.get_node_or_null(panel_path) as Control
		if is_instance_valid(panel):
			var rect := panel.get_global_rect()
			UIDiagnostics.debug_log("HUD %s rect=(%d,%d,%d,%d)" % [
				panel_name,
				int(rect.position.x),
				int(rect.position.y),
				int(rect.size.x),
				int(rect.size.y)
			])
			for child in panel.get_children():
				if child is Label:
					var label_rect := (child as Label).get_global_rect()
					UIDiagnostics.debug_log("HUD %s/%s rect=(%d,%d,%d,%d) text=%s" % [
						panel_name,
						child.name,
						int(label_rect.position.x),
						int(label_rect.position.y),
						int(label_rect.size.x),
						int(label_rect.size.y),
						(child as Label).text
					])

func _show_quit_confirmation() -> void:
	if is_instance_valid(quit_confirm_layer):
		return
	PlayerData.save()
	paused = true
	PhaseClock.active = false
	get_tree().paused = true
	AudioManager.set_music_ducked(true)
	quit_confirm_layer = preload("res://scenes/ui/QuitConfirmation.tscn").instantiate() as CanvasLayer
	add_child(quit_confirm_layer)
	quit_confirm_layer.connect("keep_playing_requested", _dismiss_quit_confirmation)
	quit_confirm_layer.connect("quit_to_desktop_requested", _quit_to_desktop)
	quit_confirm_layer.connect("main_menu_requested", _return_to_main_menu)

func _dismiss_quit_confirmation() -> void:
	quit_confirm_layer.queue_free()
	quit_confirm_layer = null
	paused = false
	_resume_phase_clock()
	get_tree().paused = false
	AudioManager.set_music_ducked(false)

func _return_to_main_menu() -> void:
	_dismiss_quit_confirmation()
	main_menu_requested.emit()

func _quit_to_desktop() -> void:
	PlayerData.save()
	get_tree().quit()

func _update_all_platforms() -> void:
	var floor2_player: CharacterBody2D = player if level_id in ["floor_2", "floor_3", "floor_4", "floor_5"] else null
	for platform in platforms:
		if _is_floor2_checkpoint_platform(platform) or _is_floor2_exit_platform(platform):
			continue
		platform.set_attunement(player.attuned_color, floor2_player)
		platform.refresh_for_beat(PhaseClock.beat_index, floor2_player)

func _on_attunement_changed(color_name: String) -> void:
	var floor2_player: CharacterBody2D = player if level_id in ["floor_2", "floor_3", "floor_4", "floor_5"] else null
	for platform in platforms:
		if _is_floor2_checkpoint_platform(platform) or _is_floor2_exit_platform(platform):
			continue
		platform.set_attunement(color_name, floor2_player)
	_update_color_icons(color_name)

func _update_color_icons(color_name: String) -> void:
	var active_colors: Array[String] = [color_name]
	match color_name:
		"orange":
			active_colors = ["red", "yellow"]
		"green":
			active_colors = ["yellow", "blue"]
		"purple":
			active_colors = ["red", "blue"]
	var base_colors: Array[String] = ["red", "yellow", "blue"]
	for index in range(color_icons.size()):
		var active := active_colors.has(base_colors[index])
		if level_id == "floor_1":
			color_icons[index].modulate.a = 1.0 if active else 0.35
			continue
		var fill := Palette.get_color(base_colors[index]) if active else Color("#2B2733")
		var outline := Color("#FBF7EF") if active else Color("#4A4552")
		var style := color_icons[index].get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		style.bg_color = fill
		style.border_color = outline
		color_icons[index].add_theme_stylebox_override("panel", style)

func _on_beat_changed(beat_index: int) -> void:
	var floor2_player: CharacterBody2D = player if level_id in ["floor_2", "floor_3", "floor_4", "floor_5"] else null
	for platform in platforms:
		if _is_floor2_checkpoint_platform(platform) or _is_floor2_exit_platform(platform):
			continue
		platform.refresh_for_beat(beat_index, floor2_player)

func _update_floor2_phase_warnings() -> void:
	if not is_instance_valid(player) or PhaseClock.beat_length <= 0.0:
		return
	var warning_lead := float(floor2_rules.get("warning_lead", 1.0))
	var phase_elapsed := fposmod(PhaseClock.elapsed, PhaseClock.beat_length)
	var time_to_change := PhaseClock.beat_length - phase_elapsed
	var warning_active := PhaseClock.active and time_to_change <= warning_lead
	var pulse := (sin((warning_lead - time_to_change) * TAU * 2.0) + 1.0) * 0.5
	for platform_value in platforms:
		var platform := platform_value as Platform
		if _is_floor2_checkpoint_platform(platform) or _is_floor2_exit_platform(platform):
			continue
		if platform.per_platform_switching_enabled and not platform.switches:
			continue
		if not platform.floor2_safety_enabled:
			platform.set_phase_warning("", false, 0.0)
			continue
		var next_color := ""
		if platform.per_platform_switching_enabled:
			if not platform.switches or platform.phase_colors.size() <= 1:
				platform.set_phase_warning("", false, 0.0)
				continue
			next_color = platform.phase_colors[
				posmod(PhaseClock.beat_index + platform.phase_offset + 1, platform.phase_colors.size())
			]
		else:
			if platform.phase_colors.size() <= 1:
				platform.set_phase_warning("", false, 0.0)
				continue
			next_color = platform.phase_colors[
				(PhaseClock.beat_index + 1) % platform.phase_colors.size()
			]
		platform.set_phase_warning(
			next_color,
			warning_active and next_color != platform.active_color,
			pulse
		)

func _is_floor2_checkpoint_platform(platform: Platform) -> bool:
	return level_id == "floor_2" and platform.is_in_group("floor2_checkpoint_platforms")

func _is_floor2_exit_platform(platform: Platform) -> bool:
	return level_id == "floor_2" and platform.name == "FinishPlatform"

func _update_hud() -> void:
	var height_m := maxi(0, int(round((start_y - player.global_position.y) / TILE)))
	hud_score.text = "SCORE %d" % score
	hud_height.text = "HEIGHT %d M" % height_m
	var run_time := ChallengeTracker.current_time()
	var minutes := int(run_time / 60.0)
	var seconds := int(run_time) % 60
	hud_timer.text = "%02d:%02d" % [minutes, seconds]
	var shard_total := 16 if level_id == "training" else ChallengeTracker.shards_total
	if level_id == "floor_1":
		shard_total = FLOOR1_PLATFORM_COUNT
	hud_shards.text = "SHARDS %d / %d" % [ChallengeTracker.shards_collected, shard_total]
	var dash_status := hud_shards.get_parent().get_node_or_null("DashStatus") as Label
	if is_instance_valid(dash_status):
		dash_status.text = "DASH READY" if player.air_dash_ready else "DASH USED"
	if is_instance_valid(hud_challenge_shards):
		var challenge_shard_total := 16 if level_id == "training" else ChallengeTracker.shards_total
		hud_challenge_shards.text = "◆  %d / %d" % [ChallengeTracker.shards_collected, challenge_shard_total]
	var meter_ratio := clampf(float(height_m) / float(LEVELS.get(level_id, LEVELS["training"])["height"]), 0.0, 1.0)
	height_fill.size.y = 720.0 * meter_ratio
	height_fill.position.y = 892.0 - height_fill.size.y
	height_fill.color = Palette.get_color(player.attuned_color)

func _add_shard(position: Vector2, color_name: String, z_index: int = 0) -> void:
	var shard := COLLECTIBLE_SCENE.instantiate() as ColorCollectible
	shard.position = position
	shard.color_name = color_name
	shard.kind = "shard"
	shard.z_index = z_index
	shard.add_to_group("collectibles")
	shard.collected.connect(_on_collectible)
	add_child(shard)
	shards_nodes.append(shard)

func _add_spark(position: Vector2) -> void:
	var spark := COLLECTIBLE_SCENE.instantiate() as ColorCollectible
	spark.position = position
	spark.color_name = "yellow"
	spark.kind = "spark"
	spark.collected.connect(_on_collectible)
	add_child(spark)

func _on_collectible(kind: String, color_name: String, item: Area2D) -> void:
	if is_finishing:
		return
	if kind in ["shard", "rainbow_shard"]:
		AudioManager.play_sfx("shard_collect")
		ChallengeTracker.collect_shard(color_name == "rainbow" or kind == "rainbow_shard")
		if level_id != "training":
			ChallengeManager.report_shard_collected()
		score += 10
		if bank_on_collect:
			PlayerData.add_shards(1)
	elif kind == "spark":
		AudioManager.play_sfx("collect")
		player.air_dash_ready = true
	item.queue_free()

func _add_checkpoint(
	position: Vector2,
	checkpoint_id: String,
	checkpoint_order: int = 0,
	supporting_platform: Platform = null
) -> CheckpointGear:
	var checkpoint := CHECKPOINT_SCENE.instantiate() as CheckpointGear
	checkpoint.position = position
	checkpoint.checkpoint_id = checkpoint_id
	checkpoint.checkpoint_order = checkpoint_order
	checkpoint.activation_delay = 0.0 if uses_checkpoint_respawn() else 1.5
	checkpoint.supporting_platform = supporting_platform
	checkpoint.activated.connect(_on_checkpoint_activated)
	add_child(checkpoint)
	return checkpoint

func _add_hazard(
	entry: Dictionary,
	origin_x: float = START_X,
	baseline_y: float = START_Y
) -> void:
	var hazard_x := float(entry.get("x", 0.0))
	var hazard_y := float(entry.get("y", 0.0))
	var hazard_width := float(entry.get("width", 1.0)) * TILE
	var hazard_height := float(entry.get("height", 1.0)) * TILE
	var hazard_position := Vector2(origin_x + hazard_x * TILE, baseline_y - hazard_y * TILE)
	var hazard_kind := String(entry.get("type", "black_glass"))
	if hazard_kind == "black_glass":
		if level_id == "floor_3":
			var target_platform := get_node_or_null("RoutePlatform%d" % int(String(entry.get("platform_id", "route_0")).trim_prefix("route_"))) as Platform
			if target_platform != null:
				var side := String(entry.get("side", "left")).to_lower()
				var direction := -1.0 if side == "left" else 1.0
				var surface_y := target_platform.global_position.y - target_platform.height * 0.5
				_add_black_glass(
					Vector2(target_platform.global_position.x + direction * 96.0, surface_y),
					"Floor3BlackGlass_%s" % String(entry.get("platform_id", "route"))
				)
				return
		_add_black_glass(
			hazard_position + Vector2(0.0, hazard_height * 0.5),
			"BlackGlass"
		)
		return
	if hazard_kind == "pendulum" and level_id in ["floor_2", "floor_5"]:
		var pendulum := PENDULUM_BLADE_SCENE.instantiate() as Node2D
		pendulum.name = "Floor2Pendulum_%d" % int(round(hazard_y))
		pendulum.position = hazard_position
		pendulum.set("swing_angle_deg", float(entry.get("swing_angle_deg", 35.0)))
		pendulum.set("swing_period", float(entry.get("swing_period", 2.4)))
		pendulum.set("start_phase", float(entry.get("start_phase", 0.0)))
		pendulum.set("blade_length_tiles", float(entry.get("blade_length_tiles", 5.0)))
		pendulum.connect("triggered", Callable(self, "_on_hazard_triggered"))
		add_child(pendulum)
		pendulum.call("set_debug_visible", floor2_pendulum_debug)
		return

	var hazard := HAZARD_SCENE.instantiate() as TowerHazard
	if String(entry.get("type", "")) == "umbra" and level_id == "floor_5":
		return
	if String(entry.get("type", "")) == "umbra":
		hazard_x = 8.0
		hazard.position = Vector2(origin_x + hazard_x * TILE, baseline_y + 800.0)
	else:
		hazard.position = hazard_position
	hazard.kind = hazard_kind
	hazard.width = hazard_width
	hazard.height = hazard_height
	hazard.length = float(entry.get("length", 520.0))
	hazard.speed = float(entry.get("speed", 60.0))
	if hazard_kind == "steam":
		hazard.elapsed = fposmod(float(entry.get("start_phase", 0.0)), 1.0) * 2.0
	elif hazard_kind == "shockwave":
		hazard.elapsed = fposmod(float(entry.get("start_phase", 0.0)), 1.0) * 2.4
	hazard.triggered.connect(_on_hazard_triggered)
	add_child(hazard)

func place_black_glass(platform: Platform, side: String) -> BlackGlass:
	if platform == null:
		push_error("Cannot place Black Glass without a platform.")
		return null
	var normalized_side := side.to_lower()
	if normalized_side not in ["left", "right"]:
		push_error("Black Glass side must be 'left' or 'right'; got: " + side)
		return null
	var outer_direction := -1.0 if normalized_side == "left" else 1.0
	var top_y := platform.global_position.y - platform.height * 0.5
	var position := Vector2(platform.global_position.x + outer_direction * 96.0, top_y)
	return _add_black_glass(position, "%sBlackGlass" % platform.name)

func _add_black_glass(position: Vector2, node_name: String) -> BlackGlass:
	var hazard := BLACK_GLASS_SCENE.instantiate() as BlackGlass
	hazard.name = node_name
	hazard.position = position
	hazard.z_index = 3
	if level_id == "floor_3":
		var collision := hazard.get_node("CollisionPolygon") as CollisionPolygon2D
		collision.scale.x = 51.2 / 44.8
	hazard.touched.connect(_on_black_glass_touched)
	add_child(hazard)
	black_glass_nodes.append(hazard)
	UIDiagnostics.debug_log("BLACK_GLASS %s position=%s collision_rect=%s" % [
		hazard.name, str(hazard.global_position), str(hazard.get_collision_rect())
	])
	return hazard

func _validate_floor1_black_glass() -> void:
	if level_id != "floor_1":
		return
	var expected_platforms := [18, 19, 21, 22]
	if black_glass_nodes.size() != expected_platforms.size():
		push_error("Gearworks has %d Black Glass hazards; expected %d" % [
			black_glass_nodes.size(), expected_platforms.size()
		])
	for index in range(mini(black_glass_nodes.size(), expected_platforms.size())):
		var hazard := black_glass_nodes[index]
		var platform_number: int = expected_platforms[index]
		var platform := platforms[platform_number - 1] as Platform
		var entry := _get_floor1_entry(platform_number)
		var expected_x := float(entry["x"]) + (-96.0 if String(entry["side"]) == "left" else 96.0)
		var collision_rect := hazard.get_collision_rect()
		if not is_equal_approx(hazard.global_position.x, expected_x) \
			or not is_equal_approx(hazard.global_position.y, float(entry["top_y"])):
			push_error("Black Glass placement is incorrect for P%d" % platform_number)
		var shard := shards_nodes[platform_number - 1]
		var shard_bounds := Rect2(shard.global_position - Vector2(20.0, 20.0), Vector2(40.0, 40.0))
		if collision_rect.intersects(shard_bounds):
			push_error("Black Glass overlaps the Shard on P%d" % platform_number)
		for child in get_children():
			if child is CheckpointGear:
				var gear_bounds := Rect2(child.global_position - Vector2(56.0, 56.0), Vector2(112.0, 112.0))
				if collision_rect.intersects(gear_bounds):
					push_error("Black Glass overlaps a Checkpoint Gear on P%d" % platform_number)
		var jump_path_overlaps := false
		for segment_index in [platform_number - 2, platform_number - 1]:
			var segment_start := platforms[segment_index] as Platform
			var segment_end := platforms[segment_index + 1] as Platform
			var jump_path := Rect2(
				Vector2(
					minf(segment_start.global_position.x, segment_end.global_position.x),
					minf(segment_start.global_position.y, segment_end.global_position.y) - 220.0
				),
				Vector2(
					absf(segment_start.global_position.x - segment_end.global_position.x),
					440.0
				)
			)
			jump_path_overlaps = jump_path_overlaps or collision_rect.intersects(jump_path)
		if jump_path_overlaps:
			push_error("Black Glass overlaps a center-to-center jump path at P%d" % platform_number)
		UIDiagnostics.debug_log("BLACK_GLASS CHECK P%d collision_rect=%s shard=clear gear=clear jump_path=clear" % [
			platform_number, str(collision_rect)
		])

func _on_black_glass_touched(body: Node2D) -> void:
	if is_finishing or body != player:
		return
	if respawn_invulnerability_remaining > 0.0 \
			or (level_id == "floor_2" and floor2_debug_invulnerable):
		return
	AudioManager.play_sfx("impact")
	if level_id != "training":
		ChallengeManager.report_hazard_hit()
	_respawn_at_checkpoint(false)

func _on_hazard_triggered(kind: String, hazard_position: Vector2) -> void:
	if is_finishing:
		return
	if respawn_invulnerability_remaining > 0.0 \
			or (level_id == "floor_2" and floor2_debug_invulnerable):
		return
	AudioManager.play_sfx("impact")
	if level_id != "training":
		ChallengeManager.report_hazard_hit()
	if kind == "steam":
		var away := signf(player.global_position.x - hazard_position.x)
		if is_zero_approx(away):
			away = 1.0
		player.velocity = Vector2(away * 480.0, -180.0)
	elif kind == "shockwave":
		player.velocity.y = 900.0
	else:
		_respawn_at_checkpoint(not uses_checkpoint_respawn())

func _on_checkpoint_activated(checkpoint_id: String, _position: Vector2) -> void:
	if is_finishing:
		return
	var touched_gear: CheckpointGear
	var checkpoint_nodes: Array = get_children()
	if level_id == "floor_2":
		checkpoint_nodes = find_children("*", "", true, false)
	for child in checkpoint_nodes:
		if child is CheckpointGear and child.checkpoint_id == checkpoint_id:
			touched_gear = child
			break
	if not is_instance_valid(touched_gear):
		push_error("Activated checkpoint gear is not registered: " + checkpoint_id)
		return
	UIDiagnostics.debug_log("CHECKPOINT ACTIVATED node=%s receiver=TrainingLevel._on_checkpoint_activated level=%s completion_call=%s" % [
		touched_gear.name,
		level_id,
		"none"
	])
	if uses_checkpoint_respawn():
		if touched_gear.checkpoint_order <= current_checkpoint_order:
			return
		if not is_instance_valid(touched_gear.supporting_platform):
			push_error("Checkpoint gear has no support platform: " + checkpoint_id)
			return
		var support_platform := touched_gear.supporting_platform
		var platform_collision := support_platform.get_node_or_null(
			"Collision"
		) as CollisionShape2D
		if platform_collision == null or platform_collision.shape == null:
			push_error("Checkpoint support platform has no collision shape: " + checkpoint_id)
			return
		var platform_bounds: Rect2 = platform_collision.global_transform \
			* platform_collision.shape.get_rect()
		current_checkpoint_id = checkpoint_id
		current_checkpoint_order = touched_gear.checkpoint_order
		current_checkpoint_platform = support_platform
		current_checkpoint_gear_x = touched_gear.global_position.x
		current_checkpoint_platform_top_y = platform_bounds.position.y
		checkpoint_position = _checkpoint_standing_position(
			current_checkpoint_platform,
			current_checkpoint_gear_x
		)
		ChallengeTracker.set_checkpoint(current_checkpoint_platform_top_y)
		if level_id == "floor_5" and is_instance_valid(floor5_umbra):
			floor5_umbra.call("note_checkpoint", current_checkpoint_platform_top_y)
	else:
		checkpoint_position = _position + Vector2(0, -13)
		ChallengeTracker.set_checkpoint(_position.y - 42.0)
		AudioManager.play_sfx("checkpoint")
	if level_id == "floor_2":
		_clear_floor2_prism_hint()
	score += 50
	if is_instance_valid(tutorial_label):
		tutorial_label.text = "Checkpoint saved! Keep climbing, Lumi."

func _respawn_at_checkpoint(penalty: bool) -> void:
	if uses_checkpoint_respawn():
		respawn_at_checkpoint(penalty)
		return
	_respawn_player_at(checkpoint_position, penalty)

func _checkpoint_standing_position(platform: Platform, gear_x: float) -> Vector2:
	var collision := platform.get_node_or_null("Collision") as CollisionShape2D
	if collision == null or collision.shape == null:
		push_error("Cannot calculate checkpoint position without platform collision.")
		return checkpoint_position
	var bounds: Rect2 = collision.global_transform * collision.shape.get_rect()
	var x := bounds.get_center().x
	if is_finite(gear_x):
		var offset := minf(72.0, maxf(0.0, bounds.size.x * 0.5 - 18.0))
		var direction := 1.0
		if gear_x + offset + 13.0 > bounds.end.x:
			direction = -1.0
		x = clampf(
			gear_x + direction * offset,
			bounds.position.x + 13.0,
			bounds.end.x - 13.0
		)
	return Vector2(x, bounds.position.y)

func _check_checkpoint_fall() -> void:
	if respawn_invulnerability_remaining > 0.0 \
			or not is_instance_valid(current_checkpoint_platform):
		return
	var player_collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if player_collision == null or player_collision.shape == null:
		push_error("Cannot detect checkpoint falls without Lumi's collision shape.")
		return
	var player_bounds: Rect2 = player_collision.global_transform \
		* player_collision.shape.get_rect()
	var threshold_tiles := float(checkpoint_fall_threshold_tiles.get(level_id, 6.0))
	var fall_line := current_checkpoint_platform_top_y + maxf(1.0, threshold_tiles) * TILE
	if is_instance_valid(camera):
		var viewport_height := get_viewport_rect().size.y / maxf(camera.zoom.y, 0.001)
		var camera_bottom := camera.get_screen_center_position().y + viewport_height * 0.5
		fall_line = minf(fall_line, camera_bottom)
	if player_bounds.end.y > fall_line:
		respawn_at_checkpoint(true)

func _on_checkpoint_safety_floor_entered(body: Node2D) -> void:
	if uses_checkpoint_respawn() and body == player and respawn_invulnerability_remaining <= 0.0:
		respawn_at_checkpoint(true)

func respawn_at_checkpoint(dangerous_fall: bool = false) -> void:
	if not uses_checkpoint_respawn() or is_finishing or not is_instance_valid(player):
		return
	if dangerous_fall:
		if level_id == "floor_2":
			_register_floor2_fall()
		ChallengeManager.report_dangerous_fall()
		if is_finishing:
			return
	if not is_instance_valid(current_checkpoint_platform):
		push_error("Cannot respawn: current checkpoint support platform is missing.")
		return
	var collision := current_checkpoint_platform.get_node_or_null("Collision") as CollisionShape2D
	if collision == null or collision.shape == null:
		push_error("Cannot respawn: current checkpoint platform has no collision shape.")
		return
	var platform_bounds: Rect2 = collision.global_transform * collision.shape.get_rect()
	AudioManager.play_sfx("respawn")
	player.global_position = _checkpoint_standing_position(
		current_checkpoint_platform,
		current_checkpoint_gear_x
	)
	checkpoint_position = player.global_position
	current_checkpoint_platform_top_y = platform_bounds.position.y
	player.reset_for_checkpoint_respawn("red")
	if level_id == "floor_5" and is_instance_valid(floor5_umbra):
		floor5_umbra.call("reset_particles")
	ChallengeTracker.player_respawned(dangerous_fall)
	respawn_invulnerability_remaining = 0.5
	_update_all_platforms()
	_update_color_icons(player.attuned_color)
	if level_id == "floor_1":
		_update_floor1_camera()
	else:
		var respawn_camera_x := FLOOR3_CENTER_X if level_id == "floor_3" else FLOOR4_CENTER_X if level_id in ["floor_4", "floor_5"] else SCREEN_CENTER_X
		camera.global_position = Vector2(respawn_camera_x, player.global_position.y)
	camera.reset_smoothing()
	camera.force_update_scroll()

func _respawn_player_at(position: Vector2, penalty: bool) -> void:
	if uses_checkpoint_respawn():
		respawn_at_checkpoint(penalty)
		return
	if is_finishing:
		return
	player.global_position = position
	player.velocity = Vector2.ZERO
	player.air_dash_ready = true
	if penalty:
		if level_id == "floor_2":
			_register_floor2_fall()
		else:
			ChallengeTracker.add_fall_penalty()
		if level_id != "training":
			ChallengeManager.report_dangerous_fall()
	ChallengeTracker.player_respawned()

func _on_challenge_failed(id: String) -> void:
	if level_id == "training" or is_finishing:
		return
	PlayerData.save()
	is_finishing = true
	paused = true
	PhaseClock.active = false
	ChallengeTracker.stop_level()
	set_process_unhandled_key_input(false)
	if is_instance_valid(player):
		player.velocity = Vector2.ZERO
		player.set_physics_process(false)
	if is_instance_valid(hud):
		hud.process_mode = Node.PROCESS_MODE_DISABLED
	_disable_finish_hazards()
	var definition := ChallengeManager.get_definition(id)
	var game_over := CanvasLayer.new()
	game_over.name = "ChallengeGameOver"
	game_over.layer = 100
	game_over.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(game_over)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color("#0B0620", 0.72)
	dim.modulate.a = 0.0
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	game_over.add_child(dim)
	var frame := Control.new()
	frame.name = "Frame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.modulate.a = 0.0
	frame.scale = Vector2(0.96, 0.96)
	game_over.add_child(frame)
	var frame_art := TextureRect.new()
	frame_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_art.texture = GAME_OVER_FRAME
	frame_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	frame.add_child(frame_art)

	var content := Control.new()
	content.name = "Content"
	content.anchor_left = 0.13
	content.anchor_top = 0.16
	content.anchor_right = 0.87
	content.anchor_bottom = 0.80
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(content)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(column)
	var title := Label.new()
	title.name = "Title"
	title.text = "GAME OVER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(title)
	var name_label := Label.new()
	name_label.name = "ChallengeName"
	name_label.text = String(definition.get("name", id))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(name_label)
	var reason := Label.new()
	reason.name = "Reason"
	reason.text = String(definition.get("fail_text", "Challenge failed"))
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reason.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reason.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	reason.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(reason)
	var divider := Control.new()
	divider.name = "Divider"
	divider.custom_minimum_size.y = 4.0
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var divider_left := ColorRect.new()
	divider_left.anchor_right = 0.46
	divider_left.anchor_top = 0.5
	divider_left.anchor_bottom = 0.5
	divider_left.offset_top = -1.0
	divider_left.offset_bottom = 1.0
	divider_left.color = Color("#FFD36B")
	divider_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.add_child(divider_left)
	var divider_right := ColorRect.new()
	divider_right.anchor_left = 0.54
	divider_right.anchor_top = 0.5
	divider_right.anchor_right = 1.0
	divider_right.anchor_bottom = 0.5
	divider_right.offset_top = -1.0
	divider_right.offset_bottom = 1.0
	divider_right.color = Color("#FFD36B")
	divider_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.add_child(divider_right)
	var divider_gem := Polygon2D.new()
	divider_gem.position = Vector2(0.0, 2.0)
	divider_gem.polygon = PackedVector2Array([
		Vector2(0.0, -4.0), Vector2(4.0, 0.0), Vector2(0.0, 4.0), Vector2(-4.0, 0.0)
	])
	divider_gem.color = Color("#FFD36B")
	divider.add_child(divider_gem)
	column.add_child(divider)
	var stats := Label.new()
	stats.name = "Stats"
	stats.text = "TIME  %02d:%02d     SHARDS  %d / %d" % [
		int(ChallengeTracker.current_time() / 60.0),
		int(ChallengeTracker.current_time()) % 60,
		ChallengeTracker.shards_collected,
		ChallengeTracker.shards_total
	]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.clip_text = true
	stats.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(stats)
	var button_group := BoxContainer.new()
	button_group.name = "Actions"
	button_group.alignment = BoxContainer.ALIGNMENT_CENTER
	button_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(button_group)
	var action_buttons: Array[AnimatedButton] = []
	for button_text in ["RETRY FLOOR", "CHANGE CHALLENGES", "TOWER MAP"]:
		var button := GAME_OVER_BUTTON_SCENE.instantiate() as Button
		if not is_instance_valid(button):
			push_error("Could not instantiate Game Over button scene")
			continue
		button.set_script(GAME_OVER_BUTTON_SCRIPT)
		var animated_button := button as AnimatedButton
		if not is_instance_valid(animated_button):
			push_error("Game Over button scene could not use AnimatedButton")
			button.queue_free()
			continue
		animated_button.name = String(button_text).to_pascal_case()
		animated_button.set("focus_on_entrance", action_buttons.is_empty())
		animated_button.set("enable_idle_pulse", false)
		animated_button.mouse_filter = Control.MOUSE_FILTER_STOP
		animated_button.action_requested.connect(_on_game_over_action.bind(String(button_text)))
		var button_title := animated_button.get_node("Title") as Label
		button_title.text = String(button_text)
		button_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		button_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		button_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button_title.clip_text = true
		button_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button_group.add_child(animated_button)
		action_buttons.append(animated_button)
		animated_button.play_entrance(0.4 + float(action_buttons.size() - 1) * 0.05)

	if action_buttons.size() > 1:
		for index in range(action_buttons.size()):
			var previous := action_buttons[(index - 1 + action_buttons.size()) % action_buttons.size()]
			var following := action_buttons[(index + 1) % action_buttons.size()]
			var current := action_buttons[index]
			current.focus_neighbor_left = current.get_path_to(previous)
			current.focus_neighbor_top = current.get_path_to(previous)
			current.focus_neighbor_right = current.get_path_to(following)
			current.focus_neighbor_bottom = current.get_path_to(following)

	var font_variation := FontVariation.new()
	font_variation.base_font = GAME_OVER_FONT
	font_variation.variation_embolden = 0.7
	var font_theme := Theme.new()
	font_theme.default_font = font_variation
	frame.theme = font_theme
	for label_setup in [
		[title, 64.0, Color("#FF6B7A"), true],
		[name_label, 36.0, Color("#FFD36B"), false],
		[reason, 24.0, Color("#FFF3D6"), false],
		[stats, 24.0, Color("#FFF3D6"), false],
	]:
		_style_game_over_label(
			label_setup[0] as Label,
			float(label_setup[1]),
			label_setup[2] as Color,
			bool(label_setup[3])
		)
	for button in action_buttons:
		var button_title := button.get_node("Title") as Label
		_style_game_over_label(button_title, 22.0, Color("#FFF3D6"), false)

	_layout_challenge_game_over(
		frame, content, column, button_group, title, name_label, reason, stats, divider, divider_gem, action_buttons
	)
	get_viewport().size_changed.connect(_layout_challenge_game_over.bind(
		frame, content, column, button_group, title, name_label, reason, stats, divider, divider_gem, action_buttons
	))
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(dim, "modulate:a", 1.0, 0.4)
	tween.tween_property(frame, "modulate:a", 1.0, 0.4)
	tween.tween_property(frame, "scale", Vector2.ONE, 0.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _style_game_over_label(label: Label, font_size: float, color: Color, glow: bool) -> void:
	var font_variation := FontVariation.new()
	font_variation.base_font = GAME_OVER_FONT
	font_variation.variation_embolden = 0.7
	var settings := LabelSettings.new()
	settings.font = font_variation
	settings.font_size = int(round(font_size))
	settings.font_color = color
	settings.outline_size = 2
	settings.outline_color = Color("#1A0B3A")
	settings.shadow_size = 5 if glow else 0
	settings.shadow_color = Color("#FF6B7A", 0.45) if glow else Color.TRANSPARENT
	label.label_settings = settings

func _layout_challenge_game_over(
	frame: Control,
	content: Control,
	column: VBoxContainer,
	button_group: BoxContainer,
	title: Label,
	name_label: Label,
	reason: Label,
	stats: Label,
	divider: Control,
	divider_gem: Polygon2D,
	buttons: Array[AnimatedButton]
) -> void:
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var image_size := Vector2(GAME_OVER_FRAME.get_width(), GAME_OVER_FRAME.get_height())
	var aspect_ratio := image_size.x / image_size.y
	var width_fraction := 0.96 if viewport_size.x / viewport_size.y < 0.9 else 0.72
	var frame_size := Vector2(viewport_size.x * width_fraction, viewport_size.x * width_fraction / aspect_ratio)
	var max_height := viewport_size.y * 0.85
	if frame_size.y > max_height:
		frame_size = Vector2(max_height * aspect_ratio, max_height)
	frame.size = frame_size
	frame.position = (viewport_size - frame_size) * 0.5
	frame.pivot_offset = frame_size * 0.5

	var scale_factor := frame_size.x / image_size.x
	var compact := scale_factor < 0.45
	var button_gap := maxf(3.0, 24.0 * scale_factor)
	var row_mode := frame_size.x >= 700.0
	button_group.vertical = not row_mode
	button_group.add_theme_constant_override("separation", int(round(
		1.0 if compact else maxf(2.0, (24.0 if row_mode else 12.0) * scale_factor)
	)))
	column.add_theme_constant_override("separation", int(round(
		1.0 if compact else maxf(2.0, 18.0 * scale_factor)
	)))
	var content_width := frame_size.x * (content.anchor_right - content.anchor_left)
	var button_width := content_width * (0.30 if row_mode else 0.84)
	var button_height := maxf(18.0, 60.0 * scale_factor)
	if row_mode:
		button_width = (content_width - button_gap * 2.0) / 3.0
	if compact:
		button_height = 18.0
	for button in buttons:
		button.custom_minimum_size = Vector2(button_width, button_height)
		var button_title := button.get_node("Title") as Label
		_style_game_over_label(button_title, maxf(7.0, 22.0 * scale_factor), Color("#FFF3D6"), false)

	var font_scale := scale_factor
	_style_game_over_label(title, maxf(14.0, 64.0 * font_scale), Color("#FF6B7A"), true)
	_style_game_over_label(name_label, maxf(10.0, 36.0 * font_scale), Color("#FFD36B"), false)
	_style_game_over_label(reason, maxf(8.0, 24.0 * font_scale), Color("#FFF3D6"), false)
	_style_game_over_label(stats, maxf(8.0, 24.0 * font_scale), Color("#FFF3D6"), false)
	reason.custom_minimum_size.x = content_width * (0.95 if compact else 0.7)
	divider.custom_minimum_size.y = maxf(2.0, 4.0 * scale_factor)
	divider_gem.position = Vector2(content_width * 0.5, divider.custom_minimum_size.y * 0.5)

func _on_game_over_action(action: String) -> void:
	get_tree().paused = false
	paused = false
	match action:
		"RETRY FLOOR":
			restart_requested.emit(level_id)
		"CHANGE CHALLENGES":
			change_challenges_requested.emit(level_id)
		"TOWER MAP":
			return_to_menu.emit()

func complete_level(caller: Node) -> void:
	if not (caller is LevelExitPortal) or caller.get_parent() != self:
		push_error("Only a LevelExitPortal may call complete_level().")
		return
	if is_finishing:
		return
	var debug_completion := level_id == "floor_2" and floor2_debug_used
	var challenge_evaluation: Dictionary = {}
	if level_id != "training" and not debug_completion:
		challenge_evaluation = ChallengeManager.evaluate_at_portal()
		if not ChallengeManager.get_failed_id().is_empty():
			return
	is_finishing = true
	PhaseClock.active = false
	set_process_unhandled_key_input(false)
	if is_instance_valid(player):
		player.velocity = Vector2.ZERO
		player.set_physics_process(false)
	if is_instance_valid(hud):
		hud.process_mode = Node.PROCESS_MODE_DISABLED
	_disable_finish_hazards()

	var final_score := score
	var final_shards := ChallengeTracker.shards_collected
	var challenge_results := ChallengeTracker.finish_level()
	if not bank_on_collect and not debug_completion and final_shards > 0:
		PlayerData.add_shards(final_shards)
	var final_time := float(challenge_results["final_time"])
	if level_id != "training":
		challenge_results["challenge_passed"] = challenge_evaluation.get("passed", [])
		challenge_results["challenge_failed"] = challenge_evaluation.get("failed", [])
	if debug_completion:
		challenge_results["active_challenges"] = []
		challenge_results["challenge_passed"] = []
		challenge_results["challenge_failed"] = []
		challenge_results["challenge_metrics"] = {}
		challenge_results["newly_earned"] = []
		challenge_results["debug_run"] = true
	_update_hud()
	UIDiagnostics.debug_log("FINISH %s level=%s time=%.2f score=%d shards=%d" % [
		"DEBUG NOT SAVED" if debug_completion else "SAVED",
		level_id, final_time, final_score, final_shards
	])
	await caller.run_finish_sequence(player)
	if not debug_completion:
		var next_floor_was_locked := not PlayerData.is_floor_unlocked(PlayerData.get_floor_index(level_id) + 1)
		PlayerData.mark_floor_completed(level_id)
		if level_id == "training" and next_floor_was_locked \
				and PlayerData.is_floor_unlocked(1):
			challenge_results["newly_unlocked_floor"] = 1
		if level_id == "training":
			PlayerData.best_times["training"] = final_time
		else:
			PlayerData.best_times[level_id] = final_time
		PlayerData.save()
	level_completed.emit(final_score, final_shards, final_time, challenge_results)

func _disable_finish_hazards() -> void:
	for child in get_children():
		if child is Area2D:
			child.set_deferred("monitoring", false)
		if child is TowerHazard or child is BlackGlass:
			child.process_mode = Node.PROCESS_MODE_DISABLED

func _show_pause_menu() -> void:
	if paused:
		return
	PlayerData.save()
	if level_id in ["floor_3", "floor_4", "floor_5"] and is_instance_valid(player):
		player.reset_color_attunement("red")
	paused = true
	PhaseClock.active = false
	get_tree().paused = true
	AudioManager.set_music_ducked(true)
	var pause_layer := preload("res://scenes/ui/PauseDialog.tscn").instantiate() as CanvasLayer
	add_child(pause_layer)
	ButtonClickAnimation.register(pause_layer)
	var panel := pause_layer.get_node("CenterContainer/Panel/ButtonColumn")
	var button_names := ["Resume", "Restart", "TowerMap", "Quit"]
	for i in range(button_names.size()):
		var button := panel.get_node(button_names[i]) as Button
		button.pressed.connect(_pause_action.bind(i, pause_layer))

func _pause_action(action: int, pause_layer: CanvasLayer) -> void:
	get_tree().paused = false
	AudioManager.set_music_ducked(false)
	_resume_phase_clock()
	pause_layer.queue_free()
	paused = false
	match action:
		0:
			return
		1:
			restart_requested.emit(level_id)
		2:
			emit_signal("return_to_menu")
		3:
			_show_quit_confirmation()
