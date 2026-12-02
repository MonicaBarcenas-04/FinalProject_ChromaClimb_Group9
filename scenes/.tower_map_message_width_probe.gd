extends SceneTree
func _initialize() -> void:
	var root := (load("res://scenes/ui/TowerMap.tscn") as PackedScene).instantiate()
	get_root().add_child(root)
	await process_frame
	var button := root.get_node("FloorButtons/Floor5") as Button
	var font := button.get_theme_font("font")
	for size in [16, 15, 14, 13, 12]:
		for message in ["COMPLETE WINDING STAIRS TO UNLOCK", "COMPLETE 1 CHALLENGE ON GEARWORKS BASE TO UNLOCK", "COMPLETE 1 CHALLENGE ON PENDULUM HALL TO UNLOCK", "COMPLETE 1 CHALLENGE ON GALLERY OF GLASS TO UNLOCK", "COMPLETE 1 CHALLENGE ON CHIME CHAMBER TO UNLOCK"]:
			print("MESSAGE_WIDTH size=%d width=%.1f text=%s" % [size, font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, message])
	quit()
