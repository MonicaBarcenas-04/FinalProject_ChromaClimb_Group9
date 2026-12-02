extends Control

func _ready() -> void:
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 0.0
	anchor_bottom = 0.0
	position = Vector2.ZERO
	get_viewport().size_changed.connect(_fit_viewport)
	_fit_viewport()

func _exit_tree() -> void:
	var viewport := get_viewport()
	if viewport.size_changed.is_connected(_fit_viewport):
		viewport.size_changed.disconnect(_fit_viewport)

func _fit_viewport() -> void:
	size = get_viewport_rect().size
