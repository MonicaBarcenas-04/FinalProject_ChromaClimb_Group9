extends Node

const MAIN_SCENE := preload("res://scenes/levels/Main.tscn")

func _ready() -> void:
	call_deferred("_probe")

func _probe() -> void:
	var main := MAIN_SCENE.instantiate() as Node2D
	get_tree().root.add_child(main)
	await get_tree().process_frame
	main.call("_on_level_completed", 0, 0, 0.0, {})
	await get_tree().process_frame
	await get_tree().process_frame
	var results := main.get("current_screen") as Control
	var shell := results.get_node("Shell") as Control
	var frame := shell.get_node("Frame") as Control
	var column := results.get_node("ButtonColumn") as VBoxContainer
	UIDiagnostics.debug_log("PROBE viewport=%s results=%s results_size=%s shell=%s frame=%s column=%s" % [
		str(get_viewport().get_visible_rect()),
		str(results.get_global_rect()),
		str(results.size),
		str(shell.get_global_rect()),
		str(frame.get_global_rect()),
		str(column.get_global_rect())
	])
	for child in column.get_children():
		if child is Control:
			UIDiagnostics.debug_log("PROBE child=%s visible=%s rect=%s min=%s flags=%d" % [
				child.name,
				str(child.is_visible_in_tree()),
				str(child.get_global_rect()),
				str(child.custom_minimum_size),
				child.size_flags_horizontal
			])
			if child.name == "MainMenu":
				UIDiagnostics.debug_log("PROBE button=%s text=%s label=%s" % [
					str(child.get_global_rect()),
					(child as Button).text,
					str((child.get_node("Title") as Control).get_global_rect())
				])
	main.queue_free()
	await get_tree().process_frame
	get_tree().quit()
