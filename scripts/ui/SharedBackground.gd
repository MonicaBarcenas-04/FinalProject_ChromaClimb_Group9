extends TextureRect

var _screen_parent: Control

func _ready() -> void:
	_screen_parent = get_parent() as Control
	if _screen_parent != null and _screen_parent.size.is_zero_approx():
		_screen_parent.set_anchors_preset(Control.PRESET_TOP_LEFT)
		get_viewport().size_changed.connect(_resize_screen_parent)
		_resize_screen_parent()

func _resize_screen_parent() -> void:
	if is_instance_valid(_screen_parent):
		_screen_parent.size = get_viewport().get_visible_rect().size
