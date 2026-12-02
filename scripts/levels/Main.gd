@tool
extends Node2D

const BUTTONS := [
	{"text": "Climb the Tower", "color": "#FFC93C", "action": "climb"},
	{"text": "Workshop", "color": "#3A4666", "action": "workshop"},
	{"text": "Settings", "color": "#2D6CDF", "action": "settings"},
	{"text": "Quit", "color": "#E63946", "action": "quit"},
]
const LEVEL_MUSIC := {
	"training": "gameplay_theme",
	"floor_1": "gameplay_theme",
	"floor_2": "gameplay_theme",
	"floor_3": "gameplay_theme",
	"floor_4": "gameplay_theme",
	"floor_5": "gameplay_theme",
}
const FLOOR_BRIEFING_DATA := {
	"floor_1": {
		"title": "FLOOR 1: GEARWORKS BASE",
		"intro": "You're inside the tower now, and it's wonderfully noisy down here. The gears keep the beat, and the platforms follow it. Listen to the clock and climb with it.",
		"goals": [
			{"id": "reach_top", "label": "REACH THE TOP", "icon_path": "res://assets/images/world/CheckpointGear.png"},
			{"id": "collect_shards", "label": "COLLECT {n} SHARDS", "icon_path": "res://assets/images/ui/GoldenCrystalEmblem.png"},
			{"id": "finish_par", "label": "FINISH IN {par}", "icon_path": "res://assets/images/world/CheckpointGear.png"}
		]
	},
	"floor_2": {
		"title": "FLOOR 2: PENDULUM HALL",
		"intro": "The hall is quiet, but the pendulums are not. Some platforms move, and the blades swing in time with the clock. Watch their rhythm, and take a slower path if you need to.",
		"goals": [
			{"id": "reach_top", "label": "REACH THE TOP", "icon_path": "res://assets/images/world/CheckpointGear.png"},
			{"id": "dodge_blades", "label": "DODGE THE BLADES", "icon_path": "res://assets/images/ui/SpeedArrow.png"},
			{"id": "collect_shards", "label": "COLLECT {n} SHARDS", "icon_path": "res://assets/images/ui/GoldenCrystalEmblem.png"}
		]
	},
	"floor_3": {
		"title": "FLOOR 3: GALLERY OF GLASS",
		"intro": "Look at these windows! Here, light can mix. Blend two colors to stand on platforms that a single color can't reach.",
		"goals": [
			{"id": "use_all_blends", "label": "USE ALL BLENDS", "icon_path": "res://assets/images/world/CheckpointGear.png"},
			{"id": "use_switch_panes", "label": "USE SWITCH PANES", "icon_path": "res://assets/images/ui/SpeedArrow.png"},
			{"id": "collect_shards", "label": "COLLECT {n} SHARDS", "icon_path": "res://assets/images/ui/GoldenCrystalEmblem.png"}
		]
	},
	"floor_4": {
		"title": "FLOOR 4: CHIME CHAMBER",
		"intro": "Every chime sends out a shockwave, so move before the bell rings, not after. The glass here is old and cracks under your feet. Stay calm and keep your rhythm.",
		"goals": [
			{"id": "dodge_shockwaves", "label": "DODGE THE SHOCKWAVES", "icon_path": "res://assets/images/ui/SpeedArrow.png"},
			{"id": "keep_moving", "label": "KEEP MOVING", "icon_path": "res://assets/images/world/CheckpointGear.png"},
			{"id": "collect_shards", "label": "COLLECT {n} SHARDS", "icon_path": "res://assets/images/ui/GoldenCrystalEmblem.png"}
		]
	},
	"floor_5": {
		"title": "FLOOR 5: THE APEX DIAL",
		"intro": "This is it, the top of the tower. The Umbra is rising behind you, and it won't wait. Use everything you've learned and don't look down. The clock is counting on you, Lumi.",
		"goals": [
			{"id": "reach_apex_dial", "label": "REACH THE APEX DIAL", "icon_path": "res://assets/images/world/CheckpointGear.png"},
			{"id": "outrun_umbra", "label": "OUTRUN THE UMBRA", "icon_path": "res://assets/images/ui/SpeedArrow.png"},
			{"id": "collect_shards", "label": "COLLECT {n} SHARDS", "icon_path": "res://assets/images/ui/GoldenCrystalEmblem.png"}
		]
	}
}

const FLOOR_ORDER: Array[String] = ["training", "floor_1", "floor_2", "floor_3", "floor_4", "floor_5"]
const FLOOR_BUTTON_NAMES: Array[String] = ["Training", "Floor1", "Floor2", "Floor3", "Floor4", "Floor5"]
const FLOOR_TITLES: Array[String] = [
	"Winding Stairs",
	"Floor 1  ·  GEARWORKS BASE",
	"Floor 2  ·  PENDULUM HALL",
	"Floor 3  ·  GALLERY OF GLASS",
	"Floor 4  ·  CHIME CHAMBER",
	"Floor 5  ·  THE APEX DIAL",
]
const LOCKED_ROW_MODULATE := Color(0.58, 0.55, 0.55, 1.0)
const TOWER_LOCKED_ROW_MODULATE := Color(0.7, 0.7, 0.7, 1.0)

var current_screen: Node
var screen_name := "menu"
var menu_buttons: Array[Button] = []
var menu_button_glows: Array = []
var tower_map_root: Control
var tower_map_rows: Dictionary = {}
var pending_tower_unlocks: Array[int] = []
var _locked_next_requirement: Label
var _pause_quit_dialog: CanvasLayer
var selected_floor := "training"
var score := 0
var elapsed := 0.0
var best_chain := 0

func _ready() -> void:
	AudioManager.play_music(AudioManager.get_music("menu_theme"))
	if not PlayerData.floor_unlock_state_changed.is_connected(_on_floor_unlocked):
		PlayerData.floor_unlock_state_changed.connect(_on_floor_unlocked)
	load_menu()
	if OS.get_cmdline_user_args().has("--ui-dump-all"):
		call_deferred("_capture_ui_screens_for_diagnostics")

func _capture_ui_screens_for_diagnostics() -> void:
	show_settings()
	await get_tree().process_frame
	show_workshop()
	await get_tree().process_frame
	var leave_dialog := preload("res://scenes/ui/QuitConfirmation.tscn").instantiate() as CanvasLayer
	if leave_dialog != null:
		add_child(leave_dialog)
	else:
		push_error("UI diagnostics could not instantiate the Leave dialog")
	await get_tree().process_frame
	if is_instance_valid(leave_dialog):
		leave_dialog.queue_free()
	await get_tree().process_frame
	get_tree().quit()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F7 and screen_name == "tower_map" and OS.is_debug_build():
			var unlock_debug := not PlayerData.debug_unlock_all_session
			PlayerData.set_debug_unlock_all_for_session(unlock_debug)
			_show_tower_debug_message("All floors unlocked (debug)" if unlock_debug else "Debug unlock off", unlock_debug)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_F8 and screen_name == "tower_map" and OS.is_debug_build():
			PlayerData.reset_floor_progress()
			pending_tower_unlocks.clear()
			show_tower_map()
			_show_tower_debug_message("Progress reset")
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE:
			if screen_name != "training" and screen_name != "menu":
				load_menu()

func clear_screen() -> void:
	if is_instance_valid(current_screen):
		remove_child(current_screen)
		current_screen.queue_free()
	current_screen = null

func set_screen(node: Node, name: String) -> void:
	clear_screen()
	current_screen = node
	screen_name = name
	add_child(node)
	ButtonClickAnimation.register(node)
	if name == "training":
		var level := node as TrainingLevel
		var level_music := level.music
		if level_music == null:
			level_music = AudioManager.get_music(String(LEVEL_MUSIC.get(level.level_id, "gameplay_theme")))
		AudioManager.play_music(level_music)
	elif name in ["menu", "settings", "controls", "workshop", "tower_map", "briefing", "ending"]:
		AudioManager.play_music(AudioManager.get_music("menu_theme"))

func load_menu() -> void:
	AudioManager.play_music(AudioManager.get_music("menu_theme"))
	var root: Control
	if current_screen == null and has_node("MainMenu"):
		root = get_node("MainMenu") as Control
		current_screen = root
		screen_name = "menu"
	else:
		root = preload("res://scenes/ui/MainMenu.tscn").instantiate() as Control
		set_screen(root, "menu")
	ButtonClickAnimation.register(root)
	var button_list := root.get_node("MenuPanel/ButtonList") as Control
	menu_buttons.clear()
	menu_button_glows.clear()
	for i in range(BUTTONS.size()):
		var info: Dictionary = BUTTONS[i]
		var action := String(info["action"])
		var button := button_list.get_child(i) as Button
		var button_color := Color(String(info["color"]))
		var background := button.get_node("Background") as ColorRect
		background.color = button_color
		var title := button.get_node("Title") as Label
		title.text = String(info["text"])
		var subtitle := button.get_node("Subtitle") as Label
		subtitle.text = "Spend Shards on cosmetics" if action == "workshop" else ""
		(button.get_node("LockIcon") as Control).visible = false
		button.set_meta("ui_sfx", "")
		var highlight := button.get_node("Highlight") as ColorRect
		var highlight_color := highlight.color
		highlight_color.a = 0.35 if action == "climb" else 0.18
		highlight.color = highlight_color
		menu_button_glows.append([button.get_node("FocusGlow") as Control])
		if not Engine.is_editor_hint():
			button.mouse_entered.connect(button.grab_focus)
			button.focus_entered.connect(_on_menu_button_focused.bind(i, false))
			if button is AnimatedButton:
				(button as AnimatedButton).action_requested.connect(_on_menu_action.bind(action))
			else:
				button.pressed.connect(_on_menu_action.bind(action))
		menu_buttons.append(button)
	var menu_button_count := menu_buttons.size()
	for i in range(menu_button_count):
		var button := menu_buttons[i]
		button.focus_neighbor_top = button.get_path_to(menu_buttons[(i - 1 + menu_button_count) % menu_button_count])
		button.focus_neighbor_bottom = button.get_path_to(menu_buttons[(i + 1) % menu_button_count])
	button_list.queue_sort()
	if not Engine.is_editor_hint():
		call_deferred("_start_menu_button_entrance", root)

func _start_menu_button_entrance(menu_root: Control) -> void:
	await get_tree().process_frame
	if not is_instance_valid(menu_root) or not menu_root.is_inside_tree() or current_screen != menu_root:
		return
	var button_list := menu_root.get_node_or_null("MenuPanel/ButtonList") as VBoxContainer
	if button_list == null:
		push_error("Main Menu is missing MenuPanel/ButtonList; menu entrance was skipped.")
		return
	button_list.queue_sort()
	await get_tree().process_frame
	if not is_instance_valid(menu_root) or not menu_root.is_inside_tree() or current_screen != menu_root:
		return
	for i in range(mini(menu_buttons.size(), button_list.get_child_count())):
		var button := menu_buttons[i] as AnimatedButton
		if button != null:
			button.play_entrance(float(i) * 0.08)

func _on_menu_action(action: String) -> void:
	match action:
		"climb":
			show_tower_map()
		"workshop":
			show_workshop()
		"settings":
			show_settings()
		"quit":
			PlayerData.save()
			get_tree().quit()
		_:
			pass

func _on_menu_button_focused(index: int, is_locked: bool) -> void:
	for button_glows in menu_button_glows:
		for glow in button_glows:
			glow.visible = false
	for glow in menu_button_glows[index]:
		glow.visible = true
	if is_locked:
		_shake_menu_button(index)

func _shake_menu_button(index: int) -> void:
	if index < 0 or index >= menu_buttons.size():
		return
	var button := menu_buttons[index]
	var original_x := button.position.x
	var tween := create_tween()
	for offset in [4.0, -4.0, 2.0, 0.0]:
		tween.tween_property(button, "position:x", original_x + offset, 0.035)

func show_tower_map() -> void:
	var tower_scene := load("res://scenes/ui/TowerMap.tscn") as PackedScene
	if tower_scene == null:
		push_error("Missing Tower Map scene: res://scenes/ui/TowerMap.tscn")
		load_menu()
		return
	var root := tower_scene.instantiate() as Control
	if not is_instance_valid(root):
		push_error("Could not instantiate Tower Map scene")
		load_menu()
		return
	set_screen(root, "tower_map")

	var floors := [
		["training", "Winding Stairs"],
		["floor_1", "Floor 1  ·  GEARWORKS BASE"],
		["floor_2", "Floor 2  ·  PENDULUM HALL"],
		["floor_3", "Floor 3  ·  GALLERY OF GLASS"],
		["floor_4", "Floor 4  ·  CHIME CHAMBER"],
		["floor_5", "Floor 5  ·  THE APEX DIAL"],
	]
	var button_names := ["Training", "Floor1", "Floor2", "Floor3", "Floor4", "Floor5"]
	tower_map_root = root
	tower_map_rows.clear()
	for i in range(floors.size()):
		var floor_data: Array = floors[i]
		var id := String(floor_data[0])
		var button := root.get_node_or_null("FloorButtons/" + button_names[i]) as Button
		if not is_instance_valid(button):
			push_error("Tower Map is missing floor row '%s'." % button_names[i])
			continue
		button.text = String(floor_data[1])
		button.set_meta("floor_display_text", button.text)
		button.add_theme_font_size_override("font_size", 15)
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.set_meta("floor_id", id)
		button.set_meta("ui_sfx", "")
		button.pressed.connect(_on_tower_floor_pressed.bind(id))
		var requirement := _get_or_create_tower_requirement(button)
		var floor_name := _get_or_create_tower_name(button)
		var lock_icon := _get_or_create_tower_lock_icon(button)
		var challenge_icons := button.get_node_or_null("ChallengeIcons") as Control
		tower_map_rows[id] = {
			"button": button,
			"requirement": requirement,
			"floor_name": floor_name,
			"lock_icon": lock_icon,
			"challenge_icons": challenge_icons,
		}
		if id != "training":
			_add_floor_challenge_icons(button, id)
	_refresh_tower_map_rows()
	for unlocked_index in pending_tower_unlocks:
		var unlocked_id := _floor_id_for_index(unlocked_index)
		var unlocked_row: Dictionary = tower_map_rows.get(unlocked_id, {})
		if not PhaseClock.reduced_flashing and not unlocked_row.is_empty():
			_animate_tower_row_unlock(unlocked_row)
	pending_tower_unlocks.clear()
	if OS.is_debug_build():
		_print_tower_unlock_diagnostics()
		call_deferred("_print_tower_map_layout")
	if OS.is_debug_build() and PlayerData.debug_unlock_all_session:
		_show_tower_debug_message("All floors unlocked (debug)", false)
	var back := root.get_node("Back") as Button
	back.pressed.connect(load_menu)
	call_deferred("_focus_first_uncompleted_tower_floor", root)

func _get_or_create_tower_requirement(button: Button) -> Label:
	var requirement := button.get_node_or_null("UnlockRequirement") as Label
	if is_instance_valid(requirement):
		return requirement
	requirement = Label.new()
	requirement.name = "UnlockRequirement"
	requirement.anchor_left = 0.13
	requirement.anchor_right = 0.94
	requirement.anchor_top = 0.5
	requirement.anchor_bottom = 0.5
	requirement.offset_left = 0.0
	requirement.offset_right = 0.0
	requirement.offset_top = 8.0
	requirement.offset_bottom = 32.0
	requirement.mouse_filter = Control.MOUSE_FILTER_IGNORE
	requirement.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	requirement.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	requirement.autowrap_mode = TextServer.AUTOWRAP_OFF
	requirement.clip_text = true
	requirement.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	requirement.add_theme_font_size_override("font_size", 14)
	requirement.add_theme_color_override("font_color", Color("#F8E4AC"))
	requirement.add_theme_color_override("font_outline_color", Color("#24172E"))
	requirement.add_theme_constant_override("outline_size", 2)
	requirement.visible = false
	button.add_child(requirement)
	return requirement

func _get_or_create_tower_name(button: Button) -> Label:
	var floor_name := button.get_node_or_null("FloorName") as Label
	if is_instance_valid(floor_name):
		return floor_name
	floor_name = Label.new()
	floor_name.name = "FloorName"
	floor_name.anchor_left = 0.13
	floor_name.anchor_right = 0.94
	floor_name.anchor_top = 0.5
	floor_name.anchor_bottom = 0.5
	floor_name.offset_left = 0.0
	floor_name.offset_right = 0.0
	floor_name.offset_top = -24.0
	floor_name.offset_bottom = 2.0
	floor_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	floor_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	floor_name.clip_text = true
	floor_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	floor_name.add_theme_font_size_override("font_size", 14)
	floor_name.add_theme_color_override("font_color", Color("#442B13"))
	floor_name.visible = false
	button.add_child(floor_name)
	return floor_name

func _get_or_create_tower_lock_icon(button: Button) -> Control:
	var lock_icon := button.get_node_or_null("UnlockPadlock") as Control
	if is_instance_valid(lock_icon):
		return lock_icon
	lock_icon = Control.new()
	lock_icon.name = "UnlockPadlock"
	lock_icon.anchor_left = 0.148
	lock_icon.anchor_right = 0.211
	lock_icon.anchor_top = 0.5
	lock_icon.anchor_bottom = 0.5
	lock_icon.offset_left = 2.0
	lock_icon.offset_right = -2.0
	lock_icon.offset_top = -15.0
	lock_icon.offset_bottom = 15.0
	lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_icon.visible = false
	var shackle := Panel.new()
	shackle.name = "Shackle"
	shackle.position = Vector2(7.0, 1.0)
	shackle.size = Vector2(16.0, 17.0)
	shackle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shackle_style := StyleBoxFlat.new()
	shackle_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	shackle_style.border_color = Color("#4A3015")
	shackle_style.border_width_left = 1
	shackle_style.border_width_top = 1
	shackle_style.border_width_right = 1
	shackle_style.corner_radius_top_left = 6
	shackle_style.corner_radius_top_right = 6
	shackle.add_theme_stylebox_override("panel", shackle_style)
	lock_icon.add_child(shackle)
	var body := Panel.new()
	body.name = "Body"
	body.position = Vector2(3.0, 12.0)
	body.size = Vector2(24.0, 17.0)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var body_style := StyleBoxFlat.new()
	body_style.bg_color = Color("#E5AE35")
	body_style.border_color = Color("#4A3015")
	body_style.set_border_width_all(1)
	body_style.corner_radius_top_left = 2
	body_style.corner_radius_top_right = 2
	body_style.corner_radius_bottom_left = 2
	body_style.corner_radius_bottom_right = 2
	body.add_theme_stylebox_override("panel", body_style)
	lock_icon.add_child(body)
	button.add_child(lock_icon)
	return lock_icon

func _refresh_tower_map_rows() -> void:
	for floor_id_variant in tower_map_rows:
		var floor_id := String(floor_id_variant)
		var row: Dictionary = tower_map_rows[floor_id_variant]
		var button := row.get("button") as Button
		var requirement := row.get("requirement") as Label
		var floor_name := row.get("floor_name") as Label
		var lock_icon := row.get("lock_icon") as Control
		if not is_instance_valid(button):
			continue
		var floor_index := PlayerData.get_floor_index(floor_id)
		var unlocked := PlayerData.is_floor_unlocked(floor_index)
		button.disabled = false
		button.focus_mode = Control.FOCUS_ALL if unlocked else Control.FOCUS_NONE
		if not unlocked:
			button.release_focus()
		button.modulate = Color.WHITE
		button.self_modulate = Color.WHITE if unlocked else TOWER_LOCKED_ROW_MODULATE
		button.scale = Vector2.ONE
		button.set_meta("floor_locked", not unlocked)
		button.set_meta("ui_sfx", "" if unlocked else "none")
		button.add_theme_color_override("font_color", Color("#442B13"))
		button.text = String(button.get_meta("floor_display_text", button.text)) if unlocked else ""
		var badge := button.get_node_or_null("LockBadge") as Label
		if is_instance_valid(badge):
			badge.visible = false
		if is_instance_valid(requirement):
			requirement.text = _get_tower_unlock_requirement(floor_index)
			requirement.visible = not unlocked
			requirement.modulate = Color.WHITE
			requirement.self_modulate = Color.WHITE
		if is_instance_valid(floor_name):
			floor_name.text = String(button.get_meta("floor_display_text", ""))
			floor_name.visible = not unlocked
			floor_name.modulate = Color.WHITE if unlocked else TOWER_LOCKED_ROW_MODULATE
		if is_instance_valid(lock_icon):
			lock_icon.visible = not unlocked
			lock_icon.modulate = Color.WHITE
			lock_icon.self_modulate = Color.WHITE
		var challenge_icons := row.get("challenge_icons") as Control
		if is_instance_valid(challenge_icons):
			challenge_icons.visible = floor_id != "training" and unlocked
			challenge_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
			challenge_icons.anchor_left = 0.82
			challenge_icons.anchor_right = 0.95
			challenge_icons.anchor_top = 0.5
			challenge_icons.anchor_bottom = 0.5
			challenge_icons.offset_left = 0.0
			challenge_icons.offset_right = 0.0
			challenge_icons.offset_top = -13.0
			challenge_icons.offset_bottom = 13.0
			for icon_child in challenge_icons.get_children():
				if icon_child is Control:
					(icon_child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE

func _get_tower_unlock_requirement(floor_index: int) -> String:
	return PlayerData.get_unlock_requirement_text(floor_index)

func _print_tower_unlock_diagnostics() -> void:
	UIDiagnostics.debug_log("TOWER_MAP_FALLBACK enabled=%s floors=%s" % [
		str(PlayerData.completion_fallback), ",".join(PlayerData.get_fallback_floors())
	])
	for floor_index in range(PlayerData.FLOOR_UNLOCK_RULES.size()):
		UIDiagnostics.debug_log("TOWER_MAP_LOCK %s" % JSON.stringify(PlayerData.get_floor_unlock_diagnostic(floor_index)))

func _show_tower_debug_message(message: String, short_duration: bool = true) -> void:
	if not is_instance_valid(tower_map_root):
		return
	var previous := tower_map_root.get_node_or_null("TowerDebugMessage")
	if is_instance_valid(previous):
		previous.queue_free()
	var toast := Label.new()
	toast.name = "TowerDebugMessage"
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.offset_left = -260.0
	toast.offset_top = 22.0
	toast.offset_right = 260.0
	toast.offset_bottom = 62.0
	toast.text = message
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_theme_font_size_override("font_size", 18)
	toast.add_theme_color_override("font_color", Color("#FFF3D6"))
	toast.add_theme_color_override("font_outline_color", Color("#24172E"))
	toast.add_theme_constant_override("outline_size", 3)
	tower_map_root.add_child(toast)
	if not short_duration:
		return
	var tween := create_tween()
	tween.tween_interval(1.6)
	tween.tween_property(toast, "modulate:a", 0.0, 0.35)
	tween.tween_callback(toast.queue_free)

func _print_tower_map_layout() -> void:
	await get_tree().process_frame
	if not OS.is_debug_build() or not is_instance_valid(tower_map_root):
		return
	for floor_id_variant in tower_map_rows:
		var floor_id := String(floor_id_variant)
		var row: Dictionary = tower_map_rows[floor_id_variant]
		var button := row.get("button") as Button
		if not is_instance_valid(button):
			continue
		var cream_rect := Rect2(button.global_position + Vector2(70.0, 0.0), Vector2(400.0, button.size.y))
		var usable_cream_rect := Rect2(button.global_position + Vector2(80.0, 0.0), Vector2(380.0, button.size.y))
		UIDiagnostics.debug_log("TOWER_MAP_LAYOUT floor=%s unlocked=%s row=%s cream=%s usable=%s hovered=%s focused=%s" % [
			floor_id, str(PlayerData.is_floor_unlocked(PlayerData.get_floor_index(floor_id))),
			str(button.get_global_rect()), str(cream_rect), str(usable_cream_rect),
			str(button.is_hovered()), str(button.has_focus())
		])
		for node_key in ["floor_name", "challenge_icons", "lock_icon", "requirement"]:
			var control := row.get(node_key) as Control
			if is_instance_valid(control):
				UIDiagnostics.debug_log("TOWER_MAP_NODE floor=%s node=%s rect=%s visible=%s modulate=%s self_modulate=%s scale=%s" % [
					floor_id, node_key, str(control.get_global_rect()), str(control.visible),
					str(control.modulate), str(control.self_modulate), str(control.scale)
				])

func _on_floor_unlocked(_floor_index: int) -> void:
	if screen_name == "tower_map" and is_instance_valid(tower_map_root) \
			and current_screen == tower_map_root:
		var floor_id := _floor_id_for_index(_floor_index)
		var row: Dictionary = tower_map_rows.get(floor_id, {})
		var button := row.get("button") as Button
		if is_instance_valid(button) and bool(button.get_meta("floor_locked", false)) \
				and PlayerData.is_floor_unlocked(_floor_index) and not PhaseClock.reduced_flashing:
			_animate_tower_row_unlock(row)
		else:
			_refresh_tower_map_rows()
	else:
		if PlayerData.is_floor_unlocked(_floor_index) \
				and not PlayerData.was_unlock_animation_seen(_floor_id_for_index(_floor_index)) \
				and not pending_tower_unlocks.has(_floor_index):
			pending_tower_unlocks.append(_floor_index)

func _floor_id_for_index(floor_index: int) -> String:
	for floor_id_variant in tower_map_rows:
		var floor_id := String(floor_id_variant)
		if PlayerData.get_floor_index(floor_id) == floor_index:
			return floor_id
	return ""

func _animate_tower_row_unlock(row: Dictionary) -> void:
	var button := row.get("button") as Button
	var lock_icon := row.get("lock_icon") as Control
	var requirement := row.get("requirement") as Label
	var floor_name := row.get("floor_name") as Label
	var challenge_icons := row.get("challenge_icons") as Control
	var debug_unlock_animation := PlayerData.debug_unlock_all_session
	if not is_instance_valid(button):
		_refresh_tower_map_rows()
		return
	var floor_id := String(button.get_meta("floor_id", ""))
	if floor_id.is_empty() or PlayerData.was_unlock_animation_seen(floor_id):
		_refresh_tower_map_rows()
		return
	button.set_meta("floor_locked", false)
	button.text = String(button.get_meta("floor_display_text", button.text))
	button.self_modulate = Color.WHITE
	if is_instance_valid(floor_name):
		floor_name.visible = false
	if is_instance_valid(requirement):
		requirement.visible = false
	if is_instance_valid(challenge_icons):
		challenge_icons.visible = true
	if not is_instance_valid(lock_icon):
		_refresh_tower_map_rows()
		return
	lock_icon.visible = true
	lock_icon.modulate = Color.WHITE
	var base_scale := button.scale
	button.pivot_offset = button.size * 0.5
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(lock_icon, "modulate:a", 0.0, 0.2)
	tween.tween_property(button, "scale", base_scale * 1.04, 0.08)
	tween.chain().tween_property(button, "scale", Vector2.ONE, 0.12)
	tween.chain().tween_callback(func() -> void:
		if is_instance_valid(lock_icon):
			lock_icon.visible = false
			lock_icon.modulate = Color.WHITE
		if is_instance_valid(button):
			button.pivot_offset = Vector2.ZERO
		if not debug_unlock_animation:
			PlayerData.mark_unlock_animation_seen(floor_id)
		_refresh_tower_map_rows()
	)

func _focus_first_uncompleted_tower_floor(map_root: Control) -> void:
	await get_tree().process_frame
	if not is_instance_valid(map_root) or current_screen != map_root:
		return
	var back := map_root.get_node_or_null("Back") as Button
	if is_instance_valid(back):
		back.grab_focus()

func _on_tower_floor_pressed(floor_id: String) -> void:
	var floor_index := PlayerData.get_floor_index(floor_id)
	var row: Dictionary = tower_map_rows.get(floor_id, {})
	var button := row.get("button") as Button
	if not PlayerData.is_floor_unlocked(floor_index):
		AudioManager.play_ui_sound("ui_error")
		if is_instance_valid(button) and not PhaseClock.reduced_flashing:
			var shake := create_tween()
			var origin := button.position
			for offset in [3.0, -3.0, 3.0, -3.0, 0.0]:
				shake.tween_property(button, "position:x", origin.x + offset, 0.2 / 5.0)
		var requirement := row.get("requirement") as Label
		if is_instance_valid(requirement) and not PhaseClock.reduced_flashing:
			requirement.add_theme_color_override("font_color", Color("#D66D83"))
			var flash := requirement.create_tween()
			flash.tween_interval(0.4)
			flash.tween_callback(func() -> void:
				if is_instance_valid(requirement):
					requirement.add_theme_color_override("font_color", Color("#5A3A12"))
			)
		return
	var title := FLOOR_TITLES[FLOOR_ORDER.find(floor_id)]
	show_briefing(floor_id, title)

func show_briefing(floor_id: String, floor_title: String) -> void:
	if not _is_level_unlocked(floor_id):
		push_warning("Blocked briefing entry for locked or unknown level '%s'." % floor_id)
		show_tower_map()
		return
	selected_floor = floor_id
	const BRIEFING_PATH := "res://scenes/ui/LevelBriefing.tscn"
	const LEVEL_SCENE_PATH := "res://scenes/levels/TrainingLevel.tscn"
	var challenge_row_resource := load("res://scenes/ui/ChallengeRow.tscn") as PackedScene
	var challenge_toast_resource := load("res://scenes/ui/ChallengeToast.tscn") as PackedScene
	UIDiagnostics.debug_log("CHALLENGE RESOURCE row_exists=%s row_instance=%s toast_exists=%s toast_instance=%s" % [
		str(ResourceLoader.exists("res://scenes/ui/ChallengeRow.tscn")),
		str(challenge_row_resource != null),
		str(ResourceLoader.exists("res://scenes/ui/ChallengeToast.tscn")),
		str(challenge_toast_resource != null)
	])
	UIDiagnostics.debug_log("BRIEFING ORDER create floor=%s scene=%s" % [floor_id, BRIEFING_PATH])
	UIDiagnostics.debug_log("BRIEFING FLOW scene_loaded=%s" % BRIEFING_PATH)
	var packed_scene := load(BRIEFING_PATH) as PackedScene
	if packed_scene == null:
		push_error("Could not load briefing scene: " + BRIEFING_PATH)
		return
	var root := packed_scene.instantiate() as Control
	if root == null or not root.has_method("setup"):
		push_error("Briefing scene does not have the TrainingBriefing script: " + BRIEFING_PATH)
		return
	UIDiagnostics.debug_log("BRIEFING ORDER add_child via set_screen before setup")
	set_screen(root, "briefing")
	root.connect("start_training", start_selected_level)
	root.connect("back_requested", show_tower_map)

	var scene_available := ResourceLoader.exists(LEVEL_SCENE_PATH)
	var setup_data := {
		"id": floor_id,
		"title": "TRAINING LEVEL: WINDING STAIRS" if floor_id == "training" else floor_title.to_upper(),
		"scene_path": LEVEL_SCENE_PATH,
		"scene_available": scene_available
	}
	if floor_id != "training":
		var floor_briefing: Dictionary = FLOOR_BRIEFING_DATA.get(floor_id, {})
		if floor_briefing.is_empty():
			push_warning("No briefing text entry for level id '%s'." % floor_id)
		else:
			setup_data["title"] = String(floor_briefing["title"])
			setup_data["intro"] = String(floor_briefing["intro"])
			var shard_total := ChallengeTracker.get_level_shard_total(floor_id)
			var shard_goal := "COLLECT ALL SHARDS" if shard_total <= 0 else "COLLECT %d SHARDS" % shard_total
			var par_seconds := float(ChallengeManager.par_times.get(floor_id, 0.0))
			var par_text := "%d:%02d" % [floori(par_seconds / 60.0), int(par_seconds) % 60]
			var goals: Array[Dictionary] = []
			for source_goal in floor_briefing["goals"]:
				var goal: Dictionary = source_goal.duplicate(true)
				var goal_label := String(goal.get("label", ""))
				goal["label"] = goal_label.replace("{n}", str(shard_total)).replace("{par}", par_text)
				if shard_total <= 0 and goal_label.contains("{n}"):
					goal["label"] = "COLLECT ALL SHARDS"
				goals.append(goal)
			setup_data["goals"] = goals
	UIDiagnostics.debug_log("BRIEFING ORDER setup after add_child floor=%s available=%s" % [
		floor_id, str(scene_available)
	])
	if root.has_method("setup"):
		await root.call("setup", setup_data)
	else:
		push_warning("Briefing script missing setup(); floor %s will open without challenge setup" % floor_id)
	UIDiagnostics.debug_log("FLOOR OPEN OK %s challenges=%d" % [floor_id, setup_data.get("goals", []).size()])

func _get_floor_briefing_description(data_path: String) -> String:
	const DEFAULT_DESCRIPTION := "Climb the stained-glass platforms. Match Lumi's color to land safely."
	if not FileAccess.file_exists(data_path):
		push_error("Missing floor data for briefing description: " + data_path)
		return DEFAULT_DESCRIPTION
	var file := FileAccess.open(data_path, FileAccess.READ)
	if file == null:
		push_error("Could not open floor data for briefing description: " + data_path)
		return DEFAULT_DESCRIPTION
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		push_error("Invalid floor JSON for briefing description at %s: %s" % [
			data_path, parser.get_error_message()
		])
		return DEFAULT_DESCRIPTION
	if not parser.data is Dictionary:
		push_error("Floor data root must be a JSON object: " + data_path)
		return DEFAULT_DESCRIPTION
	var level_data: Dictionary = parser.data
	var description := String(level_data.get("description", ""))
	return DEFAULT_DESCRIPTION if description.is_empty() else description

func start_selected_level() -> void:
	if selected_floor == "training":
		start_level("training")
	else:
		start_level(selected_floor)

func start_level(level_id: String) -> void:
	if not _is_level_unlocked(level_id):
		push_warning("Blocked start request for locked or unknown level '%s'. Returning to the Tower Map." % level_id)
		show_tower_map()
		return
	GameState.begin_run(level_id)
	var level_scene := load("res://scenes/levels/TrainingLevel.tscn") as PackedScene
	if level_scene == null:
		push_error("Missing level scene: res://scenes/levels/TrainingLevel.tscn")
		show_tower_map()
		return
	var stage := level_scene.instantiate() as TrainingLevel
	if not is_instance_valid(stage):
		push_error("Could not instantiate level scene: res://scenes/levels/TrainingLevel.tscn")
		show_tower_map()
		return
	stage.level_id = level_id
	stage.return_to_menu.connect(show_tower_map)
	stage.main_menu_requested.connect(load_menu)
	stage.restart_requested.connect(start_level)
	stage.change_challenges_requested.connect(_on_change_challenges_requested)
	stage.level_completed.connect(_on_level_completed)
	score = 0
	elapsed = 0.0
	best_chain = 0
	set_screen(stage, "training")

func _on_change_challenges_requested(floor_id: String) -> void:
	var level_definition: Dictionary = TrainingLevel.LEVELS.get(floor_id, {})
	if floor_id == "training" or level_definition.is_empty():
		push_error("Cannot open challenge briefing for floor: " + floor_id)
		return
	show_briefing(floor_id, String(level_definition["title"]))

func _on_level_completed(run_score: int, run_shards: int, run_time: float, challenge_results: Dictionary) -> void:
	var root := preload("res://scenes/ui/Results.tscn").instantiate() as Control
	set_screen(root, "results")
	var debug_run := bool(challenge_results.get("debug_run", false))
	if debug_run:
		var debug_label := Label.new()
		debug_label.name = "DebugRunLabel"
		debug_label.position = Vector2(24.0, 24.0)
		debug_label.size = Vector2(180.0, 28.0)
		debug_label.add_theme_font_size_override("font_size", 14)
		debug_label.add_theme_color_override("font_color", Color("#FFC93C"))
		debug_label.add_theme_color_override("font_outline_color", Color("#1E1825"))
		debug_label.add_theme_constant_override("outline_size", 3)
		debug_label.text = "DEBUG"
		root.add_child(debug_label)
	(root.get_node("Summary") as Label).text = "TIME  %02d:%02d     SCORE  %d     SHARDS  %d" % [int(run_time / 60.0), int(run_time) % 60, run_score, run_shards]
	var new_awards: Array = challenge_results.get("newly_earned", [])
	var total_bonus := 0
	for award in new_awards:
		if award is Dictionary:
			total_bonus += int(award.get("bonus", 0))
	var wallet_start := maxi(0, PlayerData.wallet - total_bonus)
	var wallet_label := root.get_node("Wallet") as Label
	wallet_label.text = "WALLET %d" % wallet_start
	if total_bonus > 0:
		var wallet_tween := create_tween()
		wallet_tween.tween_method(
			func(value: float) -> void:
				wallet_label.text = "WALLET %d" % roundi(value),
			float(wallet_start),
			float(PlayerData.wallet),
			1.0
		)
	var challenge_rows := root.get_node("Rows") as Control
	var challenge_title := root.get_node("ChallengeTitle") as Label
	var button_column := root.get_node("Shell/Frame/ButtonColumn") as VBoxContainer
	var active_challenges: Array = challenge_results.get("active_challenges", [])
	var show_challenge_results := not debug_run and GameState.CHALLENGE_FLOORS.has(selected_floor) \
		and not active_challenges.is_empty()
	challenge_title.visible = show_challenge_results
	challenge_rows.visible = show_challenge_results
	if show_challenge_results:
		_add_challenge_rows(challenge_rows, selected_floor, Vector2.ZERO, "results", challenge_results)
	elif int(challenge_results.get("newly_unlocked_floor", 0)) == 1:
		challenge_title.text = "FLOOR 1 UNLOCKED!"
		challenge_title.visible = true
	var next_button := root.get_node("Shell/Frame/ButtonColumn/NextFloorEntry/NextFloor") as AnimatedButton
	var ending_button := root.get_node("Shell/Frame/ButtonColumn/MidnightEntry/Midnight") as AnimatedButton
	var tower_map_button := root.get_node("Shell/Frame/ButtonColumn/TowerMapEntry/TowerMap") as AnimatedButton
	var main_menu_button := root.get_node("Shell/Frame/MainMenuBarCenter/MainMenu") as Button
	next_button.visible = selected_floor != "floor_5"
	ending_button.visible = selected_floor == "floor_5"
	(root.get_node("Shell/Frame/ButtonColumn/NextFloorEntry") as Control).visible = next_button.visible
	(root.get_node("Shell/Frame/ButtonColumn/MidnightEntry") as Control).visible = ending_button.visible
	if next_button.visible:
		var next_floor_details := _get_next_floor_details(selected_floor)
		if next_floor_details.size() == 2:
			_configure_results_next_floor(next_button, String(next_floor_details[0]))
	var shared_button_size := next_button.custom_minimum_size
	for button in [next_button, ending_button, tower_map_button]:
		button.custom_minimum_size = shared_button_size
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button_column.queue_sort()
	next_button.focus_neighbor_top = next_button.get_path_to(main_menu_button)
	next_button.focus_neighbor_bottom = next_button.get_path_to(tower_map_button)
	ending_button.focus_neighbor_top = ending_button.get_path_to(main_menu_button)
	ending_button.focus_neighbor_bottom = ending_button.get_path_to(tower_map_button)
	tower_map_button.focus_neighbor_top = tower_map_button.get_path_to(next_button if next_button.visible else ending_button)
	tower_map_button.focus_neighbor_bottom = tower_map_button.get_path_to(main_menu_button)
	main_menu_button.focus_neighbor_top = main_menu_button.get_path_to(tower_map_button)
	main_menu_button.focus_neighbor_bottom = main_menu_button.get_path_to(next_button if next_button.visible else ending_button)
	next_button.action_requested.connect(_open_next_floor)
	ending_button.action_requested.connect(_show_ending)
	tower_map_button.action_requested.connect(show_tower_map)
	(main_menu_button as AnimatedButton).action_requested.connect(load_menu)
	call_deferred("_start_results_button_entrance", next_button if next_button.visible else ending_button, tower_map_button, main_menu_button, selected_floor == "training")

func _start_results_button_entrance(first_button: AnimatedButton, tower_map_button: AnimatedButton, main_menu_button: AnimatedButton, is_training: bool) -> void:
	await get_tree().process_frame
	var initial_delay := 0.3 if is_training else 1.0
	first_button.play_entrance(initial_delay)
	tower_map_button.play_entrance(initial_delay + 0.12)
	main_menu_button.play_entrance(initial_delay + 0.24)

func _add_challenge_rows(parent: Control, floor_id: String, origin: Vector2, mode: String, run_results: Dictionary) -> void:
	var definitions := ChallengeTracker.get_definitions()
	var awards: Array = run_results.get("newly_earned", [])
	var active_challenges: Array = run_results.get("active_challenges", [])
	var passed_ids: Array = run_results.get("challenge_passed", [])
	var failed_ids: Array = run_results.get("challenge_failed", [])
	var metrics: Dictionary = run_results.get("challenge_metrics", {})
	var shard_total := ChallengeTracker.get_level_shard_total(floor_id)
	var briefing_mode := mode == "briefing"
	var row_height := 62.0 if mode == "briefing" else 66.0
	var row_gap := 66.0 if mode == "briefing" else 70.0
	var row_width := 560.0 if briefing_mode else 620.0 if mode == "results" else 1060.0
	var visible_row_index := 0

	for index in range(definitions.size()):
		var definition: Dictionary = definitions[index]
		var challenge_id := String(definition.get("id", ""))
		var challenge_name := String(definition.get("name", "Challenge"))
		if challenge_id.is_empty():
			push_warning("Skipping challenge row: missing id in challenges.json entry")
			continue
		if mode == "results" and not active_challenges.has(challenge_id):
			continue
		var saved_record := ChallengeTracker.get_challenge_record(floor_id, challenge_id)
		var completed := bool(saved_record.get("completed", false))
		if mode == "results":
			completed = passed_ids.has(challenge_id)

		var row_scene := load("res://scenes/ui/ChallengeRow.tscn") as PackedScene
		if row_scene == null:
			push_warning("Missing challenge row scene: res://scenes/ui/ChallengeRow.tscn")
			continue
		var row := row_scene.instantiate() as Panel
		if not is_instance_valid(row):
			push_warning("Could not instantiate challenge row: res://scenes/ui/ChallengeRow.tscn")
			continue
		row.position = origin + Vector2(0, float(visible_row_index) * row_gap)
		row.size = Vector2(row_width, row_height)
		parent.add_child(row)
		if mode == "results":
			var is_chosen := active_challenges.has(challenge_id)
			var status_style := row.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
			status_style.border_color = Color("#FFC93C") if is_chosen else Color("#6B5A45")
			status_style.bg_color = Color("#241230", 0.88) if is_chosen else Color("#0D0916", 0.58)
			row.add_theme_stylebox_override("panel", status_style)
			var new_label := row.get_node_or_null("New") as Label
			if is_instance_valid(new_label):
				new_label.visible = is_chosen
				new_label.text = "CHOSEN"
		var icon := row.get_node_or_null("Icon") as Label
		if not is_instance_valid(icon):
			push_warning("Missing node in ChallengeRow.tscn: ChallengeRow/Icon")
			row.queue_free()
			continue
		icon.text = String(definition.get("icon", "◆"))
		var name_label := row.get_node_or_null("Name") as Label
		if not is_instance_valid(name_label):
			push_warning("Missing node in ChallengeRow.tscn: ChallengeRow/Name")
			row.queue_free()
			continue
		name_label.text = challenge_name
		var detail_label := row.get_node_or_null("Detail") as Label
		if not is_instance_valid(detail_label):
			push_warning("Missing node in ChallengeRow.tscn: ChallengeRow/Detail")
			row.queue_free()
			continue
		if briefing_mode:
			name_label.offset_right = 340.0
			detail_label.offset_right = 390.0
			var briefing_new := row.get_node_or_null("New") as Label
			var briefing_marker := row.get_node_or_null("Marker") as Label
			if is_instance_valid(briefing_new):
				briefing_new.position.x = 398.0
			if is_instance_valid(briefing_marker):
				briefing_marker.position.x = 500.0
		elif mode == "results":
			name_label.offset_right = 420.0
			detail_label.offset_right = 420.0
			var result_new := row.get_node_or_null("New") as Label
			var result_marker := row.get_node_or_null("Marker") as Label
			if is_instance_valid(result_new):
				result_new.position.x = 460.0
			if is_instance_valid(result_marker):
				result_marker.position.x = 560.0

		var detail := ""
		if mode == "briefing":
			match challenge_id:
				"all_shards":
					detail = _challenge_best_text(challenge_id, saved_record, shard_total)
				"s_rank_par":
					var par := _format_run_time(float(_get_level_par_time(floor_id)))
					detail = _challenge_best_text(challenge_id, saved_record, shard_total)
					if not completed:
						detail = "Best --:-- / Par %s" % par
				"flawless":
					detail = _challenge_best_text(challenge_id, saved_record, shard_total)
				_:
					detail = _challenge_best_text(challenge_id, saved_record, shard_total)
		else:
			match challenge_id:
				"all_shards":
					detail = "%d / %d Shards" % [
						int(metrics.get(challenge_id, 0)),
						int(run_results.get("shards_total", shard_total))
					]
				"s_rank_par":
					var run_time := float(metrics.get(challenge_id, run_results.get("final_time", 0.0)))
					detail = "Time %s / Par %s" % [
						_format_run_time(run_time),
						_format_run_time(float(_get_level_par_time(floor_id)))
					]
				"flawless":
					detail = "%d heart%s lost" % [
						int(metrics.get(challenge_id, 0)),
						"" if int(metrics.get(challenge_id, 0)) == 1 else "s"
					]
				"no_dash":
					detail = "No dashes used" if int(metrics.get(challenge_id, 0)) == 0 else (
						"%d dash used" % int(metrics.get(challenge_id, 0))
					)
				"hazard_free":
					detail = "No hazards hit" if int(metrics.get(challenge_id, 0)) == 0 else (
						"%d hazard hit" % int(metrics.get(challenge_id, 0))
					)
		detail_label.text = detail

		var marker_text := "✓" if completed else "◯" if mode == "briefing" else "×"
		var marker_color := Color("#7CE3A1") if completed else Color("#B08D57") if mode == "briefing" else Color("#E98C8C")
		var marker := row.get_node_or_null("Marker") as Label
		if not is_instance_valid(marker):
			push_warning("Missing node in ChallengeRow.tscn: ChallengeRow/Marker")
			row.queue_free()
			continue
		if mode == "results":
			if passed_ids.has(challenge_id):
				marker_text = "✓"
				marker_color = Color("#7CE3A1")
			elif failed_ids.has(challenge_id):
				marker_text = "×"
				marker_color = Color("#E98C8C")
			else:
				marker_text = "—"
				marker_color = Color("#7A6D62")
		marker.text = marker_text
		marker.add_theme_color_override("font_color", marker_color)
		var is_new := false
		for award in awards:
			if award is Dictionary and String(award.get("id", "")) == challenge_id:
				is_new = true
				var award_new := row.get_node_or_null("New") as Label
				if is_instance_valid(award_new):
					award_new.visible = true
				break

		if mode == "results":
			marker.modulate.a = 0.0
			var reveal_tween := row.create_tween()
			reveal_tween.tween_interval(float(visible_row_index) * 0.3)
			reveal_tween.tween_property(marker, "modulate:a", 1.0, 0.18)
			if completed:
				var toast_tween := row.create_tween()
				toast_tween.tween_interval(float(visible_row_index) * 3.1)
				toast_tween.tween_callback(_show_challenge_toast.bind(challenge_name, is_new))
		visible_row_index += 1

func _challenge_best_text(challenge_id: String, saved_record: Dictionary, shard_total: int) -> String:
	if not bool(saved_record.get("completed", false)):
		return "Not tried"
	var best: Variant = saved_record.get("best", 0)
	match challenge_id:
		"all_shards":
			return "%d / %d Shards" % [int(best), shard_total]
		"s_rank_par":
			return "Best %s" % _format_run_time(float(best))
		"flawless":
			return "%d heart%s lost" % [int(best), "" if int(best) == 1 else "s"]
		"no_dash":
			return "No dashes used" if int(best) == 0 else "%d dash used" % int(best)
		"hazard_free":
			return "No hazards hit" if int(best) == 0 else "%d hazard hit" % int(best)
	return "Completed"

func _add_floor_challenge_icons(button: Button, floor_id: String) -> void:
	var definitions := ChallengeTracker.get_definitions()
	var all_earned := not definitions.is_empty()
	var challenge_icons := button.get_node_or_null("ChallengeIcons") as Control
	if not is_instance_valid(challenge_icons):
		push_warning("Tower Map missing optional ChallengeIcons node for floor '%s' at path %s/ChallengeIcons" % [
			floor_id,
			str(button.get_path())
		])
		return
	for index in range(definitions.size()):
		var definition: Dictionary = definitions[index]
		var challenge_id := String(definition.get("id", ""))
		if challenge_id.is_empty():
			push_warning("Skipping Tower Map badge: missing challenge id")
			continue
		var earned := ChallengeTracker.is_challenge_completed(floor_id, challenge_id)
		all_earned = all_earned and earned
		var icon_path := "ChallengeIcons/Icon%d" % index
		var icon := button.get_node_or_null(icon_path) as Label
		if not is_instance_valid(icon):
			push_warning("Tower Map missing optional challenge icon for floor '%s' at path %s" % [
				floor_id,
				str(button.get_path()) + "/" + icon_path
			])
			continue
		var gear_art := icon.get_node_or_null("GearArt") as MenuGear
		var uses_gear_art := String(definition.get("icon", "")) == "⚙"
		icon.visible = true
		icon.text = "" if uses_gear_art else String(definition.get("icon", "◆"))
		icon.add_theme_color_override("font_color", Color("#7CE3A1") if earned else Color("#6B5A45"))
		if gear_art != null:
			gear_art.visible = uses_gear_art
			gear_art.modulate = Color("#7CE3A1") if earned else Color("#8C775D")
	(button.get_node("ChallengeIcons/Star") as Label).visible = all_earned

func _show_challenge_toast(challenge_name: String, is_new: bool) -> void:
	if screen_name != "results" or not is_instance_valid(current_screen):
		return
	var toast_scene := load("res://scenes/ui/ChallengeToast.tscn") as PackedScene
	if toast_scene == null:
		push_warning("Missing challenge toast scene: res://scenes/ui/ChallengeToast.tscn")
		return
	var toast := toast_scene.instantiate() as Panel
	if not is_instance_valid(toast):
		push_warning("Could not instantiate challenge toast: res://scenes/ui/ChallengeToast.tscn")
		return
	current_screen.add_child(toast)
	var style := toast.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.border_color = Color("#FFC93C" if is_new else "#B08D57")
	toast.add_theme_stylebox_override("panel", style)
	var message := toast.get_node_or_null("Message") as Label
	if not is_instance_valid(message):
		push_warning("Missing node in ChallengeToast.tscn: ChallengeToast/Message")
		toast.queue_free()
		return
	message.text = "CHALLENGE COMPLETE: " + challenge_name
	AudioManager.play_sfx("challenge")
	var tween := toast.create_tween()
	tween.tween_interval(3.0)
	tween.tween_property(toast, "modulate:a", 0.0, 0.25)
	tween.tween_callback(toast.queue_free)

func _get_level_par_time(floor_id: String) -> float:
	var path := "res://data/levels/%s.json" % floor_id
	if not FileAccess.file_exists(path):
		push_error("Missing level data: %s" % path)
		return 0.0
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Could not open level data: %s" % path)
		return 0.0
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
		push_error("Invalid level JSON: %s" % path)
		return 0.0
	return maxf(0.0, float(parser.data.get("par_time", 0.0)))

func _format_run_time(seconds: float) -> String:
	var whole_seconds := int(maxf(0.0, seconds))
	return "%02d:%02d" % [floori(float(whole_seconds) / 60.0), whole_seconds % 60]

func _open_next_floor() -> void:
	var next_floor := {
		"training": ["floor_1", "Floor 1  ·  GEARWORKS BASE"],
		"floor_1": ["floor_2", "Floor 2  ·  PENDULUM HALL"],
		"floor_2": ["floor_3", "Floor 3  ·  GALLERY OF GLASS"],
		"floor_3": ["floor_4", "Floor 4  ·  CHIME CHAMBER"],
		"floor_4": ["floor_5", "Floor 5  ·  THE APEX DIAL"],
	}
	var details: Array = next_floor.get(selected_floor, [])
	if details.size() != 2:
		return
	var floor_id := String(details[0])
	if PlayerData.is_floor_unlocked(PlayerData.get_floor_index(floor_id)):
		show_briefing(floor_id, String(details[1]))
		return
	AudioManager.play_ui_sound("ui_error")
	_show_locked_next_floor_feedback(floor_id)
	var button := current_screen.get_node_or_null("Shell/Frame/ButtonColumn/NextFloorEntry/NextFloor") as AnimatedButton \
		if is_instance_valid(current_screen) else null
	if is_instance_valid(button):
		button.reset_action_state()

func _get_next_floor_details(floor_id: String) -> Array:
	var next_floors := {
		"training": ["floor_1", FLOOR_TITLES[1]],
		"floor_1": ["floor_2", FLOOR_TITLES[2]],
		"floor_2": ["floor_3", FLOOR_TITLES[3]],
		"floor_3": ["floor_4", FLOOR_TITLES[4]],
		"floor_4": ["floor_5", FLOOR_TITLES[5]],
	}
	return next_floors.get(floor_id, [])

func _configure_results_next_floor(button: AnimatedButton, next_floor_id: String) -> void:
	var floor_index := PlayerData.get_floor_index(next_floor_id)
	var locked := not PlayerData.is_floor_unlocked(floor_index)
	var title := button.get_node_or_null("Title") as Label
	if not is_instance_valid(_locked_next_requirement) \
			or _locked_next_requirement.get_parent() != button:
		_locked_next_requirement = button.get_node_or_null("UnlockRequirement") as Label
	if not is_instance_valid(_locked_next_requirement):
		_locked_next_requirement = Label.new()
		_locked_next_requirement.name = "UnlockRequirement"
		_locked_next_requirement.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_locked_next_requirement.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_locked_next_requirement.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_locked_next_requirement.add_theme_color_override("font_color", Color("#FFF0CB"))
		_locked_next_requirement.add_theme_color_override("font_outline_color", Color("#24152A"))
		_locked_next_requirement.add_theme_constant_override("outline_size", 2)
		button.add_child(_locked_next_requirement)
	_locked_next_requirement.position = Vector2(8.0, 36.0)
	_locked_next_requirement.size = Vector2(
		maxf(button.size.x, button.custom_minimum_size.x) - 16.0, 22.0
	)
	_locked_next_requirement.add_theme_font_size_override("font_size", 10)
	_locked_next_requirement.text = PlayerData.get_unlock_requirement_text(floor_index)
	_locked_next_requirement.visible = locked
	button.set_meta("next_floor_locked", locked)
	button.set_meta("ui_sfx", "none" if locked else "")
	button.disabled = false
	var button_modulate := LOCKED_ROW_MODULATE if locked else Color.WHITE
	button.set("_base_modulate", button_modulate)
	button.modulate = button_modulate
	if is_instance_valid(title) and locked:
		title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		title.offset_left = 0.0
		title.offset_top = 2.0
		title.offset_right = 0.0
		title.offset_bottom = 34.0
		title.text = "NEXT FLOOR"
		title.add_theme_font_size_override("font_size", 16)

func _show_locked_next_floor_feedback(next_floor_id: String) -> void:
	if not is_instance_valid(_locked_next_requirement):
		var button := current_screen.get_node_or_null("Shell/Frame/ButtonColumn/NextFloorEntry/NextFloor") as AnimatedButton \
			if is_instance_valid(current_screen) else null
		if is_instance_valid(button):
			_locked_next_requirement = button.get_node_or_null("UnlockRequirement") as Label
	if not is_instance_valid(_locked_next_requirement):
		return
	var floor_index := PlayerData.get_floor_index(next_floor_id)
	_locked_next_requirement.text = PlayerData.get_unlock_requirement_text(floor_index)
	_locked_next_requirement.add_theme_color_override("font_color", Color("#D66D83"))
	var flash := _locked_next_requirement.create_tween()
	flash.tween_interval(0.4)
	flash.tween_callback(func() -> void:
		if is_instance_valid(_locked_next_requirement):
			_locked_next_requirement.add_theme_color_override("font_color", Color("#FFF0CB"))
	)

func _is_level_unlocked(level_id: String) -> bool:
	var floor_index := PlayerData.get_floor_index(level_id)
	return floor_index >= 0 and PlayerData.is_floor_unlocked(floor_index)

func _connect_action_requested(screen_root: Node, button_path: NodePath, screen_name: String, callback: Callable) -> void:
	var button := screen_root.get_node_or_null(button_path)
	if button == null:
		push_error("%s is missing its action button at %s" % [screen_name, String(button_path)])
		return
	if not button.has_signal("action_requested"):
		push_error("%s button at %s has no action_requested signal" % [screen_name, String(button_path)])
		return
	if not button.is_connected("action_requested", callback):
		button.connect("action_requested", callback)

func _show_ending() -> void:
	var root := preload("res://scenes/ui/Ending.tscn").instantiate() as Control
	set_screen(root, "ending")
	var button := root.get_node("Return") as Button
	button.pressed.connect(load_menu)

func show_workshop() -> void:
	var workshop := preload("res://scenes/ui/Workshop.tscn").instantiate() as Control
	if workshop == null:
		push_error("Workshop could not instantiate res://scenes/ui/Workshop.tscn")
		return
	var viewport_host := Control.new()
	viewport_host.name = "WorkshopViewportHost"
	viewport_host.set_script(preload("res://scripts/ui/WorkshopViewportHost.gd"))
	viewport_host.size = get_viewport_rect().size
	viewport_host.add_child(workshop)
	set_screen(viewport_host, "workshop")
	UIDiagnostics.capture("Workshop", workshop, [
		"WorkshopFrame", "WorkshopFrame/Title", "WorkshopFrame/SafeArea",
		"WorkshopFrame/SafeArea/MarginContainer/Content/BalanceRow/Balance",
		"WorkshopFrame/SafeArea/MarginContainer/Content/Columns/RightColumn/TabsScroll/Tabs",
		"WorkshopFrame/SafeArea/MarginContainer/Content/Columns/RightColumn/AccessorySubtabs",
		"WorkshopFrame/SafeArea/MarginContainer/Content/Columns/RightColumn/ItemViewport/ItemScroll/ItemPadding/ItemGrid",
		"WorkshopFrame/SafeArea/MarginContainer/Content/Columns/PreviewPanel/PreviewSurface",
		"WorkshopFrame/SafeArea/MarginContainer/Content/Columns/PreviewPanel/PreviewSurface/PreviewItem",
		"WorkshopFrame/SafeArea/MainMenuBar/Back",
		"BuyOverlay/Dialog/DialogContent/DialogButtons/ConfirmBuy",
		"BuyOverlay/Dialog/DialogContent/DialogButtons/CancelBuy",
	], [
		"res://scenes/ui/Workshop.tscn",
		"res://scenes/ui/TowerMapShell.tscn",
		"res://scenes/ui/SharedBackground.tscn",
		"res://scripts/ui/Workshop.gd",
		"res://scripts/ui/WorkshopViewportHost.gd",
		"res://scripts/ui/WorkshopScrollContainer.gd",
		"res://scripts/ui/AnimatedButton.gd",
		"res://scripts/ui/ButtonClickAnimation.gd",
		"res://scripts/autoload/PlayerData.gd",
		"res://scripts/autoload/AudioManager.gd",
		"res://scripts/autoload/CosmeticCatalog.gd",
		"res://data/cosmetics.json",
		"res://data/cosmetic_prices.json",
		"res://assets/images/ui/OrnateFantasyClocktowerFrame.png",
		"res://assets/images/ui/OrnateGoldenScrollBanner.png",
		"res://assets/images/ui/FantasyGemstoneButtons.png",
		"res://assets/images/world/Shard.svg",
		"res://assets/fonts/CinzelDecorative-Regular.ttf",
		"res://pics/Twilight Clocktower Sky Castle.png",
		"res://assets/ui/briefing_bg.png",
		"res://assets/ui/briefing_card_clean.png",
		"res://assets/ui/01_title_banner.png",
		"res://pics/cosmetics/preview_empty.svg",
		"res://pics/cosmetics/default_outfit.svg",
		"res://pics/cosmetics/default_hair.svg",
		"res://pics/cosmetics/default_accessory.svg",
		"res://pics/cosmetics/trail_icon/trail_icon_default.svg",
	])
	var balance := workshop.get_node_or_null("WorkshopFrame/SafeArea/MarginContainer/Content/BalanceRow/Balance") as Label
	if balance != null:
		balance.text = "SHARD BALANCE: %d" % PlayerData.wallet
	else:
		push_error("Workshop is missing node %Balance")
	_connect_action_requested(workshop, NodePath("WorkshopFrame/SafeArea/MainMenuBar/Back"), "Workshop", Callable(self, "load_menu"))

func show_settings() -> void:
	var root := preload("res://scenes/ui/Settings.tscn").instantiate() as Control
	if root == null:
		push_error("Settings could not instantiate res://scenes/ui/Settings.tscn")
		return
	set_screen(root, "settings")
	UIDiagnostics.capture("Settings", root, [
		"DesignRoot/Shell/Frame", "DesignRoot/ContentRoot/ContentMargin",
		"DesignRoot/ContentRoot/ContentMargin/SettingsColumn",
		"DesignRoot/ContentRoot/ContentMargin/SettingsColumn/FullscreenRow",
		"DesignRoot/ContentRoot/ContentMargin/SettingsColumn/FullscreenRow/Content/RowContent/Fullscreen",
		"DesignRoot/ContentRoot/ContentMargin/SettingsColumn/ReducedFlashingRow/Content/RowContent/ReducedFlashing",
		"DesignRoot/ContentRoot/ContentMargin/SettingsColumn/ColorblindSymbolsRow/Content/RowContent/ColorblindSymbols",
		"DesignRoot/ContentRoot/ContentMargin/SettingsColumn/MusicVolumeRow/Content/RowContent/MusicVolume",
		"DesignRoot/ContentRoot/ContentMargin/SettingsColumn/SFXVolumeRow/Content/RowContent/SFXVolume",
		"DesignRoot/ContentRoot/ContentMargin/SettingsColumn/MuteRow/Content/RowContent/Mute",
		"DesignRoot/ContentRoot/MainMenuBar/MainMenu",
	], [
		"res://scenes/ui/Settings.tscn",
		"res://scenes/ui/TowerMapShell.tscn",
		"res://scenes/ui/SharedBackground.tscn",
		"res://scripts/ui/SettingsDesignRoot.gd",
		"res://scripts/ui/SettingsRow.gd",
		"res://scripts/ui/SettingsToggle.gd",
		"res://scripts/ui/AnimatedButton.gd",
		"res://scripts/ui/ButtonClickAnimation.gd",
		"res://scripts/autoload/PlayerData.gd",
		"res://scripts/autoload/PhaseClock.gd",
		"res://scripts/autoload/AudioManager.gd",
		"res://assets/images/ui/OrnateFantasyClocktowerFrame.png",
		"res://assets/images/ui/SettingsBlank.svg",
		"res://assets/fonts/CinzelDecorative-Regular.ttf",
		"res://pics/Twilight Clocktower Sky Castle.png",
	])
	var fullscreen := _setting_node(root, "Fullscreen") as CheckButton
	if fullscreen != null:
		if fullscreen.has_method("set_initial_state"):
			fullscreen.call("set_initial_state", DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
		fullscreen.toggled.connect(func(enabled: bool):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED)
		)
	var reduce_flash := _setting_node(root, "ReducedFlashing") as CheckButton
	if reduce_flash != null:
		if reduce_flash.has_method("set_initial_state"):
			reduce_flash.call("set_initial_state", PhaseClock.reduced_flashing)
		reduce_flash.toggled.connect(func(enabled: bool): PhaseClock.reduced_flashing = enabled)
	var colorblind_symbols := _setting_node(root, "ColorblindSymbols") as CheckButton
	if colorblind_symbols != null:
		if colorblind_symbols.has_method("set_initial_state"):
			colorblind_symbols.call("set_initial_state", PlayerData.colorblind_symbols)
		colorblind_symbols.toggled.connect(func(enabled: bool): PlayerData.set_colorblind_symbols(enabled))
	var music_volume := _setting_node(root, "MusicVolume") as HSlider
	var music_volume_value := _setting_node(root, "MusicVolumeValue") as Label
	if music_volume != null:
		music_volume.value = PlayerData.music_volume * 100.0
		if music_volume_value != null:
			music_volume_value.text = "%d%%" % roundi(music_volume.value)
		music_volume.value_changed.connect(func(value: float) -> void:
			if is_instance_valid(music_volume_value):
				music_volume_value.text = "%d%%" % roundi(value)
			AudioManager.set_music_volume(value / 100.0)
		)
	var sfx_volume := _setting_node(root, "SFXVolume") as HSlider
	var sfx_volume_value := _setting_node(root, "SFXVolumeValue") as Label
	if sfx_volume != null:
		sfx_volume.value = PlayerData.sfx_volume * 100.0
		if sfx_volume_value != null:
			sfx_volume_value.text = "%d%%" % roundi(sfx_volume.value)
		sfx_volume.value_changed.connect(func(value: float) -> void:
			if is_instance_valid(sfx_volume_value):
				sfx_volume_value.text = "%d%%" % roundi(value)
			AudioManager.set_sfx_volume(value / 100.0)
		)
	var mute_audio := _setting_node(root, "Mute") as CheckButton
	if mute_audio != null:
		if mute_audio.has_method("set_initial_state"):
			mute_audio.call("set_initial_state", PlayerData.audio_muted)
		mute_audio.toggled.connect(AudioManager.set_muted)
	var music_row := _setting_node(root, "MusicVolumeRow") as Control
	var sfx_row := _setting_node(root, "SFXVolumeRow") as Control
	var update_muted_rows := func(muted: bool) -> void:
		if is_instance_valid(music_row):
			music_row.modulate.a = 0.48 if muted else 1.0
		if is_instance_valid(sfx_row):
			sfx_row.modulate.a = 0.48 if muted else 1.0
	update_muted_rows.call(PlayerData.audio_muted)
	if mute_audio != null:
		mute_audio.toggled.connect(update_muted_rows)
	var back := _setting_node(root, "MainMenu") as AnimatedButton
	if back != null:
		back.action_requested.connect(load_menu)
		back.play_entrance(0.28)
	var settings_rows: Array[Control] = []
	for row_name in ["FullscreenRow", "ReducedFlashingRow", "ColorblindSymbolsRow", "MusicVolumeRow", "SFXVolumeRow", "MuteRow"]:
		var row := _setting_node(root, row_name) as Control
		if row != null and row.has_method("play_entrance"):
			settings_rows.append(row)
	for i in range(settings_rows.size()):
		settings_rows[i].call("play_entrance", float(i) * 0.04)
	var focus_order: Array[Control] = []
	for control in [fullscreen, reduce_flash, colorblind_symbols, music_volume, sfx_volume, mute_audio, back]:
		if is_instance_valid(control):
			focus_order.append(control)
	for i in range(focus_order.size()):
		var current := focus_order[i]
		current.focus_neighbor_top = current.get_path_to(focus_order[(i - 1 + focus_order.size()) % focus_order.size()])
		current.focus_neighbor_bottom = current.get_path_to(focus_order[(i + 1) % focus_order.size()])
	if fullscreen != null:
		fullscreen.call_deferred("grab_focus")

func _setting_node(root: Node, unique_name: String) -> Node:
	var node := root.get_node_or_null(NodePath("%%%s" % unique_name))
	if node == null:
		push_error("Settings is missing unique node %%%s" % unique_name)
	return node

func show_controls() -> void:
	var controls_scene := load("res://scenes/ui/Controls.tscn") as PackedScene
	if controls_scene == null:
		push_error("Missing Controls scene: res://scenes/ui/Controls.tscn")
		show_settings()
		return
	var root := controls_scene.instantiate() as Control
	if root == null:
		push_error("Could not instantiate Controls scene")
		show_settings()
		return
	set_screen(root, "controls")
	root.connect("back_requested", show_settings)

func show_pause() -> void:
	if not is_instance_valid(current_screen):
		return
	PlayerData.save()
	get_tree().paused = true
	AudioManager.set_music_ducked(true)
	var overlay := preload("res://scenes/ui/MainPauseOverlay.tscn").instantiate() as Control
	current_screen.add_child(overlay)
	ButtonClickAnimation.register(overlay)
	var button_column := overlay.get_node("ButtonColumn")
	var resume := button_column.get_node("Resume") as Button
	var restart := button_column.get_node("Restart") as Button
	var tower_map := button_column.get_node("TowerMap") as Button
	var settings := button_column.get_node("Settings") as Button
	var quit := button_column.get_node("Quit") as Button
	resume.pressed.connect(func():
		overlay.queue_free()
		get_tree().paused = false
		AudioManager.set_music_ducked(false)
	)
	restart.pressed.connect(func():
		get_tree().paused = false
		AudioManager.set_music_ducked(false)
		start_selected_level()
	)
	tower_map.pressed.connect(func():
		get_tree().paused = false
		AudioManager.set_music_ducked(false)
		show_tower_map()
	)
	settings.pressed.connect(func():
		get_tree().paused = false
		AudioManager.set_music_ducked(false)
		show_settings()
	)
	quit.pressed.connect(func():
		PlayerData.save()
		_show_pause_quit_dialog(overlay)
	)

func _show_pause_quit_dialog(overlay: Control) -> void:
	if is_instance_valid(_pause_quit_dialog) or not is_instance_valid(current_screen):
		return
	_pause_quit_dialog = preload("res://scenes/ui/QuitConfirmation.tscn").instantiate() as CanvasLayer
	if _pause_quit_dialog == null:
		push_error("Could not instantiate the leave confirmation dialog")
		return
	current_screen.add_child(_pause_quit_dialog)
	_pause_quit_dialog.keep_playing_requested.connect(func() -> void:
		_pause_quit_dialog.queue_free()
		_pause_quit_dialog = null
		if is_instance_valid(overlay):
			overlay.queue_free()
		get_tree().paused = false
		AudioManager.set_music_ducked(false)
	)
	_pause_quit_dialog.quit_to_desktop_requested.connect(func() -> void:
		PlayerData.save()
		get_tree().quit()
	)
	_pause_quit_dialog.main_menu_requested.connect(func() -> void:
		_pause_quit_dialog.queue_free()
		_pause_quit_dialog = null
		get_tree().paused = false
		AudioManager.set_music_ducked(false)
		load_menu()
	)
