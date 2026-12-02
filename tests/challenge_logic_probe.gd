extends Node

var _failures: Array[String] = []

func _ready() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var original_challenges := PlayerData.challenges.duplicate(true)
	var original_wallet := PlayerData.wallet
	var original_claimed := PlayerData.challenge_bonus_claimed.duplicate(true)
	PlayerData.challenges.clear()
	PlayerData.challenge_bonus_claimed.clear()

	GameState.set_selection("floor_1", [])
	GameState.begin_run("floor_1")
	ChallengeTracker.start_level("floor_1", 30, 150.0)
	ChallengeManager.start_level("floor_1", 30)
	ChallengeManager.report_dash_used()
	ChallengeManager.report_hazard_hit()
	ChallengeManager.report_dangerous_fall()
	var normal_run := ChallengeManager.evaluate_at_portal()
	_check(normal_run.get("active_challenges", []).is_empty(), "all-off run has no active challenges")
	_check(normal_run.get("passed", []).is_empty(), "all-off run passes nothing")
	_check(ChallengeManager.get_failed_id().is_empty(), "all-off run does not fail")
	_check(PlayerData.challenges.is_empty(), "all-off run writes no challenge records")
	ChallengeTracker.stop_level()

	GameState.set_selection("floor_1", ["no_dash"])
	GameState.begin_run("floor_1")
	GameState.set_selection("floor_1", ["all_shards"])
	ChallengeTracker.start_level("floor_1", 30, 150.0)
	ChallengeManager.start_level("floor_1", 30)
	ChallengeManager.report_shard_collected()
	var no_dash_run := ChallengeManager.evaluate_at_portal()
	_check(no_dash_run.get("active_challenges", []) == ["no_dash"], "run uses its start-time challenge snapshot")
	_check(no_dash_run.get("passed", []) == ["no_dash"], "selected No Dash passes without a dash")
	_check(no_dash_run.get("metrics", {}).get("no_dash", -1) == 0, "No Dash stores its own zero-use metric")
	_check(
		ChallengeTracker.is_challenge_completed("floor_1", "no_dash")
			and int(ChallengeTracker.get_challenge_record("floor_1", "no_dash").get("best", -1)) == 0,
		"only the active passing challenge is saved"
	)
	_check(not ChallengeTracker.is_challenge_completed("floor_1", "all_shards"), "changed toggle does not affect the current run")
	ChallengeTracker.stop_level()

	GameState.set_selection("floor_1", [])
	GameState.begin_run("floor_1")
	ChallengeTracker.start_level("floor_1", 30, 150.0)
	ChallengeManager.start_level("floor_1", 30)
	ChallengeManager.evaluate_at_portal()
	_check(ChallengeTracker.is_challenge_completed("floor_1", "no_dash"), "later normal run preserves earlier completion")
	ChallengeTracker.stop_level()

	GameState.set_selection("floor_1", ["s_rank_par"])
	GameState.begin_run("floor_1")
	ChallengeTracker.start_level("floor_1", 30, 150.0)
	ChallengeTracker.elapsed_time = 70.0
	ChallengeManager.start_level("floor_1", 30)
	ChallengeManager.report_shard_collected()
	var first_speed_run := ChallengeManager.evaluate_at_portal()
	_check(float(first_speed_run.get("metrics", {}).get("s_rank_par", -1.0)) == 70.0, "Speed Rank records finish time")
	_check(
		first_speed_run.get("metrics", {}).keys() == ["s_rank_par"]
			and ChallengeManager.shard_count == 0,
		"Speed Rank ignores shard tracking"
	)
	ChallengeTracker.stop_level()

	GameState.begin_run("floor_1")
	ChallengeTracker.start_level("floor_1", 30, 150.0)
	ChallengeTracker.elapsed_time = 80.0
	ChallengeManager.start_level("floor_1", 30)
	ChallengeManager.evaluate_at_portal()
	_check(
		float(ChallengeTracker.get_challenge_record("floor_1", "s_rank_par").get("best", -1.0)) == 70.0,
		"slower Speed Rank run does not overwrite the best"
	)
	ChallengeTracker.stop_level()

	GameState.begin_run("floor_1")
	ChallengeTracker.start_level("floor_1", 30, 150.0)
	ChallengeTracker.elapsed_time = 60.0
	ChallengeManager.start_level("floor_1", 30)
	ChallengeManager.evaluate_at_portal()
	_check(
		float(ChallengeTracker.get_challenge_record("floor_1", "s_rank_par").get("best", -1.0)) == 60.0,
		"faster Speed Rank run improves its own best"
	)
	ChallengeTracker.stop_level()

	GameState.set_selection("floor_1", ["all_shards"])
	GameState.begin_run("floor_1")
	ChallengeTracker.start_level("floor_1", 30, 150.0)
	ChallengeManager.start_level("floor_1", 30)
	for shard_index in range(29):
		ChallengeManager.report_shard_collected()
	var missed_shard_run := ChallengeManager.evaluate_at_portal()
	_check(missed_shard_run.get("failed", []) == ["all_shards"], "missing a shard fails the active challenge")
	_check(ChallengeManager.get_failed_id() == "all_shards", "missing shard reports its failure id")
	_check(not ChallengeTracker.is_challenge_completed("floor_1", "all_shards"), "failed Rainbow Shards is not saved")
	ChallengeTracker.stop_level()

	ChallengeManager.stop_level()
	PlayerData.challenges = original_challenges
	PlayerData.wallet = original_wallet
	PlayerData.challenge_bonus_claimed = original_claimed
	PlayerData.save()
	GameState.begin_run("training")
	if _failures.is_empty():
		print("CHALLENGE LOGIC PROBE: PASS")
	else:
		for failure in _failures:
			push_error("CHALLENGE LOGIC PROBE: " + failure)
	get_tree().quit(0 if _failures.is_empty() else 1)

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
