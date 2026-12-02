extends Control

const FRAME_BASE_SIZE := Vector2(1350.0, 880.0)
const SCREEN_MARGIN := 40.0
const CARD_BASE_WIDTH := 150.0
const CARD_HEIGHT := 159.0
const CARD_GAP := 12.0
const MAIN_MENU_HEIGHT := 44.0
@export var main_menu_offset := Vector2.ZERO
const ICON_FALLBACK := "res://assets/images/world/Shard.svg"
const DEFAULT_TRAIL_ICON := "res://pics/cosmetics/trail_icon/trail_icon_default.svg"

@export var ui_paths: Dictionary = {
	"frame": NodePath("WorkshopFrame"),
	"main_menu_bar": NodePath("WorkshopFrame/SafeArea/MainMenuBar"),
	"safe_area": NodePath("WorkshopFrame/SafeArea"),
	"balance": NodePath("WorkshopFrame/SafeArea/MarginContainer/Content/BalanceRow/Balance"),
	"status": NodePath("WorkshopFrame/SafeArea/MarginContainer/Content/Status"),
	"columns": NodePath("WorkshopFrame/SafeArea/MarginContainer/Content/Columns"),
	"preview_panel": NodePath("WorkshopFrame/SafeArea/MarginContainer/Content/Columns/PreviewPanel"),
	"tab_row": NodePath("WorkshopFrame/SafeArea/MarginContainer/Content/Columns/RightColumn/TabsScroll/Tabs"),
	"accessory_subtab_row": NodePath("WorkshopFrame/SafeArea/MarginContainer/Content/Columns/RightColumn/AccessorySubtabs"),
	"item_viewport": NodePath("WorkshopFrame/SafeArea/MarginContainer/Content/Columns/RightColumn/ItemViewport"),
	"item_scroll": NodePath("WorkshopFrame/SafeArea/MarginContainer/Content/Columns/RightColumn/ItemViewport/ItemScroll"),
	"item_grid": NodePath("WorkshopFrame/SafeArea/MarginContainer/Content/Columns/RightColumn/ItemViewport/ItemScroll/ItemPadding/ItemGrid"),
	"preview_surface": NodePath("WorkshopFrame/SafeArea/MarginContainer/Content/Columns/PreviewPanel/PreviewSurface"),
	"preview_item": NodePath("WorkshopFrame/SafeArea/MarginContainer/Content/Columns/PreviewPanel/PreviewSurface/PreviewItem"),
	"preview_trail": NodePath("WorkshopFrame/SafeArea/MarginContainer/Content/Columns/PreviewPanel/PreviewSurface/PreviewTrail"),
	"preview_label": NodePath("WorkshopFrame/SafeArea/MarginContainer/Content/Columns/PreviewPanel/PreviewSurface/PreviewLabel"),
	"buy_overlay": NodePath("BuyOverlay"),
	"buy_question": NodePath("BuyOverlay/Dialog/DialogContent/Question"),
	"confirm_button": NodePath("BuyOverlay/Dialog/DialogContent/DialogButtons/ConfirmBuy"),
	"cancel_button": NodePath("BuyOverlay/Dialog/DialogContent/DialogButtons/CancelBuy"),
	"back_button": NodePath("WorkshopFrame/SafeArea/MainMenuBar/Back"),
}

@onready var frame: Control = _resolve_ui_node("frame") as Control
@onready var main_menu_bar: Control = _resolve_ui_node("main_menu_bar") as Control
@onready var safe_area: Control = _resolve_ui_node("safe_area") as Control
@onready var balance_label: Label = _resolve_ui_node("balance") as Label
@onready var status_label: Label = _resolve_ui_node("status") as Label
@onready var columns: HBoxContainer = _resolve_ui_node("columns") as HBoxContainer
@onready var preview_panel: PanelContainer = _resolve_ui_node("preview_panel") as PanelContainer
@onready var tab_row: HBoxContainer = _resolve_ui_node("tab_row") as HBoxContainer
@onready var accessory_subtab_row: HBoxContainer = _resolve_ui_node("accessory_subtab_row") as HBoxContainer
@onready var item_viewport: Control = _resolve_ui_node("item_viewport") as Control
@onready var item_scroll: ScrollContainer = _resolve_ui_node("item_scroll") as ScrollContainer
@onready var item_grid: GridContainer = _resolve_ui_node("item_grid") as GridContainer
@onready var preview_surface: Control = _resolve_ui_node("preview_surface") as Control
@onready var preview_item: TextureRect = _resolve_ui_node("preview_item") as TextureRect
@onready var preview_trail: Line2D = _resolve_ui_node("preview_trail") as Line2D
@onready var preview_label: Label = _resolve_ui_node("preview_label") as Label
@onready var buy_overlay: ColorRect = _resolve_ui_node("buy_overlay") as ColorRect
@onready var buy_question: Label = _resolve_ui_node("buy_question") as Label
@onready var confirm_button: AnimatedButton = _resolve_ui_node("confirm_button") as AnimatedButton
@onready var cancel_button: AnimatedButton = _resolve_ui_node("cancel_button") as AnimatedButton
@onready var back_button: AnimatedButton = _resolve_ui_node("back_button") as AnimatedButton

var _active_tab_id := ""
var _selected_item_id := ""
var _pending_item_id := ""
var _busy := false
var _preview_time := 0.0
var _tab_buttons: Array[AnimatedButton] = []
var _accessory_subtab_buttons: Array[AnimatedButton] = []
var _accessory_subcategory_definitions: Array[Dictionary] = []
var _active_accessory_subcategory := "goggles"
var _item_buttons: Array[AnimatedButton] = []
var _cards_by_id: Dictionary = {}
var _selected_card: PanelContainer
var _preview_color := Color("#F1E7FF")
var _last_wallet := -1
var _preview_trail_glow: Line2D
var _preview_light: TextureRect
var _preview_glow_gradient: Gradient
var _preview_item_label: Label
var _preview_meta_label: Label
var _preview_price_row: HBoxContainer
var _preview_price_icon: TextureRect
var _preview_price_label: Label
var _safe_area_debug: Panel
var _preview_selected_item: Dictionary = {}
var _preview_item_tween: Tween
var _preview_item_base_position := Vector2.ZERO
var _preview_is_trail := false
var _screen_built := false

func _resolve_ui_node(key: String) -> Node:
	var path := NodePath(String(ui_paths.get(key, "")))
	var node := get_node_or_null(path)
	if node == null:
		push_error("Workshop is missing node at exported path '%s'" % String(path))
	return node

func _ready() -> void:
	_setup_preview_effects()
	_setup_safe_area_debug()
	if is_instance_valid(preview_surface):
		preview_surface.resized.connect(_layout_preview)
	else:
		push_error("Workshop is missing %s" % _node_location("WorkshopFrame/SafeArea/MarginContainer/Content/Columns/PreviewPanel/PreviewSurface"))
	if is_instance_valid(item_viewport):
		item_viewport.resized.connect(_fit_item_scroll)
		item_viewport.resized.connect(_layout_grid)
	else:
		push_error("Workshop is missing %s" % _node_location("WorkshopFrame/SafeArea/MarginContainer/Content/Columns/RightColumn/ItemViewport"))
	if is_instance_valid(item_scroll):
		item_scroll.resized.connect(_layout_grid)
	else:
		push_error("Workshop is missing %s" % _node_location("WorkshopFrame/SafeArea/MarginContainer/Content/Columns/RightColumn/ItemViewport/ItemScroll"))
	if is_instance_valid(item_grid):
		item_grid.resized.connect(_layout_grid)
	else:
		push_error("Workshop is missing %s" % _node_location("WorkshopFrame/SafeArea/MarginContainer/Content/Columns/RightColumn/ItemViewport/ItemScroll/ItemPadding/ItemGrid"))
	if is_instance_valid(safe_area):
		safe_area.resized.connect(_layout_safe_area)
	_style_item_scrollbar()
	if is_instance_valid(tab_row):
		tab_row.resized.connect(_layout_tabs)
	else:
		push_error("Workshop is missing %s" % _node_location("WorkshopFrame/SafeArea/MarginContainer/Content/Columns/RightColumn/TabsScroll/Tabs"))
	_layout_preview()
	_layout_grid()
	call_deferred("_layout_tabs")
	call_deferred("_fit_item_scroll")
	get_window().size_changed.connect(_layout_frame)
	get_viewport().size_changed.connect(_layout_root)
	_layout_root()
	_layout_frame()
	if is_instance_valid(confirm_button):
		confirm_button.set_meta("ui_sfx", "ui_confirm")
		confirm_button.action_requested.connect(_confirm_purchase)
	else:
		push_error("Workshop is missing %s" % _node_location("BuyOverlay/Dialog/DialogContent/DialogButtons/ConfirmBuy"))
	if is_instance_valid(back_button):
		back_button.mouse_entered.connect(_update_main_menu_glow)
		back_button.mouse_exited.connect(_update_main_menu_glow)
		back_button.focus_entered.connect(_update_main_menu_glow)
		back_button.focus_exited.connect(_update_main_menu_glow)
	else:
		push_error("Workshop is missing %s" % _node_location("WorkshopFrame/SafeArea/MainMenuBar/Back"))
	if is_instance_valid(cancel_button):
		cancel_button.action_requested.connect(_cancel_purchase)
	else:
		push_error("Workshop is missing %s" % _node_location("BuyOverlay/Dialog/DialogContent/DialogButtons/CancelBuy"))
	PlayerData.wallet_changed.connect(_on_wallet_changed)
	PlayerData.cosmetics_changed.connect(_on_cosmetics_changed)
	for definition in CosmeticCatalog.get_categories():
		if String(definition.get("id", "")) != "accessories":
			continue
		for subcategory in definition.get("accessory_subcategories", []):
			if subcategory is Dictionary:
				_accessory_subcategory_definitions.append(subcategory.duplicate(true))
		if not _accessory_subcategory_definitions.is_empty():
			_active_accessory_subcategory = String(_accessory_subcategory_definitions[0].get("id", "goggles"))
		break
	for definition in CosmeticCatalog.get_categories():
		if bool(definition.get("enabled", false)):
			_active_tab_id = String(definition.get("id", ""))
			break
	if is_instance_valid(tab_row):
		_build_tabs()
	if is_instance_valid(accessory_subtab_row):
		_build_accessory_subtabs()
	_update_balance()
	_select_equipped_for_active_tab()
	_refresh_cards()
	_refresh_preview()
	for index in range(_tab_buttons.size()):
		_tab_buttons[index].play_entrance(float(index) * 0.035)
	if is_instance_valid(back_button):
		back_button.play_entrance(float(_tab_buttons.size()) * 0.035)
	_screen_built = true
	set_process(is_instance_valid(preview_surface) and is_instance_valid(preview_item) and is_instance_valid(preview_trail) and is_visible_in_tree())

func _node_location(relative_path: String) -> String:
	return "%s/%s" % [String(get_path()) if is_inside_tree() else "Workshop", relative_path]

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		set_process(_screen_built and is_visible_in_tree() and is_instance_valid(preview_surface) and is_instance_valid(preview_item) and is_instance_valid(preview_trail))

func _update_main_menu_glow() -> void:
	if not is_instance_valid(back_button):
		return
	var active := back_button.has_focus() or back_button.get_global_rect().has_point(back_button.get_global_mouse_position())
	if active:
		back_button.add_theme_color_override("font_shadow_color", Color("#FFD36B66"))
		back_button.add_theme_constant_override("shadow_outline_size", 5)
		back_button.add_theme_constant_override("shadow_offset_x", 0)
		back_button.add_theme_constant_override("shadow_offset_y", 0)
	else:
		back_button.remove_theme_color_override("font_shadow_color")
		back_button.remove_theme_constant_override("shadow_outline_size")
		back_button.remove_theme_constant_override("shadow_offset_x")
		back_button.remove_theme_constant_override("shadow_offset_y")

func _setup_safe_area_debug() -> void:
	if not is_instance_valid(safe_area):
		return
	_safe_area_debug = Panel.new()
	_safe_area_debug.name = "SafeAreaDebug"
	_safe_area_debug.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_area_debug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_area_debug.z_index = 20
	_safe_area_debug.visible = false
	var outline := StyleBoxFlat.new()
	outline.bg_color = Color(0.1, 1.0, 0.25, 0.035)
	outline.border_color = Color(0.15, 1.0, 0.35, 0.95)
	outline.set_border_width_all(2)
	_safe_area_debug.add_theme_stylebox_override("panel", outline)
	safe_area.add_child(_safe_area_debug)

func _style_item_scrollbar() -> void:
	if not is_instance_valid(item_scroll):
		return
	var scrollbar := item_scroll.get_v_scroll_bar()
	scrollbar.custom_minimum_size.x = 8.0
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.07, 0.04, 0.13, 0.35)
	track.set_corner_radius_all(4)
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = Color("#A98BC4")
	grabber.set_corner_radius_all(4)
	var grabber_hover := StyleBoxFlat.new()
	grabber_hover.bg_color = Color("#FFD36B")
	grabber_hover.set_corner_radius_all(4)
	scrollbar.add_theme_stylebox_override("scroll", track)
	scrollbar.add_theme_stylebox_override("grabber", grabber)
	scrollbar.add_theme_stylebox_override("grabber_highlight", grabber_hover)
	scrollbar.add_theme_stylebox_override("grabber_pressed", grabber_hover)

func _process(delta: float) -> void:
	if not _screen_built or not is_visible_in_tree() \
		or not is_instance_valid(preview_surface) \
		or not is_instance_valid(preview_item) \
		or not is_instance_valid(preview_trail):
		set_process(false)
		return
	_preview_time += delta
	var width := preview_surface.size.x
	var height := preview_surface.size.y
	if width <= 0.0 or height <= 0.0:
		return
	preview_item.position = _preview_item_base_position + Vector2(0.0, sin(_preview_time * TAU / 3.0) * 6.0)
	var cycle := fposmod(_preview_time, 1.7)
	var progress := clampf(cycle / 1.2, 0.0, 1.0)
	var trail_head := lerpf(width * 0.18, width * 0.82, progress)
	var trail_start := trail_head - width * 0.24
	var trail_y := height * 0.62
	preview_trail.points = PackedVector2Array([
		Vector2(trail_start, trail_y + 2.0),
		Vector2(lerpf(trail_start, trail_head, 0.5), trail_y - 2.0),
		Vector2(trail_head, trail_y),
	])
	preview_trail.visible = _preview_is_trail and cycle < 1.2
	if is_instance_valid(_preview_trail_glow):
		_preview_trail_glow.points = preview_trail.points
		_preview_trail_glow.visible = preview_trail.visible

func _setup_preview_effects() -> void:
	if not is_instance_valid(preview_surface):
		push_error("Workshop preview effects skipped: PreviewSurface is missing")
		return
	_preview_light = TextureRect.new()
	_preview_light.name = "PreviewRadialLight"
	_preview_light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_light.z_index = -1
	_preview_light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_light.stretch_mode = TextureRect.STRETCH_SCALE
	_preview_glow_gradient = Gradient.new()
	_preview_glow_gradient.set_color(0, Color(0.6, 0.4, 1.0, 0.2))
	_preview_glow_gradient.set_color(1, Color(0.6, 0.4, 1.0, 0.0))
	var radial_texture := GradientTexture2D.new()
	radial_texture.gradient = _preview_glow_gradient
	radial_texture.fill = GradientTexture2D.FILL_RADIAL
	radial_texture.fill_from = Vector2(0.5, 0.5)
	radial_texture.fill_to = Vector2(0.5, 0.98)
	radial_texture.width = 256
	radial_texture.height = 512
	_preview_light.texture = radial_texture
	preview_surface.add_child(_preview_light)
	preview_surface.move_child(_preview_light, 0)
	_preview_trail_glow = Line2D.new()
	_preview_trail_glow.name = "PreviewTrailGlow"
	_preview_trail_glow.z_index = 0
	_preview_trail_glow.width = 34.0
	_preview_trail_glow.antialiased = true
	_preview_trail_glow.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_preview_trail_glow.end_cap_mode = Line2D.LINE_CAP_ROUND
	preview_surface.add_child(_preview_trail_glow)
	preview_surface.move_child(_preview_trail_glow, 1)
	_preview_item_label = Label.new()
	_preview_item_label.name = "PreviewItemLabel"
	_preview_item_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_preview_item_label.offset_top = 44.0
	_preview_item_label.offset_bottom = 72.0
	_preview_item_label.z_index = 3
	_preview_item_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_item_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_preview_item_label.add_theme_font_size_override("font_size", 17)
	_preview_item_label.add_theme_color_override("font_color", Color("#FFF5DD"))
	preview_surface.add_child(_preview_item_label)
	_preview_meta_label = Label.new()
	_preview_meta_label.name = "PreviewMetaLabel"
	_preview_meta_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_preview_meta_label.offset_top = 73.0
	_preview_meta_label.offset_bottom = 98.0
	_preview_meta_label.z_index = 3
	_preview_meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_meta_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_preview_meta_label.add_theme_font_size_override("font_size", 13)
	_preview_meta_label.add_theme_color_override("font_color", Color("#CFC5DA"))
	preview_surface.add_child(_preview_meta_label)
	_preview_price_row = HBoxContainer.new()
	_preview_price_row.name = "PreviewPriceRow"
	_preview_price_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_preview_price_row.offset_top = 99.0
	_preview_price_row.offset_bottom = 125.0
	_preview_price_row.z_index = 3
	_preview_price_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_preview_price_row.add_theme_constant_override("separation", 6)
	preview_surface.add_child(_preview_price_row)
	_preview_price_icon = TextureRect.new()
	_preview_price_icon.custom_minimum_size = Vector2(20.0, 20.0)
	_preview_price_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_price_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_price_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_preview_price_icon.texture = load(ICON_FALLBACK) as Texture2D
	_preview_price_row.add_child(_preview_price_icon)
	_preview_price_label = Label.new()
	_preview_price_label.add_theme_font_size_override("font_size", 15)
	_preview_price_label.add_theme_color_override("font_color", Color("#FFE29A"))
	_preview_price_row.add_child(_preview_price_label)

func _layout_preview() -> void:
	if not is_instance_valid(preview_surface) or not is_instance_valid(preview_item):
		return
	preview_item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	preview_item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var footer_top := maxf(112.0, preview_surface.size.y - 62.0)
	var image_top := 78.0
	var image_bottom := maxf(image_top, footer_top - 6.0)
	preview_item.size = Vector2(preview_surface.size.x * 0.70, minf(preview_surface.size.y * 0.40, image_bottom - image_top))
	_preview_item_base_position = Vector2(
		(preview_surface.size.x - preview_item.size.x) * 0.5,
		image_top + (image_bottom - image_top - preview_item.size.y) * 0.5
	)
	preview_item.position = _preview_item_base_position
	preview_item.pivot_offset = preview_item.size * 0.5
	if is_instance_valid(_preview_meta_label):
		_preview_meta_label.offset_top = footer_top
		_preview_meta_label.offset_bottom = footer_top + 24.0
	if is_instance_valid(_preview_price_row):
		_preview_price_row.offset_top = footer_top + 24.0
		_preview_price_row.offset_bottom = footer_top + 52.0

func _layout_grid() -> void:
	if not is_instance_valid(item_grid) or not is_instance_valid(item_scroll) or not is_instance_valid(item_viewport):
		return
	var available_width := item_grid.size.x
	available_width -= item_scroll.get_v_scroll_bar().custom_minimum_size.x
	if available_width <= 0.0:
		available_width = item_viewport.size.x - item_scroll.get_v_scroll_bar().get_combined_minimum_size().x
	available_width = maxf(1.0, available_width)
	var column_count := maxi(1, floori((available_width + CARD_GAP) / (CARD_BASE_WIDTH + CARD_GAP)))
	var card_width := maxf(1.0, (available_width - CARD_GAP * float(column_count - 1)) / float(column_count))
	item_grid.columns = column_count
	item_grid.add_theme_constant_override("h_separation", int(CARD_GAP))
	item_grid.add_theme_constant_override("v_separation", int(CARD_GAP))
	for child in item_grid.get_children():
		if child is PanelContainer:
			(child as PanelContainer).custom_minimum_size = Vector2(card_width, CARD_HEIGHT)
	_update_item_focus_neighbors()

func _fit_item_scroll() -> void:
	if not is_instance_valid(item_scroll) or not is_instance_valid(item_viewport):
		return
	item_scroll.queue_sort()
	call_deferred("_layout_grid")

func _update_item_focus_neighbors() -> void:
	for button in _item_buttons:
		button.focus_neighbor_bottom = NodePath()
	var first_action: Control = _item_buttons[0] if not _item_buttons.is_empty() else back_button
	if not is_instance_valid(first_action):
		return
	var accessory_tab: Control = null
	for button in _tab_buttons:
		if String(button.get_meta("tab_id", "")) == "accessories":
			accessory_tab = button
		var target: Control = _accessory_subtab_buttons[0] if String(button.get_meta("tab_id", "")) == "accessories" and is_instance_valid(accessory_subtab_row) and accessory_subtab_row.visible and not _accessory_subtab_buttons.is_empty() else first_action
		button.focus_neighbor_bottom = button.get_path_to(target)
	for button in _accessory_subtab_buttons:
		if is_instance_valid(accessory_tab):
			button.focus_neighbor_top = button.get_path_to(accessory_tab)
		button.focus_neighbor_bottom = button.get_path_to(first_action)
	if _item_buttons.is_empty():
		return
	if not is_instance_valid(item_grid) or not is_instance_valid(back_button):
		return
	var last_row_start := maxi(0, _item_buttons.size() - item_grid.columns)
	for index in range(last_row_start, _item_buttons.size()):
		var last_row_button := _item_buttons[index]
		last_row_button.focus_neighbor_bottom = last_row_button.get_path_to(back_button)

func _layout_tabs() -> void:
	if not is_instance_valid(tab_row) or _tab_buttons.is_empty():
		return
	for button in _tab_buttons:
		button.custom_minimum_size.x = 0.0
		button.add_theme_font_size_override("font_size", 20)
	_layout_grid()

func _layout_safe_area() -> void:
	if not is_instance_valid(safe_area) or not is_instance_valid(preview_panel) or not is_instance_valid(columns):
		return
	var available_width := maxf(0.0, safe_area.size.x - 16.0)
	preview_panel.custom_minimum_size.x = floorf(available_width * 0.30)
	columns.add_theme_constant_override("separation", 16)
	call_deferred("_layout_grid")

func _layout_root() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	position = Vector2.ZERO
	_layout_frame()

func _layout_frame() -> void:
	if not is_instance_valid(frame) or not is_instance_valid(main_menu_bar):
		return
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var window_size := Vector2(get_window().size)
	if window_size.x <= 0.0 or window_size.y <= 0.0:
		window_size = viewport_size
	var available := window_size - Vector2.ONE * (SCREEN_MARGIN * 2.0)
	var uniform_scale := minf(1.0, minf(available.x / FRAME_BASE_SIZE.x, available.y / FRAME_BASE_SIZE.y))
	uniform_scale = maxf(uniform_scale, 0.1)
	var window_to_viewport := window_size / viewport_size
	var canvas_scale := minf(window_to_viewport.x, window_to_viewport.y)
	var frame_scale := uniform_scale / maxf(canvas_scale, 0.001)
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -FRAME_BASE_SIZE.x * 0.5
	frame.offset_top = -FRAME_BASE_SIZE.y * 0.5
	frame.offset_right = FRAME_BASE_SIZE.x * 0.5
	frame.offset_bottom = FRAME_BASE_SIZE.y * 0.5
	frame.size = FRAME_BASE_SIZE
	frame.pivot_offset = FRAME_BASE_SIZE * 0.5
	frame.scale = Vector2.ONE * frame_scale
	main_menu_bar.offset_left = main_menu_offset.x
	main_menu_bar.offset_right = main_menu_offset.x
	main_menu_bar.offset_top = -MAIN_MENU_HEIGHT + main_menu_offset.y
	main_menu_bar.offset_bottom = main_menu_offset.y
	_layout_safe_area()
	call_deferred("_layout_tabs")
	call_deferred("_layout_grid")

func _build_tabs() -> void:
	for child in tab_row.get_children():
		child.queue_free()
	_tab_buttons.clear()
	var tab_definitions := CosmeticCatalog.get_categories()
	for index in range(tab_definitions.size()):
		var definition: Dictionary = tab_definitions[index]
		var tab_id := String(definition.get("id", ""))
		var enabled := bool(definition.get("enabled", false))
		var label := String(definition.get("label", tab_id.to_upper()))
		if not enabled:
			label = "%s  SOON" % label
		var button := _new_animated_button(label, Vector2(0.0, 48.0), not enabled, 20)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.preserve_disabled_on_entrance = true
		button.set_meta("tab_id", tab_id)
		button.set_meta("enabled", enabled)
		button.action_requested.connect(_on_tab_selected.bind(tab_id, button))
		if enabled:
			var active := tab_id == _active_tab_id
			button.add_theme_stylebox_override("normal", _make_button_style(
				Color("#8050C6") if active else Color("#61399B"),
				Color("#FFD36B") if active else Color("#D6A950")
			))
			button.add_theme_stylebox_override("hover", _make_button_style(Color("#8050C6"), Color("#FFD36B")))
		else:
			button.add_theme_color_override("font_disabled_color", Color("#E5D5A8"))
			button.add_theme_stylebox_override("disabled", _make_button_style(Color("#49375F"), Color("#8E7B9D")))
		tab_row.add_child(button)
		_tab_buttons.append(button)

func _build_accessory_subtabs() -> void:
	for child in accessory_subtab_row.get_children():
		child.queue_free()
	_accessory_subtab_buttons.clear()
	for definition in _accessory_subcategory_definitions:
		var subcategory_id := String(definition.get("id", ""))
		if subcategory_id.is_empty():
			continue
		var button := _new_animated_button(String(definition.get("label", subcategory_id.to_upper())), Vector2(0.0, 36.0), false, 14)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.set_meta("subcategory_id", subcategory_id)
		button.action_requested.connect(_on_accessory_subtab_selected.bind(subcategory_id, button))
		accessory_subtab_row.add_child(button)
		_accessory_subtab_buttons.append(button)
	_update_accessory_subtab_styles()

func _accessory_subcategory_definition(subcategory_id: String) -> Dictionary:
	for definition in _accessory_subcategory_definitions:
		if String(definition.get("id", "")) == subcategory_id:
			return definition
	return {}

func _item_matches_accessory_subcategory(item: Dictionary, definition: Dictionary) -> bool:
	var prefix := String(definition.get("id_prefix", ""))
	return not prefix.is_empty() and String(item.get("id", "")).begins_with(prefix)

func _none_item_for_accessory_subcategory(definition: Dictionary) -> Dictionary:
	var item := CosmeticCatalog.get_default_item("accessories", String(definition.get("slot", "")))
	if item.is_empty():
		return {}
	item["name"] = "NONE"
	item["icon"] = "res://pics/cosmetics/preview_empty.svg"
	item["texture"] = "res://pics/cosmetics/preview_empty.svg"
	item["preview_image"] = "res://pics/cosmetics/preview_empty.svg"
	item["accessory_none_option"] = true
	return item

func _subcategory_has_equipped_item(definition: Dictionary) -> bool:
	for item in PlayerData.get_equipped_cosmetics("accessories"):
		if not bool(item.get("default", false)) and _item_matches_accessory_subcategory(item, definition):
			return true
	return false

func _update_accessory_subtab_styles() -> void:
	for button in _accessory_subtab_buttons:
		var subcategory_id := String(button.get_meta("subcategory_id", ""))
		var definition := _accessory_subcategory_definition(subcategory_id)
		var active := subcategory_id == _active_accessory_subcategory
		var dot := "  •" if _subcategory_has_equipped_item(definition) else ""
		button.text = String(definition.get("label", subcategory_id.to_upper())) + dot
		button.add_theme_stylebox_override("normal", _make_button_style(
			Color("#8050C6") if active else Color("#382451"),
			Color("#FFD36B") if active else Color("#A98BC4")
		))
		button.add_theme_stylebox_override("hover", _make_button_style(Color("#8050C6"), Color("#FFD36B")))
		button.add_theme_color_override("font_color", Color("#FFE7AE"))

func _on_accessory_subtab_selected(subcategory_id: String, selected_button: AnimatedButton) -> void:
	if _busy or _accessory_subcategory_definition(subcategory_id).is_empty():
		return
	selected_button.reset_action_state()
	_active_accessory_subcategory = subcategory_id
	item_scroll.scroll_vertical = 0
	_set_status("")
	_select_equipped_for_active_tab()
	_update_accessory_subtab_styles()
	_refresh_cards()
	_refresh_preview()

func _on_tab_selected(tab_id: String, selected_button: AnimatedButton) -> void:
	if _busy:
		return
	selected_button.reset_action_state()
	for definition in CosmeticCatalog.get_categories():
		if String(definition.get("id", "")) == tab_id and bool(definition.get("enabled", false)):
			_active_tab_id = tab_id
			accessory_subtab_row.visible = tab_id == "accessories"
			item_scroll.scroll_vertical = 0
			_set_status("")
			for button in _tab_buttons:
				if bool(button.get_meta("enabled", false)):
					var active := String(button.get_meta("tab_id", "")) == tab_id
					button.add_theme_stylebox_override("normal", _make_button_style(
						Color("#8050C6") if active else Color("#61399B"),
						Color("#FFD36B") if active else Color("#D6A950")
					))
			_select_equipped_for_active_tab()
			_update_accessory_subtab_styles()
			_refresh_cards()
			_refresh_preview()
			return

func _refresh_cards() -> void:
	if not is_instance_valid(item_grid) or not is_instance_valid(item_scroll):
		return
	for child in item_grid.get_children():
		item_grid.remove_child(child)
		child.queue_free()
	_item_buttons.clear()
	_cards_by_id.clear()
	_selected_card = null
	var selected_categories: Array = []
	for definition in CosmeticCatalog.get_categories():
		if String(definition.get("id", "")) == _active_tab_id:
			if not bool(definition.get("enabled", false)):
				return
			selected_categories = definition.get("item_categories", [])
			break
	var item_list := CosmeticCatalog.get_items_for_categories(selected_categories)
	if _active_tab_id == "accessories":
		var subcategory := _accessory_subcategory_definition(_active_accessory_subcategory)
		var filtered_items: Array[Dictionary] = []
		var none_item := _none_item_for_accessory_subcategory(subcategory)
		if not none_item.is_empty():
			filtered_items.append(none_item)
		for item in item_list:
			if not bool(item.get("default", false)) and _item_matches_accessory_subcategory(item, subcategory):
				filtered_items.append(item)
		item_list = filtered_items
	for index in range(item_list.size()):
		var item: Dictionary = item_list[index]
		var card := _build_item_card(item, index)
		item_grid.add_child(card)
		_cards_by_id[String(item.get("id", ""))] = card
		var item_id := String(item.get("id", ""))
		var is_selected := item_id == _selected_item_id
		_apply_card_selection(card, is_selected, _item_state(item_id) == "equipped")
		if is_selected:
			_selected_card = card
	_layout_grid()
	_update_item_focus_neighbors()
	item_scroll.scroll_vertical = 0
	item_scroll.set_deferred("scroll_vertical", 0)
	call_deferred("_fit_item_scroll")

func _build_item_card(item: Dictionary, index: int) -> PanelContainer:
	var item_id := String(item.get("id", ""))
	var card := PanelContainer.new()
	card.name = "Card_%s" % item_id
	card.custom_minimum_size = Vector2(CARD_BASE_WIDTH, CARD_HEIGHT)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel", _card_style(false))
	card.mouse_entered.connect(_select_item.bind(item_id))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(body)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(46.0, 46.0)
	icon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var icon_path := DEFAULT_TRAIL_ICON if item_id == "default_trail" else String(item.get("icon", ICON_FALLBACK))
	icon.texture = load(icon_path) as Texture2D if ResourceLoader.exists(icon_path) else load(ICON_FALLBACK) as Texture2D
	var icon_params: Dictionary = item.get("params", {})
	icon.modulate = Color("#E9EDF2") if item_id == "default_trail" else Color(String(icon_params.get("icon_tint", "#FFFFFF")))
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(icon)
	var title := Label.new()
	title.custom_minimum_size = Vector2(0.0, 34.0)
	title.text = String(item.get("name", item_id))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color("#FFF5DD"))
	title.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(title)
	var state := _item_state(item_id)
	var price_row := HBoxContainer.new()
	price_row.alignment = BoxContainer.ALIGNMENT_CENTER
	price_row.add_theme_constant_override("separation", 5)
	price_row.mouse_filter = Control.MOUSE_FILTER_PASS
	if state == "locked":
		var price_icon := TextureRect.new()
		price_icon.custom_minimum_size = Vector2(16.0, 16.0)
		price_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		price_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		price_icon.texture = load(ICON_FALLBACK) as Texture2D
		price_icon.mouse_filter = Control.MOUSE_FILTER_PASS
		price_row.add_child(price_icon)
		var price_label := Label.new()
		price_label.text = str(maxi(0, int(item.get("price", 0))))
		price_label.add_theme_color_override("font_color", Color("#FFE29A"))
		price_label.add_theme_font_size_override("font_size", 12)
		price_label.mouse_filter = Control.MOUSE_FILTER_PASS
		price_row.add_child(price_label)
	else:
		var owned_label := Label.new()
		owned_label.text = "EQUIPPED" if state == "equipped" else "OWNED"
		owned_label.add_theme_color_override("font_color", Color("#FFD36B"))
		owned_label.add_theme_font_size_override("font_size", 12)
		price_row.add_child(owned_label)
	body.add_child(price_row)
	var is_accessory_default := bool(item.get("default", false)) and String(item.get("category", "")) == "accessories"
	var can_unequip_accessory := state == "equipped" and String(item.get("category", "")) == "accessories" and not is_accessory_default
	var action_text := "UNEQUIP" if can_unequip_accessory else "EQUIPPED" if state == "equipped" else "EQUIP" if state == "owned" else (
		"BUY" if PlayerData.wallet >= int(item.get("price", 0)) else "NEED %d" % maxi(0, int(item.get("price", 0)))
	)
	var action_disabled := state == "equipped" and not can_unequip_accessory or state == "locked" and PlayerData.wallet < int(item.get("price", 0))
	var action_button := _new_animated_button(action_text, Vector2(0.0, 30.0), action_disabled, 14)
	if action_text.begins_with("NEED"):
		action_button.set_meta("ui_error_on_disabled", true)
	action_button.size_flags_horizontal = Control.SIZE_FILL
	action_button.tooltip_text = "Costs %d Shards; you have %d." % [int(item.get("price", 0)), PlayerData.wallet] if action_text.begins_with("NEED") else action_text
	action_button.preserve_disabled_on_entrance = true
	action_button.add_theme_stylebox_override("normal", _make_button_style(Color("#EAC678"), Color("#78470C")))
	action_button.add_theme_stylebox_override("hover", _make_button_style(Color("#FFE4A1"), Color("#8B5412")))
	action_button.add_theme_stylebox_override("disabled", _make_button_style(Color("#827A6D"), Color("#453A2A")))
	action_button.action_requested.connect(_on_item_action.bind(item_id))
	action_button.focus_entered.connect(_select_item.bind(item_id))
	var button_slot := MarginContainer.new()
	button_slot.custom_minimum_size = Vector2(0.0, 30.0)
	button_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button_slot.add_theme_constant_override("margin_left", 0)
	button_slot.add_theme_constant_override("margin_right", 0)
	body.add_child(button_slot)
	action_button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button_slot.add_child(action_button)
	_item_buttons.append(action_button)
	_apply_card_selection(card, item_id == _selected_item_id, state == "equipped")
	card.resized.connect(func() -> void: card.pivot_offset = card.size * 0.5)
	call_deferred("_play_card_entrance", action_button, index)
	return card

func _play_card_entrance(button: AnimatedButton, index: int) -> void:
	if is_instance_valid(button) and not _busy:
		button.play_entrance(float(index) * 0.04)

func _new_animated_button(label: String, minimum_size: Vector2, start_disabled: bool, font_size: int) -> AnimatedButton:
	var button := AnimatedButton.new()
	button.text = label
	button.custom_minimum_size = minimum_size
	button.disabled = start_disabled
	button.hover_scale = 1.08
	button.press_scale = 0.94
	button.anim_time = 0.12
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color("#FFE7AE"))
	button.add_theme_color_override("font_hover_color", Color("#FFD36B"))
	button.add_theme_color_override("font_disabled_color", Color("#E5D5A8"))
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.focus_mode = Control.FOCUS_ALL
	return button

func _make_button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 6.0
	style.content_margin_right = 6.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	return style

func _card_style(selected: bool, equipped: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.035, 0.16, 0.88)
	style.border_color = Color("#FFD36B") if equipped else Color(0.56, 0.43, 0.73, 0.7)
	style.set_border_width_all(3 if equipped or selected else 1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style

func _item_state(item_id: String) -> String:
	var item := CosmeticCatalog.get_item(item_id)
	if String(PlayerData.equipped.get(CosmeticCatalog.get_slot_key(item), "")) == item_id:
		return "equipped"
	if PlayerData.owned_cosmetics.has(item_id):
		return "owned"
	return "locked"

func _apply_card_selection(card: PanelContainer, selected: bool, equipped: bool = false) -> void:
	card.add_theme_stylebox_override("panel", _card_style(selected, equipped))
	if String(card.name).trim_prefix("Card_") == _selected_item_id:
		_selected_card = card

func _select_item(item_id: String) -> void:
	var item := CosmeticCatalog.get_item(item_id)
	if item.is_empty():
		return
	_selected_item_id = item_id
	_preview_selected_item = item.duplicate(true)
	for existing_id in _cards_by_id:
		var card: PanelContainer = _cards_by_id[existing_id]
		if is_instance_valid(card):
			_apply_card_selection(card, String(existing_id) == item_id, _item_state(String(existing_id)) == "equipped")
	_refresh_preview()
	var card: PanelContainer = _cards_by_id.get(item_id) as PanelContainer
	if is_instance_valid(card):
		item_scroll.call_deferred("ensure_control_visible", card)

func _select_equipped_for_active_tab() -> void:
	_selected_item_id = ""
	_preview_selected_item.clear()
	if _active_tab_id == "accessories":
		var subcategory := _accessory_subcategory_definition(_active_accessory_subcategory)
		for accessory in PlayerData.get_equipped_cosmetics("accessories"):
			if not bool(accessory.get("default", false)) and _item_matches_accessory_subcategory(accessory, subcategory):
				_preview_selected_item = accessory.duplicate(true)
				break
		if _preview_selected_item.is_empty():
			_preview_selected_item = _none_item_for_accessory_subcategory(subcategory)
		_selected_item_id = String(_preview_selected_item.get("id", ""))
		return
	for definition in CosmeticCatalog.get_categories():
		if String(definition.get("id", "")) != _active_tab_id:
			continue
		for category_id_value in definition.get("item_categories", []):
			var category_id := String(category_id_value)
			if category_id == "accessories":
				var equipped_accessories := PlayerData.get_equipped_cosmetics(category_id)
				for accessory in equipped_accessories:
					if not bool(accessory.get("default", false)):
						_preview_selected_item = accessory.duplicate(true)
						break
				if _preview_selected_item.is_empty() and not equipped_accessories.is_empty():
					_preview_selected_item = equipped_accessories[0].duplicate(true)
			else:
				_preview_selected_item = PlayerData.get_equipped_cosmetic(category_id)
			if not _preview_selected_item.is_empty():
				_selected_item_id = String(_preview_selected_item.get("id", ""))
				return

func _refresh_preview() -> void:
	if not is_instance_valid(preview_label) or not is_instance_valid(preview_item) \
		or not is_instance_valid(preview_trail) or not is_instance_valid(_preview_item_label) \
		or not is_instance_valid(_preview_meta_label) or not is_instance_valid(_preview_price_icon) \
		or not is_instance_valid(_preview_price_label) or not is_instance_valid(_preview_trail_glow) \
		or not is_instance_valid(_preview_glow_gradient):
		return
	var item := _preview_selected_item
	var category_id := String(item.get("category", _active_tab_id))
	var is_default_empty := bool(item.get("default", false)) and String(item.get("id", "")) != "default_trail"
	var is_empty := item.is_empty() or is_default_empty
	var item_id := String(item.get("id", ""))
	var item_name := "NO ITEM" if is_empty else String(item.get("name", item_id)).to_upper()
	preview_label.text = "PREVIEW"
	_preview_item_label.text = item_name
	var rarity := String(item.get("rarity", "")).to_upper()
	_preview_meta_label.text = "%s  •  %s" % [_preview_category_name(category_id, item), rarity] if not rarity.is_empty() else _preview_category_name(category_id, item)
	var state := _item_state(item_id) if not is_empty else "empty"
	_preview_price_icon.visible = state == "locked"
	_preview_price_label.text = str(maxi(0, int(item.get("price", 0)))) + " SHARDS" if state == "locked" else "OWNED" if state == "owned" else "EQUIPPED" if state == "equipped" else "NO ITEM"
	_preview_is_trail = not is_empty and category_id == "dash_trail"
	if is_empty:
		preview_item.texture = load("res://pics/cosmetics/preview_empty.svg") as Texture2D
	else:
		var image_path := String(item.get("preview_image", ""))
		if image_path.is_empty() or not ResourceLoader.exists(image_path):
			image_path = DEFAULT_TRAIL_ICON if item_id == "default_trail" else String(item.get("icon", ""))
		if (image_path.is_empty() or not ResourceLoader.exists(image_path)) and not String(item.get("texture", "")).is_empty():
			image_path = String(item.get("texture", ""))
		preview_item.texture = load(image_path) as Texture2D if ResourceLoader.exists(image_path) else null
	if preview_item.texture == null:
		preview_item.texture = load("res://pics/cosmetics/preview_empty.svg") as Texture2D
		_preview_item_label.text = "NO ITEM"
		_preview_is_trail = false
	_preview_color = _get_preview_color(item)
	var gradient := Gradient.new()
	var start_color := _preview_color
	start_color.a = 0.0
	var end_color := _preview_color
	end_color.a = 0.75
	gradient.set_color(0, start_color)
	gradient.set_color(1, end_color)
	preview_trail.gradient = gradient
	var glow_gradient := Gradient.new()
	var glow_start := _preview_color
	glow_start.a = 0.0
	var glow_end := _preview_color
	glow_end.a = 0.20
	glow_gradient.set_color(0, glow_start)
	glow_gradient.set_color(1, glow_end)
	_preview_trail_glow.gradient = glow_gradient
	_preview_trail_glow.default_color = _preview_color
	preview_trail.width = 12.0
	_preview_trail_glow.width = 30.0
	preview_trail.default_color = _preview_color
	_preview_glow_gradient.set_color(0, Color(_preview_color.r, _preview_color.g, _preview_color.b, 0.20))
	_preview_glow_gradient.set_color(1, Color(_preview_color.r, _preview_color.g, _preview_color.b, 0.0))
	_layout_preview()
	_play_preview_transition()

func _preview_category_name(category_id: String, item: Dictionary = {}) -> String:
	if category_id == "accessories" and not String(item.get("slot", "")).is_empty():
		return "%s ACCESSORY" % String(item.get("slot", "")).to_upper()
	return category_id.replace("_", " ").to_upper() if not category_id.is_empty() else "ITEM"

func _get_preview_color(item: Dictionary) -> Color:
	if String(item.get("id", "")) == "default_trail":
		return Color("#E9EDF2")
	var raw_color := String(item.get("color", ""))
	var fallback := String(item.get("params", {}).get("color", item.get("params", {}).get("icon_tint", "#C8B7E8")))
	var parsed := Color.from_string(raw_color, Color.from_string(fallback, Color("#C8B7E8")))
	return parsed

func _play_preview_transition() -> void:
	if _preview_item_tween != null and _preview_item_tween.is_valid():
		_preview_item_tween.kill()
	preview_item.visible = true
	preview_item.pivot_offset = preview_item.size * 0.5
	preview_item.scale = Vector2.ONE * 0.92
	preview_item.modulate.a = 0.0
	_preview_item_tween = create_tween().set_parallel(true)
	_preview_item_tween.tween_property(preview_item, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_preview_item_tween.tween_property(preview_item, "modulate:a", 1.0, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _on_item_action(item_id: String) -> void:
	if _busy:
		return
	_select_item(item_id)
	var selected_item := CosmeticCatalog.get_item(item_id)
	var state := _item_state(item_id)
	if state == "equipped":
		if String(selected_item.get("category", "")) == "accessories" and not bool(selected_item.get("default", false)):
			var default_accessory := CosmeticCatalog.get_default_item("accessories", String(selected_item.get("slot", "")))
			if not default_accessory.is_empty() and PlayerData.equip_cosmetic(String(default_accessory.get("id", ""))):
				_set_status("Unequipped %s." % String(selected_item.get("name", "accessory")))
			else:
				_set_status("Could not save that change.")
		return
	if state == "owned":
		if PlayerData.equip_cosmetic(item_id):
			_set_status("Equipped %s." % CosmeticCatalog.get_item(item_id).get("name", "cosmetic"))
		else:
			_set_status("Could not save that cosmetic.")
		return
	var item := CosmeticCatalog.get_item(item_id)
	var price := maxi(0, int(item.get("price", 0)))
	if PlayerData.wallet < price:
		_set_status("Not enough Shards.")
		_refresh_cards()
		return
	_pending_item_id = item_id
	buy_question.text = "Buy %s for %d Shards?" % [String(item.get("name", "Trail")), price]
	buy_overlay.visible = true
	confirm_button.reset_action_state()
	cancel_button.reset_action_state()
	confirm_button.play_entrance(0.0)
	cancel_button.play_entrance(0.08)
	get_tree().create_timer(0.4).timeout.connect(func() -> void:
		if buy_overlay.visible and not _busy:
			confirm_button.grab_focus()
	)

func _confirm_purchase() -> void:
	if _busy or _pending_item_id.is_empty():
		return
	var item_id := _pending_item_id
	var item := CosmeticCatalog.get_item(item_id)
	if item.is_empty():
		_cancel_purchase()
		return
	if PlayerData.wallet < int(item.get("price", 0)):
		buy_overlay.visible = false
		_set_status("Not enough Shards.")
		_update_balance()
		_refresh_cards()
		return
	_busy = true
	buy_overlay.visible = false
	_set_existing_buttons_disabled(true)
	if not PlayerData.purchase_cosmetic(item_id):
		_busy = false
		back_button.disabled = false
		_restore_tabs()
		_set_status("Could not complete or save this purchase.")
		_refresh_cards()
		return
	_set_status("%s equipped!" % String(item.get("name", "Trail")))
	_select_item(item_id)
	if is_instance_valid(_selected_card):
		_selected_card.pivot_offset = _selected_card.size * 0.5
		var success_tween := create_tween()
		success_tween.tween_property(_selected_card, "scale", Vector2(1.06, 1.06), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		success_tween.tween_property(_selected_card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(0.45).timeout.connect(_finish_success)

func _finish_success() -> void:
	_busy = false
	_pending_item_id = ""
	back_button.disabled = false
	_restore_tabs()
	confirm_button.reset_action_state()
	cancel_button.reset_action_state()
	_refresh_cards()

func _cancel_purchase() -> void:
	if _busy:
		return
	_pending_item_id = ""
	buy_overlay.visible = false
	confirm_button.reset_action_state()
	cancel_button.reset_action_state()
	_refresh_cards()
	back_button.grab_focus()

func _set_existing_buttons_disabled(disabled_state: bool) -> void:
	back_button.disabled = disabled_state
	for button in _tab_buttons:
		button.disabled = disabled_state or not _tab_is_enabled(button)
	for button in _item_buttons:
		button.disabled = disabled_state or button.text == "EQUIPPED" or button.text.begins_with("NEED ")
	confirm_button.disabled = disabled_state
	cancel_button.disabled = disabled_state

func _restore_tabs() -> void:
	for button in _tab_buttons:
		button.disabled = not _tab_is_enabled(button)

func _tab_is_enabled(button: AnimatedButton) -> bool:
	return bool(button.get_meta("enabled", false))

func _update_balance() -> void:
	if not is_instance_valid(balance_label):
		return
	balance_label.text = "SHARD BALANCE: %d" % maxi(0, PlayerData.wallet)
	_last_wallet = PlayerData.wallet

func _set_status(message: String) -> void:
	if not is_instance_valid(status_label):
		return
	status_label.text = message
	status_label.visible = not message.is_empty()

func _on_wallet_changed(_wallet_amount: int) -> void:
	var changed := PlayerData.wallet != _last_wallet
	_update_balance()
	if changed and not _busy:
		_refresh_cards()

func _on_cosmetics_changed(category_id: String, item_id: String) -> void:
	if _active_category_contains(category_id):
		if _cards_by_id.has(item_id):
			_select_item(item_id)
		_update_accessory_subtab_styles()
		if not _busy:
			_refresh_cards()

func _active_category_contains(category_id: String) -> bool:
	for definition in CosmeticCatalog.get_categories():
		if String(definition.get("id", "")) == _active_tab_id:
			return Array(definition.get("item_categories", [])).has(category_id)
	return false

func _return_to_menu() -> void:
	if _busy:
		return
	if buy_overlay.visible:
		_cancel_purchase()
		return
	back_button.action_requested.emit()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_F3:
		_safe_area_debug.visible = not _safe_area_debug.visible
		get_viewport().set_input_as_handled()
		return
	if key_event.keycode != KEY_ESCAPE:
		return
	var viewport := get_viewport()
	if buy_overlay.visible:
		_cancel_purchase()
	else:
		_return_to_menu()
	if is_instance_valid(viewport):
		viewport.set_input_as_handled()
