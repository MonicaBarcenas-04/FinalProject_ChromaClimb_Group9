extends Node2D

const RECOLOR_SHADER := """
shader_type canvas_item;
uniform bool recolor_enabled = false;
uniform vec4 recolor_tint : source_color = vec4(1.0);
uniform float tint_strength = 0.35;
void fragment() {
	vec4 source = texture(TEXTURE, UV) * COLOR;
	if (recolor_enabled) {
		vec3 tinted = source.rgb * recolor_tint.rgb;
		source.rgb = mix(source.rgb, tinted, clamp(tint_strength, 0.0, 0.35));
	}
	COLOR = source;
}
"""

const COLOR_BY_NAME := {
	"blue": "#55B9FF",
	"green": "#62D78A",
	"purple": "#B879FF",
	"red": "#F05E70",
	"orange": "#FFA34D",
	"yellow": "#F4DC65",
	"pink": "#F17CCA",
	"black": "#726880",
	"white": "#F5F2FF",
}

@export var sprite_path: NodePath = NodePath("../Sprite")
@export var head_marker_path: NodePath = NodePath("../Head")
@export var neck_marker_path: NodePath = NodePath("../Neck")
@export var back_marker_path: NodePath = NodePath("../Back")

var _sprite: AnimatedSprite2D
var _markers: Dictionary = {}
var _recolor_material: ShaderMaterial
var _overlay_sprites: Dictionary = {}
var _texture_cache: Dictionary = {}
var _warned: Dictionary = {}
var _debug_item_overrides: Dictionary = {}
var _debug_selected_item: Dictionary = {}
var _debug_panel: PanelContainer
var _debug_item_picker: OptionButton
var _debug_status: Label
var _debug_active := false
var _tune_slot := ""
var _tune_config: Dictionary = {}
var _last_animation := ""
var _last_frame := -1
var _last_flip := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sprite = get_node_or_null(sprite_path) as AnimatedSprite2D
	_markers = {
		"Head": get_node_or_null(head_marker_path) as Marker2D,
		"Neck": get_node_or_null(neck_marker_path) as Marker2D,
		"Back": get_node_or_null(back_marker_path) as Marker2D,
	}
	if not is_instance_valid(_sprite):
		_warn_once("missing_sprite", "CosmeticLayers could not find Lumi's AnimatedSprite2D; cosmetics are skipped.")
		return
	var tint_shader := Shader.new()
	tint_shader.code = RECOLOR_SHADER
	_recolor_material = ShaderMaterial.new()
	_recolor_material.shader = tint_shader
	_sprite.material = _recolor_material
	if has_node("../Attunement"):
		(get_node("../Attunement") as Sprite2D).z_index = 20
	PlayerData.cosmetics_changed.connect(_on_cosmetics_changed)
	_build_debug_panel()
	_refresh_from_save()

func _process(_delta: float) -> void:
	if not is_instance_valid(_sprite):
		return
	if _sprite.animation != _last_animation or _sprite.frame != _last_frame or _sprite.flip_h != _last_flip:
		_last_animation = String(_sprite.animation)
		_last_frame = _sprite.frame
		_last_flip = _sprite.flip_h
		_update_overlay_transforms()

func _exit_tree() -> void:
	if is_instance_valid(_sprite) and _sprite.material == _recolor_material:
		_sprite.material = null
	if PlayerData.cosmetics_changed.is_connected(_on_cosmetics_changed):
		PlayerData.cosmetics_changed.disconnect(_on_cosmetics_changed)

func _on_cosmetics_changed(_category_id: String, _item_id: String) -> void:
	_refresh_from_save()

func _refresh_from_save() -> void:
	if not is_instance_valid(_sprite):
		return
	var outfit := _get_item_or_debug_override("outfit")
	var hair := _get_item_or_debug_override("hair")
	var colors: Array[Color] = []
	var tint_strength := 0.35
	for item in [outfit, hair]:
		if item.is_empty() or bool(item.get("default", false)):
			continue
		var config := CosmeticCatalog.get_category_visual(String(item.get("category", "")))
		if String(config.get("mode", "")) != "recolor" or not bool(config.get("in_game_enabled", true)):
			continue
		colors.append(_item_color(item))
		tint_strength = minf(tint_strength, float(config.get("tint_strength", 0.35)))
	_recolor_material.set_shader_parameter("recolor_enabled", not colors.is_empty())
	_recolor_material.set_shader_parameter("tint_strength", tint_strength)
	_recolor_material.set_shader_parameter("recolor_tint", _combine_colors(colors))
	_clear_overlay_nodes()
	_tune_slot = ""
	_tune_config.clear()
	var equipped_by_slot: Dictionary = {}
	for slot_value in CosmeticCatalog.get_accessory_slots():
		var slot := String(slot_value)
		var override_key := "accessories:%s" % slot
		var item: Dictionary
		if _debug_item_overrides.has(override_key):
			item = _debug_item_overrides[override_key]
		else:
			item = PlayerData.get_equipped_cosmetic("accessories", slot)
		if not item.is_empty() and not bool(item.get("default", false)):
			equipped_by_slot[slot] = item
	# A corrupted or debug-modified head slot can never draw both a hat and crown.
	if equipped_by_slot.has("head"):
		var head_item: Dictionary = equipped_by_slot["head"]
		var item_id := String(head_item.get("id", ""))
		if item_id.begins_with("crown_"):
			for candidate in _debug_item_overrides.values():
				if candidate is Dictionary and String(candidate.get("id", "")).begins_with("hat_"):
					equipped_by_slot["head"] = candidate
					break
	for slot in equipped_by_slot:
		_add_overlay(equipped_by_slot[slot], String(slot))
	_update_overlay_transforms()

func _get_item_or_debug_override(category_id: String) -> Dictionary:
	if _debug_item_overrides.has(category_id):
		return _debug_item_overrides[category_id]
	return PlayerData.get_equipped_cosmetic(category_id)

func _combine_colors(colors: Array[Color]) -> Color:
	if colors.is_empty():
		return Color.WHITE
	var result := colors[0]
	for index in range(1, colors.size()):
		result = result.lerp(colors[index], 1.0 / float(index + 1))
	return result

func _item_color(item: Dictionary) -> Color:
	var value := String(item.get("color", ""))
	if value.is_empty():
		var category_id := String(item.get("category", ""))
		var palette: Variant = CosmeticCatalog.get_category_visual(category_id).get("colors", {})
		if palette is Dictionary:
			for token in String(item.get("id", "")).split("_"):
				if palette.has(String(token)):
					value = String(palette[String(token)])
					break
	if COLOR_BY_NAME.has(value.to_lower()):
		value = String(COLOR_BY_NAME[value.to_lower()])
	if value.is_empty() or value == "default":
		value = String(item.get("params", {}).get("icon_tint", "#FFFFFF"))
	return Color.from_string(value, Color.WHITE)

func _clear_overlay_nodes() -> void:
	for slot in _overlay_sprites:
		var old_sprite: Sprite2D = _overlay_sprites[slot]
		if is_instance_valid(old_sprite):
			remove_child(old_sprite)
			old_sprite.free()
	_overlay_sprites.clear()

func _add_overlay(item: Dictionary, slot: String) -> void:
	var config := CosmeticCatalog.get_category_visual("accessories", slot)
	if config.is_empty() or String(config.get("mode", "overlay")) != "overlay" \
			or not bool(config.get("in_game_enabled", true)):
		return
	var texture_path := String(item.get("texture", item.get("icon", "")))
	var texture := _get_texture(texture_path)
	if texture == null:
		_warn_once("missing_%s" % String(item.get("id", slot)), "Cosmetic image missing for %s; keeping the default look." % String(item.get("id", slot)))
		return
	var overlay := Sprite2D.new()
	overlay.name = "Cosmetic_%s" % String(item.get("id", slot))
	overlay.texture = texture
	overlay.centered = true
	overlay.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	overlay.z_index = int(config.get("z_order", 1))
	overlay.set_meta("item", item.duplicate(true))
	overlay.set_meta("slot", slot)
	overlay.set_meta("config", config.duplicate(true))
	add_child(overlay)
	_overlay_sprites[slot] = overlay
	if _tune_slot.is_empty():
		_tune_slot = slot
		_tune_config = config.duplicate(true)
		_tune_config.erase("slots")

func _get_texture(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	if _texture_cache.has(path):
		return _texture_cache[path] as Texture2D
	var texture := load(path) as Texture2D
	if texture != null:
		_texture_cache[path] = texture
	return texture

func _update_overlay_transforms() -> void:
	if not is_instance_valid(_sprite):
		return
	for slot_value in _overlay_sprites:
		var slot := String(slot_value)
		var overlay: Sprite2D = _overlay_sprites[slot]
		if not is_instance_valid(overlay):
			continue
		var config: Dictionary = overlay.get_meta("config", {})
		var anchor_name := String(config.get("anchor", "Head"))
		var marker := _markers.get(anchor_name) as Marker2D
		if not is_instance_valid(marker):
			_warn_once("missing_anchor_%s" % anchor_name, "Cosmetic anchor '%s' is missing; skipping its overlays." % anchor_name)
			overlay.visible = false
			continue
		var frame_offset := _frame_offset(config, String(_sprite.animation), _sprite.frame)
		var base_offset: Variant = config.get("offset", [0, 0])
		var offset := _as_vector2(base_offset, Vector2.ZERO) + frame_offset
		var facing := -1.0 if _sprite.flip_h else 1.0
		var anchor_position := marker.position
		anchor_position.x *= facing
		offset.x *= facing
		overlay.position = anchor_position + offset
		overlay.flip_h = _sprite.flip_h
		var target_height := maxf(1.0, float(config.get("target_height_px", 24.0)))
		var source_height := maxf(1.0, overlay.texture.get_height())
		var size_scale := target_height / source_height
		overlay.scale = Vector2.ONE * size_scale
		overlay.visible = true

func _frame_offset(config: Dictionary, animation: String, frame_index: int) -> Vector2:
	var offsets: Variant = config.get("frame_anchor_offsets", {})
	if not offsets is Dictionary:
		return Vector2.ZERO
	var animation_offsets: Variant = offsets.get(animation, [])
	if not animation_offsets is Array or animation_offsets.is_empty():
		return Vector2.ZERO
	var index := clampi(frame_index, 0, animation_offsets.size() - 1)
	return _as_vector2(animation_offsets[index], Vector2.ZERO)

func _as_vector2(value: Variant, fallback: Vector2) -> Vector2:
	if value is Vector2:
		return value
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return fallback

func _build_debug_panel() -> void:
	if not OS.is_debug_build():
		return
	var canvas := CanvasLayer.new()
	canvas.name = "CosmeticDebugLayer"
	canvas.layer = 80
	add_child(canvas)
	_debug_panel = PanelContainer.new()
	_debug_panel.name = "CosmeticDebugPanel"
	_debug_panel.position = Vector2(20.0, 20.0)
	_debug_panel.custom_minimum_size = Vector2(310.0, 0.0)
	_debug_panel.visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_debug_panel.add_child(column)
	var title := Label.new()
	title.text = "COSMETIC TUNING  (F3)"
	column.add_child(title)
	_debug_item_picker = OptionButton.new()
	_debug_item_picker.item_selected.connect(_on_debug_item_selected)
	_debug_item_picker.add_item("Use equipped items")
	for item in CosmeticCatalog.items:
		_debug_item_picker.add_item("%s  [%s]" % [String(item.get("name", "Item")), String(item.get("id", ""))])
		_debug_item_picker.set_item_metadata(_debug_item_picker.item_count - 1, String(item.get("id", "")))
	column.add_child(_debug_item_picker)
	_debug_status = Label.new()
	_debug_status.text = "F3 markers; arrows offset; +/- size"
	_debug_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_debug_status)
	canvas.add_child(_debug_panel)

func toggle_debug() -> void:
	if not OS.is_debug_build():
		return
	_debug_active = not _debug_active
	if is_instance_valid(_debug_panel):
		_debug_panel.visible = _debug_active
	for marker in _markers.values():
		if marker != null and marker.has_method("set_debug_visible"):
			marker.call("set_debug_visible", _debug_active)

func _on_debug_item_selected(index: int) -> void:
	_debug_item_overrides.clear()
	_debug_selected_item.clear()
	get_parent().call("set_debug_trail_preview", {})
	var category_id := ""
	if index > 0:
		var item_id := String(_debug_item_picker.get_item_metadata(index))
		_debug_selected_item = CosmeticCatalog.get_item(item_id)
		category_id = String(_debug_selected_item.get("category", ""))
		if category_id == "accessories":
			_debug_item_overrides["accessories:%s" % String(_debug_selected_item.get("slot", "head"))] = _debug_selected_item
		elif category_id in ["outfit", "hair"]:
			_debug_item_overrides[category_id] = _debug_selected_item
		elif category_id == "dash_trail":
			get_parent().call("set_debug_trail_preview", _debug_selected_item)
	_refresh_from_save()
	if not _debug_selected_item.is_empty():
		if category_id == "accessories":
			_tune_slot = String(_debug_selected_item.get("slot", ""))
			_tune_config = CosmeticCatalog.get_category_visual(category_id, _tune_slot)
			_debug_status.text = "Tuning %s: arrows offset, +/- height" % String(_debug_selected_item.get("name", "item"))
		else:
			_tune_slot = ""
			_debug_status.text = "Previewing %s" % String(_debug_selected_item.get("name", "item"))
	else:
		_tune_slot = ""
		_debug_status.text = "Equipped look: arrows offset, +/- height"

func _unhandled_key_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if not _debug_active or _debug_item_picker != null and _debug_item_picker.has_focus():
		return
	if _tune_slot.is_empty():
		return
	var offset := _as_vector2(_tune_config.get("offset", [0, 0]), Vector2.ZERO)
	var changed := false
	match key.keycode:
		KEY_LEFT: offset.x -= 1.0; changed = true
		KEY_RIGHT: offset.x += 1.0; changed = true
		KEY_UP: offset.y -= 1.0; changed = true
		KEY_DOWN: offset.y += 1.0; changed = true
		KEY_PLUS, KEY_EQUAL, KEY_KP_ADD:
			_tune_config["target_height_px"] = float(_tune_config.get("target_height_px", 24.0)) + 1.0
			changed = true
		KEY_MINUS, KEY_KP_SUBTRACT:
			_tune_config["target_height_px"] = maxf(1.0, float(_tune_config.get("target_height_px", 24.0)) - 1.0)
			changed = true
	if not changed:
		return
	_tune_config["offset"] = [offset.x, offset.y]
	if not _tune_slot.is_empty() and _overlay_sprites.has(_tune_slot):
		var overlay: Sprite2D = _overlay_sprites[_tune_slot]
		overlay.set_meta("config", _tune_config.duplicate(true))
	_update_overlay_transforms()
	UIDiagnostics.debug_log("\"%s\": {\"offset\": [%.1f, %.1f], \"target_height_px\": %.1f}" % [
		_tune_slot,
		offset.x,
		offset.y,
		float(_tune_config.get("target_height_px", 24.0)),
	])
	get_viewport().set_input_as_handled()

func _warn_once(key: String, message: String) -> void:
	if _warned.has(key):
		return
	_warned[key] = true
	push_warning(message)
