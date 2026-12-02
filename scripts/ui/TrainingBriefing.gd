extends Control
class_name TrainingBriefing

signal start_training
signal back_requested

const CARD_WIDTH_RATIO := 0.534
const CARD_TOP := 40.0
const ORIGINAL_CARD_PATH := "res://assets/ui/briefing_card.png"
const CLEAN_CARD_PATH := "res://assets/ui/briefing_card_clean.png"
const BACKGROUND_PATH := "res://assets/ui/briefing_bg.png"
const BUTTON_CREAM_RECT := Rect2(81.0 / 653.0, 62.0 / 176.0, 496.0 / 653.0, 60.0 / 176.0)
const PLATE_CREAM_RECT := Rect2(61.0 / 394.0, 38.0 / 146.0, 271.0 / 394.0, 64.0 / 146.0)
const BUTTON_WIDTH := 340.0
const BUTTON_HEIGHT := 100.0
const BUTTON_GAP := 36.0
const BUTTON_LABEL_Y_OFFSET := 0.07
const BACK_WIDTH := 280.0
const BACK_HEIGHT := 84.0
const CARD_BUTTON_GAP := 20.0
const BUTTON_BACK_GAP := 12.0
const HOW_TITLE_RECT := Rect2(0.10, 0.18, 0.80, 0.10)
const FLOOR3_HOW_CONTENT_RECT := Rect2(0.07, 0.29, 0.86, 0.56)
const HOW_INNER_RECT := Rect2(0.07, 0.17, 0.85, 0.69)
const HOW_TO_ROWS: Array[Dictionary] = [
	{"keys": ["A", "D"], "description": "Move left and right"},
	{"keys": ["SPACE"], "description": "Jump"},
	{"keys": ["SHIFT"], "description": "Quick upward burst; steer in air"},
	{"keys": ["J", "K", "L"], "description": "J, K and L attune Lumi to Red, Yellow and Blue."}
]
const FLOOR3_HOW_TO_ROWS: Array[Dictionary] = [
	{"actions": ["move_left", "move_right"], "fallback": ["A", "D"], "description": "Move left and right"},
	{"actions": ["jump"], "fallback": ["SPACE"], "description": "Jump"},
	{"actions": ["dash"], "fallback": ["SHIFT"], "description": "Dash (a quick upward burst)"},
	{"actions": ["attune_red", "attune_yellow", "attune_blue"], "fallback": ["J", "K", "L"], "description": "Red, Yellow, Blue. Switch your color"},
	{"actions": ["attune_orange", "attune_green", "attune_purple"], "fallback": ["U", "I", "O"], "description": "Tap to blend. Orange (U), Green (I), Purple (O).\nThe blend stays on until you pick another color."}
]
const KEYCAP_GOLD := Color("#E8B33A")
const TIP_GOLD := Color("#FFD76A")
const CARD_CONTENT := {
	"title": Rect2(0.10, 0.18, 0.80, 0.10),
	"intro": Rect2(0.12, 0.30, 0.76, 0.25)
}
const INTRO_TEXT := "Welcome to the Clock Tower! Lumi climbs the winding stairs by matching the color of each platform. Collect the Shards and reach the Checkpoint Gear at the top."
const ICON_PATHS := [
	"res://assets/images/world/CheckpointGear.png",
	"res://assets/images/ui/GoldenCrystalEmblem.png",
	"res://assets/images/ui/SpeedArrow.png"
]
const TRAINING_GOALS := [
	{"id": "reach_gear", "label": "Reach the Gear", "icon_path": "res://assets/images/world/CheckpointGear.png"},
	{"id": "collect_shards", "label": "Collect 16 Shards", "icon_path": "res://assets/images/ui/GoldenCrystalEmblem.png"},
	{"id": "learn_dash", "label": "Learn to Dash", "icon_path": "res://assets/images/ui/SpeedArrow.png"}
]
const GOAL_ICON_PATHS_BY_ID := {
	"all_shards": "res://assets/images/ui/GoldenCrystalEmblem.png",
	"s_rank_par": "res://assets/images/ui/SpeedArrow.png",
	"flawless": "res://assets/images/world/CheckpointGear.png"
}
const GOALS_RECT := Rect2(0.10, 0.56, 0.80, 0.30)
const PLATE_PATH := "res://assets/ui/briefing_plate.png"
const BUTTON_PATH := "res://assets/ui/briefing_button.png"
const TRAINING_PATH := "res://scenes/levels/TrainingLevel.tscn"
const DARK_BROWN := Color("#3A1D08")
const CREAM_WHITE := Color("#FFF4D6")
const PANEL_PURPLE := Color("#241230")

var previous_scene_path := "res://scenes/ui/TowerMap.tscn"
var how_open := false
var _overlay_closing := false
var debug_rects := false
var _layout_scale := 1.0
var _layout_revision := 0
var _layout_viewport := Vector2.ZERO
var _fallback_active := false
var _fallback_clouds: Array[TextureRect] = []
var _fallback_sparkles: Array[Label] = []
var _how_rows: Array[HBoxContainer] = []
var _how_key_columns: Array[HBoxContainer] = []
var _how_descriptions: Array[Label] = []
var _floor3_how_content: MarginContainer
var _floor3_how_scroll: ScrollContainer
var _floor3_how_box: VBoxContainer
var _floor3_how_rows: Array[HBoxContainer] = []
var _floor3_how_keys: Array[Array] = []
var _floor3_how_key_columns: Array[HBoxContainer] = []
var _floor3_how_descriptions: Array[Label] = []
var _floor3_how_explanation: Label
var _floor3_how_ready := false
var _standard_how_scroll: ScrollContainer
var _standard_how_margin: MarginContainer
var _overlay_tween: Tween
var _goal_entries: Array[Dictionary] = []
var _challenge_entrance_played := false
var ui_built := false
var _level_id := "training"
var _start_scene_path := TRAINING_PATH
var _start_scene_available := true
var challenges_button: AnimatedButton
var challenges_choice_label: Label
var challenge_overlay: ChallengeOverlay
var challenge_overlay_panel: Panel
var challenge_overlay_scroll: ScrollContainer
var challenge_overlay_cards: VBoxContainer
var challenge_overlay_clear: AnimatedButton
var challenge_overlay_confirm: AnimatedButton
var challenge_overlay_close: Button
var challenge_selection_box: VBoxContainer
var challenge_overlay_selected: Array[String] = []
var challenge_overlay_open := false
@export var max_selected := 1

var background_layer: CanvasLayer
var background: TextureRect
var vignette: ColorRect
var card: Control
var card_art: TextureRect
var safe: Control
var title_label: Label
var intro_label: Label
var goals: HBoxContainer
var buttons: Control
var how_button: TextureButton
var start_button: TextureButton
var back_button: TextureButton
var overlay: CanvasLayer
var overlay_panel: TextureRect
var overlay_safe: Control
var how_title: Label
var how_list: VBoxContainer
var how_tip: Label
var overlay_close: TextureButton

func _ready() -> void:
	UIDiagnostics.debug_log("BRIEFING ORDER _ready")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = false
	get_viewport().size_changed.connect(_on_viewport_resized)
	_build_ui()
	if not ui_built:
		return
	_apply_setup_data(_default_setup_data())
	start_button.grab_focus.call_deferred()
	call_deferred("_layout")
	call_deferred("_capture_screenshot")

func _exit_tree() -> void:
	set_process_unhandled_key_input(false)

func _build_ui() -> void:
	if ui_built:
		return
	UIDiagnostics.debug_log("BRIEFING ORDER _build_ui begin")
	background_layer = get_node_or_null("BackgroundLayer") as CanvasLayer
	background = get_node_or_null("BackgroundLayer/Background") as TextureRect
	vignette = get_node_or_null("BackgroundLayer/Vignette") as ColorRect
	card = get_node_or_null("ContentLayer/Card") as Control
	card_art = get_node_or_null("ContentLayer/Card/CardArt") as TextureRect
	safe = get_node_or_null("ContentLayer/Card/Safe") as Control
	title_label = get_node_or_null("ContentLayer/Card/Safe/Title") as Label
	intro_label = get_node_or_null("ContentLayer/Card/Safe/Intro") as Label
	buttons = get_node_or_null("ContentLayer/Buttons") as Control
	how_button = get_node_or_null("ContentLayer/Buttons/HowToPlay") as TextureButton
	start_button = get_node_or_null("ContentLayer/Buttons/StartClimbing") as TextureButton
	back_button = get_node_or_null("ContentLayer/Buttons/Back") as TextureButton
	overlay = get_node_or_null("Overlay") as CanvasLayer
	overlay_panel = get_node_or_null("Overlay/Panel") as TextureRect
	overlay_safe = get_node_or_null("Overlay/Panel/Safe") as Control
	how_title = get_node_or_null("Overlay/Panel/Safe/Title") as Label
	how_list = get_node_or_null("Overlay/Panel/Safe/ControlsList") as VBoxContainer
	how_tip = get_node_or_null("Overlay/Panel/Safe/Tip") as Label
	overlay_close = get_node_or_null("Overlay/Close") as TextureButton

	for reference_name in [
		"background_layer", "background", "vignette", "card", "card_art", "safe",
		"title_label", "intro_label", "buttons", "how_button", "start_button",
		"back_button", "overlay", "overlay_panel", "overlay_safe", "how_title",
		"how_list", "how_tip", "overlay_close"
	]:
		var reference: Node = get(reference_name)
		UIDiagnostics.debug_log("BRIEFING NODE_REF %s=%s assigned in _build_ui" % [
			reference_name,
			str(reference.get_path()) if is_instance_valid(reference) else "<null>"
		])

	if not _validate_ui_nodes():
		return
	_setup_background()
	_setup_buttons()
	_setup_overlay()
	goals = HBoxContainer.new()
	goals.name = "Goals"
	safe.add_child(goals)
	UIDiagnostics.debug_log("BRIEFING NODE_REF goals=%s assigned in _build_ui" % goals.get_path())
	UIDiagnostics.debug_log("BRIEFING NODE_REF collections _fallback_clouds/_fallback_sparkles assigned at declaration and appended in _create_fallback_background; _how_rows/_how_key_columns/_how_descriptions assigned at declaration and appended in _build_how_rows (counts=%d/%d/%d)" % [
		_how_rows.size(), _how_key_columns.size(), _how_descriptions.size()
	])
	ui_built = true
	UIDiagnostics.debug_log("BRIEFING UI BUILT")

func _validate_ui_nodes() -> bool:
	var required_nodes := {
		"BackgroundLayer": background_layer,
		"BackgroundLayer/Background": background,
		"BackgroundLayer/Vignette": vignette,
		"ContentLayer/Card": card,
		"ContentLayer/Card/CardArt": card_art,
		"ContentLayer/Card/Safe": safe,
		"ContentLayer/Card/Safe/Title": title_label,
		"ContentLayer/Card/Safe/Intro": intro_label,
		"ContentLayer/Buttons": buttons,
		"ContentLayer/Buttons/HowToPlay": how_button,
		"ContentLayer/Buttons/StartClimbing": start_button,
		"ContentLayer/Buttons/Back": back_button,
		"Overlay": overlay,
		"Overlay/Panel": overlay_panel,
		"Overlay/Panel/Safe": overlay_safe,
		"Overlay/Panel/Safe/Title": how_title,
		"Overlay/Panel/Safe/ControlsList": how_list,
		"Overlay/Panel/Safe/Tip": how_tip,
		"Overlay/Close": overlay_close
	}
	for node_path in required_nodes:
		if not is_instance_valid(required_nodes[node_path]):
			push_error("TrainingBriefing._build_ui: required scene node is missing: " + node_path)
			return false
	return true

func _default_setup_data() -> Dictionary:
	return {
		"id": "training",
		"title": "TRAINING LEVEL: WINDING STAIRS",
		"intro": INTRO_TEXT,
		"goals": TRAINING_GOALS,
		"scene_path": TRAINING_PATH,
		"scene_available": ResourceLoader.exists(TRAINING_PATH)
	}

func is_challenge_floor() -> bool:
	return GameState.CHALLENGE_FLOORS.has(_level_id)

func setup(data: Dictionary) -> void:
	if not ui_built:
		if not is_node_ready():
			await ready
		if not ui_built:
			_build_ui()
	if not ui_built:
		push_error("TrainingBriefing.setup: UI could not be built; setup data was not applied.")
		return
	_apply_setup_data(data)

func _apply_setup_data(data: Dictionary) -> void:
	_level_id = String(data.get("id", "training"))
	_start_scene_path = String(data.get("scene_path", TRAINING_PATH))
	_start_scene_available = ResourceLoader.exists(_start_scene_path)
	set_text(title_label, String(data.get("title", "TRAINING LEVEL: WINDING STAIRS")), "Title")
	set_text(intro_label, String(data.get("intro", INTRO_TEXT)), "Intro")
	var goal_data: Array = data.get("goals", TRAINING_GOALS)
	_set_briefing_goals(goal_data)
	for button in [how_button, start_button, back_button, overlay_close]:
		var label := button.get_node_or_null("Label") as Label
		var text := "HOW TO PLAY" if button == how_button \
			else "START CLIMBING" if button == start_button \
			else "BACK" if button == back_button else "CLOSE"
		if button == start_button and not _start_scene_available:
			text = "COMING SOON"
		set_text(label, text, button.name + "/Label")
	start_button.disabled = not _start_scene_available
	if not _start_scene_available:
		UIDiagnostics.debug_log("BRIEFING FLOOR DISABLED id=%s reason=missing_start_scene path=%s" % [
			_level_id, _start_scene_path
		])
	set_text(how_title, "HOW TO PLAY", "HowToPlay/Title")
	set_text(how_tip, "Stand only on platforms that match your color. Colors change with the clock!", "HowToPlay/Tip")
	_fill_how_row_text()
	if _level_id == "floor_3":
		_build_floor3_how_content()
	else:
		_build_standard_how_content()
	UIDiagnostics.debug_log("BRIEFING CHALLENGES level_id=%s enabled=%s" % [
		_level_id,
		str(is_challenge_floor())
	])
	if is_challenge_floor():
		_setup_challenge_button()
		challenge_overlay_selected = GameState.get_selection(_level_id)
		_update_challenge_choice_text()
	else:
		_remove_challenge_ui()
	for sparkle in _fallback_sparkles:
		set_text(sparkle, "✦", sparkle.name)
	var printed_goal_labels: Array[String] = []
	for entry in _goal_entries:
		printed_goal_labels.append(String(entry.get("label", "")))
	UIDiagnostics.debug_log("BRIEFING TEXTS OK %s title=%s intro=%s goals=%s" % [
		_level_id, title_label.text, intro_label.text, str(printed_goal_labels)
	])
	call_deferred("_layout")

func set_text(label: Label, value: String, expected_node_name: String = "Label") -> void:
	if not is_instance_valid(label):
		push_error("TrainingBriefing.set_text: node '%s' is null; cannot assign text." % expected_node_name)
		return
	label.text = value

func setup_training() -> void:
	await setup(_default_setup_data())
	modulate.a = 0.0
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 1.0, 0.3)
	start_button.grab_focus.call_deferred()
	UIDiagnostics.debug_log("FLOW: Tower Map -> Training Briefing")

func set_briefing_goals(goal_data: Array) -> void:
	if not ui_built:
		_build_ui()
	if ui_built:
		_set_briefing_goals(goal_data)
	_layout_revision += 1
	call_deferred("_layout")

func set_previous_scene(path: String) -> void:
	previous_scene_path = path

func _set_briefing_goals(goal_data: Array) -> void:
	var entries := goal_data
	if entries.size() != 3:
		push_warning("Briefing expected three goal entries; using the Training goals fallback.")
		entries = TRAINING_GOALS
	for entry in entries:
		if not entry is Dictionary:
			push_warning("Briefing goal data contains a non-Dictionary entry; using the Training goals fallback.")
			entries = TRAINING_GOALS
			break
	var normalized: Array[Dictionary] = []
	for index in range(entries.size()):
		var entry := entries[index] as Dictionary
		var goal_id := String(entry.get("id", ""))
		var icon_path := String(entry.get(
			"icon_path",
			GOAL_ICON_PATHS_BY_ID.get(goal_id, ICON_PATHS[index])
		))
		var goal_name := String(entry.get("label", "")).strip_edges()
		normalized.append({
			"id": goal_id,
			"label": goal_name.to_upper(),
			"icon_path": icon_path
		})
	_goal_entries = normalized
	goals.visible = true
	if goals.get_child_count() == 0:
		for entry in _goal_entries:
			var column := VBoxContainer.new()
			column.name = _goal_column_name(String(entry["id"]), goals.get_child_count())
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			column.size_flags_stretch_ratio = 1.0
			column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			column.alignment = BoxContainer.ALIGNMENT_CENTER
			column.clip_contents = false
			goals.add_child(column)

			var icon := TextureRect.new()
			icon.name = "Icon"
			icon.custom_minimum_size = Vector2(72.0, 72.0)
			icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.modulate = Color.WHITE
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			column.add_child(icon)

			var plate := TextureRect.new()
			plate.name = "Plate"
			plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
			column.add_child(plate)

			var label := Label.new()
			label.name = "Label"
			label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			label.add_theme_color_override("font_color", DARK_BROWN)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.autowrap_mode = TextServer.AUTOWRAP_OFF
			label.clip_text = true
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			plate.add_child(label)
	elif goals.get_child_count() != _goal_entries.size():
		push_warning("Briefing goal node count differs from the three-entry briefing data.")
		return

	for index in range(mini(goals.get_child_count(), _goal_entries.size())):
		var entry: Dictionary = _goal_entries[index]
		var column := goals.get_child(index) as VBoxContainer
		var icon := column.get_node_or_null("Icon") as TextureRect
		var plate := column.get_node_or_null("Plate") as TextureRect
		var label := plate.get_node_or_null("Label") as Label if is_instance_valid(plate) else null
		if not is_instance_valid(icon) or not is_instance_valid(plate) or not is_instance_valid(label):
			push_error("Briefing goal visual nodes are missing from %s." % column.get_path())
			continue
		icon.texture = _load_goal_icon(String(entry["icon_path"]))
		plate.texture = load(PLATE_PATH) as Texture2D
		set_text(label, String(entry.get("label", "")), column.name + "/Plate/Label")
		label.clip_text = _level_id != "training"
		UIDiagnostics.debug_log("BRIEFING GOAL DATA level=%s column=%s label=%s icon=%s" % [
			_level_id, column.name, label.text,
			icon.texture.resource_path if icon.texture != null else "<null>"
		])

func _load_goal_icon(path: String) -> Texture2D:
	var texture := load(path) as Texture2D if not path.is_empty() and ResourceLoader.exists(path) else null
	if texture == null:
		UIDiagnostics.debug_log("BRIEFING WARN missing goal icon '%s'; using the gear icon." % path)
		texture = load(ICON_PATHS[0]) as Texture2D
	return texture

func _goal_column_name(goal_id: String, index: int) -> String:
	match goal_id:
		"reach_gear":
			return "ReachGoal"
		"collect_shards", "all_shards":
			return "ShardGoal"
		"learn_dash", "s_rank_par":
			return "DashGoal"
		"flawless":
			return "GearGoal"
	return "Goal%d" % (index + 1)

func _fill_how_row_text() -> void:
	if _level_id == "floor_3":
		return
	for index in range(mini(_how_rows.size(), HOW_TO_ROWS.size())):
		var row_data: Dictionary = HOW_TO_ROWS[index]
		var row := _how_rows[index]
		row.visible = true
		var description := _how_descriptions[index]
		var description_text := String(row_data.get("description", ""))
		var keys: Array = row_data.get("keys", []).duplicate()
		if index == 3:
			var orange_key := PlayerData.get_blend_keyboard_label("attune_orange")
			var green_key := PlayerData.get_blend_keyboard_label("attune_green")
			var purple_key := PlayerData.get_blend_keyboard_label("attune_purple")
			if _blended_colors_available():
				description_text += "\nTap %s / %s / %s to blend (Orange / Green / Purple).\nHolding two color buttons also works." % [
					orange_key, green_key, purple_key
				]
		set_text(description, description_text, "ControlsList/Row%d/Description" % (index + 1))
		var key_column := _how_key_columns[index]
		for key_index in range(key_column.get_child_count()):
			var cap := key_column.get_child(key_index) as PanelContainer
			var key_label := cap.get_node_or_null("Label") as Label
			var key_text := String(keys[key_index]) if key_index < keys.size() else ""
			set_text(key_label, key_text, str(cap.name) + "/Label")

func _blended_colors_available() -> bool:
	return _level_id in ["floor_3", "floor_4", "floor_5"]

func _setup_background() -> void:
	background_layer.layer = -10
	background_layer.follow_viewport_enabled = false
	background.texture = load(BACKGROUND_PATH) as Texture2D
	if background.texture == null:
		push_warning("Briefing background image failed to load; using generated gradient backup.")
		_create_fallback_background()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.offset_left = -8.0
	background.offset_top = -8.0
	background.offset_right = 8.0
	background.offset_bottom = 8.0
	background.visible = true
	background.modulate = Color.WHITE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.clip_contents = false
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.z_index = 0
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.color = Color(0.0, 0.0, 0.0, 0.12)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.clip_contents = false
	vignette.z_index = 10

func _create_fallback_background() -> void:
	_fallback_active = true
	var gradient := Gradient.new()
	gradient.set_color(0, Color("#5B7FD6"))
	gradient.set_color(1, Color("#E7B4F2"))
	var gradient_texture := GradientTexture2D.new()
	gradient_texture.gradient = gradient
	gradient_texture.width = 2
	gradient_texture.height = 256
	gradient_texture.fill_from = Vector2(0.5, 0.0)
	gradient_texture.fill_to = Vector2(0.5, 1.0)
	background.texture = gradient_texture

	var cloud_texture := _make_soft_cloud_texture()
	var cloud_positions := [
		Vector2(0.10, 0.18), Vector2(0.62, 0.12), Vector2(0.34, 0.38),
		Vector2(0.78, 0.48), Vector2(0.16, 0.70), Vector2(0.58, 0.82)
	]
	for index in range(cloud_positions.size()):
		var cloud := TextureRect.new()
		cloud.name = "FallbackCloud%d" % index
		cloud.texture = cloud_texture
		cloud.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cloud.stretch_mode = TextureRect.STRETCH_SCALE
		cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cloud.modulate = Color(1.0, 1.0, 1.0, 0.48)
		cloud.z_index = 1
		background_layer.add_child(cloud)
		_fallback_clouds.append(cloud)
		cloud.set_meta("normalized_position", cloud_positions[index])
		var drift := create_tween().set_loops()
		drift.tween_property(cloud, "position:x", 42.0, 12.0).as_relative().set_trans(Tween.TRANS_SINE)
		drift.tween_property(cloud, "position:x", -42.0, 12.0).as_relative().set_trans(Tween.TRANS_SINE)

	var sparkle_positions := [
		Vector2(0.07, 0.12), Vector2(0.22, 0.23), Vector2(0.38, 0.09), Vector2(0.53, 0.21),
		Vector2(0.69, 0.16), Vector2(0.88, 0.11), Vector2(0.13, 0.43), Vector2(0.29, 0.55),
		Vector2(0.47, 0.44), Vector2(0.63, 0.58), Vector2(0.82, 0.39), Vector2(0.94, 0.56),
		Vector2(0.05, 0.77), Vector2(0.25, 0.88), Vector2(0.43, 0.73), Vector2(0.57, 0.91),
		Vector2(0.74, 0.79), Vector2(0.91, 0.86), Vector2(0.34, 0.30), Vector2(0.71, 0.30)
	]
	for index in range(sparkle_positions.size()):
		var sparkle := Label.new()
		sparkle.name = "FallbackSparkle%d" % index
		sparkle.add_theme_color_override("font_color", Color("#FFD76A"))
		sparkle.add_theme_font_size_override("font_size", 18 if index % 3 == 0 else 13)
		sparkle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sparkle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sparkle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sparkle.z_index = 2
		background_layer.add_child(sparkle)
		_fallback_sparkles.append(sparkle)
		sparkle.set_meta("normalized_position", sparkle_positions[index])
		var twinkle := create_tween().set_loops()
		twinkle.tween_property(sparkle, "modulate:a", 0.2, 0.65).set_delay(float(index % 5) * 0.12)
		twinkle.tween_property(sparkle, "modulate:a", 1.0, 0.65)

func _make_soft_cloud_texture() -> Texture2D:
	var image := Image.create(256, 96, false, Image.FORMAT_RGBA8)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var nx := (float(x) - 127.5) / 127.5
			var ny := (float(y) - 47.5) / 47.5
			var coverage := maxf(0.0, 1.0 - nx * nx - ny * ny)
			var alpha := coverage * coverage * 0.55
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return ImageTexture.create_from_image(image)

func _layout_fallback_background(viewport: Vector2) -> void:
	for cloud in _fallback_clouds:
		var normalized_position: Vector2 = cloud.get_meta("normalized_position")
		cloud.position = normalized_position * viewport
		cloud.size = Vector2(viewport.x * 0.24, viewport.y * 0.085)
	for sparkle in _fallback_sparkles:
		var normalized_position: Vector2 = sparkle.get_meta("normalized_position")
		sparkle.position = normalized_position * viewport
		sparkle.size = Vector2(24.0, 24.0)

func _setup_buttons() -> void:
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_setup_texture_button(how_button)
	_setup_texture_button(start_button)
	_setup_texture_button(back_button)
	how_button.pressed.connect(open_how)
	start_button.pressed.connect(_start_training)
	back_button.pressed.connect(_back)
	how_button.focus_neighbor_right = NodePath("../StartClimbing")
	how_button.focus_neighbor_bottom = NodePath("../Back")
	start_button.focus_neighbor_left = NodePath("../HowToPlay")
	start_button.focus_neighbor_bottom = NodePath("../Back")
	back_button.focus_neighbor_top = NodePath("../StartClimbing")
	for button in [how_button, start_button, back_button]:
		_connect_button_feedback(button)

func _connect_button_feedback(button: TextureButton) -> void:
	button.mouse_entered.connect(_on_button_mouse_entered.bind(button))
	button.mouse_exited.connect(_on_button_mouse_exited.bind(button))
	button.focus_entered.connect(_on_button_focus_entered.bind(button))
	button.focus_exited.connect(_on_button_focus_exited.bind(button))
	button.button_down.connect(_on_button_down.bind(button))
	button.button_up.connect(_on_button_up.bind(button))

func _setup_texture_button(button: TextureButton) -> void:
	button.texture_normal = load(BUTTON_PATH) as Texture2D
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var label := button.get_node_or_null("Label") as Label
	if label == null:
		label = Label.new()
		label.name = "Label"
		button.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 1
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = false
	label.add_theme_color_override("font_color", DARK_BROWN)
	label.add_theme_constant_override("outline_size", 0)

func _setup_challenge_button() -> void:
	if is_instance_valid(challenges_button) and is_instance_valid(challenge_selection_box):
		return
	if is_instance_valid(challenge_selection_box):
		challenge_selection_box.queue_free()
	if is_instance_valid(challenges_button):
		challenges_button.queue_free()
	if is_instance_valid(challenges_choice_label):
		challenges_choice_label.queue_free()
	challenge_selection_box = VBoxContainer.new()
	challenge_selection_box.name = "ChallengeSelection"
	challenge_selection_box.alignment = BoxContainer.ALIGNMENT_CENTER
	challenge_selection_box.add_theme_constant_override("separation", 8)
	challenge_selection_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.add_child(challenge_selection_box)
	challenges_button = AnimatedButton.new()
	challenges_button.name = "Challenges"
	challenges_button.text_only = false
	challenges_button.enable_idle_pulse = false
	challenges_button.hover_scale = 1.03
	challenges_button.press_scale = 0.97
	challenges_button.anim_time = 0.1
	challenges_button.focus_on_entrance = false
	challenges_button.custom_minimum_size = Vector2(BUTTON_WIDTH, BUTTON_HEIGHT)
	challenges_button.mouse_filter = Control.MOUSE_FILTER_STOP
	challenge_selection_box.add_child(challenges_button)
	challenges_button.text = ""
	var transparent_style := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		challenges_button.add_theme_stylebox_override(state, transparent_style)
	var button_art := TextureRect.new()
	button_art.name = "ButtonArt"
	button_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button_art.texture = load(BUTTON_PATH) as Texture2D
	button_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	button_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	challenges_button.add_child(button_art)
	var challenge_label := challenges_button.get_node_or_null("Label") as Label
	if not is_instance_valid(challenge_label):
		challenge_label = Label.new()
		challenge_label.name = "Label"
		challenges_button.add_child(challenge_label)
	if not is_instance_valid(challenge_label):
		push_warning("TrainingBriefing: missing node 'Challenges/Label'; challenge button text is unavailable.")
		return
	challenge_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	challenge_label.text = "CHALLENGES"
	challenge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	challenge_label.z_index = 1
	challenge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	challenge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	challenge_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	challenge_label.add_theme_color_override("font_color", DARK_BROWN)
	challenge_label.add_theme_constant_override("outline_size", 0)
	challenge_label.add_theme_font_size_override("font_size", 32)
	challenges_button.action_requested.connect(open_challenge_overlay)
	challenges_choice_label = Label.new()
	challenges_choice_label.name = "ChallengeChoice"
	challenge_selection_box.add_child(challenges_choice_label)
	challenges_choice_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	challenges_choice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	challenges_choice_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	challenges_choice_label.add_theme_color_override("font_color", CREAM_WHITE)
	challenges_choice_label.add_theme_font_size_override("font_size", 18)

func _remove_challenge_ui() -> void:
	if is_instance_valid(challenges_button):
		challenges_button.queue_free()
	if is_instance_valid(challenges_choice_label):
		challenges_choice_label.queue_free()
	if is_instance_valid(challenge_selection_box):
		challenge_selection_box.queue_free()

func open_challenge_overlay() -> void:
	if not is_challenge_floor() or challenge_overlay_open:
		return
	const overlay_path := "res://scenes/ui/ChallengeOverlay.tscn"
	var overlay_scene := ResourceLoader.load(overlay_path, "PackedScene") as PackedScene
	if overlay_scene == null:
		var failure_reason := "file does not exist" if not ResourceLoader.exists(overlay_path) \
			else "PackedScene load returned null; inspect preceding Godot parse errors"
		push_error("TrainingBriefing.open_challenge_overlay: failed to load %s (%s)." % [
			overlay_path, failure_reason
		])
		return
	var overlay_node := overlay_scene.instantiate() as ChallengeOverlay
	if not is_instance_valid(overlay_node):
		push_error("TrainingBriefing.open_challenge_overlay: %s has no ChallengeOverlay root script." % overlay_path)
		return
	overlay_node.setup(_level_id, challenge_overlay_selected)
	overlay_node.confirmed.connect(_on_challenge_overlay_confirmed)
	overlay_node.selection_changed.connect(_on_challenge_overlay_selection_changed)
	var overlay_parent: Node = get_node_or_null("ContentLayer")
	if not is_instance_valid(overlay_parent):
		overlay_parent = self
	overlay_parent.add_child(overlay_node)
	overlay_node.z_index = 100
	challenge_overlay = overlay_node
	challenge_overlay_open = true
	overlay_node.tree_exited.connect(func():
		challenge_overlay_open = false
		challenge_overlay = null
		if is_instance_valid(challenges_button):
			challenges_button.reset_action_state()
	)

func _on_challenge_overlay_selection_changed(ids: Array) -> void:
	challenge_overlay_selected.clear()
	for id in ids:
		challenge_overlay_selected.append(String(id))
	GameState.set_selection(_level_id, challenge_overlay_selected)

func _on_challenge_overlay_confirmed(ids: Array) -> void:
	challenge_overlay_selected.clear()
	for id in ids:
		challenge_overlay_selected.append(String(id))
	GameState.set_selection(_level_id, challenge_overlay_selected)
	_update_challenge_choice_text()

func _update_challenge_choice_text() -> void:
	if not is_instance_valid(challenges_choice_label):
		return
	if challenge_overlay_selected.is_empty():
		challenges_choice_label.text = ""
		challenges_choice_label.visible = false
	elif challenge_overlay_selected.size() == 1:
		var definition := ChallengeManager.get_definition(challenge_overlay_selected[0])
		challenges_choice_label.text = "Challenge: " + String(definition.get("name", challenge_overlay_selected[0]))
		challenges_choice_label.visible = true
	else:
		challenges_choice_label.text = "Challenges: %d selected" % challenge_overlay_selected.size()
		challenges_choice_label.visible = true

func _setup_overlay() -> void:
	overlay.visible = false
	overlay.layer = 20
	overlay_panel.texture = card_art.texture
	overlay_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay_panel.stretch_mode = TextureRect.STRETCH_SCALE
	overlay_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_panel.clip_contents = false
	overlay_safe.clip_contents = false
	_setup_texture_button(overlay_close)
	overlay_close.pressed.connect(close_how)
	_connect_button_feedback(overlay_close)
	_build_how_rows()

func _build_how_rows() -> void:
	for index in range(HOW_TO_ROWS.size()):
		var row_data: Dictionary = HOW_TO_ROWS[index]
		var row := HBoxContainer.new()
		row.name = "Row%d" % (index + 1)
		row.clip_contents = false
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		how_list.add_child(row)
		_how_rows.append(row)

		var key_column := HBoxContainer.new()
		key_column.name = "KeyCaps"
		key_column.clip_contents = false
		key_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_child(key_column)
		_how_key_columns.append(key_column)

		var description := Label.new()
		description.name = "Description"
		description.mouse_filter = Control.MOUSE_FILTER_IGNORE
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		description.size_flags_vertical = Control.SIZE_EXPAND_FILL
		description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		description.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		description.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(description)
		_how_descriptions.append(description)

		for key_text in row_data["keys"]:
			var key_cap := PanelContainer.new()
			key_cap.name = "Key%s" % key_text.capitalize()
			key_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			key_cap.add_theme_stylebox_override("panel", StyleBoxFlat.new())
			key_column.add_child(key_cap)
			var key_label := Label.new()
			key_label.name = "Label"
			key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			key_label.autowrap_mode = TextServer.AUTOWRAP_OFF
			key_cap.add_child(key_label)

func _build_standard_how_content() -> void:
	if is_instance_valid(_standard_how_scroll):
		_fill_how_row_text()
		return
	if is_instance_valid(_floor3_how_scroll):
		var previous_parent := _floor3_how_scroll.get_parent()
		if previous_parent != null:
			previous_parent.remove_child(_floor3_how_scroll)
		_floor3_how_scroll.queue_free()
		_floor3_how_scroll = null
		_floor3_how_content = null
		_floor3_how_box = null
		_floor3_how_explanation = null
		_floor3_how_rows.clear()
		_floor3_how_keys.clear()
		_floor3_how_key_columns.clear()
		_floor3_how_descriptions.clear()
		_floor3_how_ready = false

	if not is_instance_valid(how_list):
		how_list = VBoxContainer.new()
		how_list.name = "RowsAndExplanation"
		_how_rows.clear()
		_how_key_columns.clear()
		_how_descriptions.clear()
		_build_how_rows()
	if not is_instance_valid(how_tip):
		how_tip = Label.new()
		how_tip.name = "Explanation"
		how_tip.text = "Stand only on platforms that match your color. Colors change with the clock!"
		how_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		how_tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		how_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		how_tip.add_theme_color_override("font_color", TIP_GOLD)
		how_tip.add_theme_color_override("font_outline_color", Color("#1E1825"))
		how_tip.add_theme_constant_override("outline_size", roundi(2.0 * _layout_scale))
		how_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var current_parent := how_list.get_parent()
	if current_parent != null:
		current_parent.remove_child(how_list)
	if how_tip.get_parent() != null:
		how_tip.get_parent().remove_child(how_tip)
	how_list.name = "RowsAndExplanation"
	how_list.position = Vector2.ZERO
	how_list.size = Vector2.ZERO
	how_list.set_anchors_preset(Control.PRESET_TOP_LEFT)
	how_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	how_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	how_list.alignment = BoxContainer.ALIGNMENT_BEGIN
	how_list.add_theme_constant_override("separation", roundi(10.0 * _layout_scale))
	how_tip.position = Vector2.ZERO
	how_tip.size = Vector2.ZERO
	how_tip.set_anchors_preset(Control.PRESET_TOP_LEFT)
	how_list.add_child(how_tip)

	_standard_how_scroll = _create_how_scroll("HowToScroll")
	_standard_how_margin = MarginContainer.new()
	_standard_how_margin.name = "HowToContent"
	_standard_how_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_standard_how_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_standard_how_scroll.add_child(_standard_how_margin)
	_standard_how_margin.add_child(how_list)
	_standard_how_scroll.position = Vector2.ZERO
	_standard_how_scroll.size = Vector2.ZERO
	_standard_how_scroll.set_anchors_preset(Control.PRESET_TOP_LEFT)
	overlay_safe.add_child(_standard_how_scroll)
	_fill_how_row_text()

func _create_how_scroll(node_name: String) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = node_name
	scroll.set_anchors_preset(Control.PRESET_TOP_LEFT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	var scrollbar := scroll.get_v_scroll_bar()
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#332044")
	track.set_corner_radius_all(4)
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = KEYCAP_GOLD
	grabber.set_corner_radius_all(4)
	for style_name in ["scroll", "grabber", "grabber_highlight", "grabber_pressed"]:
		scrollbar.add_theme_stylebox_override(style_name, track if style_name == "scroll" else grabber)
	scrollbar.custom_minimum_size.x = maxf(4.0, 6.0 * _layout_scale)
	return scroll

func _build_floor3_how_content() -> void:
	if is_instance_valid(_standard_how_scroll):
		var standard_parent := _standard_how_scroll.get_parent()
		if standard_parent != null:
			standard_parent.remove_child(_standard_how_scroll)
		_standard_how_scroll.queue_free()
		_standard_how_scroll = null
		_standard_how_margin = null
	if _floor3_how_ready:
		_refresh_floor3_how_content()
		return
	# Replace the legacy manually positioned list and tip only for Floor 3.
	for legacy_node in [how_list, how_tip]:
		if is_instance_valid(legacy_node):
			legacy_node.get_parent().remove_child(legacy_node)
			legacy_node.queue_free()
	how_list = null
	how_tip = null
	_how_rows.clear()
	_how_key_columns.clear()
	_how_descriptions.clear()
	_floor3_how_keys.clear()
	_floor3_how_rows.clear()
	_floor3_how_key_columns.clear()
	_floor3_how_descriptions.clear()

	_floor3_how_scroll = _create_how_scroll("Floor3HowToScroll")
	overlay_safe.add_child(_floor3_how_scroll)

	_floor3_how_content = MarginContainer.new()
	_floor3_how_content.name = "Floor3HowToContent"
	_floor3_how_scroll.add_child(_floor3_how_content)
	_floor3_how_box = VBoxContainer.new()
	_floor3_how_box.name = "RowsAndExplanation"
	_floor3_how_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_floor3_how_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_floor3_how_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	_floor3_how_box.add_theme_constant_override("separation", roundi(10.0 * _layout_scale))
	_floor3_how_content.add_child(_floor3_how_box)

	for index in range(FLOOR3_HOW_TO_ROWS.size()):
		var row_data: Dictionary = FLOOR3_HOW_TO_ROWS[index]
		var row := HBoxContainer.new()
		row.name = "Row%d" % (index + 1)
		row.custom_minimum_size = Vector2(0.0, (76.0 if index == 4 else 56.0) * _layout_scale)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.visible = true
		row.modulate = Color.WHITE
		row.add_theme_constant_override("separation", roundi(24.0 * _layout_scale))
		_floor3_how_box.add_child(row)
		_floor3_how_rows.append(row)

		var keys_box := HBoxContainer.new()
		keys_box.name = "KeyCaps"
		keys_box.custom_minimum_size = Vector2(260.0 * _layout_scale, 0.0)
		keys_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		keys_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		keys_box.alignment = BoxContainer.ALIGNMENT_BEGIN
		keys_box.add_theme_constant_override("separation", roundi(8.0 * _layout_scale))
		row.add_child(keys_box)
		_floor3_how_key_columns.append(keys_box)

		var actions: Array = row_data.get("actions", []).duplicate()
		var fallback: Array = row_data.get("fallback", []).duplicate()
		var chip_texts: Array[String] = []
		for key_index in range(fallback.size()):
			var action_name := String(actions[key_index]) if key_index < actions.size() else ""
			chip_texts.append(_floor3_action_label(action_name, String(fallback[key_index])))
		_floor3_how_keys.append(chip_texts)
		for key_text in chip_texts:
			var cap := PanelContainer.new()
			cap.name = "Key%s" % key_text.capitalize()
			cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var cap_style := StyleBoxFlat.new()
			cap_style.bg_color = CREAM_WHITE
			cap_style.set_corner_radius_all(roundi(10.0 * _layout_scale))
			cap_style.set_border_width_all(roundi(2.0 * _layout_scale))
			cap_style.border_color = KEYCAP_GOLD
			cap_style.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
			cap_style.shadow_size = roundi(4.0 * _layout_scale)
			cap_style.shadow_offset = Vector2(0.0, roundi(2.0 * _layout_scale))
			cap_style.set_content_margin_all(0.0)
			cap.add_theme_stylebox_override("panel", cap_style)
			cap.custom_minimum_size = Vector2(maxf(48.0, _floor3_key_text_width(key_text) + 14.0 * _layout_scale), 48.0 * _layout_scale)
			keys_box.add_child(cap)
			var label := Label.new()
			label.name = "Label"
			label.text = key_text
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.add_theme_color_override("font_color", DARK_BROWN)
			label.add_theme_constant_override("outline_size", 0)
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cap.add_child(label)

		var description := Label.new()
		description.name = "Description"
		description.text = String(row_data.get("description", ""))
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		description.size_flags_vertical = Control.SIZE_EXPAND_FILL
		description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		description.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		description.autowrap_mode = TextServer.AUTOWRAP_OFF
		description.clip_text = false
		description.add_theme_color_override("font_color", CREAM_WHITE)
		description.add_theme_color_override("font_outline_color", Color("#1E1825"))
		description.add_theme_constant_override("outline_size", roundi(2.0 * _layout_scale))
		description.add_theme_font_size_override("font_size", maxi(1, roundi(16.0 * _layout_scale)))
		row.add_child(description)
		_floor3_how_descriptions.append(description)

	_floor3_how_explanation = Label.new()
	_floor3_how_explanation.name = "Explanation"
	_floor3_how_explanation.text = "Stand only on platforms that match your color. Colors change with the clock! Tap U, I or O to blend colors. Holding two color keys also works."
	_floor3_how_explanation.custom_minimum_size = Vector2(0.0, 48.0 * _layout_scale)
	_floor3_how_explanation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_floor3_how_explanation.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_floor3_how_explanation.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_floor3_how_explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_floor3_how_explanation.add_theme_color_override("font_color", TIP_GOLD)
	_floor3_how_explanation.add_theme_constant_override("outline_size", roundi(2.0 * _layout_scale))
	_floor3_how_box.add_child(_floor3_how_explanation)
	_floor3_how_ready = true
	_refresh_floor3_how_content()

func _floor3_action_label(action_name: String, fallback: String) -> String:
	if action_name.begins_with("attune_") and PlayerData.has_method("get_blend_keyboard_label"):
		var rebound := String(PlayerData.get_blend_keyboard_label(action_name))
		return fallback if rebound.is_empty() or rebound == "?" else rebound
	if InputMap.has_action(action_name):
		for event in InputMap.action_get_events(action_name):
			if event is InputEventKey:
				var key_event := event as InputEventKey
				var code := key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
				if code != KEY_NONE:
					return OS.get_keycode_string(code)
	return fallback

func _floor3_key_text_width(value: String) -> float:
	var font := ThemeDB.fallback_font
	var font_size := roundi(24.0 * _layout_scale)
	return font.get_string_size(value, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size).x

func _floor3_how_font_limit(label: Label, available_width: float) -> int:
	var font := label.get_theme_font("font")
	var minimum := maxi(1, roundi(16.0 * _layout_scale))
	var maximum := maxi(minimum, roundi((22.0 if label == _floor3_how_descriptions[4] else 30.0) * _layout_scale))
	for font_size in range(maximum, minimum - 1, -1):
		var widest_line := 0.0
		for line in label.text.split("\n"):
			widest_line = maxf(widest_line, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
		if widest_line <= available_width:
			return font_size
	return minimum

func _refresh_floor3_how_content() -> void:
	for row_index in range(_floor3_how_key_columns.size()):
		var row_data: Dictionary = FLOOR3_HOW_TO_ROWS[row_index]
		var actions: Array = row_data.get("actions", [])
		var fallbacks: Array = row_data.get("fallback", [])
		var column := _floor3_how_key_columns[row_index]
		for key_index in range(mini(column.get_child_count(), fallbacks.size())):
			var action_name := String(actions[key_index]) if key_index < actions.size() else ""
			var key_text := _floor3_action_label(action_name, String(fallbacks[key_index]))
			var cap := column.get_child(key_index) as PanelContainer
			var label := cap.get_node("Label") as Label
			label.text = key_text
			cap.custom_minimum_size.x = maxf(48.0 * _layout_scale, _floor3_key_text_width(key_text) + 14.0 * _layout_scale)
	if _floor3_how_descriptions.size() == FLOOR3_HOW_TO_ROWS.size():
		var blends: Array[String] = []
		for action_index in range(3):
			blends.append(_floor3_action_label(
				String(FLOOR3_HOW_TO_ROWS[4]["actions"][action_index]),
				String(FLOOR3_HOW_TO_ROWS[4]["fallback"][action_index])
			))
		_floor3_how_descriptions[4].text = "Tap to blend. Orange (%s), Green (%s),\nPurple (%s). The blend stays on until\nyou pick another color." % blends
		_floor3_how_explanation.text = "Stand only on platforms that match your color. Colors change with the clock! Tap %s, %s or %s to blend colors. Holding two color keys also works." % blends

func _on_viewport_resized() -> void:
	call_deferred("_layout")

func _layout() -> void:
	var viewport := get_viewport_rect().size
	if viewport.x <= 0.0 or viewport.y <= 0.0:
		return
	_layout_revision += 1
	var layout_revision := _layout_revision
	_layout_viewport = viewport
	_layout_scale = minf(viewport.x / 1920.0, viewport.y / 1080.0)

	background_layer.layer = -10
	background_layer.follow_viewport_enabled = false
	background.visible = true
	background.modulate = Color.WHITE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.offset_left = -8.0
	background.offset_top = -8.0
	background.offset_right = 8.0
	background.offset_bottom = 8.0
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.clip_contents = false
	background.z_index = 0
	vignette.color = Color(0.0, 0.0, 0.0, 0.12)
	vignette.z_index = 10
	_layout_fallback_background(viewport)

	var clean_card_size := card_art.texture.get_size()
	var card_aspect := clean_card_size.x / clean_card_size.y
	var card_width := viewport.x * CARD_WIDTH_RATIO
	var card_height := card_width / card_aspect
	var top_margin := CARD_TOP * _layout_scale
	var main_button_height := maxf(BUTTON_HEIGHT * _layout_scale, 92.0 * _layout_scale)
	var back_button_height := maxf(BACK_HEIGHT * _layout_scale, 84.0 * _layout_scale)
	var trailing_height := CARD_BUTTON_GAP * _layout_scale + main_button_height \
		+ BUTTON_BACK_GAP * _layout_scale + back_button_height
	var max_total_height := viewport.y - 56.0 * _layout_scale
	if top_margin + card_height + trailing_height > max_total_height:
		card_height = maxf(0.0, max_total_height - top_margin - trailing_height)
		card_width = minf(card_width, card_height * card_aspect)
	card.set_anchors_preset(Control.PRESET_TOP_LEFT)
	card.position = Vector2((viewport.x - card_width) * 0.5, top_margin)
	card.size = Vector2(card_width, card_height)
	card.custom_minimum_size = card.size
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card.clip_contents = false
	card_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card_art.stretch_mode = TextureRect.STRETCH_SCALE
	card_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.z_index = 1
	safe.clip_contents = false

	var content_reference_size := Vector2(card_width, card_width / (818.0 / 610.0))
	var title_rect := _relative_rect(CARD_CONTENT.title, content_reference_size)
	var intro_rect := _relative_rect(CARD_CONTENT.intro, content_reference_size)
	_fit_fixed_label(title_label, title_rect, 48, 24, false, 1, "Title")
	title_label.add_theme_color_override("font_color", Color.WHITE)
	intro_label.add_theme_color_override("font_color", CREAM_WHITE)
	intro_label.add_theme_constant_override("line_spacing", roundi(4.0 * _layout_scale))
	if _level_id == "training":
		_fit_label(intro_label, intro_rect, 32, 18, true, 2)
	else:
		_fit_fixed_label(intro_label, intro_rect, 32, 18, true, 4, "Intro")

	buttons.z_index = 2
	buttons.clip_contents = false
	var goals_rect := _relative_rect(GOALS_RECT, card.size)
	for goal in goals.get_children():
		(goal.get_node("Icon") as TextureRect).custom_minimum_size = Vector2(
			72.0 * _layout_scale, 72.0 * _layout_scale
		)
		(goal.get_node("Plate") as TextureRect).custom_minimum_size = Vector2.ZERO
	goals.position = goals_rect.position
	goals.size = goals_rect.size
	goals.custom_minimum_size = goals_rect.size
	goals.add_theme_constant_override("separation", roundi(12.0 * _layout_scale))
	goals.alignment = BoxContainer.ALIGNMENT_CENTER
	goals.set_anchors_preset(Control.PRESET_TOP_LEFT)
	goals.clip_contents = false
	goals.z_index = 0
	goals.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	goals.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	goals.queue_sort()
	call_deferred("_layout_goal_columns", layout_revision)

	var button_width := maxf(BUTTON_WIDTH * _layout_scale, 300.0 * _layout_scale)
	var button_height := main_button_height
	if is_challenge_floor() and is_instance_valid(challenges_button):
		var challenge_separation := 4.0 * _layout_scale
		var challenge_choice_height := 27.0 * _layout_scale
		var challenge_height := button_height + challenge_separation + challenge_choice_height
		challenge_selection_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
		challenge_selection_box.position = Vector2(
			(card.size.x - button_width) * 0.5,
			card.size.y - challenge_height
		)
		challenge_selection_box.custom_minimum_size = Vector2(button_width, challenge_height)
		challenge_selection_box.size = Vector2(button_width, challenge_height)
		challenge_selection_box.add_theme_constant_override("separation", roundi(challenge_separation))
		challenge_selection_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		challenge_selection_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		challenges_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
		challenges_button.position = Vector2.ZERO
		challenges_button.custom_minimum_size = Vector2(button_width, button_height)
		challenges_button.size = Vector2(button_width, button_height)
		challenges_button.pivot_offset = challenges_button.size * 0.5
		var challenge_art := challenges_button.get_node("ButtonArt") as TextureRect
		var challenge_label := challenges_button.get_node("Label") as Label
		if is_instance_valid(challenge_art) and is_instance_valid(challenge_label) \
				and challenge_art.texture != null:
			var geometry := _button_texture_geometry(challenges_button, challenge_art.texture)
			_fit_label(challenge_label, geometry.label_rect, 34, 18, false, 0)
			challenge_label.position.y += challenges_button.size.y * BUTTON_LABEL_Y_OFFSET
		challenges_button.visible = true
		challenges_button.disabled = false
		challenges_button.modulate.a = 1.0
		if not _challenge_entrance_played:
			challenges_button.play_entrance(0.0)
			_challenge_entrance_played = true
		challenge_selection_box.visible = true
		challenges_choice_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		challenges_choice_label.custom_minimum_size = Vector2(button_width, challenge_choice_height)
		challenges_choice_label.add_theme_font_size_override("font_size", maxi(1, roundi(18.0 * _layout_scale)))
		challenges_choice_label.z_index = 3

	var button_gap := BUTTON_GAP * _layout_scale
	var button_y := card.position.y + card.size.y + CARD_BUTTON_GAP * _layout_scale
	var button_left := (viewport.x - button_width * 2.0 - button_gap) * 0.5
	_layout_texture_button(how_button, Rect2(button_left, button_y, button_width, button_height), "HOW TO PLAY", 34, 18)
	_layout_texture_button(
		start_button,
		Rect2(button_left + button_width + button_gap, button_y, button_width, button_height),
		"START CLIMBING" if _start_scene_available else "COMING SOON",
		34, 18
	)
	var back_width := maxf(BACK_WIDTH * _layout_scale, 280.0 * _layout_scale)
	var back_height := back_button_height
	var back_y := button_y + button_height + BUTTON_BACK_GAP * _layout_scale
	_layout_texture_button(back_button, Rect2((viewport.x - back_width) * 0.5, back_y, back_width, back_height), "BACK", 30, 18)

	_layout_how_overlay(viewport)
	queue_redraw()
	call_deferred("_fit_how_labels")
	call_deferred("_report_layout", layout_revision)

func _layout_goal_columns(layout_revision: int) -> void:
	if layout_revision != _layout_revision or not is_instance_valid(goals) \
		or not is_instance_valid(goals.get_parent()):
		return
	var separation := float(goals.get_theme_constant("separation"))
	var column_width := (goals.size.x - separation * 2.0) / 3.0
	var plate_texture := load(PLATE_PATH) as Texture2D
	if plate_texture == null:
		push_error("Could not load briefing goal plate: " + PLATE_PATH)
		return
	var plate_aspect := float(plate_texture.get_width()) / float(plate_texture.get_height())
	var icon_size := 72.0 * _layout_scale
	for index in range(goals.get_child_count()):
		var goal := goals.get_child(index) as VBoxContainer
		goal.set_anchors_preset(Control.PRESET_TOP_LEFT)
		goal.custom_minimum_size = Vector2.ZERO
		goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		goal.size_flags_stretch_ratio = 1.0
		goal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		goal.alignment = BoxContainer.ALIGNMENT_CENTER
		goal.add_theme_constant_override("separation", roundi(8.0 * _layout_scale))
		goal.clip_contents = false
		var icon := goal.get_node("Icon") as TextureRect
		icon.custom_minimum_size = Vector2(icon_size, icon_size)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.modulate = Color.WHITE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var plate := goal.get_node("Plate") as TextureRect
		plate.set_anchors_preset(Control.PRESET_TOP_LEFT)
		plate.texture = plate_texture
		var plate_width := minf(column_width * 0.92, 260.0 * _layout_scale)
		plate_width = minf(plate_width, column_width)
		var plate_height := plate_width / plate_aspect
		plate.custom_minimum_size = Vector2(plate_width, plate_height)
		plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := plate.get_node("Label") as Label
		label.z_index = 1
		if _level_id == "training":
			var training_label_rect := _cream_rect_in_control(
				PLATE_CREAM_RECT, Vector2(plate_width, plate_height), Vector2.ZERO, 0.08
			)
			_fit_label(label, training_label_rect, 22, 11, false, 0)
		else:
			var fixed_label_rect := _cream_rect_in_control(
				PLATE_CREAM_RECT, Vector2(plate_width, plate_height), Vector2.ZERO, 0.08
			)
			_fit_fixed_label(label, fixed_label_rect, 22, 14, false, 1, "%s goal label" % goal.name, 0)

	goals.queue_sort()
	for goal in goals.get_children():
		(goal as VBoxContainer).queue_sort()
	call_deferred("_center_goal_labels", layout_revision)

func _center_goal_labels(layout_revision: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	if layout_revision != _layout_revision \
		or not get_viewport_rect().size.is_equal_approx(_layout_viewport):
		return
	for goal in goals.get_children():
		var plate := goal.get_node("Plate") as TextureRect
		var label := plate.get_node("Label") as Label
		var cream_center_x := (
			PLATE_CREAM_RECT.position.x + PLATE_CREAM_RECT.size.x * 0.5
		) * plate.size.x
		label.position.x = cream_center_x - label.size.x * 0.5

func _layout_how_overlay(viewport: Vector2) -> void:
	overlay_panel.position = card.position
	overlay_panel.size = card.size
	overlay_panel.texture = card_art.texture
	overlay_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay_panel.stretch_mode = TextureRect.STRETCH_SCALE
	overlay_safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_safe.clip_contents = false

	set_text(how_title, "HOW TO PLAY", "HowToPlay/Title")
	_fit_label(how_title, _relative_rect(HOW_TITLE_RECT, overlay_panel.size), 48, 24, false, 2)
	how_title.add_theme_color_override("font_color", Color.WHITE)
	if _level_id == "floor_3" and _floor3_how_ready:
		_layout_floor3_how_overlay()
	else:
		_layout_standard_how_overlay()
	var close_width := BUTTON_WIDTH * _layout_scale
	var close_height := BUTTON_HEIGHT * _layout_scale
	var close_y := card.position.y + card.size.y + 20.0 * _layout_scale
	_layout_texture_button(overlay_close, Rect2(
		(viewport.x - close_width) * 0.5, close_y, close_width, close_height
	), "CLOSE", 34, 18)

func _layout_standard_how_overlay() -> void:
	var content_rect := _relative_rect(FLOOR3_HOW_CONTENT_RECT, overlay_panel.size)
	_standard_how_scroll.position = content_rect.position
	_standard_how_scroll.size = content_rect.size
	_standard_how_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_standard_how_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_standard_how_scroll.clip_contents = true
	_standard_how_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_standard_how_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_standard_how_margin.add_theme_constant_override("margin_left", roundi(56.0 * _layout_scale))
	_standard_how_margin.add_theme_constant_override("margin_right", roundi(56.0 * _layout_scale))
	_standard_how_margin.add_theme_constant_override("margin_top", roundi(24.0 * _layout_scale))
	_standard_how_margin.add_theme_constant_override("margin_bottom", roundi(24.0 * _layout_scale))
	how_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	how_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	how_list.alignment = BoxContainer.ALIGNMENT_BEGIN
	how_list.add_theme_constant_override("separation", roundi(10.0 * _layout_scale))
	for index in range(_how_rows.size()):
		var row := _how_rows[index]
		row.custom_minimum_size = Vector2(0.0, 56.0 * _layout_scale)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.visible = true
		row.modulate = Color.WHITE
		row.add_theme_constant_override("separation", roundi(24.0 * _layout_scale))
		var key_column := _how_key_columns[index]
		key_column.custom_minimum_size = Vector2(260.0 * _layout_scale, 0.0)
		key_column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		key_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		key_column.alignment = BoxContainer.ALIGNMENT_BEGIN
		key_column.add_theme_constant_override("separation", roundi(8.0 * _layout_scale))
		for key_cap in key_column.get_children():
			var cap := key_cap as PanelContainer
			var key_label := cap.get_node("Label") as Label
			var key_style := StyleBoxFlat.new()
			key_style.bg_color = CREAM_WHITE
			key_style.set_corner_radius_all(roundi(10.0 * _layout_scale))
			key_style.set_border_width_all(roundi(2.0 * _layout_scale))
			key_style.border_color = KEYCAP_GOLD
			key_style.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
			key_style.shadow_size = roundi(4.0 * _layout_scale)
			key_style.shadow_offset = Vector2(0.0, roundi(2.0 * _layout_scale))
			key_style.set_content_margin_all(0.0)
			cap.add_theme_stylebox_override("panel", key_style)
			cap.custom_minimum_size = Vector2(
				maxf(48.0 * _layout_scale, _floor3_key_text_width(key_label.text) + 14.0 * _layout_scale),
				48.0 * _layout_scale
			)
			cap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			key_label.add_theme_color_override("font_color", DARK_BROWN)
			key_label.add_theme_constant_override("outline_size", 0)
		var description := _how_descriptions[index]
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		description.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		description.add_theme_color_override("font_color", CREAM_WHITE)
		description.add_theme_color_override("font_outline_color", Color("#1E1825"))
		description.add_theme_constant_override("outline_size", roundi(2.0 * _layout_scale))
		description.add_theme_constant_override("line_spacing", roundi(4.0 * _layout_scale))
		description.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if index == 3 and _blended_colors_available() else TextServer.AUTOWRAP_OFF
		description.add_theme_font_size_override("font_size", maxi(1, roundi(16.0 * _layout_scale)))
		if description.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART:
			row.custom_minimum_size.y = 84.0 * _layout_scale
	set_text(how_tip, "Stand only on platforms that match your color. Colors change with the clock!", "HowToPlay/Tip")
	how_tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	how_tip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	how_tip.custom_minimum_size = Vector2(content_rect.size.x * 0.8, 48.0 * _layout_scale)
	how_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	how_tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	how_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how_tip.add_theme_color_override("font_color", TIP_GOLD)
	how_tip.add_theme_constant_override("line_spacing", roundi(4.0 * _layout_scale))

func _layout_floor3_how_overlay() -> void:
	var content_rect := _relative_rect(FLOOR3_HOW_CONTENT_RECT, overlay_panel.size)
	_floor3_how_scroll.position = content_rect.position
	_floor3_how_scroll.size = content_rect.size
	_floor3_how_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_floor3_how_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_floor3_how_scroll.clip_contents = true
	_floor3_how_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_floor3_how_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_floor3_how_content.add_theme_constant_override("margin_left", roundi(56.0 * _layout_scale))
	_floor3_how_content.add_theme_constant_override("margin_right", roundi(56.0 * _layout_scale))
	_floor3_how_content.add_theme_constant_override("margin_top", roundi(24.0 * _layout_scale))
	_floor3_how_content.add_theme_constant_override("margin_bottom", roundi(24.0 * _layout_scale))
	_floor3_how_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_floor3_how_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_floor3_how_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	_floor3_how_box.add_theme_constant_override("separation", roundi(10.0 * _layout_scale))
	_floor3_how_explanation.custom_minimum_size = Vector2(content_rect.size.x * 0.8, 48.0 * _layout_scale)
	_floor3_how_explanation.add_theme_constant_override("outline_size", roundi(2.0 * _layout_scale))
	_floor3_how_explanation.add_theme_constant_override("line_spacing", roundi(3.0 * _layout_scale))
	for row in _floor3_how_rows:
		var row_index := _floor3_how_rows.find(row)
		row.custom_minimum_size = Vector2(0.0, (76.0 if row_index == 4 else 56.0) * _layout_scale)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.visible = true
		row.modulate = Color.WHITE
	for column in _floor3_how_key_columns:
		column.custom_minimum_size = Vector2(260.0 * _layout_scale, 0.0)
		column.add_theme_constant_override("separation", roundi(8.0 * _layout_scale))
	for row_index in range(_floor3_how_key_columns.size()):
		var key_column := _floor3_how_key_columns[row_index]
		for cap in key_column.get_children():
			var keycap := cap as PanelContainer
			var key_label := keycap.get_node("Label") as Label
			keycap.custom_minimum_size = Vector2(
				maxf(48.0 * _layout_scale, _floor3_key_text_width(key_label.text) + 14.0 * _layout_scale),
				48.0 * _layout_scale
			)
			var key_style := keycap.get_theme_stylebox("panel") as StyleBoxFlat
			if key_style != null:
				key_style.set_corner_radius_all(roundi(10.0 * _layout_scale))
				key_style.set_border_width_all(roundi(2.0 * _layout_scale))
				key_style.shadow_size = roundi(4.0 * _layout_scale)
				key_style.shadow_offset = Vector2(0.0, roundi(2.0 * _layout_scale))
	_refresh_floor3_how_content()

func _fit_how_labels() -> void:
	if _level_id == "floor_3" and _floor3_how_ready:
		_floor3_how_box.queue_sort()
		for row in _floor3_how_rows:
			row.queue_sort()
			(row.get_node("KeyCaps") as HBoxContainer).queue_sort()
		await get_tree().process_frame
		await get_tree().process_frame
		var target_text_width := maxf(
			1.0,
			overlay_panel.size.x * FLOOR3_HOW_CONTENT_RECT.size.x
			- 112.0 * _layout_scale - 284.0 * _layout_scale
		)
		for index in range(_floor3_how_descriptions.size()):
			var description := _floor3_how_descriptions[index]
			var max_font := _floor3_how_font_limit(description, target_text_width)
			_fit_label_to_current_size(description, max_font, max_font, false, 2)
		for key_column in _floor3_how_key_columns:
			for cap in key_column.get_children():
				_fit_label_to_current_size((cap as PanelContainer).get_node("Label") as Label, 24, 14, false, 0)
		_fit_label_to_current_size(_floor3_how_explanation, 24, 14, true, 2)
		return
	how_list.queue_sort()
	for row in _how_rows:
		row.queue_sort()
		(row.get_node("KeyCaps") as HBoxContainer).queue_sort()
	await get_tree().process_frame
	await get_tree().process_frame
	for index in range(_how_descriptions.size()):
		var target_text_width := maxf(
			1.0,
			overlay_panel.size.x * FLOOR3_HOW_CONTENT_RECT.size.x
			- 112.0 * _layout_scale - 284.0 * _layout_scale
		)
		_fit_label_to_current_size(
			_how_descriptions[index],
			_standard_how_font_limit(_how_descriptions[index], target_text_width),
			16, index == 3 and _blended_colors_available(), 2
		)
	for row in _how_rows:
		var key_column := row.get_node("KeyCaps") as HBoxContainer
		for key_cap in key_column.get_children():
			var key_label := (key_cap as PanelContainer).get_node("Label") as Label
			_fit_label_to_current_size(key_label, 26, 14, false, 0)

func _relative_rect(fraction: Rect2, parent_size: Vector2) -> Rect2:
	return Rect2(fraction.position * parent_size, fraction.size * parent_size)

func _standard_how_font_limit(label: Label, available_width: float) -> int:
	var font := label.get_theme_font("font")
	var minimum := maxi(1, roundi(16.0 * _layout_scale))
	var maximum := maxi(minimum, roundi(30.0 * _layout_scale))
	for font_size in range(maximum, minimum - 1, -1):
		var widest_line := 0.0
		for line in label.text.split("\n"):
			widest_line = maxf(
				widest_line,
				font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			)
		if widest_line <= available_width:
			return font_size
	return minimum

func _layout_texture_button(button: TextureButton, rect: Rect2, text: String, max_font: int, min_font: int) -> void:
	button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	button.position = rect.position
	button.size = rect.size
	button.custom_minimum_size = rect.size
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	button.pivot_offset = rect.size * 0.5
	var label := button.get_node("Label") as Label
	set_text(label, text, button.name + "/Label")
	label.add_theme_color_override("font_color", DARK_BROWN)
	label.add_theme_constant_override("outline_size", 0)
	var geometry := _button_texture_geometry(button, button.texture_normal)
	_fit_fixed_label(label, geometry.label_rect, max_font, min_font, false, 1, button.name + "/Label", 0)
	label.position.y += button.size.y * BUTTON_LABEL_Y_OFFSET

func _button_texture_geometry(button: Control, texture: Texture2D) -> Dictionary:
	var texture_size := texture.get_size()
	var texture_scale := minf(button.size.x / texture_size.x, button.size.y / texture_size.y)
	var rendered_size := texture_size * texture_scale
	var offset := (button.size - rendered_size) * 0.5
	var label_rect := _cream_rect_in_control(BUTTON_CREAM_RECT, rendered_size, offset, 0.08)
	var cream_center := offset + (BUTTON_CREAM_RECT.position + BUTTON_CREAM_RECT.size * 0.5) * rendered_size
	return {
		"label_rect": label_rect,
		"cream_center": cream_center
	}

func fit_label(label: Label, rect: Rect2, max_font: int, min_font: int) -> bool:
	return _fit_label(label, rect, max_font, min_font, false, 2)

func _cream_rect_in_control(cream_rect: Rect2, display_size: Vector2, offset: Vector2, horizontal_padding: float) -> Rect2:
	var padding := cream_rect.size.x * horizontal_padding
	return Rect2(
		offset.x + (cream_rect.position.x + padding) * display_size.x,
		offset.y + cream_rect.position.y * display_size.y,
		cream_rect.size.x * (1.0 - horizontal_padding * 2.0) * display_size.x,
		cream_rect.size.y * display_size.y
	)

func _fit_label(label: Label, rect: Rect2, max_font: int, min_font: int, multiline: bool, outline_size: int = 2) -> bool:
	label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	label.custom_minimum_size = Vector2.ZERO
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if multiline else TextServer.AUTOWRAP_OFF
	label.clip_text = false
	label.add_theme_color_override("font_outline_color", Color("#1E1825"))
	label.add_theme_constant_override("outline_size", roundi(outline_size * _layout_scale))
	var font := label.get_theme_font("font")
	var scaled_max_font := maxi(1, roundi(max_font * _layout_scale))
	var scaled_min_font := maxi(1, roundi(min_font * _layout_scale))
	label.add_theme_font_size_override("font_size", scaled_max_font)
	label.position = rect.position
	label.size = rect.size
	var fits := false
	for font_size in range(scaled_max_font, scaled_min_font - 1, -1):
		label.add_theme_font_size_override("font_size", font_size)
		var measured: Vector2
		if multiline:
			measured = font.get_multiline_string_size(
				label.text,
				HORIZONTAL_ALIGNMENT_CENTER,
				rect.size.x,
				font_size,
				float(label.get_theme_constant("line_spacing"))
			)
		else:
			measured = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		if measured.x <= rect.size.x and measured.y <= rect.size.y:
			fits = true
			break
	label.set_deferred("size", rect.size)
	return fits

func _fit_fixed_label(
		label: Label, rect: Rect2, max_font: int, min_font: int, multiline: bool,
		max_lines: int, context: String, outline_size: int = 2
	) -> bool:
	label.clip_text = true
	if multiline:
		return _fit_fixed_multiline_label(label, rect, max_font, min_font, max_lines, context, outline_size)
	var original := label.text
	var font := label.get_theme_font("font")
	var minimum := maxi(1, roundi(min_font * _layout_scale))
	var maximum := maxi(minimum, roundi(max_font * _layout_scale))
	for font_size in range(maximum, minimum - 1, -1):
		if _text_fits_fixed_rect(label, rect, font, font_size, multiline, max_lines):
			_fit_label(label, rect, font_size, font_size, multiline, outline_size)
			return true
	var candidate := original
	while not candidate.is_empty():
		var trim_at := candidate.rfind(" ") if multiline else candidate.length() - 1
		if trim_at < 0:
			break
		candidate = candidate.substr(0, trim_at).strip_edges()
		var with_ellipsis := candidate.trim_suffix(".") + "..."
		label.text = with_ellipsis
		if _text_fits_fixed_rect(label, rect, font, minimum, multiline, max_lines):
			_fit_label(label, rect, minimum, minimum, multiline, outline_size)
			UIDiagnostics.debug_log("BRIEFING WARN %s text was shortened to fit its fixed rectangle." % context)
			return false
	label.text = "..."
	_fit_label(label, rect, minimum, minimum, multiline, outline_size)
	UIDiagnostics.debug_log("BRIEFING WARN %s text was shortened to an ellipsis to fit its fixed rectangle." % context)
	return false

func _fit_fixed_multiline_label(
		label: Label, rect: Rect2, max_font: int, min_font: int, max_lines: int,
		context: String, outline_size: int
	) -> bool:
	var original := label.text
	var font := label.get_theme_font("font")
	var minimum := maxi(1, roundi(min_font * _layout_scale))
	var maximum := maxi(minimum, roundi(max_font * _layout_scale))
	var chosen_text := ""
	var chosen_size := minimum
	var was_cut := true
	for font_size in range(maximum, minimum - 1, -1):
		var wrapped := _wrap_text_to_fixed_lines(original, font, font_size, rect.size.x, max_lines)
		chosen_text = String(wrapped["text"])
		chosen_size = font_size
		was_cut = bool(wrapped["cut"])
		if not was_cut:
			break
	label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	label.custom_minimum_size = Vector2.ZERO
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.add_theme_color_override("font_outline_color", Color("#1E1825"))
	label.add_theme_constant_override("outline_size", roundi(outline_size * _layout_scale))
	label.add_theme_font_size_override("font_size", chosen_size)
	label.text = chosen_text
	label.position = rect.position
	label.size = rect.size
	if was_cut:
		UIDiagnostics.debug_log("BRIEFING WARN %s text was shortened to fit within %d lines." % [context, max_lines])
	return not was_cut

func _wrap_text_to_fixed_lines(value: String, font: Font, font_size: int, width: float, max_lines: int) -> Dictionary:
	var lines: Array[String] = []
	var current := ""
	var cut := false
	var words := value.replace("\n", " ").split(" ", false)
	for word_value in words:
		var word := String(word_value)
		var candidate := word if current.is_empty() else current + " " + word
		if font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size).x <= width:
			current = candidate
			continue
		if not current.is_empty():
			lines.append(current)
			current = word
			if lines.size() >= max_lines:
				lines[lines.size() - 1] = _ellipsize_line(lines[lines.size() - 1], font, font_size, width)
				cut = true
				break
		else:
			current = _ellipsize_line(word, font, font_size, width)
			cut = true
			break
	if not cut and not current.is_empty():
		if lines.size() < max_lines:
			lines.append(current)
		else:
			lines[lines.size() - 1] = _ellipsize_line(lines[lines.size() - 1], font, font_size, width)
			cut = true
	return {"text": "\n".join(lines), "cut": cut}

func _ellipsize_line(value: String, font: Font, font_size: int, width: float) -> String:
	var candidate := value.strip_edges()
	while not candidate.is_empty() and font.get_string_size(candidate + "...", HORIZONTAL_ALIGNMENT_CENTER, -1, font_size).x > width:
		candidate = candidate.substr(0, candidate.length() - 1).strip_edges()
	return candidate + "..."

func _text_fits_fixed_rect(
		label: Label, rect: Rect2, font: Font, font_size: int,
		multiline: bool, max_lines: int
	) -> bool:
	var measured := font.get_multiline_string_size(
		label.text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size,
		float(label.get_theme_constant("line_spacing"))
	) if multiline else font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	if measured.x > rect.size.x or measured.y > rect.size.y:
		return false
	if multiline and max_lines > 0:
		var line_height := maxf(1.0, font.get_height(font_size) + float(label.get_theme_constant("line_spacing")))
		if ceilf(measured.y / line_height) > max_lines:
			return false
	return true

func _fit_label_to_current_size(label: Label, max_font: int, min_font: int, multiline: bool, outline_size: int) -> bool:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if multiline else TextServer.AUTOWRAP_OFF
	label.clip_text = false
	label.add_theme_constant_override("outline_size", roundi(outline_size * _layout_scale))
	var font := label.get_theme_font("font")
	var maximum := maxi(1, roundi(max_font * _layout_scale))
	var minimum := maxi(1, roundi(min_font * _layout_scale))
	for font_size in range(maximum, minimum - 1, -1):
		label.add_theme_font_size_override("font_size", font_size)
		var measured := font.get_multiline_string_size(
			label.text, label.horizontal_alignment, label.size.x, font_size,
			float(label.get_theme_constant("line_spacing"))
		) if multiline else font.get_string_size(
			label.text, label.horizontal_alignment, -1, font_size
		)
		if measured.x <= label.size.x and measured.y <= label.size.y:
			return true
	return false

func _on_button_mouse_entered(button: TextureButton) -> void:
	if not how_open or button == overlay_close:
		button.grab_focus()
		_apply_button_feedback(button, true)

func _on_button_mouse_exited(button: TextureButton) -> void:
	_apply_button_feedback(button, button.has_focus())

func _on_button_focus_entered(button: TextureButton) -> void:
	_apply_button_feedback(button, true)

func _on_button_focus_exited(button: TextureButton) -> void:
	_apply_button_feedback(button, false)

func _on_button_down(button: TextureButton) -> void:
	_tween_button(button, Vector2(0.97, 0.97), Color(1.0, 1.0, 1.0))

func _on_button_up(button: TextureButton) -> void:
	_apply_button_feedback(button, button.has_focus())

func _apply_button_feedback(button: TextureButton, active: bool) -> void:
	_tween_button(button, Vector2(1.03, 1.03) if active else Vector2.ONE,
		Color(1.15, 1.10, 0.90) if active else Color.WHITE)

func _tween_button(button: TextureButton, target_scale: Vector2, target_modulate: Color) -> void:
	var tween := create_tween()
	tween.tween_property(button, "scale", target_scale, 0.1)
	tween.parallel().tween_property(button, "modulate", target_modulate, 0.1)

func open_how() -> void:
	if how_open:
		return
	how_open = true
	if _level_id == "floor_3":
		_refresh_floor3_how_content()
	else:
		_fill_how_row_text()
	_overlay_closing = false
	card.visible = false
	buttons.visible = false
	overlay.visible = true
	overlay_panel.modulate.a = 0.0
	overlay_close.modulate.a = 0.0
	if _overlay_tween != null and _overlay_tween.is_valid():
		_overlay_tween.kill()
	_overlay_tween = create_tween()
	_overlay_tween.tween_property(overlay_panel, "modulate:a", 1.0, 0.2)
	_overlay_tween.parallel().tween_property(overlay_close, "modulate:a", 1.0, 0.2)
	overlay_close.grab_focus.call_deferred()
	UIDiagnostics.debug_log("FLOW: Training Briefing -> How to Play")
	call_deferred("_check_how_open_state")
	call_deferred("_prepare_open_layout")

func close_how(from_input: bool = false) -> void:
	if not how_open or _overlay_closing:
		return
	_overlay_closing = true
	if from_input:
		AudioManager.play_ui_sound("ui_back")
	if _overlay_tween != null and _overlay_tween.is_valid():
		_overlay_tween.kill()
	_overlay_tween = create_tween()
	_overlay_tween.tween_property(overlay_panel, "modulate:a", 0.0, 0.15)
	_overlay_tween.parallel().tween_property(overlay_close, "modulate:a", 0.0, 0.15)
	_overlay_tween.tween_callback(func():
		how_open = false
		_overlay_closing = false
		overlay.visible = false
		overlay_panel.modulate = Color.WHITE
		overlay_close.modulate = Color.WHITE
		card.visible = true
		buttons.visible = true
		how_button.grab_focus.call_deferred()
	)
	UIDiagnostics.debug_log("FLOW: How to Play -> Training Briefing")

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_inside_tree():
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key_event := event as InputEventKey
	var viewport := get_viewport()
	if challenge_overlay_open:
		if key_event.is_action_pressed("ui_cancel") or key_event.keycode == KEY_ESCAPE:
			if is_instance_valid(challenge_overlay):
				challenge_overlay.close_overlay()
			if viewport:
				viewport.set_input_as_handled()
		return
	if how_open:
		if key_event.is_action_pressed("ui_cancel") or key_event.keycode == KEY_ESCAPE:
			close_how(true)
		if viewport:
			viewport.set_input_as_handled()
	elif key_event.keycode == KEY_F3:
		debug_rects = not debug_rects
		queue_redraw()
		if viewport:
			viewport.set_input_as_handled()
	elif key_event.keycode == KEY_ESCAPE:
		_back(true)
		if viewport:
			viewport.set_input_as_handled()
	elif key_event.is_action_pressed("ui_cancel"):
		_back(true)
		if viewport:
			viewport.set_input_as_handled()
	elif not how_open and key_event.is_action_pressed("ui_accept") and how_button.has_focus():
		open_how()
		if viewport:
			viewport.set_input_as_handled()
	elif not how_open and key_event.keycode in [KEY_LEFT, KEY_A] and start_button.has_focus():
		how_button.grab_focus()
	elif not how_open and key_event.keycode in [KEY_RIGHT, KEY_D] and how_button.has_focus():
		start_button.grab_focus()
	elif not how_open and key_event.keycode in [KEY_DOWN, KEY_S]:
		back_button.grab_focus()
	elif not how_open and key_event.keycode in [KEY_UP, KEY_W]:
		start_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if _level_id != "floor_3" or not how_open or _overlay_closing:
		return
	if event is InputEventMouseButton and event.pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT \
			and not overlay_panel.get_global_rect().has_point(get_global_mouse_position()):
		AudioManager.play_ui_sound("ui_back")
		close_how()
		get_viewport().set_input_as_handled()

func _back(from_input: bool = false) -> void:
	if how_open:
		close_how(from_input)
		return
	if from_input:
		AudioManager.play_ui_sound("ui_back")
	set_process_unhandled_key_input(false)
	back_requested.emit()

func _start_training() -> void:
	if how_open:
		return
	if not _start_scene_available or not ResourceLoader.exists(_start_scene_path):
		var start_label := start_button.get_node_or_null("Label") as Label
		set_text(start_label, "COMING SOON", "StartClimbing/Label")
		UIDiagnostics.debug_log("BRIEFING START UNAVAILABLE %s scene=%s" % [_level_id, _start_scene_path])
		return
	for button in [how_button, start_button, back_button]:
		button.disabled = true
	set_process_unhandled_key_input(false)
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.3)
	fade.tween_callback(func():
		if ResourceLoader.exists(_start_scene_path):
			start_training.emit()
		else:
			for button in [how_button, start_button, back_button]:
				button.disabled = false
			modulate.a = 1.0
			_start_scene_available = false
			var start_label := start_button.get_node_or_null("Label") as Label
			set_text(start_label, "COMING SOON", "StartClimbing/Label")
			push_warning("Briefing level scene is unavailable: " + _start_scene_path)
	)

func _print_scene_tree() -> void:
	UIDiagnostics.debug_log("BRIEFING FULL SCENE TREE (from get_tree().root):")
	var covering_nodes: Array[Dictionary] = []
	var tree_order := [0]
	_print_node_tree(get_tree().root, 0, covering_nodes, tree_order)
	var topmost: Dictionary = {}
	for entry in covering_nodes:
		if not entry["visible"]:
			continue
		if topmost.is_empty() or _drawn_after(entry, topmost):
			topmost = entry
	if topmost.is_empty():
		UIDiagnostics.debug_log("TOPMOST FULL-SCREEN DRAWABLE: <none>")
	else:
		UIDiagnostics.debug_log("TOPMOST FULL-SCREEN DRAWABLE: %s type=%s layer=%d z_index=%d color=%s" % [
			topmost["path"], topmost["type"], topmost["layer"], topmost["z_index"],
			str(topmost["color"])
		])

func _report_layout(layout_revision: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	if layout_revision != _layout_revision \
		or not get_viewport_rect().size.is_equal_approx(_layout_viewport):
		return
	if challenge_overlay_open:
		return
	_print_scene_tree()
	_print_background_details()
	_print_card_texture_details()
	_print_layout()
	if overlay.visible:
		_print_how_layout()
	_run_layout_checks()
	if overlay.visible:
		_check_how_layout()

func _print_how_layout() -> void:
	if _level_id == "floor_3" and _floor3_how_ready:
		var floor3_row_height_total := 0.0
		for row in _floor3_how_rows:
			floor3_row_height_total += row.size.y
		var floor3_stack_height := floor3_row_height_total + float(maxi(0, _floor3_how_rows.size() - 1)) * roundi(10.0 * _layout_scale)
		var floor3_interior_height := overlay_panel.size.y * HOW_INNER_RECT.size.y
		UIDiagnostics.debug_log("HOW Floor3 rows_received=%d rows_built=%d rows_total=%.1f row_stack=%.1f purple_interior_height=%.1f content=%s scroll=%s title=%s" % [
			FLOOR3_HOW_TO_ROWS.size(), _floor3_how_rows.size(),
			floor3_row_height_total, floor3_stack_height, floor3_interior_height,
			_rect_string(_floor3_how_content.get_global_rect()),
			_rect_string(_floor3_how_scroll.get_global_rect()),
			_rect_string(how_title.get_global_rect())
		])
		for index in range(_floor3_how_rows.size()):
			var row := _floor3_how_rows[index]
			_print_floor3_node_report(row)
			for cap in _floor3_how_key_columns[index].get_children():
				_print_floor3_node_report(cap)
				_print_floor3_node_report(cap.get_node("Label"))
			_print_floor3_node_report(_floor3_how_descriptions[index])
		_print_floor3_node_report(_floor3_how_explanation)
		return
	var row_heights := 0.0
	for row in _how_rows:
		row_heights += row.size.y
	var row_stack_height := row_heights + float(maxi(0, _how_rows.size() - 1)) * roundi(10.0 * _layout_scale)
	var purple_height := overlay_panel.size.y * HOW_INNER_RECT.size.y
	UIDiagnostics.debug_log("HOW STANDARD rows=%d rows_total=%.1f row_stack=%.1f purple_interior_height=%.1f content=%s scroll=%s" % [
		_how_rows.size(), row_heights, row_stack_height, purple_height,
		_rect_string(_standard_how_margin.get_global_rect()),
		_rect_string(_standard_how_scroll.get_global_rect())
	])
	UIDiagnostics.debug_log("HOW PANEL Card=%s Panel=%s Title=%s List=%s Tip=%s Close=%s" % [
		_rect_string(card.get_global_rect()), _rect_string(overlay_panel.get_global_rect()),
		_rect_string(how_title.get_global_rect()), _rect_string(how_list.get_global_rect()),
		_rect_string(how_tip.get_global_rect()), _rect_string(overlay_close.get_global_rect())
	])
	for index in range(_how_rows.size()):
		var row := _how_rows[index]
		_print_how_control(row)
		var key_column := _how_key_columns[index]
		for key_cap in key_column.get_children():
			var cap := key_cap as PanelContainer
			var key_label := cap.get_node("Label") as Label
			_print_how_control(cap)
			_print_how_control(key_label)
		_print_how_control(_how_descriptions[index])
	_print_how_control(how_tip)
	_print_how_control(overlay_close)

func _print_how_control(control: Control) -> void:
	UIDiagnostics.debug_log("HOW NODE path=%s parent=%s pos=%s size=%s min=%s flags=%d anchors=(%.3f,%.3f,%.3f,%.3f) visible=%s" % [
		str(control.get_path()), control.get_parent().name if control.get_parent() != null else "<none>",
		str(control.position), str(control.size), str(control.custom_minimum_size),
		control.size_flags_horizontal | control.size_flags_vertical,
		control.anchor_left, control.anchor_top, control.anchor_right, control.anchor_bottom,
		str(control.is_visible_in_tree())
	])

func _print_floor3_node_report(node: Control) -> void:
	UIDiagnostics.debug_log("HOW NODE path=%s parent=%s visible=%s alpha=%.3f position=%s size=%s min=%s flags=%d anchors=(%.3f,%.3f,%.3f,%.3f) z=%d" % [
		str(node.get_path()), node.get_parent().name if node.get_parent() != null else "<none>",
		str(node.is_visible_in_tree()), node.modulate.a, str(node.position), str(node.size),
		str(node.custom_minimum_size), node.size_flags_horizontal | node.size_flags_vertical,
		node.anchor_left, node.anchor_top, node.anchor_right, node.anchor_bottom,
		node.z_index
	])

func _check_how_layout() -> void:
	if _level_id == "floor_3" and _floor3_how_ready:
		for index in range(_floor3_how_rows.size()):
			var row_rect := _floor3_how_rows[index].get_global_rect()
			if row_rect.size.x <= 0.0 or row_rect.size.y + 1.0 < 56.0 * _layout_scale:
				push_warning("HOW WARN Floor 3 row has insufficient size: " + str(_floor3_how_rows[index].get_path()))
			for cap in _floor3_how_key_columns[index].get_children():
				if (cap as Control).size.x < 48.0 * _layout_scale or (cap as Control).size.y < 48.0 * _layout_scale:
					push_warning("HOW WARN Floor 3 keycap has insufficient size: " + str(cap.get_path()))
		return
	if is_instance_valid(_standard_how_scroll):
		for row in _how_rows:
			if row.size.x <= 0.0 or row.size.y + 1.0 < 56.0 * _layout_scale:
				push_warning("HOW WARN row has insufficient size: " + str(row.get_path()))
		for key_column in _how_key_columns:
			for cap in key_column.get_children():
				if (cap as Control).size.x < 48.0 * _layout_scale \
						or (cap as Control).size.y < 48.0 * _layout_scale:
					push_warning("HOW WARN keycap has insufficient size: " + str(cap.get_path()))
		if not overlay_close.is_visible_in_tree() or overlay_close.size.x <= 0.0 or overlay_close.size.y <= 0.0:
			push_warning("HOW WARN Close button is not visible or has zero size")
		return
	var inner_rect := _relative_rect(HOW_INNER_RECT, overlay_panel.size)
	inner_rect.position += overlay_panel.global_position
	var text_labels: Array[Label] = [how_title, how_tip]
	text_labels.append_array(_how_descriptions)
	for row in _how_rows:
		for key_cap in (row.get_node("KeyCaps") as HBoxContainer).get_children():
			text_labels.append((key_cap as PanelContainer).get_node("Label") as Label)
	for label in text_labels:
		if not _rect_contains(inner_rect, label.get_global_rect(), 1.0):
			push_warning("HOW WARN text outside inner panel: " + str(label.get_path()))
		if not _label_text_fits(label):
			push_warning("HOW WARN text larger than its rectangle: " + str(label.get_path()))
	for first_index in range(_how_rows.size()):
		for second_index in range(first_index + 1, _how_rows.size()):
			if _how_rows[first_index].get_global_rect().intersects(_how_rows[second_index].get_global_rect()):
				push_warning("HOW WARN rows overlap: %s and %s" % [
					_how_rows[first_index].name, _how_rows[second_index].name
				])
	if how_open and (card.visible or buttons.visible or card_art.is_visible_in_tree()
			or title_label.is_visible_in_tree() or intro_label.is_visible_in_tree()
			or goals.is_visible_in_tree() or how_button.is_visible_in_tree()
			or start_button.is_visible_in_tree() or back_button.is_visible_in_tree()):
		push_warning("HOW WARN briefing content or buttons remain visible while the panel is open")

func _check_how_open_state() -> void:
	await get_tree().process_frame
	if card.visible or buttons.visible or card_art.is_visible_in_tree() \
		or title_label.is_visible_in_tree() or intro_label.is_visible_in_tree() \
		or goals.is_visible_in_tree() or how_button.is_visible_in_tree() \
		or start_button.is_visible_in_tree() or back_button.is_visible_in_tree():
		push_warning("HOW WARN briefing content or buttons remain visible while the panel is open")

func _prepare_open_layout() -> void:
	await _fit_how_labels()
	_print_how_layout()
	_check_how_layout()

func _print_background_details() -> void:
	var exists := ResourceLoader.exists(BACKGROUND_PATH)
	var texture_path := background.texture.resource_path if background.texture != null else "<null>"
	var texture_size := background.texture.get_size() if background.texture != null else Vector2.ZERO
	var texture_sample := background.texture.get_image().get_pixelv(texture_size * 0.5) if background.texture != null else Color.TRANSPARENT
	var rect := background.get_global_rect()
	var viewport := get_viewport_rect().size
	UIDiagnostics.debug_log("BRIEFING ResourceLoader.exists(%s)=%s" % [BACKGROUND_PATH, str(exists)])
	UIDiagnostics.debug_log("BRIEFING Background type=%s texture=%s texture_size=%s sample=%s visible=%s alpha=%.2f global_rect=%s z_index=%d layer=%d parent=%s mouse_filter=%d clip_contents=%s" % [
		background.get_class(), texture_path,
		str(texture_size), str(texture_sample),
		str(background.is_visible_in_tree()), background.modulate.a,
		_rect_string(rect), background.z_index, background_layer.layer,
		background.get_parent().name if background.get_parent() != null else "<none>",
		background.mouse_filter, background.clip_contents
	])
	if not exists:
		_list_background_image_candidates("res://assets/ui")
		_list_background_image_candidates("res://assets")
	if get_child_count() == 0 or get_child(0) != background_layer \
		or background_layer.get_child_count() == 0 or background_layer.get_child(0) != background:
		push_warning("BRIEFING WARN BackgroundLayer/Background are not first in their expected parents")
	var expected_background_rect := Rect2(Vector2(-8.0, -8.0), viewport + Vector2(16.0, 16.0))
	if background_layer.layer != -10 or background_layer.follow_viewport_enabled \
		or background.texture == null or not background.visible \
		or not is_equal_approx(background.modulate.a, 1.0) \
		or not rect.position.is_equal_approx(expected_background_rect.position) \
		or not rect.size.is_equal_approx(expected_background_rect.size):
		push_warning("BRIEFING WARN Background settings are not configured as requested")
	else:
		UIDiagnostics.debug_log("BACKGROUND OK texture=%s rect=%s visible=true EDGE OK" % [texture_path, _rect_string(rect)])

func _list_background_image_candidates(directory_path: String) -> void:
	var directory := DirAccess.open(directory_path)
	if directory == null:
		push_warning("Could not scan image directory: " + directory_path)
		return
	directory.list_dir_begin()
	var entry := directory.get_next()
	while not entry.is_empty():
		if directory.current_is_dir():
			if not entry.begins_with("."):
				_list_background_image_candidates(directory_path.path_join(entry))
		elif entry.get_extension().to_lower() == "png":
			var filename := entry.to_lower()
			if filename.contains("bg") or filename.contains("background") \
				or filename.contains("sky") or filename.contains("brief"):
				var path := directory_path.path_join(entry)
				var image := Image.new()
				var error := image.load(ProjectSettings.globalize_path(path))
				UIDiagnostics.debug_log("BRIEFING IMAGE CANDIDATE path=%s size=%s error=%d" % [
					path, str(image.get_size()) if error == OK else "<unavailable>", error
				])
		entry = directory.get_next()
	directory.list_dir_end()

func _print_node_tree(node: Node, depth: int, covering_nodes: Array[Dictionary], tree_order: Array) -> void:
	var node_type := node.get_class()
	var visible_value := true
	var rect := Rect2()
	var has_rect := false
	var z_value := 0
	var layer_value := _canvas_layer_for(node)
	var alpha_text := "n/a"
	if node is CanvasItem:
		var canvas_item := node as CanvasItem
		visible_value = canvas_item.is_visible_in_tree()
		z_value = _global_z_index(canvas_item)
		alpha_text = "%.2f" % canvas_item.modulate.a
	if node is CanvasLayer:
		visible_value = (node as CanvasLayer).visible
		layer_value = (node as CanvasLayer).layer
	if node is Control:
		rect = (node as Control).get_global_rect()
		has_rect = true
	elif node is Window:
		rect = Rect2(Vector2.ZERO, (node as Window).size)
		has_rect = true
	elif node is Sprite2D and (node as Sprite2D).texture != null:
		var sprite := node as Sprite2D
		rect = _transformed_rect(sprite.get_global_transform_with_canvas(), sprite.get_rect())
		has_rect = true

	var screen := Rect2(Vector2.ZERO, get_viewport_rect().size)
	var coverage := _rect_coverage(rect, screen) if has_rect else 0.0
	var surface_color := _node_surface_color(node)
	var is_surface := node is ColorRect or node is Panel or node is TextureRect
	var is_large_control := node is Control and coverage > 0.8
	var marks: Array[String] = []
	if is_surface:
		marks.append("SURFACE")
	if is_large_control:
		marks.append("COVERS_%.0f%%" % (coverage * 100.0))
	if is_surface and surface_color.a > 0.8 \
		and surface_color.r < 0.16 and surface_color.g < 0.12 and surface_color.b < 0.28:
		marks.append("DARK_PURPLE")
	var mark_text := " [" + ", ".join(marks) + "]" if not marks.is_empty() else ""
	UIDiagnostics.debug_log("%s%s type=%s visible=%s global_rect=%s z_index=%d canvas_layer=%d modulate_alpha=%s%s" % [
		"  ".repeat(depth), node.name, node_type, str(visible_value),
		_rect_string(rect) if has_rect else "n/a", z_value, layer_value, alpha_text, mark_text
	])
	if is_large_control and is_surface and visible_value:
		covering_nodes.append({
			"path": str(node.get_path()),
			"type": node_type,
			"visible": visible_value,
			"layer": layer_value,
			"z_index": z_value,
			"order": tree_order[0],
			"color": surface_color
		})
	tree_order[0] += 1
	for child in node.get_children():
		_print_node_tree(child, depth + 1, covering_nodes, tree_order)

func _node_surface_color(node: Node) -> Color:
	if node is ColorRect:
		return (node as ColorRect).color
	if node is Panel:
		var style := (node as Panel).get_theme_stylebox("panel")
		if style is StyleBoxFlat:
			return (style as StyleBoxFlat).bg_color
	if node is TextureRect:
		return _texture_center_color((node as TextureRect).texture)
	return Color.TRANSPARENT

func _canvas_layer_for(node: Node) -> int:
	var current := node
	while current != null:
		if current is CanvasLayer:
			return (current as CanvasLayer).layer
		current = current.get_parent()
	return 0

func _global_z_index(item: CanvasItem) -> int:
	var total := 0
	var current: Node = item
	while current is CanvasItem:
		var canvas_item := current as CanvasItem
		if not canvas_item.z_as_relative:
			return canvas_item.z_index
		total += canvas_item.z_index
		current = current.get_parent()
	return total

func _rect_coverage(rect: Rect2, screen: Rect2) -> float:
	var intersection := rect.intersection(screen)
	if intersection.size.x <= 0.0 or intersection.size.y <= 0.0:
		return 0.0
	return intersection.size.x * intersection.size.y / maxf(1.0, screen.size.x * screen.size.y)

func _transformed_rect(transform: Transform2D, rect: Rect2) -> Rect2:
	var points := [
		transform * rect.position,
		transform * Vector2(rect.end.x, rect.position.y),
		transform * rect.end,
		transform * Vector2(rect.position.x, rect.end.y)
	]
	var min_point: Vector2 = points[0]
	var max_point: Vector2 = points[0]
	for point in points:
		min_point = min_point.min(point)
		max_point = max_point.max(point)
	return Rect2(min_point, max_point - min_point)

func _drawn_after(first: Dictionary, second: Dictionary) -> bool:
	if first["layer"] != second["layer"]:
		return first["layer"] > second["layer"]
	if first["z_index"] != second["z_index"]:
		return first["z_index"] > second["z_index"]
	return first["order"] > second["order"]

func _print_card_texture_details() -> void:
	var original := load(ORIGINAL_CARD_PATH) as Texture2D
	var cleaned := card_art.texture
	UIDiagnostics.debug_log("BRIEFING card texture old_size=%s new_size=%s" % [
		str(original.get_size()) if original != null else "<missing>",
		str(cleaned.get_size()) if cleaned != null else "<missing>"
	])
	var use_count := _count_texture_uses(self, CLEAN_CARD_PATH)
	UIDiagnostics.debug_log("BRIEFING cleaned card texture users=%d path=%s" % [use_count, CLEAN_CARD_PATH])
	if use_count != 2:
		push_warning("BRIEFING WARN cleaned card texture should be used by the briefing card and How to Play panel")

func _count_texture_uses(node: Node, texture_path: String) -> int:
	var count := 0
	if node is TextureRect:
		var texture := (node as TextureRect).texture
		if texture != null and texture.resource_path == texture_path:
			count += 1
	for child in node.get_children():
		count += _count_texture_uses(child, texture_path)
	return count

func _print_layout() -> void:
	UIDiagnostics.debug_log("BRIEFING Background rect=%s Vignette rect=%s" % [
		_rect_string(background.get_global_rect()), _rect_string(vignette.get_global_rect())
	])
	UIDiagnostics.debug_log("BRIEFING BUTTON_CREAM pixels=(81,62,577,122) fractions=%s PLATE_CREAM pixels=(61,38,332,102) fractions=%s" % [
		str(BUTTON_CREAM_RECT), str(PLATE_CREAM_RECT)
	])
	UIDiagnostics.debug_log("BRIEFING LAYOUT viewport=%s window=%s Card=%s display=%s CardArt=%s Safe=%s" % [
		str(get_viewport_rect().size), str(get_window().size), _rect_string(card.get_global_rect()),
		_rect_string(_to_display_rect(card.get_global_rect())), _rect_string(card_art.get_global_rect()),
		_rect_string(safe.get_global_rect())
	])
	UIDiagnostics.debug_log("BRIEFING TITLE_RECT=%s display=%s" % [
		_rect_string(title_label.get_global_rect()), _rect_string(_to_display_rect(title_label.get_global_rect()))
	])
	UIDiagnostics.debug_log("BRIEFING INTRO_RECT=%s display=%s text=%s" % [
		_rect_string(intro_label.get_global_rect()), _rect_string(_to_display_rect(intro_label.get_global_rect())),
		intro_label.text
	])
	UIDiagnostics.debug_log("BRIEFING GOALS_RECT=%s display=%s" % [
		_rect_string(goals.get_global_rect()), _rect_string(_to_display_rect(goals.get_global_rect()))
	])
	for goal in goals.get_children():
		UIDiagnostics.debug_log("BRIEFING %s Column=%s stretch_ratio=%.2f" % [
			goal.name, _rect_string(goal.get_global_rect()), goal.size_flags_stretch_ratio
		])
		var icon := goal.get_node("Icon") as TextureRect
		var plate := goal.get_node("Plate") as TextureRect
		var label := plate.get_node("Label") as Label
		var cream_center: Vector2 = plate.get_global_transform() * ((PLATE_CREAM_RECT.position + PLATE_CREAM_RECT.size * 0.5) * plate.size)
		var label_center: Vector2 = label.get_global_rect().get_center()
		var center_error: float = label_center.distance_to(cream_center)
		UIDiagnostics.debug_log("BRIEFING %s Icon=%s Plate=%s Label=%s cream_center=%s label_center=%s center_error=%.2f" % [
			goal.name, _rect_string(icon.get_global_rect()), _rect_string(plate.get_global_rect()),
			_rect_string(label.get_global_rect()), str(cream_center), str(label_center), center_error
		])
		UIDiagnostics.debug_log("BRIEFING %s display Icon=%s Plate=%s Label=%s" % [
			goal.name, _rect_string(_to_display_rect(icon.get_global_rect())),
			_rect_string(_to_display_rect(plate.get_global_rect())),
			_rect_string(_to_display_rect(label.get_global_rect()))
		])
		UIDiagnostics.debug_log("BRIEFING %s icon_texture=%s plate_width=%.1f text=%s" % [
			goal.name,
			icon.texture.resource_path if icon.texture != null else "<null>",
			plate.size.x, label.text
		])
		var plate_rect := Rect2(Vector2.ZERO, plate.size)
		var label_local_rect := Rect2(label.position, label.size)
		if not _rect_contains(plate_rect, label_local_rect, 1.0):
			push_warning("BRIEFING WARN goal label extends outside its fixed plate rectangle: " + str(label.get_path()))
		if icon.texture == null:
			push_warning("BRIEFING WARN goal icon texture is null: " + str(icon.get_path()))
		if plate.size.x > 270.0 * _layout_scale + 0.1:
			push_warning("BRIEFING WARN goal plate exceeds 270 px: " + str(plate.get_path()))
		if center_error > 2.0:
			push_warning("BRIEFING WARN goal label not centered in CREAM_RECT: " + str(label.get_path()))
	var gear_texture := load(ICON_PATHS[0]) as Texture2D
	var crystal_texture := load(ICON_PATHS[1]) as Texture2D
	var dash_texture := load(ICON_PATHS[2]) as Texture2D
	var plate_texture := load(PLATE_PATH) as Texture2D
	UIDiagnostics.debug_log("BRIEFING TEXTURE SIZES Plate=%s Gear=%s Crystal=%s Dash=%s" % [
		str(plate_texture.get_size()) if plate_texture != null else "<null>",
		str(gear_texture.get_size()) if gear_texture != null else "<null>",
		str(crystal_texture.get_size()) if crystal_texture != null else "<null>",
		str(dash_texture.get_size()) if dash_texture != null else "<null>"
	])
	UIDiagnostics.debug_log("BRIEFING BUTTON HowToPlay=%s StartClimbing=%s Back=%s" % [
		_rect_string(how_button.get_global_rect()), _rect_string(start_button.get_global_rect()),
		_rect_string(back_button.get_global_rect())
	])
	if is_challenge_floor() and is_instance_valid(challenges_button):
		UIDiagnostics.debug_log("BRIEFING BUTTON CHALLENGES=%s" % _rect_string(challenges_button.get_global_rect()))
	for button in [how_button, start_button, back_button]:
		var label := button.get_node("Label") as Label
		var geometry: Dictionary = _button_texture_geometry(button, button.texture_normal)
		var cream_center: Vector2 = button.get_global_transform() * geometry["cream_center"]
		# The visible text sits above the line-box center by the measured optical offset.
		var text_center := label.get_global_rect().get_center() \
			- Vector2(0.0, button.size.y * BUTTON_LABEL_Y_OFFSET)
		var center_error: float = text_center.distance_to(cream_center)
		UIDiagnostics.debug_log("BRIEFING BUTTON_LABEL %s text_center=%s cream_center=%s center_error=%.2f" % [
			button.name, str(text_center), str(cream_center), center_error
		])
		if center_error > 1.0:
			push_warning("BRIEFING WARN button text center differs from CREAM_RECT by more than 1 px: " + str(label.get_path()))
	UIDiagnostics.debug_log("BRIEFING BUTTON display HowToPlay=%s StartClimbing=%s Back=%s" % [
		_rect_string(_to_display_rect(how_button.get_global_rect())),
		_rect_string(_to_display_rect(start_button.get_global_rect())),
		_rect_string(_to_display_rect(back_button.get_global_rect()))
	])
	var back_bottom := back_button.get_global_rect().end.y
	UIDiagnostics.debug_log("BRIEFING total layout height=%.1f max=%.1f; Back bottom=%.1f screen_bottom=%.1f" % [
		back_bottom, get_viewport_rect().size.y - 56.0 * _layout_scale,
		back_bottom, get_viewport_rect().size.y
	])
	if back_bottom > get_viewport_rect().size.y - 32.0 * _layout_scale:
		push_warning("BRIEFING WARN Back is less than 32 px above the screen bottom")

func _run_layout_checks() -> void:
	var screen_rect := Rect2(Vector2.ZERO, get_viewport_rect().size)
	if not _rect_contains(background.get_global_rect(), screen_rect, 1.0):
		push_warning("BRIEFING WARN Background does not cover the full screen")
	for node in _all_nodes(self):
		if overlay.visible and (node == overlay or overlay.is_ancestor_of(node)):
			continue
		if node is Control and node != self:
			var control := node as Control
			if not control.is_visible_in_tree():
				continue
			if control.clip_contents:
				push_warning("BRIEFING WARN clip_contents=true: " + str(control.get_path()))
			if control.is_visible_in_tree() and control != background \
				and not _rect_contains(screen_rect, control.get_global_rect(), 1.0):
				push_warning("BRIEFING WARN element outside screen: " + str(control.get_path()))
			var parent_control := control.get_parent() as Control
			if parent_control != null and not _rect_contains(parent_control.get_global_rect(), control.get_global_rect(), 1.0):
				push_warning("BRIEFING WARN outside parent: %s parent=%s" % [control.get_path(), parent_control.get_path()])
			if control is Label:
				_check_label(control as Label)

	_check_visual_overlaps()
	for node in _all_nodes(self):
		if overlay.visible and (node == overlay or overlay.is_ancestor_of(node)):
			continue
		if not node is Control or node == self or node == background or node == card \
			or node == vignette or node == card_art or node == safe or node == goals \
			or node == get_node("ContentLayer/Buttons"):
			continue
		var control := node as Control
		if control.is_visible_in_tree() and not safe.is_ancestor_of(control) \
			and control.get_global_rect().intersects(card.get_global_rect()):
			push_warning("BRIEFING WARN node outside Safe is drawn over Card: " + str(control.get_path()))
	var inner_panel_rect := Rect2(
		card.global_position + card.size * Vector2(0.07, 0.17),
		card.size * Vector2(0.85, 0.69)
	)
	if not _rect_contains(inner_panel_rect, goals.get_global_rect(), 1.0):
		push_warning("BRIEFING WARN Goals are outside the Card inner panel")
	if not overlay.visible:
		_check_buttons_not_covered()

func _check_buttons_not_covered() -> void:
	if buttons.z_index < safe.z_index:
		push_warning("BRIEFING WARN Buttons draw below Safe content")
	for button in [how_button, start_button, back_button]:
		for node in _all_nodes(self):
			if node == button or button.is_ancestor_of(node) or node.is_ancestor_of(button) \
				or not node is Control or not node.is_visible_in_tree():
				continue
			if not (node is TextureRect or node is TextureButton or node is Label or node is Panel):
				continue
			var other_layer := _canvas_layer_for(node)
			var button_layer := _canvas_layer_for(button)
			if other_layer < button_layer or (
				other_layer == button_layer
				and _global_z_index(node as CanvasItem) <= _global_z_index(button)
			):
				continue
			if button.get_global_rect().intersects((node as Control).get_global_rect()):
				push_warning("BRIEFING WARN button may be covered by %s: %s" % [
					node.get_path(), button.get_path()
				])

func _check_visual_overlaps() -> void:
	var visual_nodes: Array[Control] = []
	for node in _all_nodes(self):
		if overlay.visible and (node == overlay or overlay.is_ancestor_of(node)):
			continue
		if not node is Control or not node.is_visible_in_tree():
			continue
		var control := node as Control
		if control == background or control == card_art or control == get_node("ContentLayer/Buttons") \
				or control == goals:
			continue
		if control is Label or control is TextureButton or control is TextureRect:
			visual_nodes.append(control)
	for first_index in range(visual_nodes.size()):
		for second_index in range(first_index + 1, visual_nodes.size()):
			var first := visual_nodes[first_index]
			var second := visual_nodes[second_index]
			if first.is_ancestor_of(second) or second.is_ancestor_of(first):
				continue
			var button_art_label_pair := is_instance_valid(challenges_button) \
				and first.get_parent() == challenges_button \
				and second.get_parent() == challenges_button \
				and ((first.name == "ButtonArt" and second.name == "Label") \
					or (first.name == "Label" and second.name == "ButtonArt"))
			if button_art_label_pair:
				continue
			if first.get_global_rect().intersects(second.get_global_rect()):
				push_warning("BRIEFING WARN overlapping elements: %s and %s" % [
					first.get_path(), second.get_path()
				])

func _check_label(label: Label) -> void:
	var color := label.get_theme_color("font_color")
	if label.text.strip_edges().is_empty():
		push_warning("BRIEFING WARN empty label: " + str(label.get_path()))
	if label.size.x <= 0.0 or label.size.y <= 0.0:
		push_warning("BRIEFING WARN zero-size label: " + str(label.get_path()))
	var backing_color := PANEL_PURPLE
	var parent := label.get_parent()
	if parent is TextureRect:
		backing_color = _texture_center_color((parent as TextureRect).texture)
	elif parent is TextureButton:
		backing_color = _texture_center_color((parent as TextureButton).texture_normal)
	elif label == title_label or label == intro_label:
		backing_color = _texture_center_color(card_art.texture)
	if color.is_equal_approx(backing_color):
		push_warning("BRIEFING WARN label color matches its backing: " + str(label.get_path()))
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	var measured: Vector2
	if label.autowrap_mode == TextServer.AUTOWRAP_OFF and not label.text.contains("\n"):
		measured = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	else:
		measured = font.get_multiline_string_size(
			label.text, HORIZONTAL_ALIGNMENT_CENTER, label.size.x, font_size,
			float(label.get_theme_constant("line_spacing"))
		)
	if measured.x > label.size.x + 1.0 or measured.y > label.size.y + 1.0:
		push_warning("BRIEFING WARN label text does not fit: %s text=%s rect=%s measured=%s" % [
			label.get_path(), label.text, str(label.size), str(measured)
		])

func _label_text_fits(label: Label) -> bool:
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	var measured := font.get_string_size(
		label.text, label.horizontal_alignment, -1, font_size
	) if label.autowrap_mode == TextServer.AUTOWRAP_OFF and not label.text.contains("\n") \
		else font.get_multiline_string_size(
			label.text, label.horizontal_alignment, label.size.x, font_size,
			float(label.get_theme_constant("line_spacing"))
		)
	return measured.x <= label.size.x + 1.0 and measured.y <= label.size.y + 1.0

func _texture_center_color(texture: Texture2D) -> Color:
	if texture == null:
		return PANEL_PURPLE
	var image := texture.get_image()
	if image == null or image.is_empty():
		return Color.TRANSPARENT
	return image.get_pixel(
		floori(float(image.get_width()) / 2.0),
		floori(float(image.get_height()) / 2.0)
	)

func _all_nodes(root: Node) -> Array[Node]:
	var result: Array[Node] = [root]
	for child in root.get_children():
		result.append_array(_all_nodes(child))
	return result

func _rect_contains(outer: Rect2, inner: Rect2, tolerance: float) -> bool:
	return inner.position.x >= outer.position.x - tolerance \
		and inner.position.y >= outer.position.y - tolerance \
		and inner.end.x <= outer.end.x + tolerance \
		and inner.end.y <= outer.end.y + tolerance

func _rect_string(rect: Rect2) -> String:
	return "(%.1f, %.1f, %.1f, %.1f)" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]

func _to_display_rect(rect: Rect2) -> Rect2:
	var viewport_size := get_viewport_rect().size
	if DisplayServer.get_name() == "headless" or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return rect
	var display_scale := Vector2(get_window().size) / viewport_size
	return Rect2(rect.position * display_scale, rect.size * display_scale)

func _draw() -> void:
	if not debug_rects:
		return
	for node in _all_nodes(self):
		if node is Control and node != self and node != background:
			var control := node as Control
			if control.is_visible_in_tree():
				var rect := control.get_global_rect()
				draw_rect(Rect2(rect.position - global_position, rect.size), Color.RED, false, 2.0)

func _capture_screenshot() -> void:
	if DisplayServer.get_name() == "headless":
		UIDiagnostics.debug_log("BRIEFING screenshot skipped: Godot headless renderer has no viewport texture")
		return
	await get_tree().create_timer(0.35).timeout
	await get_tree().process_frame
	await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		push_warning("BRIEFING WARN screenshot capture returned an empty image")
		return
	var error := image.save_png("user://briefing_check.png")
	if error == OK:
		UIDiagnostics.debug_log("BRIEFING screenshot saved: user://briefing_check.png")
	else:
		push_warning("BRIEFING WARN could not save screenshot, error=%d" % error)
