extends Area2D
class_name TowerHazard

signal triggered(kind: String, hazard_position: Vector2)

@export var kind := "steam"
@export var width := 60.0
@export var height := 60.0
@export var length := 520.0
@export var speed := 60.0
var elapsed := 0.0
var active := true
var warning := false
var burst_seen := false

func _ready() -> void:
	var shockwave_collision := get_node("ShockwaveCollision") as CollisionShape2D
	var steam_collision := get_node("SteamCollision") as CollisionShape2D
	var pendulum_collision := get_node("PendulumCollision") as CollisionPolygon2D
	var rectangle_collision := get_node("RectangleCollision") as CollisionShape2D
	shockwave_collision.disabled = kind != "shockwave"
	steam_collision.disabled = kind != "steam"
	pendulum_collision.disabled = kind != "pendulum"
	rectangle_collision.disabled = kind in ["steam", "pendulum", "shockwave"]
	(steam_collision.shape as CircleShape2D).radius = maxf(width, height) * 0.5
	pendulum_collision.position = Vector2.ZERO
	(rectangle_collision.shape as RectangleShape2D).size = Vector2(width, height)
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if kind == "steam":
		elapsed = fmod(elapsed + delta, 2.0)
		warning = elapsed >= 1.45
		active = elapsed >= 1.7
		if not active:
			burst_seen = false
		elif not burst_seen:
			for body in get_overlapping_bodies():
				if body.get_meta("kind", "") == "player":
					triggered.emit(kind, global_position)
			burst_seen = true
	elif kind == "pendulum":
		elapsed += delta
		rotation = sin(elapsed * TAU / 3.2) * deg_to_rad(35.0)
	elif kind == "shockwave":
		elapsed = fmod(elapsed + delta, 2.4)
		active = elapsed >= 0.45 and elapsed < 1.55
		warning = elapsed < 0.45
		var shape := get_child(0).shape as CircleShape2D
		shape.radius = maxf(20.0, (elapsed - 0.45) * 440.0) if active else 20.0
	elif kind == "umbra":
		position.y -= speed * delta

func _on_body_entered(body: Node2D) -> void:
	if body.get_meta("kind", "") != "player":
		return
	if kind == "pendulum" or kind == "umbra":
		triggered.emit(kind, global_position)
	elif kind == "shockwave" and active and body.dash_timer <= 0.0:
		triggered.emit(kind, global_position)
