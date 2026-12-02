extends Node2D

const CLOCK_PIVOT_RATIO := Vector2(0.50675, 0.261)
const TICK_INTERVAL := 1.0
const TICK_ROTATION := TAU / 60.0
const TICK_DURATION := 0.12

@onready var logo := get_parent() as TextureRect
@onready var hand := $ClockHand as Sprite2D

var tick_elapsed := 0.0
var target_rotation := 0.0
var tick_tween: Tween

func _ready() -> void:
	var texture_size := logo.texture.get_size()
	var fit_scale := minf(logo.size.x / texture_size.x, logo.size.y / texture_size.y)
	var image_offset := (logo.size - texture_size * fit_scale) * 0.5
	position = image_offset + texture_size * CLOCK_PIVOT_RATIO * fit_scale
	hand.scale = Vector2.ONE * fit_scale

func _process(delta: float) -> void:
	tick_elapsed += delta
	while tick_elapsed >= TICK_INTERVAL:
		tick_elapsed -= TICK_INTERVAL
		target_rotation += TICK_ROTATION
		if tick_tween != null and tick_tween.is_valid():
			tick_tween.kill()
		tick_tween = create_tween()
		tick_tween.tween_property(hand, "rotation", target_rotation, TICK_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
