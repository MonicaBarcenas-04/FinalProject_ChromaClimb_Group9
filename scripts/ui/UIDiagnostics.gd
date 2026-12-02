extends RefCounted
class_name UIDiagnostics

const LOG_PATH := "user://ui_dump.log"
const VERBOSE_DEBUG_LOGS := false

static func debug_log(message: Variant) -> void:
	if VERBOSE_DEBUG_LOGS:
		print(message)

static func capture(screen_name: String, root: Node, node_paths: Array[String], resource_paths: Array[String]) -> void:
	var output := PackedStringArray()
	var resources_to_check := resource_paths.duplicate()
	if screen_name == "Workshop" and is_instance_valid(CosmeticCatalog):
		for item in CosmeticCatalog.items:
			for key in ["icon", "texture", "preview_image"]:
				var item_path := String(item.get(key, ""))
				if item_path.begins_with("res://") and not resources_to_check.has(item_path):
					resources_to_check.append(item_path)
	output.append("=== UI DUMP %s ===" % screen_name)
	if is_instance_valid(root):
		root.print_tree_pretty()
		_append_tree(root, 0, output)
	else:
		output.append("SCREEN_ROOT missing")
	for path in node_paths:
		var found := is_instance_valid(root) and root.get_node_or_null(NodePath(path)) != null
		var line := "NODE %s exists=%s" % [path, str(found)]
		print(line)
		output.append(line)
	for path in resources_to_check:
		var exists := ResourceLoader.exists(path)
		var file_exists := FileAccess.file_exists(path)
		var line := "RESOURCE %s ResourceLoader.exists=%s FileAccess.file_exists=%s" % [
			path, str(exists), str(file_exists)
		]
		print(line)
		output.append(line)
	output.append("=== END UI DUMP %s ===" % screen_name)
	_write_lines(output)

static func _append_tree(node: Node, depth: int, output: PackedStringArray) -> void:
	var indent := "  ".repeat(depth)
	var line := "%s%s (%s) path=%s owner=%s" % [
		indent,
		node.name,
		node.get_class(),
		String(node.get_path()) if node.is_inside_tree() else "<outside-tree>",
		String(node.owner.get_path()) if is_instance_valid(node.owner) and node.owner.is_inside_tree() else "<none>"
	]
	print(line)
	output.append(line)
	for child in node.get_children():
		_append_tree(child, depth + 1, output)

static func _write_lines(lines: PackedStringArray) -> void:
	var mode := FileAccess.READ_WRITE if FileAccess.file_exists(LOG_PATH) else FileAccess.WRITE_READ
	var file := FileAccess.open(LOG_PATH, mode)
	if file == null:
		push_error("UI diagnostics could not open %s" % LOG_PATH)
		return
	file.seek_end()
	for line in lines:
		file.store_line(line)
