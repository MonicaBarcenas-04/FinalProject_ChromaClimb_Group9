extends Area2D
class_name BlackGlass

signal touched(player: Node2D)

const CONTACT_COOLDOWN_MSEC := 500
const RESPAWN_PROTECTION_MSEC := 1500
const SPRITE_SIZE := 64.0
const SOURCE_SIZE := 256.0
const SOURCE_FEET_Y := 252.5

@onready var glow := $Glow as Sprite2D
@onready var sprite := $Sprite as Sprite2D

var _elapsed := 0.0
var _next_contact_msec := 0

func _ready() -> void:
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.scale = Vector2.ONE * (SPRITE_SIZE / SOURCE_SIZE)
	sprite.position.y = -((SOURCE_FEET_Y - SOURCE_SIZE * 0.5) * sprite.scale.y)
	_setup_radial_glow()
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_elapsed = fposmod(_elapsed + delta, 2.5)
	var pulse := (sin(_elapsed * TAU / 2.5) + 1.0) * 0.5
	glow.modulate.a = lerpf(0.2, 0.35, pulse)

func get_collision_rect() -> Rect2:
	var polygon := $CollisionPolygon as CollisionPolygon2D
	var points := polygon.polygon
	if points.is_empty():
		return Rect2(global_position, Vector2.ZERO)
	var local_rect := Rect2(points[0], Vector2.ZERO)
	for point in points:
		local_rect = local_rect.expand(point)
	return polygon.global_transform * local_rect

func _setup_radial_glow() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.45, 0.32, 0.95, 1.0))
	gradient.set_color(1, Color(0.45, 0.32, 0.95, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 128
	texture.height = 128
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	glow.texture = texture
	glow.scale = Vector2(0.82, 0.82)
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func _on_body_entered(body: Node2D) -> void:
	if body.get_meta("kind", "") != "player":
		return
	var now := Time.get_ticks_msec()
	if now < _next_contact_msec or now < int(body.get_meta("black_glass_protected_until", 0)):
		return
	_next_contact_msec = now + CONTACT_COOLDOWN_MSEC
	body.set_meta("black_glass_protected_until", now + RESPAWN_PROTECTION_MSEC)
	if body.has_method("play_hurt"):
		body.call("play_hurt")
	else:
		var visual := body.get_node_or_null("Visual")
		if visual != null and visual.has_method("play_hurt"):
			visual.call("play_hurt")
	touched.emit(body)
