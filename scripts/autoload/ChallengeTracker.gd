extends Node

signal challenge_completed(level_id: String, challenge_id: String, bonus: int)

const DATA_PATH := "res://data/challenges.json"
const TILE_SIZE := 60.0
const CHALLENGE_FLOORS: Array[String] = ["floor_1", "floor_2", "floor_3", "floor_4", "floor_5"]
const CHALLENGE_IDS: Array[String] = [
	"all_shards",
	"s_rank_par",
	"flawless",
	"no_dash",
	"hazard_free",
]

var definitions: Array[Dictionary] = []
var first_time_bonus := 50
var level_id := ""
var shards_total := 0
var shards_collected := 0
var par_time := 0.0
var elapsed_time := 0.0
var fall_penalty := 0.0
var timer_started := false
var last_checkpoint_y := 0.0
var flawless := true
var _running := false
var _track_flawless := false

func _ready() -> void:
	_load_definitions()

func _process(delta: float) -> void:
	if _running and timer_started and not get_tree().paused:
		elapsed_time += delta

func start_level(p_level_id: String, p_shards_total: int, p_par_time: float, p_start_timer_immediately: bool = true) -> void:
	level_id = p_level_id
	shards_total = maxi(0, p_shards_total)
	shards_collected = 0
	par_time = maxf(0.0, p_par_time)
	elapsed_time = 0.0
	fall_penalty = 0.0
	timer_started = p_start_timer_immediately
	last_checkpoint_y = 0.0
	flawless = true
	_track_flawless = GameState.get_active_challenges(p_level_id).has("flawless")
	_running = true

func start_timer() -> void:
	if _running:
		timer_started = true

func collect_shard(_is_rainbow: bool) -> void:
	if _running:
		shards_collected += 1

func add_fall_penalty() -> void:
	if not _running:
		return
	if timer_started:
		fall_penalty += 3.0
	if _track_flawless:
		flawless = false

func player_respawned(dangerous_fall: bool = true) -> void:
	if _running and _track_flawless and dangerous_fall:
		flawless = false

func set_checkpoint(y: float) -> void:
	last_checkpoint_y = y

func check_flawless(player_y: float) -> void:
	if _running and _track_flawless \
			and player_y > last_checkpoint_y + TILE_SIZE:
		flawless = false

func current_time() -> float:
	return elapsed_time + fall_penalty

func finish_level() -> Dictionary:
	var final_time := current_time()
	_running = false
	timer_started = false
	var active_challenges := ChallengeManager.get_active_challenges(level_id)
	var results := {
		"level_id": level_id,
		"final_time": final_time,
		"shards_collected": shards_collected,
		"shards_total": shards_total,
		"active_challenges": active_challenges,
		"challenge_passed": [],
		"challenge_failed": [],
		"challenge_metrics": {},
		"newly_earned": [],
	}
	if level_id == "training":
		return results
	var evaluation := ChallengeManager.get_last_evaluation(level_id)
	if not evaluation.is_empty():
		results["active_challenges"] = evaluation.get("active_challenges", active_challenges)
		results["challenge_passed"] = evaluation.get("passed", [])
		results["challenge_failed"] = evaluation.get("failed", [])
		results["challenge_metrics"] = evaluation.get("metrics", {})
		results["newly_earned"] = evaluation.get("newly_earned", [])
	return results

func get_record(p_level_id: String) -> Dictionary:
	var stored_value: Variant = PlayerData.challenges.get(p_level_id, {})
	if stored_value is Dictionary:
		return stored_value.duplicate(true)
	return {}

func get_challenge_record(p_level_id: String, challenge_id: String) -> Dictionary:
	var floor_record := get_record(p_level_id)
	var stored_value: Variant = floor_record.get(challenge_id, {})
	if stored_value is Dictionary:
		return stored_value.duplicate(true)
	return {}

func is_challenge_completed(p_level_id: String, challenge_id: String) -> bool:
	return bool(get_challenge_record(p_level_id, challenge_id).get("completed", false))

func record_challenge_results(p_level_id: String, passed_metrics: Dictionary) -> Array[Dictionary]:
	var awards: Array[Dictionary] = []
	var active_challenges := GameState.get_active_challenges(p_level_id)
	if not CHALLENGE_FLOORS.has(p_level_id) or active_challenges.is_empty() \
			or passed_metrics.is_empty():
		return awards
	var floor_record := get_record(p_level_id)
	var changed := false
	var newly_completed: Array[String] = []
	for challenge_id_variant in passed_metrics:
		var challenge_id := String(challenge_id_variant)
		if not CHALLENGE_IDS.has(challenge_id) or not active_challenges.has(challenge_id):
			continue
		var metric: Variant = passed_metrics[challenge_id_variant]
		if not (metric is int or metric is float):
			continue
		var previous_value: Variant = floor_record.get(challenge_id, {})
		var previous: Dictionary = previous_value if previous_value is Dictionary else {}
		var was_completed := bool(previous.get("completed", false))
		var best: Variant = metric
		if was_completed and previous.has("best") \
				and (previous["best"] is int or previous["best"] is float):
			if not _is_better_metric(challenge_id, float(metric), float(previous["best"])):
				best = previous["best"]
		var updated := {"completed": true, "best": best}
		if not was_completed or not previous.has("best") or previous.get("best") != best:
			changed = true
			floor_record[challenge_id] = updated
		if was_completed:
			continue
		newly_completed.append(challenge_id)
		var bonus := first_time_bonus if not _has_bonus_claimed(p_level_id, challenge_id) else 0
		if bonus > 0:
			PlayerData.add_shards(bonus)
		_mark_bonus_claimed(p_level_id, challenge_id)
		challenge_completed.emit(p_level_id, challenge_id, bonus)
		if bonus > 0:
			var definition := _get_definition(challenge_id)
			awards.append({
				"id": challenge_id,
				"name": String(definition.get("name", "Challenge")),
				"icon": String(definition.get("icon", "◆")),
				"bonus": bonus,
			})
	if changed:
		PlayerData.challenges[p_level_id] = floor_record
		PlayerData.save()
	for challenge_id in newly_completed:
		PlayerData.mark_challenge_completed(p_level_id, challenge_id)
	return awards

func _is_better_metric(challenge_id: String, candidate: float, previous: float) -> bool:
	if challenge_id == "all_shards":
		return candidate > previous
	return candidate < previous

func _has_bonus_claimed(p_level_id: String, challenge_id: String) -> bool:
	var stored: Variant = PlayerData.challenge_bonus_claimed.get(p_level_id, [])
	return stored is Array and stored.has(challenge_id)

func _mark_bonus_claimed(p_level_id: String, challenge_id: String) -> void:
	var stored: Variant = PlayerData.challenge_bonus_claimed.get(p_level_id, [])
	var claimed: Array[String] = []
	if stored is Array:
		for value in stored:
			var id := String(value)
			if not claimed.has(id):
				claimed.append(id)
	if not claimed.has(challenge_id):
		claimed.append(challenge_id)
	PlayerData.challenge_bonus_claimed[p_level_id] = claimed

func _get_definition(challenge_id: String) -> Dictionary:
	for definition in definitions:
		if String(definition.get("id", "")) == challenge_id:
			return definition
	return {}

func get_definitions() -> Array[Dictionary]:
	return definitions.duplicate(true)

func get_definitions_for_floor(p_floor_id: String) -> Array[Dictionary]:
	if not GameState.CHALLENGE_FLOORS.has(p_floor_id):
		return []
	var path := "res://data/challenges.json"
	if not FileAccess.file_exists(path):
		push_warning("Missing challenge JSON: " + path)
		return definitions.duplicate(true)
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Could not open challenge JSON: " + path)
		return definitions.duplicate(true)
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
		push_warning("Invalid challenge JSON: " + path)
		return definitions.duplicate(true)
	var data := parser.data as Dictionary
	var floor_entries: Variant = data.get(p_floor_id, data.get("challenges", []))
	if not floor_entries is Array:
		push_error("Challenge entries for floor '%s' must be an Array." % p_floor_id)
		return []
	var shard_total := get_level_shard_total(p_floor_id)
	var par_time := float(ChallengeManager.par_times.get(p_floor_id, 0.0))
	var par_text := _format_challenge_time(par_time)
	var result: Array[Dictionary] = []
	for item in floor_entries:
		if not item is Dictionary:
			continue
		var id := String(item.get("id", ""))
		if id.is_empty():
			continue
		var definition := {
			"id": id,
			"name": String(item.get("name", item.get("label", "Challenge"))),
			"icon": String(item.get("icon", "◆")),
			"description": String(item.get("description", item.get("goal", ""))),
			"fail_text": String(item.get("fail_text", item.get("reward", "Challenge failed"))),
		}
		match id:
			"all_shards":
				definition["description"] = "Collect all %d Shards." % shard_total
				definition["fail_text"] = "Not every Shard was collected; collect all %d." % shard_total
			"s_rank_par":
				definition["description"] = "Finish under %s." % par_text
				definition["fail_text"] = "The run exceeded %s." % par_text
		result.append(definition)
	return result

func get_level_shard_total(p_level_id: String) -> int:
	if not GameState.CHALLENGE_FLOORS.has(p_level_id):
		return 0
	var path := "res://data/levels/%s.json" % p_level_id
	if not FileAccess.file_exists(path):
		push_error("Missing level data: %s" % path)
		return 0
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Could not open level data: %s" % path)
		return 0
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		push_error("Invalid level JSON at %s: %s" % [path, parser.get_error_message()])
		return 0
	if not parser.data is Dictionary:
		push_error("Level data root must be a JSON object: %s" % path)
		return 0
	var data: Dictionary = parser.data
	if data.has("challenge_shard_total"):
		return maxi(0, int(data["challenge_shard_total"]))
	var total := 0
	var shards: Variant = data.get("shards", [])
	if shards is Array:
		total += shards.size()
	var route: Variant = data.get("route", {})
	if route is Dictionary and not route.is_empty():
		total += _count_authored_route_shards(route)
	return total

func _format_challenge_time(seconds: float) -> String:
	var whole_seconds := int(maxf(0.0, seconds))
	return "%d:%02d" % [floori(float(whole_seconds) / 60.0), whole_seconds % 60]

func stop_level() -> void:
	_running = false
	timer_started = false

func _count_authored_route_shards(route: Dictionary) -> int:
	var start_height := float(route.get("start", 3.0))
	var end_height := float(route.get("end", 60.0))
	var step_height := maxf(1.0, float(route.get("step", 2.0)))
	var checkpoint_interval := float(route.get("checkpoint_every", 12.0))
	var shard_interval := int(route.get("shard_every", 4))
	var count := 0
	var index := 0
	var height := start_height
	while height < end_height:
		var is_checkpoint := checkpoint_interval > 0.0 and index > 0 and is_equal_approx(fmod(height - start_height, checkpoint_interval), 0.0)
		if not is_checkpoint and shard_interval > 0 and index % shard_interval == 2:
			count += 1
		height += step_height
		index += 1
	return count

func _load_definitions() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_error("Missing challenge definitions: %s" % DATA_PATH)
		return
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("Could not open challenge definitions: %s" % DATA_PATH)
		return
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		push_error("Invalid challenge definitions: %s" % parser.get_error_message())
		return
	if not parser.data is Dictionary:
		push_error("Challenge definitions root must be a JSON object.")
		return
	var data: Dictionary = parser.data
	first_time_bonus = maxi(0, int(data.get("first_time_bonus", 50)))
	var raw_challenges: Variant = data.get("challenges", [])
	if raw_challenges is Array:
		for item in raw_challenges:
			if item is Dictionary:
				var id := String(item.get("id", ""))
				if id.is_empty():
					continue
				var normalized := {
					"id": id,
					"name": String(item.get("name", item.get("label", "Challenge"))),
					"icon": String(item.get("icon", "◆")),
					"description": String(item.get("description", item.get("goal", ""))),
					"fail_text": String(item.get("fail_text", item.get("reward", "Challenge failed"))),
				}
				definitions.append(normalized)
	elif not raw_challenges is Array:
		push_warning("Challenge JSON key 'challenges' is missing or not an Array")
