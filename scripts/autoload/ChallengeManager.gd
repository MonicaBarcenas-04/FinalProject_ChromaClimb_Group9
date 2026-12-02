extends Node

signal challenge_failed(id: String)
signal challenge_completed(id: String)

@export var par_times := {
	"floor_1": 150.0,
	"floor_2": 180.0,
	"floor_3": 210.0,
	"floor_4": 240.0,
	"floor_5": 270.0,
}

var definitions: Array[Dictionary] = []
var current_floor := ""
var active_challenges: Array[String] = []
var dashes_used := 0
var hazards_touched := 0
var hearts_lost := 0
var shard_count := 0
var shard_total := 0
var _active := false
var _finished := false
var _failed_id := ""
var _last_evaluation: Dictionary = {}

func _ready() -> void:
	load_definitions()

func load_definitions() -> void:
	definitions = [
		{"id": "all_shards", "name": "Collect Every Shard", "description": "Collect every Shard on this floor.", "fail_text": "You reached the exit without every Shard.", "icon": "◆"},
		{"id": "s_rank_par", "name": "Beat the S-Rank Par Time", "description": "Finish before the floor's par time.", "fail_text": "The timer passed the floor's par time.", "icon": "◷"},
		{"id": "flawless", "name": "Flawless Climb", "description": "Avoid every dangerous fall.", "fail_text": "Lumi made a dangerous fall past a Checkpoint Gear.", "icon": "⚙"},
		{"id": "no_dash", "name": "No Dash", "description": "Reach the exit without using Dash.", "fail_text": "You used Dash during this climb.", "icon": "⇥⃠"},
		{"id": "hazard_free", "name": "Hazard-Free", "description": "Avoid every floor hazard.", "fail_text": "Lumi touched a floor hazard.", "icon": "⬟⃠"},
	]

func get_definition(id: String) -> Dictionary:
	for definition in definitions:
		if String(definition.get("id", "")) == id:
			var result := definition.duplicate(true)
			match id:
				"all_shards":
					result["description"] = "Collect all %d Shards." % shard_total
					result["fail_text"] = "You reached the exit without collecting all %d Shards." % shard_total
				"s_rank_par":
					var par_text := _format_par_time(float(par_times.get(current_floor, 0.0)))
					result["description"] = "Finish under %s." % par_text
					result["fail_text"] = "The run exceeded %s." % par_text
			return result
	return {}

func _format_par_time(seconds: float) -> String:
	var whole_seconds := int(maxf(0.0, seconds))
	return "%d:%02d" % [floori(float(whole_seconds) / 60.0), whole_seconds % 60]

func start_level(floor_id: String, p_shard_total: int) -> void:
	current_floor = floor_id
	active_challenges = GameState.get_active_challenges(floor_id)
	dashes_used = 0
	hazards_touched = 0
	hearts_lost = 0
	shard_count = 0
	shard_total = maxi(0, p_shard_total)
	_failed_id = ""
	_finished = false
	_last_evaluation.clear()
	_active = GameState.CHALLENGE_FLOORS.has(floor_id) and not active_challenges.is_empty()

func reset_level() -> void:
	start_level(current_floor, shard_total)

func stop_level() -> void:
	_active = false
	_finished = true

func report_shard_collected() -> void:
	if not _active or not active_challenges.has("all_shards"):
		return
	shard_count += 1

func report_dash_used() -> void:
	if _active and active_challenges.has("no_dash") and dashes_used == 0:
		dashes_used += 1
		fail("no_dash")

func report_hazard_hit() -> void:
	if _active and active_challenges.has("hazard_free") and hazards_touched == 0:
		hazards_touched += 1
		fail("hazard_free")

func report_dangerous_fall() -> void:
	if _active and active_challenges.has("flawless") and hearts_lost == 0:
		hearts_lost += 1
		fail("flawless")

func check_timer(current_time: float) -> void:
	if not _active or not active_challenges.has("s_rank_par"):
		return
	var par := float(par_times.get(current_floor, 0.0))
	if par > 0.0 and current_time > par:
		fail("s_rank_par")

func evaluate_at_portal() -> Dictionary:
	if not GameState.CHALLENGE_FLOORS.has(current_floor) or active_challenges.is_empty():
		stop_level()
		_last_evaluation = {
			"active_challenges": [],
			"passed": [],
			"failed": [],
			"metrics": {},
			"newly_earned": [],
		}
		return _last_evaluation.duplicate(true)
	var finish_time := ChallengeTracker.current_time()
	var passed: Array[String] = []
	var failed: Array[String] = []
	var metrics: Dictionary = {}
	for id in active_challenges:
		metrics[id] = _get_metric(id, finish_time)
		match id:
			"all_shards":
				if shard_total > 0 and shard_count >= shard_total:
					passed.append(id)
				else:
					failed.append(id)
			"s_rank_par":
				var par := float(par_times.get(current_floor, 0.0))
				if par > 0.0 and finish_time <= par:
					passed.append(id)
				else:
					failed.append(id)
			"flawless":
				if hearts_lost == 0:
					passed.append(id)
				else:
					failed.append(id)
			"no_dash":
				if dashes_used == 0:
					passed.append(id)
				else:
					failed.append(id)
			"hazard_free":
				if hazards_touched == 0:
					passed.append(id)
				else:
					failed.append(id)
	var passed_metrics: Dictionary = {}
	for id in passed:
		passed_metrics[id] = metrics[id]
	var awards := ChallengeTracker.record_challenge_results(current_floor, passed_metrics)
	_last_evaluation = {
		"active_challenges": active_challenges.duplicate(),
		"passed": passed.duplicate(),
		"failed": failed.duplicate(),
		"metrics": metrics,
		"newly_earned": awards,
	}
	for id in passed:
		challenge_completed.emit(id)
	for id in failed:
		fail(id)
	if failed.is_empty():
		_active = false
		_finished = true
	stop_level()
	return _last_evaluation.duplicate(true)

func fail(id: String) -> void:
	if not _active or _finished or not active_challenges.has(id):
		return
	_failed_id = id
	_finished = true
	_active = false
	challenge_failed.emit(id)

func get_failed_id() -> String:
	return _failed_id

func get_active_challenges(floor_id: String) -> Array[String]:
	if floor_id != current_floor:
		return []
	return active_challenges.duplicate()

func get_last_evaluation(floor_id: String) -> Dictionary:
	if floor_id != current_floor:
		return {}
	return _last_evaluation.duplicate(true)

func _get_metric(id: String, finish_time: float) -> Variant:
	match id:
		"all_shards":
			return shard_count
		"s_rank_par":
			return finish_time
		"flawless":
			return hearts_lost
		"no_dash":
			return dashes_used
		"hazard_free":
			return hazards_touched
	return 0
