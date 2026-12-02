extends Node2D

signal triggered(kind: String, hazard_position: Vector2)

const TILE_SIZE := 64.0
const BLADE_TAIL_PIXEL := Vector2(769.83010427, 393.01954656)
const BLADE_HEAD_PIXEL := Vector2(769.83010427, 1941.54303686)
const HEAD_HIT_FRACTION := 0.96
const HEAD_HIT_RADIUS := 20.0
const DEBUG_POINT_COUNT := 40

@export_range(0.0, 80.0, 0.5) var swing_angle_deg := 35.0
@export_range(0.2, 10.0, 0.1) var swing_period := 2.4
@export_range(0.0, 1.0, 0.01) var start_phase := 0.0
@export_range(1.0, 10.0, 0.25) var blade_length_tiles := 5.0

@onready var blade := $Blade as Sprite2D
@onready var hitbox := $Hitbox as Area2D
@onready var hitbox_shape := $Hitbox/CollisionShape2D as CollisionShape2D
@onready var tip_glow := $TipGlow as Sprite2D
@onready var debug_pivot := $DebugPivot as Polygon2D
@onready var debug_tail := $DebugTail as Polygon2D
@onready var debug_head := $DebugHead as Polygon2D
@onready var hitbox_debug := $HitboxDebug as Line2D

var elapsed := 0.0
var blade_length_px := 0.0
var blade_scale := 1.0
var _debug_visible := false
var _debug_cycle_elapsed := 0.0
var _debug_swing_index := 0
var _rest_pivot_position := Vector2.ZERO
var _rest_tail_position := Vector2.ZERO
var _rest_head_position := Vector2.ZERO
var _max_pivot_distance := 0.0
var _max_tail_distance := 0.0
var _max_head_distance := 0.0
var _max_head_lateral_distance := 0.0

func _ready() -> void:
	z_index = 3
	add_to_group("floor2_pendulum_blades")
	swing_period = maxf(swing_period, 0.2)
	start_phase = fposmod(start_phase, 1.0)
	blade_length_px = maxf(1.0, blade_length_tiles) * TILE_SIZE
	_setup_art()
	_setup_hitbox()
	_setup_tip_glow()
	_setup_debug_markers()
	_rest_pivot_position = global_position
	_rest_tail_position = blade.to_global(BLADE_TAIL_PIXEL)
	_rest_head_position = blade.to_global(BLADE_HEAD_PIXEL)
	hitbox.body_entered.connect(_on_hitbox_body_entered)

func _physics_process(delta: float) -> void:
	elapsed += delta
	var phase := TAU * (elapsed / swing_period + start_phase)
	rotation = deg_to_rad(swing_angle_deg) * sin(phase)
	if _debug_visible:
		_track_swing_motion(delta)

func set_debug_visible(visible: bool) -> void:
	_debug_visible = visible
	if not is_node_ready():
		return
	debug_pivot.visible = visible
	debug_tail.visible = visible
	debug_head.visible = visible
	hitbox_debug.visible = visible
	if visible:
		_reset_swing_measurements()

func _setup_art() -> void:
	blade_length_px = blade_length_tiles * TILE_SIZE
	blade_scale = blade_length_px / BLADE_TAIL_PIXEL.distance_to(BLADE_HEAD_PIXEL)
	blade.centered = false
	blade.position = -BLADE_TAIL_PIXEL * blade_scale
	blade.rotation = 0.0
	blade.offset = Vector2.ZERO
	blade.scale = Vector2.ONE * blade_scale
	blade.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func _setup_hitbox() -> void:
	hitbox.position = Vector2.DOWN * blade_length_px * HEAD_HIT_FRACTION
	hitbox.collision_layer = 0
	hitbox.collision_mask = 1
	var head_shape := hitbox_shape.shape as CircleShape2D
	head_shape.radius = HEAD_HIT_RADIUS

func _setup_tip_glow() -> void:
	tip_glow.position = Vector2.DOWN * blade_length_px
	tip_glow.scale = Vector2.ONE * 0.5
	tip_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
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
	tip_glow.texture = texture
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	tip_glow.material = material

func _setup_debug_markers() -> void:
	debug_pivot.polygon = _circle_points(10.0)
	debug_tail.polygon = _circle_points(5.5)
	debug_head.polygon = _circle_points(8.0)
	debug_pivot.color = Color(0.15, 1.0, 0.3, 1.0)
	debug_tail.color = Color(0.15, 0.45, 1.0, 1.0)
	debug_head.color = Color(1.0, 0.15, 0.12, 1.0)
	debug_pivot.position = Vector2.ZERO
	debug_tail.position = to_local(blade.to_global(BLADE_TAIL_PIXEL))
	debug_head.position = to_local(blade.to_global(BLADE_HEAD_PIXEL))
	hitbox_debug.position = to_local(hitbox.global_position)
	hitbox_debug.points = _circle_points(HEAD_HIT_RADIUS)

func _circle_points(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(DEBUG_POINT_COUNT + 1):
		var angle := TAU * float(index) / float(DEBUG_POINT_COUNT)
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points

func _track_swing_motion(delta: float) -> void:
	var pivot_position := global_position
	var tail_position := blade.to_global(BLADE_TAIL_PIXEL)
	var head_position := blade.to_global(BLADE_HEAD_PIXEL)
	_max_pivot_distance = maxf(_max_pivot_distance, pivot_position.distance_to(_rest_pivot_position))
	_max_tail_distance = maxf(_max_tail_distance, tail_position.distance_to(_rest_tail_position))
	_max_head_distance = maxf(_max_head_distance, head_position.distance_to(_rest_head_position))
	_max_head_lateral_distance = maxf(
		_max_head_lateral_distance,
		absf(head_position.x - _rest_head_position.x)
	)
	_debug_cycle_elapsed += delta
	while _debug_cycle_elapsed >= swing_period:
		_debug_cycle_elapsed -= swing_period
		_debug_swing_index += 1
		UIDiagnostics.debug_log("PENDULUM %s swing=%d pivot_max=%.3fpx tail_max=%.3fpx head_max=%.3fpx head_lateral=%.3fpx" % [
			name,
			_debug_swing_index,
			_max_pivot_distance,
			_max_tail_distance,
			_max_head_distance,
			_max_head_lateral_distance
		])
		_reset_swing_measurements()

func _reset_swing_measurements() -> void:
	_debug_cycle_elapsed = 0.0
	_max_pivot_distance = 0.0
	_max_tail_distance = 0.0
	_max_head_distance = 0.0
	_max_head_lateral_distance = 0.0

func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.get_meta("kind", "") == "player":
		triggered.emit("pendulum", global_position)
