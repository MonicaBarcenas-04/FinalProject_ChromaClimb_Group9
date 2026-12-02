extends Node2D

const BLADE_PIVOT_FRACTION := Vector2(1810.0 / 2170.0, 160.0 / 725.0)
const BLADE_TIP_FRACTION := Vector2(355.0 / 2170.0, 690.0 / 725.0)

@onready var hazard := get_parent() as TowerHazard
@onready var steam := get_node("Steam") as Sprite2D
@onready var pendulum := get_node("Pendulum") as Node2D
@onready var pendulum_blade := get_node("Pendulum/Blade") as Sprite2D
@onready var pendulum_glow := get_node("Pendulum/Glow") as Sprite2D
@onready var shockwave := get_node("Shockwave") as Sprite2D
@onready var umbra := get_node("Umbra") as Node2D
@onready var umbra_body := get_node("Umbra/Body") as Sprite2D

func _ready() -> void:
	steam.visible = hazard.kind == "steam"
	pendulum.visible = hazard.kind == "pendulum"
	shockwave.visible = hazard.kind == "shockwave"
	umbra.visible = hazard.kind == "umbra"
	steam.position.y = -18.0
	if hazard.kind == "pendulum":
		hazard.z_index = 3
		_setup_pendulum_blade()
	umbra_body.scale = Vector2(hazard.width / 600.0, hazard.height / 100.0)
	if hazard.kind == "umbra" and hazard.get_parent().get("level_id") == "floor_5":
		_add_floor5_umbra_rim()

func _add_floor5_umbra_rim() -> void:
	var rim := Sprite2D.new()
	rim.name = "Floor5UmbraRim"
	rim.texture = umbra_body.texture
	rim.scale = umbra_body.scale * 1.015
	rim.position = umbra_body.position
	rim.z_index = -1
	rim.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rim.modulate = Color("#B9A0FF", 0.62)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	rim.material = additive
	umbra.add_child(rim)

func _process(_delta: float) -> void:
	if hazard.kind == "shockwave":
		var shape := hazard.get_child(0).shape as CircleShape2D
		shockwave.scale = Vector2.ONE * shape.radius / 55.0
		shockwave.modulate.a = 0.22 if PhaseClock.reduced_flashing else 0.48
	elif hazard.kind == "steam":
		var puff_alpha := 0.18 if PhaseClock.reduced_flashing else 0.48 if hazard.active else 0.24 if hazard.warning else 0.12
		steam.modulate.a = puff_alpha
		steam.position.y = -18.0 - hazard.elapsed * 16.0 if hazard.active and not PhaseClock.reduced_flashing else -18.0

func _setup_pendulum_blade() -> void:
	var texture_size := Vector2(pendulum_blade.texture.get_size())
	var pivot := texture_size * BLADE_PIVOT_FRACTION
	var blade_tip := texture_size * BLADE_TIP_FRACTION
	var blade_axis := blade_tip - pivot
	if blade_axis.is_zero_approx():
		push_error("Pendulum blade image has invalid pivot/head positions.")
		return

	pendulum_blade.offset = texture_size * 0.5 - pivot
	pendulum_blade.rotation = Vector2.DOWN.angle() - blade_axis.angle()
	pendulum_blade.scale = Vector2.ONE * (hazard.length / blade_axis.length())
	pendulum_blade.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pendulum_glow.position = Vector2.DOWN * hazard.length
	_setup_pendulum_glow()

func _setup_pendulum_glow() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.95, 0.05, 0.22, 0.38))
	gradient.set_color(1, Color(0.95, 0.05, 0.22, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 128
	texture.height = 128
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	pendulum_glow.texture = texture
	pendulum_glow.scale = Vector2.ONE * 0.5
	pendulum_glow.modulate = Color(1.0, 0.35, 0.6, 0.9)
	pendulum_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	pendulum_glow.material = material
