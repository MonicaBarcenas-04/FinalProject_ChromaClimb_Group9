extends SceneTree

const OUTPUT_DIR := "res://pics/cosmetics"
const SOURCE_CANDIDATES := [
	"res://pics/Lumi_s_Vibrant_Fantasy_Wardrobe_Sheet.png",
	"res://pics/Lumi’s Vibrant Fantasy Wardrobe Sheet.png",
	"res://../Lumi’s Vibrant Fantasy Wardrobe Sheet.png",
]
const DEFAULT_MERGE_GAP := 12
const CROP_PADDING := 4
const ALPHA_THRESHOLD := 64
const CHECKER_SIZE := 10
const CELL_WIDTH := 220
const CELL_HEIGHT := 230
const CONTACT_COLUMNS := 6

const EXPECTED_COUNTS := {
	"outfit": 6,
	"hair": 6,
	"trail_icon": 6,
}

const BITMAP_FONT := {
	"A": ["010", "101", "111", "101", "101"], "B": ["110", "101", "110", "101", "110"],
	"C": ["011", "100", "100", "100", "011"], "D": ["110", "101", "101", "101", "110"],
	"E": ["111", "100", "110", "100", "111"], "F": ["111", "100", "110", "100", "100"],
	"G": ["011", "100", "101", "101", "011"], "H": ["101", "101", "111", "101", "101"],
	"I": ["111", "010", "010", "010", "111"], "J": ["001", "001", "001", "101", "010"],
	"K": ["101", "101", "110", "101", "101"], "L": ["100", "100", "100", "100", "111"],
	"M": ["101", "111", "111", "101", "101"], "N": ["101", "111", "111", "111", "101"],
	"O": ["010", "101", "101", "101", "010"], "P": ["110", "101", "110", "100", "100"],
	"Q": ["010", "101", "101", "111", "011"], "R": ["110", "101", "110", "101", "101"],
	"S": ["011", "100", "010", "001", "110"], "T": ["111", "010", "010", "010", "010"],
	"U": ["101", "101", "101", "101", "111"], "V": ["101", "101", "101", "101", "010"],
	"W": ["101", "101", "111", "111", "101"], "X": ["101", "101", "010", "101", "101"],
	"Y": ["101", "101", "010", "010", "010"], "Z": ["111", "001", "010", "100", "111"],
	"0": ["111", "101", "101", "101", "111"], "1": ["010", "110", "010", "010", "111"],
	"2": ["110", "001", "010", "100", "111"], "3": ["110", "001", "010", "001", "110"],
	"4": ["101", "101", "111", "001", "001"], "5": ["111", "100", "110", "001", "110"],
	"6": ["011", "100", "110", "101", "010"], "7": ["111", "001", "010", "010", "010"],
	"8": ["010", "101", "010", "101", "010"], "9": ["010", "101", "011", "001", "110"],
	"_": ["000", "000", "000", "000", "111"], ".": ["000", "000", "000", "010", "010"],
	"-": ["000", "000", "111", "000", "000"],
}

var merge_gap := DEFAULT_MERGE_GAP
var source_image: Image
var source_width := 0
var source_height := 0
var source_data := PackedByteArray()
var unsorted_names: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	merge_gap = _read_merge_gap()
	var source_path := _find_source()
	if source_path.is_empty():
		push_error("Wardrobe sheet not found. Expected res://pics/Lumi_s_Vibrant_Fantasy_Wardrobe_Sheet.png or its sibling Unicode-named source.")
		quit(1)
		return

	source_image = Image.load_from_file(source_path)
	if source_image == null or source_image.is_empty():
		push_error("Could not load wardrobe sheet: " + source_path)
		quit(1)
		return
	source_image.convert(Image.FORMAT_RGBA8)
	source_width = source_image.get_width()
	source_height = source_image.get_height()
	source_data = source_image.get_data()
	var has_transparency := _has_real_transparency()
	if not has_transparency:
		_remove_edge_connected_white_background()
		source_data = source_image.get_data()

	var rects := _find_connected_regions()
	rects = _merge_nearby_regions(rects, merge_gap)
	_clear_previous_generated_images(ProjectSettings.globalize_path(OUTPUT_DIR))
	var items := _classify_and_save(rects)
	if items.is_empty():
		push_error("No wardrobe sprites were detected.")
		quit(1)
		return
	_write_contact_sheet(items)
	_print_report(items, has_transparency)
	quit()

func _find_source() -> String:
	for candidate in SOURCE_CANDIDATES:
		var absolute_path := ProjectSettings.globalize_path(candidate)
		if FileAccess.file_exists(absolute_path):
			return absolute_path
	return ""

func _read_merge_gap() -> int:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--merge-gap="):
			return maxi(0, int(argument.trim_prefix("--merge-gap=")))
	return DEFAULT_MERGE_GAP

func _has_real_transparency() -> bool:
	for offset in range(3, source_data.size(), 4):
		if source_data[offset] < 250:
			return true
	return false

func _find_connected_regions() -> Array[Rect2i]:
	var area := source_width * source_height
	var visited := PackedByteArray()
	visited.resize(area)
	var queue := PackedInt32Array()
	var rects: Array[Rect2i] = []
	for seed in range(area):
		var alpha_offset := seed * 4 + 3
		if visited[seed] != 0 or source_data[alpha_offset] <= ALPHA_THRESHOLD:
			continue
		queue.clear()
		queue.append(seed)
		visited[seed] = 1
		var head := 0
		var min_x := source_width
		var min_y := source_height
		var max_x := 0
		var max_y := 0
		var pixels := 0
		while head < queue.size():
			var pixel_index := queue[head]
			head += 1
			pixels += 1
			var x := pixel_index % source_width
			var y := int(pixel_index / source_width)
			min_x = mini(min_x, x)
			min_y = mini(min_y, y)
			max_x = maxi(max_x, x)
			max_y = maxi(max_y, y)
			for ny in range(maxi(0, y - 1), mini(source_height, y + 2)):
				for nx in range(maxi(0, x - 1), mini(source_width, x + 2)):
					var neighbor := ny * source_width + nx
					if visited[neighbor] == 0 and source_data[neighbor * 4 + 3] > ALPHA_THRESHOLD:
						visited[neighbor] = 1
						queue.append(neighbor)
		if pixels >= 3:
			rects.append(Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1))
	print("Connected alpha regions: %d" % rects.size())
	return rects

func _merge_nearby_regions(regions: Array[Rect2i], gap: int) -> Array[Rect2i]:
	var changed := true
	while changed:
		changed = false
		for i in range(regions.size()):
			for j in range(i + 1, regions.size()):
				if _should_merge(regions[i], regions[j], gap):
					var left := mini(regions[i].position.x, regions[j].position.x)
					var top := mini(regions[i].position.y, regions[j].position.y)
					var right := maxi(regions[i].end.x, regions[j].end.x)
					var bottom := maxi(regions[i].end.y, regions[j].end.y)
					regions[i] = Rect2i(left, top, right - left, bottom - top)
					regions.remove_at(j)
					changed = true
					break
			if changed:
				break
	print("Merged sprite clusters (gap %d px): %d" % [gap, regions.size()])
	return regions

func _should_merge(a: Rect2i, b: Rect2i, gap: int) -> bool:
	if _rect_distance(a, b) > float(gap):
		return false
	var center_a := a.position + a.size / 2
	var center_b := b.position + b.size / 2
	var category_a := _classify_category(center_a, a.size)
	var category_b := _classify_category(center_b, b.size)
	if category_a.is_empty() or category_a != category_b or category_a in ["gem_icon", "trail_icon"]:
		return false
	var area_a := a.size.x * a.size.y
	var area_b := b.size.x * b.size.y
	return mini(area_a, area_b) <= maxi(area_a, area_b) * 0.2

func _rect_distance(a: Rect2i, b: Rect2i) -> float:
	var dx := maxf(0.0, maxf(float(a.position.x - b.end.x), float(b.position.x - a.end.x)))
	var dy := maxf(0.0, maxf(float(a.position.y - b.end.y), float(b.position.y - a.end.y)))
	return sqrt(dx * dx + dy * dy)

func _classify_and_save(regions: Array[Rect2i]) -> Array[Dictionary]:
	var categorized: Array[Dictionary] = []
	var counts: Dictionary = {}
	for rect in regions:
		var center := rect.position + rect.size / 2
		var category := _classify_category(center, rect.size)
		var color := _dominant_color(rect)
		if category.is_empty() or color.is_empty():
			continue
		var key := category + "|" + color
		counts[key] = int(counts.get(key, 0)) + 1
		categorized.append({"rect": rect, "category": category, "color": color, "sort_row": _source_row(center.y), "center_x": center.x})

	categorized.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["sort_row"]) == int(b["sort_row"]):
			return int(a["center_x"]) < int(b["center_x"])
		return int(a["sort_row"]) < int(b["sort_row"])
	)

	var ordinals: Dictionary = {}
	var output_path := ProjectSettings.globalize_path(OUTPUT_DIR)
	DirAccess.make_dir_recursive_absolute(output_path)
	var items: Array[Dictionary] = []
	var unsorted_index := 0
	for record in categorized:
		var category := String(record["category"])
		var color := String(record["color"])
		var key := category + "|" + color
		var ordinal := int(ordinals.get(key, 0)) + 1
		ordinals[key] = ordinal
		var stem := "%s_%s" % [category, color]
		if int(counts[key]) > 1:
			stem += "_%d" % ordinal
		var rect: Rect2i = record["rect"]
		var crop_rect := Rect2i(
			maxi(0, rect.position.x - CROP_PADDING),
			maxi(0, rect.position.y - CROP_PADDING),
			mini(source_width, rect.end.x + CROP_PADDING) - maxi(0, rect.position.x - CROP_PADDING),
			mini(source_height, rect.end.y + CROP_PADDING) - maxi(0, rect.position.y - CROP_PADDING)
		)
		var crop := source_image.get_region(crop_rect)
		_prune_tiny_alpha_islands(crop, 18)
		var file_name := stem + ".png"
		var file_path := output_path.path_join(category).path_join(file_name)
		DirAccess.make_dir_recursive_absolute(output_path.path_join(category))
		var save_error := crop.save_png(file_path)
		if save_error != OK:
			push_error("Could not save slice: " + file_path)
			continue
		items.append({
			"file": file_name,
			"category": category,
			"color": color,
			"width": crop.get_width(),
			"height": crop.get_height(),
			"image": crop,
			"row_y": int(record["sort_row"]),
			"row_x": int(record["center_x"]),
		})

	# Keep low-confidence or unassigned regions visible in the audit rather than guessing.
	for rect in regions:
		var center := rect.position + rect.size / 2
		var category := _classify_category(center, rect.size)
		var color := _dominant_color(rect)
		if not category.is_empty() and not color.is_empty():
			continue
		unsorted_index += 1
		var crop_rect := Rect2i(maxi(0, rect.position.x - CROP_PADDING), maxi(0, rect.position.y - CROP_PADDING), mini(source_width, rect.end.x + CROP_PADDING) - maxi(0, rect.position.x - CROP_PADDING), mini(source_height, rect.end.y + CROP_PADDING) - maxi(0, rect.position.y - CROP_PADDING))
		var crop := source_image.get_region(crop_rect)
		var name := "unsorted_%03d.png" % unsorted_index
		var unsorted_dir := output_path.path_join("_unsorted")
		DirAccess.make_dir_recursive_absolute(unsorted_dir)
		crop.save_png(unsorted_dir.path_join(name))
		unsorted_names.append(name)
		items.append({"file": name, "category": "_unsorted", "color": "unknown", "width": crop.get_width(), "height": crop.get_height(), "image": crop, "row_y": center.y, "row_x": center.x})
	return items

func _classify_category(center: Vector2i, size: Vector2i) -> String:
	var x := center.x
	var y := center.y
	if y < 275:
		return "outfit"
	if y < 475:
		return "hair"
	if y < 635:
		return ""
	if y < 735:
		return "goggles" if x < 1000 else "hat"
	if y < 830:
		# This band contains three hats, two bows and one bandana/scarf before the gems.
		if x < 480:
			return "hat"
		if x < 790:
			return "bow"
		if x < 980:
			return "scarf"
		return "gem_icon"
	if y < 940:
		if x < 560:
			return "bow"
		if x < 1120:
			return "scarf"
		if x < 1270:
			return "crown"
		return "gem_icon"
	if x < 940:
		return "crown"
	if 1000 <= x and x < 1405:
		return "trail_icon"
	return "gem_icon"

func _source_row(center_y: int) -> int:
	if center_y < 275:
		return 0
	if center_y < 475:
		return 1
	if center_y < 635:
		return 2
	if center_y < 735:
		return 3
	if center_y < 830:
		return 4
	if center_y < 940:
		return 5
	return 6

func _dominant_color(rect: Rect2i) -> String:
	var totals := {"red": 0.0, "orange": 0.0, "yellow": 0.0, "green": 0.0, "blue": 0.0, "purple": 0.0}
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var offset := (y * source_width + x) * 4
			if source_data[offset + 3] < 128:
				continue
			var pixel := Color8(source_data[offset], source_data[offset + 1], source_data[offset + 2], source_data[offset + 3])
			if pixel.s < 0.28 or pixel.v < 0.12:
				continue
			var hue := pixel.h
			var hue_weight := pixel.s * pixel.v
			if hue < 0.03 or hue >= 0.97:
				totals["red"] = float(totals["red"]) + hue_weight
			elif hue < 0.10:
				totals["orange"] = float(totals["orange"]) + hue_weight
			elif hue < 0.18:
				totals["yellow"] = float(totals["yellow"]) + hue_weight
			elif hue < 0.43:
				totals["green"] = float(totals["green"]) + hue_weight
			elif hue < 0.70:
				totals["blue"] = float(totals["blue"]) + hue_weight
			else:
				totals["purple"] = float(totals["purple"]) + hue_weight
	var chosen := ""
	var maximum := 0
	for color_name in ["red", "orange", "yellow", "green", "blue", "purple"]:
		if int(totals[color_name]) > maximum:
			maximum = int(totals[color_name])
			chosen = color_name
	return chosen

func _write_contact_sheet(items: Array[Dictionary]) -> void:
	var columns := CONTACT_COLUMNS
	var rows := int(ceil(float(items.size()) / float(columns)))
	var sheet := Image.create(columns * CELL_WIDTH, rows * CELL_HEIGHT, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#20202a"))
	for index in range(items.size()):
		var cell_x := (index % columns) * CELL_WIDTH
		var cell_y := int(index / columns) * CELL_HEIGHT
		_draw_checker(sheet, Rect2i(cell_x + 10, cell_y + 8, CELL_WIDTH - 20, 190))
		var source: Image = items[index]["image"]
		var target := Vector2i(source.get_width(), source.get_height())
		var maximum_width := CELL_WIDTH - 36
		var maximum_height := 170
		var scale_factor := minf(minf(float(maximum_width) / float(target.x), float(maximum_height) / float(target.y)), 1.0)
		target = Vector2i(maxi(1, int(round(target.x * scale_factor))), maxi(1, int(round(target.y * scale_factor))))
		var resized := source.duplicate()
		if resized.get_width() != target.x or resized.get_height() != target.y:
			resized.resize(target.x, target.y, Image.INTERPOLATE_LANCZOS)
		var sprite_pos := Vector2i(cell_x + (CELL_WIDTH - target.x) / 2, cell_y + 12 + (178 - target.y) / 2)
		_blend_image(sheet, resized, sprite_pos)
		var label := String(items[index]["file"])
		_draw_bitmap_text(sheet, label.to_upper(), Vector2i(cell_x + 8, cell_y + 204), 2, Color.WHITE)
	var contact_path := ProjectSettings.globalize_path(OUTPUT_DIR.path_join("_contact_sheet.png"))
	var error := sheet.save_png(contact_path)
	if error != OK:
		push_error("Could not save contact sheet: " + contact_path)

func _draw_checker(sheet: Image, rect: Rect2i) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var light := ((int(x / CHECKER_SIZE) + int(y / CHECKER_SIZE)) % 2) == 0
			sheet.set_pixel(x, y, Color("#b9b9c3") if light else Color("#777783"))

func _blend_image(destination: Image, source: Image, position: Vector2i) -> void:
	for y in range(source.get_height()):
		for x in range(source.get_width()):
			var foreground := source.get_pixel(x, y)
			if foreground.a <= 0.0:
				continue
			var target_x := position.x + x
			var target_y := position.y + y
			var background := destination.get_pixel(target_x, target_y)
			var alpha := foreground.a
			destination.set_pixel(target_x, target_y, Color(
				foreground.r * alpha + background.r * (1.0 - alpha),
				foreground.g * alpha + background.g * (1.0 - alpha),
				foreground.b * alpha + background.b * (1.0 - alpha),
				1.0
			))

func _prune_tiny_alpha_islands(image: Image, minimum_pixels: int) -> void:
	# Removes isolated antialiasing specks while retaining the original sprite alpha.
	var width := image.get_width()
	var height := image.get_height()
	var visited := PackedByteArray()
	visited.resize(width * height)
	var queue := PackedInt32Array()
	for start in range(width * height):
		if visited[start] != 0:
			continue
		var sx := start % width
		var sy := int(start / width)
		if image.get_pixel(sx, sy).a < 0.25:
			visited[start] = 1
			continue
		queue.clear()
		queue.append(start)
		visited[start] = 1
		var head := 0
		while head < queue.size():
			var current := queue[head]
			head += 1
			var x := current % width
			var y := int(current / width)
			for ny in range(maxi(0, y - 1), mini(height, y + 2)):
				for nx in range(maxi(0, x - 1), mini(width, x + 2)):
					var neighbor := ny * width + nx
					if visited[neighbor] != 0 or image.get_pixel(nx, ny).a < 0.25:
						continue
					visited[neighbor] = 1
					queue.append(neighbor)
		if queue.size() < minimum_pixels:
			for pixel_index in queue:
				image.set_pixel(pixel_index % width, int(pixel_index / width), Color.TRANSPARENT)

func _draw_bitmap_text(image: Image, text: String, position: Vector2i, scale_factor: int, color: Color) -> void:
	var cursor_x := position.x
	for character in text:
		var glyph: Array = BITMAP_FONT.get(character, ["000", "000", "000", "000", "000"])
		for row in range(glyph.size()):
			for column in range(String(glyph[row]).length()):
				if String(glyph[row]).substr(column, 1) != "1":
					continue
				for sy in range(scale_factor):
					for sx in range(scale_factor):
						var px := cursor_x + column * scale_factor + sx
						var py := position.y + row * scale_factor + sy
						if px >= 0 and px < image.get_width() and py >= 0 and py < image.get_height():
							image.set_pixel(px, py, color)
		cursor_x += 4 * scale_factor

func _remove_edge_connected_white_background() -> void:
	# Used only for an opaque white/near-white sheet. Transparent source sheets are left untouched.
	var area := source_width * source_height
	var background := PackedByteArray()
	background.resize(area)
	var queue := PackedInt32Array()
	for x in range(source_width):
		_enqueue_white_background(x, background, queue)
		_enqueue_white_background((source_height - 1) * source_width + x, background, queue)
	for y in range(source_height):
		_enqueue_white_background(y * source_width, background, queue)
		_enqueue_white_background(y * source_width + source_width - 1, background, queue)
	var head := 0
	while head < queue.size():
		var position := queue[head]
		head += 1
		var px := position % source_width
		var py := int(position / source_width)
		for ny in range(maxi(0, py - 1), mini(source_height, py + 2)):
			for nx in range(maxi(0, px - 1), mini(source_width, px + 2)):
				_enqueue_white_background(ny * source_width + nx, background, queue)
	# Remove only edge-connected near-white pixels, preserving enclosed white details.
	for position in queue:
		source_image.set_pixel(position % source_width, int(position / source_width), Color.TRANSPARENT)

func _clear_previous_generated_images(directory_path: String) -> void:
	# Makes reruns deterministic while leaving unrelated files in the output folder intact.
	var directory := DirAccess.open(directory_path)
	if directory == null:
		return
	directory.list_dir_begin()
	var entry := directory.get_next()
	while not entry.is_empty():
		if entry == "." or entry == "..":
			entry = directory.get_next()
			continue
		var entry_path := directory_path.path_join(entry)
		if directory.current_is_dir():
			_clear_previous_generated_images(entry_path)
		elif entry.ends_with(".png") or entry.ends_with(".png.import"):
			DirAccess.remove_absolute(entry_path)
		entry = directory.get_next()
	directory.list_dir_end()

func _enqueue_white_background(position: int, visited: PackedByteArray, queue: PackedInt32Array) -> void:
	if position < 0 or position >= visited.size() or visited[position] != 0:
		return
	var offset := position * 4
	var red := int(source_data[offset])
	var green := int(source_data[offset + 1])
	var blue := int(source_data[offset + 2])
	if red < 235 or green < 235 or blue < 235:
		return
	visited[position] = 1
	queue.append(position)

func _print_report(items: Array[Dictionary], had_transparency: bool) -> void:
	var counts: Dictionary = {}
	print("Wardrobe slices from %dx%d; merge gap=%d px; source transparency=%s" % [source_width, source_height, merge_gap, str(had_transparency)])
	print("file_name | category | color | width x height")
	for item in items:
		var category := String(item["category"])
		counts[category] = int(counts.get(category, 0)) + 1
		print("%s | %s | %s | %d x %d" % [item["file"], category, item["color"], int(item["width"]), int(item["height"])])
	print("Counts per category:")
	for category in ["outfit", "hair", "goggles", "hat", "bow", "scarf", "crown", "gem_icon", "trail_icon", "_unsorted"]:
		print("  %s: %d" % [category, int(counts.get(category, 0))])
	for category in EXPECTED_COUNTS:
		var expected := int(EXPECTED_COUNTS[category])
		var actual := int(counts.get(category, 0))
		if actual < expected:
			push_warning("Expected at least %d %s items; detected %d." % [expected, category, actual])
	if unsorted_names.is_empty():
		print("Unsorted: none")
	else:
		print("Unsorted items: " + ", ".join(PackedStringArray(unsorted_names)))
	print("Contact sheet: " + OUTPUT_DIR.path_join("_contact_sheet.png"))
