extends Node2D

const FACE_CENTER := Vector2.ZERO
const FACE_RADIUS := 67.0
const SECOND_HAND_LENGTH := 58.0
const MINUTE_HAND_LENGTH := 48.0

var tick_elapsed := 0.0
var second_angle := 0.0
var minute_angle := 4.19

func _process(delta: float) -> void:
	tick_elapsed += delta
	while tick_elapsed >= 1.0:
		tick_elapsed -= 1.0
		second_angle = fposmod(second_angle + TAU / 60.0, TAU)
		minute_angle = fposmod(minute_angle + TAU / 3600.0, TAU)
		queue_redraw()

func _draw() -> void:
	draw_circle(FACE_CENTER, FACE_RADIUS, Color("#FBF7EF"))
	draw_arc(FACE_CENTER, FACE_RADIUS, 0.0, TAU, 96, Color("#EADCC3"), 1.4, true)
	_draw_hand(minute_angle, MINUTE_HAND_LENGTH, 7.5)
	_draw_hand(second_angle, SECOND_HAND_LENGTH, 9.0)
	draw_colored_polygon(PackedVector2Array([
		FACE_CENTER + Vector2(0.0, -12.0),
		FACE_CENTER + Vector2(12.0, 0.0),
		FACE_CENTER + Vector2(0.0, 12.0),
		FACE_CENTER + Vector2(-12.0, 0.0),
	]), Color("#E8A51B"))
	draw_colored_polygon(PackedVector2Array([
		FACE_CENTER + Vector2(0.0, -8.0),
		FACE_CENTER + Vector2(7.0, 0.0),
		FACE_CENTER + Vector2(0.0, 8.0),
		FACE_CENTER + Vector2(-7.0, 0.0),
	]), Color("#C21C71"))

func _draw_hand(angle: float, length: float, width: float) -> void:
	var direction := Vector2(sin(angle), -cos(angle))
	var start := FACE_CENTER - direction * 7.0
	var end := FACE_CENTER + direction * length
	draw_line(start + Vector2(1.0, 1.5), end + Vector2(1.0, 1.5), Color("#C7B9A6"), width + 2.0, true)
	draw_line(start, end, Color("#26143D"), width, true)
	draw_line(start, end, Color("#7952A3"), 2.0, true)
