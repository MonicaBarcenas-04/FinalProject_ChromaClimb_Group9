extends Control

const IDLE_BOB_HEIGHT := 5.0
const IDLE_BOB_DURATION := 2.0

func _ready() -> void:
	pivot_offset = size * 0.5
	var target_position := position
	position.y += 18.0
	scale = Vector2(0.94, 0.94)
	modulate.a = 0.0

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position", target_position, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE, 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.55).set_delay(0.1)
	tween.tween_callback(_start_idle_bob.bind(target_position.y))

func _start_idle_bob(target_y: float) -> void:
	var tween := create_tween().set_loops()
	tween.tween_property(self, "position:y", target_y - IDLE_BOB_HEIGHT, IDLE_BOB_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "position:y", target_y, IDLE_BOB_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
