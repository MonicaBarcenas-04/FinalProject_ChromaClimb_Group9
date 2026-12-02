extends Area2D
class_name ColorCollectible

signal collected(kind: String, color_name: String, item: Area2D)

const SHARD_CELL_SIZE := Vector2(362.0, 724.0)
const SHARD_REGION_BY_COLOR := {
	"red": 0,
	"yellow": 1,
	"blue": 2,
	"orange": 3,
	"green": 4,
	"purple": 5,
}

@export var kind := "shard"
@export var color_name := "yellow"
var phase := 0.0
var _collected := false
@onready var visual := get_node("Visual") as Node2D
@onready var shard_visual := get_node("Visual/Shard") as Sprite2D
@onready var spark_visual := get_node("Visual/Spark") as Sprite2D

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	shard_visual.visible = kind != "spark"
	spark_visual.visible = kind == "spark"
	if kind == "spark":
		return

	var region_index: int = SHARD_REGION_BY_COLOR.get(color_name.to_lower(), -1)
	if region_index < 0:
		push_error("No shard artwork for color: %s" % color_name)
		shard_visual.visible = false
		return
	shard_visual.region_rect = Rect2(
		Vector2(region_index * SHARD_CELL_SIZE.x, 0.0),
		SHARD_CELL_SIZE
	)

func _process(delta: float) -> void:
	phase += delta
	visual.position.y = sin(phase * 2.5) * 4.0

func _on_body_entered(body: Node2D) -> void:
	if not _collected and body.get_meta("kind", "") == "player":
		_collected = true
		set_deferred("monitoring", false)
		collected.emit(kind, color_name, self)

