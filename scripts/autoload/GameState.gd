extends Node

const CHALLENGE_ENABLED_FLOORS: Array[String] = ["floor_1"]
const CHALLENGE_FLOORS: Array[String] = CHALLENGE_ENABLED_FLOORS
const CHALLENGE_IDS: Array[String] = [
	"all_shards",
	"s_rank_par",
	"flawless",
	"no_dash",
	"hazard_free",
]

var selected_challenges: Dictionary = {}
var active_challenges: Array[String] = []
var active_floor := ""

func get_selection(floor_id: String) -> Array[String]:
	var stored: Variant = selected_challenges.get(floor_id, [])
	var result: Array[String] = []
	if stored is Array:
		for value in stored:
			var id := String(value)
			if not id.is_empty() and not result.has(id):
				result.append(id)
	return result

func set_selection(floor_id: String, ids: Array[String]) -> void:
	if floor_id == "training":
		return
	selected_challenges[floor_id] = ids.duplicate()

func clear_selection(floor_id: String) -> void:
	selected_challenges.erase(floor_id)

func begin_run(floor_id: String) -> Array[String]:
	active_floor = floor_id
	active_challenges.clear()
	if not CHALLENGE_FLOORS.has(floor_id):
		return []
	for id in get_selection(floor_id):
		if CHALLENGE_IDS.has(id):
			active_challenges.append(id)
	return active_challenges.duplicate()

func get_active_challenges(floor_id: String) -> Array[String]:
	if floor_id != active_floor:
		return []
	return active_challenges.duplicate()
