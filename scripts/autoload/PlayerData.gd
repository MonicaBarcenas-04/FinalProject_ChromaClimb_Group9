extends Node

signal colorblind_symbols_changed(enabled: bool)
signal wallet_changed(wallet_amount: int)
signal cosmetics_changed(category_id: String, item_id: String)
signal floor_unlocked(floor_index: int)
signal floor_unlock_state_changed(floor_index: int)

const SAVE_PATH := "user://save.json"
const SAVE_TEMP_PATH := "user://save.json.tmp"
const SAVE_BACKUP_PATH := "user://save.bak"
const SAVE_VERSION := 1
const CHALLENGE_DATA_VERSION := 2
@export var completion_fallback := true
const FLOOR_UNLOCK_RULES: Array[Dictionary] = [
	{"floor_id": "training", "display_name": "Winding Stairs", "requires_floor": "", "requires_type": "completion", "requires_count": 0},
	{"floor_id": "floor_1", "display_name": "Gearworks Base", "requires_floor": "training", "requires_type": "completion", "requires_count": 1},
	{"floor_id": "floor_2", "display_name": "Pendulum Hall", "requires_floor": "floor_1", "requires_type": "challenge", "requires_count": 1},
	{"floor_id": "floor_3", "display_name": "Gallery of Glass", "requires_floor": "floor_2", "requires_type": "challenge", "requires_count": 1},
	{"floor_id": "floor_4", "display_name": "Chime Chamber", "requires_floor": "floor_3", "requires_type": "challenge", "requires_count": 1},
	{"floor_id": "floor_5", "display_name": "The Apex Dial", "requires_floor": "floor_4", "requires_type": "challenge", "requires_count": 1},
]
const CHALLENGE_FLOORS: Array[String] = ["floor_1", "floor_2", "floor_3", "floor_4", "floor_5"]
const CHALLENGE_IDS: Array[String] = [
	"all_shards",
	"s_rank_par",
	"flawless",
	"no_dash",
	"hazard_free",
]
const DEFAULT_BLEND_BINDINGS := {
	"attune_orange": {"key": KEY_U, "button": JOY_BUTTON_LEFT_SHOULDER},
	"attune_green": {"key": KEY_I, "button": JOY_BUTTON_RIGHT_SHOULDER},
	"attune_purple": {"key": KEY_O, "button": JOY_BUTTON_RIGHT_STICK},
}

var wallet: int = 0
var best_times: Dictionary = {}
var completed_floors: Array[String] = []
var challenges_completed: Dictionary = {}
var unlock_animations_seen: Array[String] = []
var debug_unlock_all_session := false
var owned_items: Array = []
var equipped_items: Dictionary = {}
var challenges: Dictionary = {}
var challenge_bonus_claimed: Dictionary = {}
var owned_cosmetics: Array[String] = ["default_trail"]
var equipped: Dictionary = {"dash_trail": "default_trail"}
var colorblind_symbols := false
var music_volume := 1.0
var sfx_volume := 1.0
var audio_muted := false
var blend_bindings: Dictionary = DEFAULT_BLEND_BINDINGS.duplicate(true)
var _cosmetic_transaction_active := false
var _preserve_backup_on_next_save := false
var _was_tree_paused := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_data()
	_apply_blend_bindings()

func _process(_delta: float) -> void:
	var tree_is_paused := get_tree().paused
	if tree_is_paused and not _was_tree_paused:
		save()
	_was_tree_paused = tree_is_paused

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT \
			or what == NOTIFICATION_APPLICATION_PAUSED:
		save()

func _input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if key_event.pressed and not key_event.echo and key_event.keycode == KEY_F9:
		add_shards(100)
		get_viewport().set_input_as_handled()
	elif key_event.pressed and not key_event.echo and key_event.keycode == KEY_F10:
		reset_save()
		get_viewport().set_input_as_handled()

func load_data() -> void:
	_reset_save_values()
	var main_exists := FileAccess.file_exists(SAVE_PATH)
	var backup_exists := FileAccess.file_exists(SAVE_BACKUP_PATH)
	var parsed: Variant = _read_save_dictionary(SAVE_PATH)
	var loaded_from_backup := false
	if parsed == null and backup_exists:
		parsed = _read_save_dictionary(SAVE_BACKUP_PATH)
		loaded_from_backup = parsed != null
	if parsed == null:
		_reset_save_values()
		_normalize_cosmetics()
		if main_exists or backup_exists:
			push_warning("Save and backup are missing or invalid; starting a new save.")
		save()
		return
	if loaded_from_backup:
		push_warning("Main save is missing or invalid; loaded the backup save.")
		_preserve_backup_on_next_save = true

	var saved_wallet: Variant = parsed.get("wallet", 0)
	if saved_wallet is int or saved_wallet is float:
		wallet = maxi(0, int(saved_wallet))
	if parsed.get("best_times", {}) is Dictionary:
		best_times = parsed["best_times"]
	var saved_completed_floors: Variant = parsed.get("completed_floors", [])
	if saved_completed_floors is Array:
		for floor_id_value in saved_completed_floors:
			var floor_id := String(floor_id_value)
			if _get_floor_rule_by_id(floor_id).is_empty() or completed_floors.has(floor_id):
				continue
			completed_floors.append(floor_id)
	var saved_challenges_completed: Variant = parsed.get("challenges_completed", {})
	if saved_challenges_completed is Dictionary:
		for floor_id_value in saved_challenges_completed:
			var floor_id := String(floor_id_value)
			var saved_ids: Variant = saved_challenges_completed[floor_id_value]
			if not GameState.CHALLENGE_FLOORS.has(floor_id) or not saved_ids is Array:
				continue
			var normalized_ids: Array[String] = []
			for challenge_id_value in saved_ids:
				var challenge_id := String(challenge_id_value)
				if CHALLENGE_IDS.has(challenge_id) and not normalized_ids.has(challenge_id):
					normalized_ids.append(challenge_id)
			if not normalized_ids.is_empty():
				challenges_completed[floor_id] = normalized_ids
	var saved_unlock_animations: Variant = parsed.get("unlock_animations_seen", [])
	if saved_unlock_animations is Array:
		for floor_id_value in saved_unlock_animations:
			var floor_id := String(floor_id_value)
			if not _get_floor_rule_by_id(floor_id).is_empty() and not unlock_animations_seen.has(floor_id):
				unlock_animations_seen.append(floor_id)
	if parsed.get("owned_items", []) is Array:
		owned_items = parsed["owned_items"]
	if parsed.get("equipped_items", {}) is Dictionary:
		equipped_items = parsed["equipped_items"]
	if parsed.get("owned_cosmetics", null) is Array:
		owned_cosmetics.clear()
		for item_id in parsed["owned_cosmetics"]:
			if item_id is String and not owned_cosmetics.has(item_id):
				owned_cosmetics.append(item_id)
	if parsed.get("equipped", null) is Dictionary:
		equipped = parsed["equipped"].duplicate(true)
	var saved_colorblind_symbols: Variant = parsed.get("colorblind_symbols", false)
	colorblind_symbols = saved_colorblind_symbols if saved_colorblind_symbols is bool else false
	music_volume = clampf(float(parsed.get("music_volume", 1.0)), 0.0, 1.0)
	sfx_volume = clampf(float(parsed.get("sfx_volume", 1.0)), 0.0, 1.0)
	var saved_audio_muted: Variant = parsed.get("audio_muted", false)
	audio_muted = saved_audio_muted if saved_audio_muted is bool else false
	var saved_blend_bindings: Variant = parsed.get("blend_bindings", {})
	if saved_blend_bindings is Dictionary:
		for action_name in DEFAULT_BLEND_BINDINGS:
			var saved_binding: Variant = saved_blend_bindings.get(action_name, {})
			if not saved_binding is Dictionary:
				continue
			var default_binding: Dictionary = DEFAULT_BLEND_BINDINGS[action_name]
			var key_code := int(saved_binding.get("key", default_binding["key"]))
			var button_index := int(saved_binding.get("button", default_binding["button"]))
			if key_code > KEY_NONE and button_index >= 0 and button_index <= 31:
				blend_bindings[action_name] = {"key": key_code, "button": button_index}
	var saved_challenges: Variant = parsed.get("challenges", {})
	var saved_challenge_version := int(parsed.get("challenge_data_version", 0))
	if saved_challenge_version < CHALLENGE_DATA_VERSION:
		challenge_bonus_claimed = _extract_legacy_challenge_rewards(saved_challenges)
		challenges = _migrate_completed_challenges(saved_challenges)
		if saved_challenges is Dictionary and not saved_challenges.is_empty():
			UIDiagnostics.debug_log("CHALLENGE DATA MIGRATION: preserved completed records for floors 1-5")
	else:
		challenges = saved_challenges if saved_challenges is Dictionary else {}
		var saved_claims: Variant = parsed.get("challenge_bonus_claimed", {})
		challenge_bonus_claimed = _normalize_challenge_rewards(saved_claims)
	_migrate_save_progress(parsed)
	_normalize_cosmetics()
	save()

func _read_save_dictionary(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
		return null
	return parser.data

func _reset_save_values() -> void:
	wallet = 0
	best_times.clear()
	completed_floors.clear()
	challenges_completed.clear()
	unlock_animations_seen.clear()
	debug_unlock_all_session = false
	owned_items.clear()
	equipped_items.clear()
	challenges.clear()
	challenge_bonus_claimed.clear()
	owned_cosmetics = ["default_trail"]
	equipped = {"dash_trail": "default_trail"}
	colorblind_symbols = false
	music_volume = 1.0
	sfx_volume = 1.0
	audio_muted = false
	blend_bindings = DEFAULT_BLEND_BINDINGS.duplicate(true)

func save() -> bool:
	var data := {
		"save_version": SAVE_VERSION,
		"wallet": wallet,
		"best_times": best_times,
		"completed_floors": completed_floors,
		"challenges_completed": challenges_completed,
		"unlock_animations_seen": unlock_animations_seen,
		"owned_items": owned_items,
		"equipped_items": equipped_items,
		"owned_cosmetics": owned_cosmetics,
		"equipped": equipped,
		"challenges": challenges,
		"challenge_data_version": CHALLENGE_DATA_VERSION,
		"challenge_bonus_claimed": challenge_bonus_claimed,
		"colorblind_symbols": colorblind_symbols,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"audio_muted": audio_muted,
		"blend_bindings": blend_bindings,
	}
	var file := FileAccess.open(SAVE_TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Could not open temporary save file for writing: %s" % FileAccess.get_open_error())
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		push_error("Could not write temporary save file: %s" % write_error)
		return false
	var main_absolute := ProjectSettings.globalize_path(SAVE_PATH)
	var temp_absolute := ProjectSettings.globalize_path(SAVE_TEMP_PATH)
	var backup_absolute := ProjectSettings.globalize_path(SAVE_BACKUP_PATH)
	var main_moved_to_backup := false
	if _preserve_backup_on_next_save:
		if FileAccess.file_exists(SAVE_PATH):
			var remove_main_error := DirAccess.remove_absolute(main_absolute)
			if remove_main_error != OK:
				push_error("Could not replace invalid main save: %s" % remove_main_error)
				return false
	else:
		if FileAccess.file_exists(SAVE_BACKUP_PATH):
			var remove_backup_error := DirAccess.remove_absolute(backup_absolute)
			if remove_backup_error != OK:
				push_error("Could not rotate save backup: %s" % remove_backup_error)
				return false
		if FileAccess.file_exists(SAVE_PATH):
			var backup_error := DirAccess.rename_absolute(main_absolute, backup_absolute)
			if backup_error != OK:
				push_error("Could not back up current save: %s" % backup_error)
				return false
			main_moved_to_backup = true
	var replace_error := DirAccess.rename_absolute(temp_absolute, main_absolute)
	if replace_error != OK:
		if main_moved_to_backup and not FileAccess.file_exists(SAVE_PATH):
			DirAccess.rename_absolute(backup_absolute, main_absolute)
		push_error("Could not replace main save with temporary save: %s" % replace_error)
		return false
	_preserve_backup_on_next_save = false
	wallet_changed.emit(wallet)
	return true

func is_floor_unlocked(floor_index: int) -> bool:
	return bool(_get_floor_unlock_decision(floor_index).get("unlocked", false))

func get_floor_unlock_diagnostic(floor_index: int) -> Dictionary:
	var decision := _get_floor_unlock_decision(floor_index)
	var floor_id := String(decision.get("floor_id", ""))
	return {
		"floor_id": floor_id,
		"rule": decision.get("rule", {}),
		"completed_floors": completed_floors.duplicate(),
		"challenges_completed": challenges_completed.duplicate(true),
		"completion_fallback_applies": bool(decision.get("fallback_applies", false)),
		"debug_unlock_all": debug_unlock_all_session,
		"state": "unlocked" if bool(decision.get("unlocked", false)) else "locked",
		"reason": String(decision.get("reason", "")),
	}

func _get_floor_unlock_decision(floor_index: int) -> Dictionary:
	if floor_index < 0 or floor_index >= FLOOR_UNLOCK_RULES.size():
		return {"floor_id": "", "rule": {}, "unlocked": false, "reason": "unknown floor id"}
	var floor_id := String(FLOOR_UNLOCK_RULES[floor_index].get("floor_id", ""))
	var base_rule: Dictionary = FLOOR_UNLOCK_RULES[floor_index].duplicate(true)
	var effective_rule := _get_effective_unlock_rule(floor_index)
	var fallback_applies := String(base_rule.get("requires_type", "completion")) == "challenge" \
		and String(effective_rule.get("requires_type", "completion")) == "completion"
	var result := {
		"floor_id": floor_id,
		"rule": base_rule,
		"effective_rule": effective_rule,
		"fallback_applies": fallback_applies,
		"unlocked": false,
		"reason": "",
	}
	if floor_index == 0:
		result["unlocked"] = true
		result["reason"] = "training is always open"
		return result
	if debug_unlock_all_session:
		result["unlocked"] = true
		result["reason"] = "debug unlock-all is active for this session"
		return result
	if is_floor_completed(floor_id):
		result["unlocked"] = true
		result["reason"] = "completed_floors contains %s" % floor_id
		return result
	var required_floor := String(effective_rule.get("requires_floor", ""))
	var requirement_met := false
	match String(effective_rule.get("requires_type", "completion")):
		"completion":
			requirement_met = is_floor_completed(required_floor)
		"challenge":
			var ids: Variant = challenges_completed.get(required_floor, [])
			requirement_met = ids is Array and ids.size() >= int(effective_rule.get("requires_count", 1))
	if requirement_met:
		result["unlocked"] = true
		result["reason"] = "%s requirement met on %s" % [String(effective_rule.get("requires_type", "completion")), required_floor]
		return result
	if _has_contiguous_completed_chain_after(floor_index):
		result["unlocked"] = true
		result["reason"] = "all intervening floors in the completed chain are recorded"
		return result
	result["reason"] = "%s requirement on %s is not met" % [String(effective_rule.get("requires_type", "completion")), required_floor]
	return result

func _has_contiguous_completed_chain_after(floor_index: int) -> bool:
	if floor_index < 0 or floor_index >= FLOOR_UNLOCK_RULES.size() - 1:
		return false
	for later_index in range(floor_index + 1, FLOOR_UNLOCK_RULES.size()):
		var later_floor_id := String(FLOOR_UNLOCK_RULES[later_index].get("floor_id", ""))
		if is_floor_completed(later_floor_id) and _is_completed_in_order_through(later_index):
			return true
	return false

func _is_completed_in_order_through(last_index: int) -> bool:
	var previous_position := -1
	for index in range(last_index + 1):
		var floor_id := String(FLOOR_UNLOCK_RULES[index].get("floor_id", ""))
		var completed_position := completed_floors.find(floor_id)
		if completed_position <= previous_position:
			return false
		previous_position = completed_position
	return true

func was_unlock_animation_seen(floor_id: String) -> bool:
	return unlock_animations_seen.has(floor_id)

func mark_unlock_animation_seen(floor_id: String) -> void:
	if _get_floor_rule_by_id(floor_id).is_empty() or unlock_animations_seen.has(floor_id):
		return
	unlock_animations_seen.append(floor_id)
	save()

func get_unlock_requirement_text(floor_index: int) -> String:
	if floor_index <= 0 or floor_index >= FLOOR_UNLOCK_RULES.size():
		return ""
	var rule := _get_effective_unlock_rule(floor_index)
	var required_name := String(_get_floor_rule_by_id(String(rule.get("requires_floor", ""))).get("display_name", "" )).to_upper()
	if String(rule.get("requires_type", "completion")) == "challenge":
		var count := int(rule.get("requires_count", 1))
		return "COMPLETE %d CHALLENGE%s ON %s TO UNLOCK" % [count, "" if count == 1 else "S", required_name]
	return "COMPLETE %s TO UNLOCK" % required_name

func get_fallback_floors() -> Array[String]:
	var result: Array[String] = []
	for index in range(1, FLOOR_UNLOCK_RULES.size()):
		var rule := _get_effective_unlock_rule(index)
		if String(rule.get("requires_type", "completion")) == "completion" \
				and String(FLOOR_UNLOCK_RULES[index].get("requires_type", "completion")) == "challenge":
			result.append(String(rule.get("floor_id", "")))
	return result

func get_floor_index(floor_id: String) -> int:
	for index in range(FLOOR_UNLOCK_RULES.size()):
		if String(FLOOR_UNLOCK_RULES[index]["floor_id"]) == floor_id:
			return index
	return -1

func is_floor_completed(floor_id: String) -> bool:
	return completed_floors.has(floor_id)

func is_challenge_completed(floor_id: String, challenge_id: String) -> bool:
	var ids: Variant = challenges_completed.get(floor_id, [])
	return ids is Array and ids.has(challenge_id)

func _get_floor_rule_by_id(floor_id: String) -> Dictionary:
	for rule in FLOOR_UNLOCK_RULES:
		if String(rule.get("floor_id", "")) == floor_id:
			return rule
	return {}

func _get_effective_unlock_rule(floor_index: int) -> Dictionary:
	var rule := FLOOR_UNLOCK_RULES[floor_index].duplicate()
	var required_floor := String(rule.get("requires_floor", ""))
	if completion_fallback and String(rule.get("requires_type", "completion")) == "challenge" \
			and not GameState.CHALLENGE_ENABLED_FLOORS.has(required_floor):
		rule["requires_type"] = "completion"
	return rule

func _unlock_snapshot() -> Array[bool]:
	var states: Array[bool] = []
	for index in range(FLOOR_UNLOCK_RULES.size()):
		states.append(is_floor_unlocked(index))
	return states

func _emit_unlock_changes(before: Array[bool]) -> void:
	for index in range(1, FLOOR_UNLOCK_RULES.size()):
		var was_unlocked := index < before.size() and before[index]
		var is_unlocked := is_floor_unlocked(index)
		if was_unlocked != is_unlocked:
			floor_unlock_state_changed.emit(index)
			if is_unlocked:
				floor_unlocked.emit(index)

func mark_floor_completed(floor_id: String) -> bool:
	if _get_floor_rule_by_id(floor_id).is_empty() or completed_floors.has(floor_id):
		return false
	var before := _unlock_snapshot()
	completed_floors.append(floor_id)
	_save_floor_progress(before)
	return true

func mark_training_completed() -> bool:
	return mark_floor_completed("training")

func mark_challenge_completed(floor_id: String, challenge_id: String) -> bool:
	if not GameState.CHALLENGE_ENABLED_FLOORS.has(floor_id) or not CHALLENGE_IDS.has(challenge_id) \
			or is_challenge_completed(floor_id, challenge_id):
		return false
	var before := _unlock_snapshot()
	var ids: Array = challenges_completed.get(floor_id, [])
	ids.append(challenge_id)
	challenges_completed[floor_id] = ids
	_save_floor_progress(before)
	return true

func _save_floor_progress(before: Array[bool]) -> void:
	save()
	_emit_unlock_changes(before)

func set_debug_unlock_all_for_session(enabled: bool) -> void:
	if debug_unlock_all_session == enabled:
		return
	var before := _unlock_snapshot()
	debug_unlock_all_session = enabled
	_emit_unlock_changes(before)

func reset_floor_progress() -> void:
	var before := _unlock_snapshot()
	completed_floors.clear()
	challenges_completed.clear()
	unlock_animations_seen.clear()
	debug_unlock_all_session = false
	save()
	_emit_unlock_changes(before)

func _migrate_save_progress(parsed: Dictionary) -> void:
	var has_completed_floors := parsed.has("completed_floors")
	var has_challenges_completed := parsed.has("challenges_completed")
	if not has_completed_floors and bool(parsed.get("training_completed", false)) and not completed_floors.has("training"):
		completed_floors.append("training")
	if not has_completed_floors:
		for floor_id in CHALLENGE_FLOORS:
			if best_times.has(floor_id) and not completed_floors.has(floor_id):
				completed_floors.append(floor_id)
		for results_key in ["floor_results", "results"]:
			var results: Variant = parsed.get(results_key, {})
			if results is Dictionary:
				for floor_key in results:
					var floor_id := String(floor_key)
					if not _get_floor_rule_by_id(floor_id).is_empty() and not completed_floors.has(floor_id):
						completed_floors.append(floor_id)
			elif results is Array:
				for result in results:
					if result is Dictionary:
						var floor_id := String(result.get("floor_id", result.get("level_id", "")))
						if not _get_floor_rule_by_id(floor_id).is_empty() and not completed_floors.has(floor_id):
							completed_floors.append(floor_id)
	if not has_challenges_completed:
		for floor_id in CHALLENGE_FLOORS:
			var records: Variant = challenges.get(floor_id, {})
			if not records is Dictionary:
				continue
			var ids: Array = challenges_completed.get(floor_id, [])
			for challenge_id in CHALLENGE_IDS:
				var record: Variant = records.get(challenge_id, {})
				if record is Dictionary and bool(record.get("completed", false)) and not ids.has(challenge_id):
					ids.append(challenge_id)
			if not ids.is_empty():
				challenges_completed[floor_id] = ids
				if not has_completed_floors and not completed_floors.has(floor_id):
					completed_floors.append(floor_id)
	# Legacy wallets were awarded only after finishing the Training Level.
	var has_new_progress_fields := has_completed_floors or has_challenges_completed
	if not has_new_progress_fields and completed_floors.is_empty() \
			and (wallet > 0 or int(parsed.get("shards_earned", 0)) > 0):
		completed_floors.append("training")

func _has_legacy_progress(parsed: Dictionary) -> bool:
	var saved_best_times: Variant = parsed.get("best_times", {})
	if saved_best_times is Dictionary and not saved_best_times.is_empty():
		return true
	if _has_completed_challenge_record(parsed.get("challenges", {})):
		return true
	for results_key in ["floor_results", "results"]:
		var saved_results: Variant = parsed.get(results_key, {})
		if saved_results is Dictionary and not saved_results.is_empty() \
				or saved_results is Array and not saved_results.is_empty():
			return true
	if int(parsed.get("wallet", 0)) > 0 or int(parsed.get("shards_earned", 0)) > 0:
		return true
	return false

func _has_completed_challenge_record(saved_challenges: Variant) -> bool:
	if not saved_challenges is Dictionary:
		return false
	for floor_id in CHALLENGE_FLOORS:
		var floor_record: Variant = saved_challenges.get(floor_id, {})
		if not floor_record is Dictionary:
			continue
		for challenge_id in CHALLENGE_IDS:
			var record: Variant = floor_record.get(challenge_id, {})
			if record is bool and record:
				return true
			if record is Dictionary and bool(record.get("completed", false)):
				return true
	return false

func _migrate_completed_challenges(saved_challenges: Variant) -> Dictionary:
	var migrated: Dictionary = {}
	if not saved_challenges is Dictionary:
		return migrated
	for floor_id in CHALLENGE_FLOORS:
		var floor_record: Variant = saved_challenges.get(floor_id, {})
		if not floor_record is Dictionary:
			continue
		var migrated_floor: Dictionary = floor_record.duplicate(true)
		for challenge_id in CHALLENGE_IDS:
			var source: Variant = floor_record.get(challenge_id, {})
			if source is bool:
				migrated_floor[challenge_id] = {"completed": source}
		if not migrated_floor.is_empty():
			migrated[floor_id] = migrated_floor
	return migrated

func reset_save() -> void:
	_reset_save_values()
	_normalize_cosmetics()
	if save():
		var backup_absolute := ProjectSettings.globalize_path(SAVE_BACKUP_PATH)
		if FileAccess.file_exists(SAVE_BACKUP_PATH):
			DirAccess.remove_absolute(backup_absolute)
	for category in CosmeticCatalog.get_categories():
		var category_id := String(category.get("id", ""))
		for item_category in category.get("item_categories", []):
			var default_item := CosmeticCatalog.get_default_item(String(item_category))
			cosmetics_changed.emit(String(item_category), String(default_item.get("id", "")))

func set_audio_settings(music: float, sfx: float, muted: bool) -> void:
	music_volume = clampf(music, 0.0, 1.0)
	sfx_volume = clampf(sfx, 0.0, 1.0)
	audio_muted = muted
	save()

func _normalize_cosmetics() -> void:
	var normalized_owned: Array[String] = []
	for item_id in owned_cosmetics:
		var item := CosmeticCatalog.get_item(String(item_id))
		if not item.is_empty() and not normalized_owned.has(String(item_id)):
			normalized_owned.append(String(item_id))
	var normalized_equipped: Dictionary = {}
	for category in CosmeticCatalog.get_categories():
		var category_id := String(category.get("id", ""))
		for default_item in CosmeticCatalog.get_default_items(category_id):
			var default_id := String(default_item.get("id", ""))
			if not default_id.is_empty() and not normalized_owned.has(default_id):
				normalized_owned.append(default_id)
			var slot_key := CosmeticCatalog.get_slot_key(default_item)
			var equipped_id := String(equipped.get(slot_key, ""))
			# Migrate the former single-accessory save key into the new slot key.
			if equipped_id.is_empty() and category_id == "accessories":
				var legacy_accessory_id := String(equipped.get("accessories", ""))
				var legacy_accessory := CosmeticCatalog.get_item(legacy_accessory_id)
				if not legacy_accessory.is_empty() and CosmeticCatalog.get_slot_key(legacy_accessory) == slot_key:
					equipped_id = legacy_accessory_id
			var equipped_item := CosmeticCatalog.get_item(equipped_id)
			if equipped_item.is_empty() \
					or String(equipped_item.get("category", "")) != category_id \
					or CosmeticCatalog.get_slot_key(equipped_item) != slot_key \
					or not normalized_owned.has(equipped_id):
				equipped_id = default_id
			normalized_equipped[slot_key] = equipped_id
	owned_cosmetics = normalized_owned
	equipped = normalized_equipped

func get_equipped_cosmetic(category_id: String, slot: String = "") -> Dictionary:
	var lookup_item := {"category": category_id, "slot": slot}
	var slot_key := CosmeticCatalog.get_slot_key(lookup_item)
	if category_id == "accessories" and slot.is_empty():
		var default_accessory := CosmeticCatalog.get_default_item(category_id)
		if default_accessory.is_empty():
			return {}
		slot_key = CosmeticCatalog.get_slot_key(default_accessory)
	var item_id := String(equipped.get(slot_key, ""))
	var item := CosmeticCatalog.get_item(item_id)
	if not item.is_empty() and String(item.get("category", "")) == category_id \
			and CosmeticCatalog.get_slot_key(item) == slot_key and owned_cosmetics.has(item_id):
		return item
	return CosmeticCatalog.get_default_item(category_id, slot)

func get_equipped_cosmetics(category_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if category_id == "accessories":
		for slot in CosmeticCatalog.get_accessory_slots():
			result.append(get_equipped_cosmetic(category_id, slot))
	else:
		var item := get_equipped_cosmetic(category_id)
		if not item.is_empty():
			result.append(item)
	return result

func equip_cosmetic(item_id: String) -> bool:
	if _cosmetic_transaction_active or not owned_cosmetics.has(item_id):
		return false
	var item := CosmeticCatalog.get_item(item_id)
	if item.is_empty():
		return false
	var category_id := String(item.get("category", ""))
	var old_equipped := equipped.duplicate(true)
	equipped[CosmeticCatalog.get_slot_key(item)] = item_id
	if not save():
		equipped = old_equipped
		return false
	cosmetics_changed.emit(category_id, item_id)
	return true

func purchase_cosmetic(item_id: String) -> bool:
	if _cosmetic_transaction_active or owned_cosmetics.has(item_id):
		return false
	var item := CosmeticCatalog.get_item(item_id)
	if item.is_empty() or bool(item.get("default", false)):
		return false
	var price := maxi(0, int(item.get("price", 0)))
	if wallet < price:
		return false
	_cosmetic_transaction_active = true
	var previous_wallet := wallet
	var previous_owned := owned_cosmetics.duplicate()
	var previous_equipped := equipped.duplicate(true)
	wallet -= price
	owned_cosmetics.append(item_id)
	var category_id := String(item.get("category", ""))
	equipped[CosmeticCatalog.get_slot_key(item)] = item_id
	if not save():
		wallet = previous_wallet
		owned_cosmetics = previous_owned
		equipped = previous_equipped
		_cosmetic_transaction_active = false
		return false
	_cosmetic_transaction_active = false
	cosmetics_changed.emit(category_id, item_id)
	return true

func set_colorblind_symbols(enabled: bool) -> void:
	if colorblind_symbols == enabled:
		return
	colorblind_symbols = enabled
	save()
	colorblind_symbols_changed.emit(enabled)

func set_blend_binding(action_name: String, device_type: String, input_code: int) -> void:
	if not DEFAULT_BLEND_BINDINGS.has(action_name):
		return
	var binding: Dictionary = blend_bindings[action_name].duplicate()
	if device_type == "keyboard":
		if input_code <= KEY_NONE:
			return
		binding["key"] = input_code
	elif device_type == "gamepad":
		if input_code < 0 or input_code > 31:
			return
		binding["button"] = input_code
	else:
		return
	blend_bindings[action_name] = binding
	_apply_blend_bindings()
	save()

func get_blend_keyboard_label(action_name: String) -> String:
	if not blend_bindings.has(action_name):
		return "?"
	return OS.get_keycode_string(int(blend_bindings[action_name]["key"]))

func get_blend_gamepad_label(action_name: String) -> String:
	if not blend_bindings.has(action_name):
		return "?"
	var button_index := int(blend_bindings[action_name]["button"])
	match button_index:
		JOY_BUTTON_LEFT_SHOULDER: return "LB"
		JOY_BUTTON_RIGHT_SHOULDER: return "RB"
		JOY_BUTTON_LEFT_STICK: return "L3"
		JOY_BUTTON_RIGHT_STICK: return "R3"
		JOY_BUTTON_A: return "A"
		JOY_BUTTON_B: return "B"
		JOY_BUTTON_X: return "X"
		JOY_BUTTON_Y: return "Y"
		_: return "Button %d" % button_index

func get_blend_binding_label(action_name: String) -> String:
	return "%s / %s" % [
		get_blend_keyboard_label(action_name),
		get_blend_gamepad_label(action_name)
	]

func _apply_blend_bindings() -> void:
	for action_name in DEFAULT_BLEND_BINDINGS:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		InputMap.action_erase_events(action_name)
		var key_event := InputEventKey.new()
		key_event.physical_keycode = int(blend_bindings[action_name]["key"])
		InputMap.action_add_event(action_name, key_event)
		var pad_event := InputEventJoypadButton.new()
		pad_event.device = -1
		pad_event.button_index = int(blend_bindings[action_name]["button"])
		InputMap.action_add_event(action_name, pad_event)

func _extract_legacy_challenge_rewards(legacy_challenges: Variant) -> Dictionary:
	var claimed: Dictionary = {}
	if not legacy_challenges is Dictionary:
		return claimed
	for floor_id in CHALLENGE_FLOORS:
		var floor_value: Variant = legacy_challenges.get(floor_id, {})
		if not floor_value is Dictionary:
			continue
		var claimed_ids: Array[String] = []
		for challenge_id in CHALLENGE_IDS:
			var value: Variant = floor_value.get(challenge_id, false)
			var was_completed := bool(value) if value is bool else (
				value is Dictionary and bool(value.get("completed", false))
			)
			if was_completed:
				claimed_ids.append(challenge_id)
		if not claimed_ids.is_empty():
			claimed[floor_id] = claimed_ids
	return claimed

func _normalize_challenge_rewards(saved_claims: Variant) -> Dictionary:
	var normalized: Dictionary = {}
	if not saved_claims is Dictionary:
		return normalized
	for floor_id in CHALLENGE_FLOORS:
		var value: Variant = saved_claims.get(floor_id, [])
		if not value is Array:
			continue
		var claimed_ids: Array[String] = []
		for item in value:
			var challenge_id := String(item)
			if CHALLENGE_IDS.has(challenge_id) and not claimed_ids.has(challenge_id):
				claimed_ids.append(challenge_id)
		if not claimed_ids.is_empty():
			normalized[floor_id] = claimed_ids
	return normalized

func add_shards(amount: int) -> void:
	if amount <= 0:
		return
	wallet = maxi(0, wallet + amount)
	save()

