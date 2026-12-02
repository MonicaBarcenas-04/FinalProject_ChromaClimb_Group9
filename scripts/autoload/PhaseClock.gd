extends Node

signal beat_changed(beat_index: int)

var beat_length: float = 2.0
var beat_index: int = 0
var elapsed: float = 0.0
var active := true
var reduced_flashing := false

func reset(length: float = 2.0) -> void:
    beat_length = length
    elapsed = 0.0
    beat_index = 0
    emit_signal("beat_changed", beat_index)

func _process(delta: float) -> void:
    if not active:
        return

    elapsed += delta
    var target_beat := int(floor(elapsed / beat_length))
    if target_beat != beat_index:
        beat_index = target_beat
        emit_signal("beat_changed", beat_index)

func color_for_cycle(colors: Array) -> String:
    if colors.is_empty():
        return "red"
    return String(colors[beat_index % colors.size()])
