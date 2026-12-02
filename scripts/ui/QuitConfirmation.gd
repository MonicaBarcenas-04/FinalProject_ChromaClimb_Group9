extends CanvasLayer

signal keep_playing_requested
signal quit_to_desktop_requested
signal main_menu_requested

@export var main_menu_offset := Vector2.ZERO

@onready var keep_playing_button := get_node_or_null("Panel/KeepPlaying") as AnimatedButton
@onready var quit_button := get_node_or_null("Panel/QuitButton") as AnimatedButton
@onready var main_menu_bar := get_node_or_null("Panel/MainMenuBar") as Control
@onready var main_menu_button := get_node_or_null("Panel/MainMenuBar/MainMenu") as AnimatedButton

var _buttons: Array[AnimatedButton] = []
const ACTION_TEXT_COLOR := Color("#3A1F5C")
const ACTION_HOVER_COLOR := Color("#8A5A00")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_unhandled_key_input(true)
	if is_instance_valid(main_menu_bar):
		main_menu_bar.position += main_menu_offset
	if is_instance_valid(keep_playing_button):
		_configure_action_button(keep_playing_button, "KEEP PLAYING")
	else:
		push_error("Leave dialog is missing Panel/KeepPlaying")
	if is_instance_valid(quit_button):
		_configure_action_button(quit_button, "QUIT TO DESKTOP")
	else:
		push_error("Leave dialog is missing Panel/QuitButton")
	if is_instance_valid(main_menu_button):
		main_menu_button.text = "MAIN MENU"
	else:
		push_error("Leave dialog is missing Panel/MainMenuBar/MainMenu")
	_buttons.clear()
	for button in [keep_playing_button, quit_button, main_menu_button]:
		if is_instance_valid(button):
			_buttons.append(button)
	for index in range(_buttons.size()):
		var button := _buttons[index]
		button.process_mode = Node.PROCESS_MODE_ALWAYS
		button.action_requested.connect(_on_button_action.bind(button))
		button.play_entrance(float(index) * 0.12)
	_guard_action_button_opacity()

	if is_instance_valid(keep_playing_button) and is_instance_valid(quit_button) and is_instance_valid(main_menu_button):
		keep_playing_button.focus_neighbor_top = keep_playing_button.get_path_to(main_menu_button)
		keep_playing_button.focus_neighbor_bottom = keep_playing_button.get_path_to(quit_button)
		quit_button.focus_neighbor_top = quit_button.get_path_to(keep_playing_button)
		quit_button.focus_neighbor_bottom = quit_button.get_path_to(main_menu_button)
		main_menu_button.focus_neighbor_top = main_menu_button.get_path_to(quit_button)
		main_menu_button.focus_neighbor_bottom = main_menu_button.get_path_to(keep_playing_button)
	UIDiagnostics.capture("Leave dialog", self, [
		"Panel/KeepPlaying", "Panel/KeepPlaying/Title",
		"Panel/QuitButton", "Panel/QuitButton/Title",
		"Panel/MainMenuBar/MainMenu",
	], [
		"res://scenes/ui/QuitConfirmation.tscn",
		"res://scenes/ui/MenuButton.tscn",
		"res://scenes/ui/ActionButton.tscn",
		"res://scripts/ui/QuitConfirmation.gd",
		"res://scripts/ui/AnimatedButton.gd",
		"res://scripts/ui/ButtonClickAnimation.gd",
		"res://assets/images/ui/OrnateFantasyClocktowerFrame.png",
		"res://assets/images/ui/OrnateGoldenScrollBanner.png",
		"res://assets/images/ui/FantasyGemstoneButtons.png",
		"res://assets/fonts/CinzelDecorative-Regular.ttf",
	])
	_log_button_state("opened")
	get_tree().create_timer(1.0, true, false, true).timeout.connect(func() -> void:
		if is_inside_tree():
			_log_button_state("one_second")
	)

func _log_button_state(stage: String) -> void:
	for button_name in ["KeepPlaying", "QuitButton"]:
		var button := get_node_or_null("Panel/%s" % button_name) as Button
		var title := button.get_node_or_null("Title") as Label if is_instance_valid(button) else null
		var subtitle := button.get_node_or_null("Subtitle") as Label if is_instance_valid(button) else null
		var lock_icon := button.get_node_or_null("LockIcon") as Control if is_instance_valid(button) else null
		var title_font: Font = title.get_theme_font("font") if is_instance_valid(title) else null
		var title_color := title.get_theme_color("font_color") if is_instance_valid(title) else Color.TRANSPARENT
		var button_color := button.get_theme_color("font_color") if is_instance_valid(button) else Color.TRANSPARENT
		var button_font: Font = button.get_theme_font("font") if is_instance_valid(button) else null
		var report := "LEAVE_DIAG %s %s button_text='%s' button_color=%s button_font_size=%d button_font=%s title_text='%s' title_visible=%s title_in_tree=%s title_modulate=%s title_self_modulate=%s title_color=%s title_size=%s title_pos=%s title_global_pos=%s title_z=%d title_behind_parent=%s title_clip=%s title_font_size=%d title_font=%s button_modulate=%s button_scale=%s subtitle_visible=%s lock_visible=%s" % [
			stage, button_name,
			button.text if is_instance_valid(button) else "<missing>",
			str(button_color),
			button.get_theme_font_size("font_size") if is_instance_valid(button) else -1,
			button_font.resource_path if is_instance_valid(button_font) else "<missing>",
			title.text if is_instance_valid(title) else "<missing>",
			str(title.visible) if is_instance_valid(title) else "false",
			str(title.is_visible_in_tree()) if is_instance_valid(title) else "false",
			str(title.modulate) if is_instance_valid(title) else "<missing>",
			str(title.self_modulate) if is_instance_valid(title) else "<missing>",
			str(title_color),
			str(title.size) if is_instance_valid(title) else "<missing>",
			str(title.position) if is_instance_valid(title) else "<missing>",
			str(title.global_position) if is_instance_valid(title) else "<missing>",
			title.z_index if is_instance_valid(title) else -1,
			str(title.show_behind_parent) if is_instance_valid(title) else "false",
			str(title.clip_text) if is_instance_valid(title) else "false",
			title.get_theme_font_size("font_size") if is_instance_valid(title) else -1,
			title_font.resource_path if is_instance_valid(title_font) else "<missing>",
			str(button.modulate) if is_instance_valid(button) else "<missing>",
			str(button.scale) if is_instance_valid(button) else "<missing>",
			str(subtitle.visible) if is_instance_valid(subtitle) else "absent",
			str(lock_icon.visible) if is_instance_valid(lock_icon) else "absent",
		]
		print(report)
		var file := FileAccess.open("user://ui_dump.log", FileAccess.READ_WRITE)
		if file == null:
			file = FileAccess.open("user://ui_dump.log", FileAccess.WRITE_READ)
		if file != null:
			file.seek_end()
			file.store_line(report)

func _configure_action_button(button: AnimatedButton, label_text: String) -> void:
	button.text = label_text
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.clip_text = false
	button.modulate = Color.WHITE
	button.self_modulate = Color.WHITE
	button.scale = Vector2.ONE
	button.disabled = false
	button.add_theme_font_override("font", preload("res://assets/fonts/CinzelDecorative-Regular.ttf"))
	button.add_theme_font_size_override("font_size", 26)
	button.add_theme_color_override("font_color", ACTION_TEXT_COLOR)
	button.add_theme_color_override("font_hover_color", ACTION_HOVER_COLOR)
	button.add_theme_color_override("font_pressed_color", ACTION_TEXT_COLOR)
	button.add_theme_color_override("font_focus_color", ACTION_TEXT_COLOR)
	button.add_theme_color_override("font_disabled_color", ACTION_TEXT_COLOR)
	for child_name in ["Title", "Subtitle", "LockIcon"]:
		var leftover := button.get_node_or_null(child_name)
		if leftover != null:
			button.remove_child(leftover)
			leftover.free()
	var button_art := button.get_node_or_null("ButtonArt") as Control
	if is_instance_valid(button_art):
		button_art.show_behind_parent = true
	var focus_glow := button.get_node_or_null("FocusGlow") as Control
	if is_instance_valid(focus_glow):
		focus_glow.show_behind_parent = true

func _guard_action_button_opacity() -> void:
	await get_tree().create_timer(0.8, true).timeout
	if not is_inside_tree():
		return
	for button in [keep_playing_button, quit_button]:
		if is_instance_valid(button):
			button.modulate.a = 1.0
			button.disabled = false

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
		and event.keycode == KEY_ESCAPE:
		if is_instance_valid(keep_playing_button):
			keep_playing_button.grab_focus()
			keep_playing_button.emit_signal("pressed")
		get_viewport().set_input_as_handled()

func _on_button_action(button: AnimatedButton) -> void:
	if button == keep_playing_button:
		keep_playing_requested.emit()
	elif button == quit_button:
		quit_to_desktop_requested.emit()
	elif button == main_menu_button:
		main_menu_requested.emit()

func _exit_tree() -> void:
	for button in _buttons:
		if is_instance_valid(button):
			button.stop_all_animations()
