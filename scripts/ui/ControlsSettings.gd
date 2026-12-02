extends Control
class_name ControlsSettings

signal back_requested

const ACTION_ROWS := [
	{"action": "attune_orange", "label": "Orange"},
	{"action": "attune_green", "label": "Green"},
	{"action": "attune_purple", "label": "Purple"},
]
const RESERVED_KEY_CODES := [
	KEY_A, KEY_D, KEY_W, KEY_S, KEY_J, KEY_K, KEY_L,
	KEY_SPACE, KEY_SHIFT, KEY_ESCAPE,
]

var _waiting_action := ""
var _waiting_device := ""
var _status_label: Label

func _ready() -> void:
	_status_label = get_node("Status") as Label
	for row in ACTION_ROWS:
		var action_name := String(row["action"])
		var color_name := String(row["label"])
		var keyboard_button := get_node(color_name + "Keyboard") as Button
		var gamepad_button := get_node(color_name + "Gamepad") as Button
		keyboard_button.text = PlayerData.get_blend_keyboard_label(action_name)
		gamepad_button.text = PlayerData.get_blend_gamepad_label(action_name)
		keyboard_button.pressed.connect(_begin_rebind.bind(action_name, "keyboard"))
		gamepad_button.pressed.connect(_begin_rebind.bind(action_name, "gamepad"))
	(get_node("Back") as Button).pressed.connect(func(): back_requested.emit())
	_focus_first_button()

func _unhandled_input(event: InputEvent) -> void:
	if _waiting_action.is_empty():
		if event.is_action_pressed("ui_cancel") \
				or event is InputEventKey and event.pressed and not event.echo \
				and (event as InputEventKey).keycode == KEY_ESCAPE \
				or event is InputEventJoypadButton and event.pressed \
				and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B:
			AudioManager.play_ui_sound("ui_back")
			back_requested.emit()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		if key_event.keycode == KEY_ESCAPE:
			_cancel_rebind()
			AudioManager.play_ui_sound("ui_back")
			get_viewport().set_input_as_handled()
			return
		if _waiting_device != "keyboard":
			return
		var key_code := int(key_event.physical_keycode)
		if key_code == KEY_NONE:
			key_code = int(key_event.keycode)
		if key_code == KEY_NONE:
			_status_label.text = "Choose a physical keyboard key."
			get_viewport().set_input_as_handled()
			return
		var conflict := _keyboard_conflict(key_code, _waiting_action)
		if not conflict.is_empty():
			_status_label.text = "That key is already used by %s. Choose another." % conflict
			get_viewport().set_input_as_handled()
			return
		PlayerData.set_blend_binding(_waiting_action, "keyboard", key_code)
		_finish_rebind("Keyboard: %s" % OS.get_keycode_string(key_code))
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		if _waiting_device != "gamepad":
			return
		var button_event := event as InputEventJoypadButton
		if not button_event.pressed:
			return
		var conflict := _gamepad_conflict(button_event.button_index, _waiting_action)
		if not conflict.is_empty():
			_status_label.text = "That button is already used by %s. Choose another." % conflict
			get_viewport().set_input_as_handled()
			return
		PlayerData.set_blend_binding(_waiting_action, "gamepad", button_event.button_index)
		_finish_rebind("Gamepad: %s" % PlayerData.get_blend_gamepad_label(_waiting_action))
		get_viewport().set_input_as_handled()

func _begin_rebind(action_name: String, device_type: String) -> void:
	_waiting_action = action_name
	_waiting_device = device_type
	_status_label.text = "Press a free %s input for %s. Escape cancels." % [
		device_type,
		_action_label(action_name)
	]
	var button_name := _action_label(action_name) + ("Keyboard" if device_type == "keyboard" else "Gamepad")
	(get_node(button_name) as Button).grab_focus()

func _finish_rebind(binding_label: String) -> void:
	var action_name := _waiting_action
	_waiting_action = ""
	_waiting_device = ""
	_status_label.text = "%s bound to %s." % [_action_label(action_name), binding_label]
	_refresh_action_buttons(action_name)

func _cancel_rebind() -> void:
	_waiting_action = ""
	_waiting_device = ""
	_status_label.text = "Binding cancelled."

func _refresh_action_buttons(action_name: String) -> void:
	var label := _action_label(action_name)
	(get_node(label + "Keyboard") as Button).text = PlayerData.get_blend_keyboard_label(action_name)
	(get_node(label + "Gamepad") as Button).text = PlayerData.get_blend_gamepad_label(action_name)

func _keyboard_conflict(key_code: int, target_action: String) -> String:
	if key_code in RESERVED_KEY_CODES:
		return "movement, jump, dash, menu, or primary attunement"
	for action_variant in InputMap.get_actions():
		var action_name := String(action_variant)
		if action_name == target_action:
			continue
		for event in InputMap.action_get_events(action_name):
			if event is InputEventKey and _key_code_for_event(event as InputEventKey) == key_code:
				return _friendly_action_name(action_name)
	return ""

func _gamepad_conflict(button_index: int, target_action: String) -> String:
	for action_variant in InputMap.get_actions():
		var action_name := String(action_variant)
		if action_name == target_action:
			continue
		for event in InputMap.action_get_events(action_name):
			if event is InputEventJoypadButton \
					and (event as InputEventJoypadButton).button_index == button_index:
				return _friendly_action_name(action_name)
	return ""

func _key_code_for_event(event: InputEventKey) -> int:
	return int(event.physical_keycode) if event.physical_keycode != KEY_NONE else int(event.keycode)

func _friendly_action_name(action_name: String) -> String:
	for row in ACTION_ROWS:
		if String(row["action"]) == action_name:
			return String(row["label"]) + " blend"
	return action_name.replace("_", " ")

func _action_label(action_name: String) -> String:
	for row in ACTION_ROWS:
		if String(row["action"]) == action_name:
			return String(row["label"])
	return action_name

func _focus_first_button() -> void:
	(get_node("OrangeKeyboard") as Button).grab_focus.call_deferred()
