extends Marker2D

var _debug_visible := false

func set_debug_visible(enabled: bool) -> void:
	_debug_visible = enabled
	queue_redraw()

func _draw() -> void:
	if not _debug_visible:
		return
	var marker_color := Color("#FFD36B")
	draw_circle(Vector2.ZERO, 5.0, marker_color, false, 2.0, true)
	draw_line(Vector2(-10.0, 0.0), Vector2(10.0, 0.0), marker_color, 2.0, true)
	draw_line(Vector2(0.0, -10.0), Vector2(0.0, 10.0), marker_color, 2.0, true)
