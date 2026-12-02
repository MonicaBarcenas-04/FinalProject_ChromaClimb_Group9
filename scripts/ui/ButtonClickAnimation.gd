@tool
class_name ButtonClickAnimation
extends BaseButton

const PRESS_SCALE := Vector2(0.94, 0.94)

var click_tween: Tween

func _ready() -> void:
	pivot_offset = size * 0.5
	button_down.connect(_animate_press)
	button_up.connect(_animate_release)

static func register(root: Node) -> void:
	if root is BaseButton:
		_register_button(root as BaseButton)
	for child in root.get_children():
		register(child)

static func _register_button(button: BaseButton) -> void:
	var button_script := button.get_script() as Script
	if button_script != null and button_script.resource_path == "res://scripts/ui/AnimatedButton.gd":
		return
	if button_script != null and button_script.resource_path == "res://scripts/ui/SettingsToggle.gd":
		return
	if button is ButtonClickAnimation:
		return
	button.set_script(preload("res://scripts/ui/ButtonClickAnimation.gd"))

func _animate_press() -> void:
	_kill_click_tween()
	click_tween = create_tween()
	click_tween.tween_property(self, "scale", PRESS_SCALE, 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _animate_release() -> void:
	_kill_click_tween()
	click_tween = create_tween()
	click_tween.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _kill_click_tween() -> void:
	if click_tween != null and click_tween.is_valid():
		click_tween.kill()
