extends Node

const CATALOG_PATH := "res://data/cosmetics.json"
const PRICES_PATH := "res://data/cosmetic_prices.json"
const COSMETIC_ROOT := "res://pics/cosmetics"
const DEFAULT_ICONS := {
	"outfit": "res://pics/cosmetics/default_outfit.svg",
	"hair": "res://pics/cosmetics/default_hair.svg",
	"accessories": "res://pics/cosmetics/default_accessory.svg",
}
const ACCESSORY_FOLDERS := {
	"bow": {"slot": "hair"},
	"crown": {"slot": "head"},
	"goggles": {"slot": "face"},
	"hat": {"slot": "head"},
	"scarf": {"slot": "neck"},
	"wings": {"slot": "back"},
}

var _accessory_slots: Array[String] = ["head", "face", "neck", "hair"]
var categories: Array[Dictionary] = []
var items: Array[Dictionary] = []
var _items_by_id: Dictionary = {}
var _default_prices: Dictionary = {"outfit": 80, "hair": 60, "accessories": 40}
var _price_overrides: Dictionary = {}

func _ready() -> void:
	_load_prices()
	_load_catalog()
	_scan_asset_folders()
	_add_default_items()

func _load_prices() -> void:
	if not FileAccess.file_exists(PRICES_PATH):
		push_warning("Cosmetic price file is missing; using category defaults.")
		return
	var file := FileAccess.open(PRICES_PATH, FileAccess.READ)
	if file == null:
		push_warning("Could not open cosmetic price file; using category defaults.")
		return
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
		push_warning("Could not parse cosmetic price file; using category defaults.")
		return
	var price_data: Dictionary = parser.data
	var defaults: Variant = price_data.get("default_prices", {})
	if defaults is Dictionary:
		for category_id in defaults:
			_default_prices[String(category_id)] = maxi(0, int(defaults[category_id]))
	var overrides: Variant = price_data.get("prices", {})
	if overrides is Dictionary:
		_price_overrides = overrides.duplicate(true)

func _load_catalog() -> void:
	var file := FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if file == null:
		push_error("Could not open cosmetics catalog: %s" % CATALOG_PATH)
		return
	var parser := JSON.new()
	var parse_error := parser.parse(file.get_as_text())
	if parse_error != OK or not parser.data is Dictionary:
		push_error("Could not parse cosmetics catalog: %s" % parser.get_error_message())
		return
	var parsed: Dictionary = parser.data
	for value in parsed.get("categories", []):
		if value is Dictionary and not String(value.get("id", "")).is_empty():
			categories.append(value.duplicate(true))
	for value in parsed.get("items", []):
		if value is Dictionary:
			_register_item(value)

func _scan_asset_folders() -> void:
	var root_entries := ResourceLoader.list_directory(COSMETIC_ROOT)
	if root_entries.is_empty():
		push_warning("Cosmetic asset folder is missing: %s" % COSMETIC_ROOT)
		return
	_scan_category_folder("outfit", "outfit")
	_scan_category_folder("hair", "hair")
	for category in categories:
		if String(category.get("id", "")) != "accessories":
			continue
		for subcategory in category.get("accessory_subcategories", []):
			if not subcategory is Dictionary:
				continue
			var folder_name := String(subcategory.get("folder", subcategory.get("id", "")))
			var folder_path := "%s/%s" % [COSMETIC_ROOT, folder_name]
			if not folder_name.is_empty() and root_entries.has(folder_name + "/"):
				_scan_category_folder(folder_name, "accessories", subcategory)

func _scan_category_folder(folder_name: String, category_id: String, folder_config: Dictionary = {}) -> void:
	var folder_path := "%s/%s" % [COSMETIC_ROOT, folder_name]
	var files := ResourceLoader.list_directory(folder_path)
	if files.is_empty():
		push_warning("Cosmetic folder is missing: %s" % folder_path)
		return
	files.sort()
	for file_name in files:
		if String(file_name).get_extension().to_lower() != "png":
			continue
		var item_id := String(file_name).get_basename()
		if item_id.is_empty() or _items_by_id.has(item_id):
			push_warning("Skipping cosmetic with empty or duplicate file name: %s" % file_name)
			continue
		var asset_path := "%s/%s" % [folder_path, file_name]
		if not ResourceLoader.exists(asset_path):
			push_warning("Cosmetic asset could not be loaded: %s" % asset_path)
			continue
		var price := int(_price_overrides.get(item_id, _default_prices.get(category_id, 0)))
		var item := {
			"id": item_id,
			"name": _humanize_id(item_id),
			"category": category_id,
			"slot": _infer_slot(item_id, category_id, folder_config),
			"price": maxi(0, price),
			"rarity": "common",
			"icon": asset_path,
			"texture": asset_path,
			"default": false,
			"params": {},
		}
		_register_item(item)

func _infer_slot(item_id: String, category_id: String, folder_config: Dictionary) -> String:
	if category_id != "accessories":
		return category_id
	if item_id.begins_with("goggles_"):
		return "face"
	if item_id.begins_with("hat_") or item_id.begins_with("crown_"):
		return "head"
	if item_id.begins_with("scarf_"):
		return "neck"
	if item_id.begins_with("bow_"):
		return "hair"
	if item_id.begins_with("wings_"):
		return "back"
	return String(folder_config.get("slot", "head"))

func _add_default_items() -> void:
	_register_default("default_outfit", "Default Outfit", "outfit", "outfit")
	_register_default("default_hair", "Default Hair", "hair", "hair")
	for slot in _accessory_slots:
		_register_default("default_accessory_%s" % slot, "None (%s)" % String(slot).capitalize(), "accessories", String(slot))

func _register_default(item_id: String, display_name: String, category_id: String, slot: String) -> void:
	_register_item({
		"id": item_id,
		"name": display_name,
		"category": category_id,
		"slot": slot,
		"price": 0,
		"rarity": "common",
		"icon": String(DEFAULT_ICONS.get(category_id, DEFAULT_ICONS["accessories"])),
		"texture": "",
		"default": true,
		"params": {},
	})

func _register_item(raw_item: Dictionary) -> void:
	var item: Dictionary = raw_item.duplicate(true)
	var item_id := String(item.get("id", ""))
	if item_id.is_empty() or _items_by_id.has(item_id):
		push_warning("Skipping cosmetic item with missing or duplicate id: %s" % item_id)
		return
	items.append(item)
	_items_by_id[item_id] = item
	if String(item.get("category", "")) == "accessories":
		var slot := String(item.get("slot", "head"))
		if not _accessory_slots.has(slot):
			_accessory_slots.append(slot)

func _humanize_id(item_id: String) -> String:
	var words := item_id.replace("_", " ").split(" ", false)
	for index in range(words.size()):
		words[index] = String(words[index]).capitalize()
	return " ".join(words)

func get_categories() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for category in categories:
		result.append(category.duplicate(true))
	return result

func get_category_visual(category_id: String, slot: String = "") -> Dictionary:
	for category in categories:
		if String(category.get("id", "")) != category_id:
			continue
		var result: Dictionary = category.duplicate(true)
		var slot_configs: Variant = category.get("slots", {})
		if not slot.is_empty() and slot_configs is Dictionary:
			var slot_config: Variant = slot_configs.get(slot, {})
			if slot_config is Dictionary:
				for key in slot_config:
					result[String(key)] = slot_config[key]
		return result
	return {}

func get_item(item_id: String) -> Dictionary:
	var value: Variant = _items_by_id.get(item_id, {})
	return value.duplicate(true) if value is Dictionary else {}

func get_items_for_categories(category_ids: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in items:
		if category_ids.has(String(item.get("category", ""))):
			result.append(item.duplicate(true))
	return result

func get_default_items(category_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in items:
		if String(item.get("category", "")) == category_id and bool(item.get("default", false)):
			result.append(item.duplicate(true))
	return result

func get_default_item(category_id: String, slot: String = "") -> Dictionary:
	for item in items:
		if String(item.get("category", "")) != category_id or not bool(item.get("default", false)):
			continue
		if slot.is_empty() or String(item.get("slot", "")) == slot:
			return item.duplicate(true)
	return {}

func get_slot_key(item: Dictionary) -> String:
	var category_id := String(item.get("category", ""))
	if category_id == "accessories":
		return "accessories:%s" % String(item.get("slot", "head"))
	return category_id

func get_accessory_slots() -> Array[String]:
	var result: Array[String] = []
	for slot in _accessory_slots:
		result.append(String(slot))
	return result

func has_category(category_id: String) -> bool:
	for category in categories:
		if String(category.get("id", "")) == category_id:
			return true
	return false
