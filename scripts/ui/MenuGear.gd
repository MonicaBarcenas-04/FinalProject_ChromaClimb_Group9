@tool
extends Node2D
class_name MenuGear

@export var radius := 80.0

func _process(delta: float) -> void:
	scale = Vector2.ONE * radius / 100.0
	rotation += deg_to_rad(6.0) * delta
