extends StaticBody2D
class_name Platform

const PLATFORM_ART := {
    "brass": preload("res://assets/images/world/PlatformMainFloor.png"),
    "red": preload("res://assets/images/world/PlatformRed.png"),
    "yellow": preload("res://assets/images/world/PlatformYellow.png"),
    "blue": preload("res://assets/images/world/PlatformBlue.png"),
    "orange": preload("res://assets/images/world/orange_platform.png"),
    "green": preload("res://assets/images/world/green_platform.png"),
    "purple": preload("res://assets/images/world/purple_platform.png"),
}
const FLOOR1_COLLISION_WIDTH_FACTOR := 1.0
const FLOOR2_TRANSITION_DURATION := 0.15
const FLOOR2_PLATFORM_SHADER_CODE := """
shader_type canvas_item;
uniform bool warning_enabled = false;
uniform bool ghost_state = false;
uniform float warning_intensity = 0.0;
uniform float ghost_saturation = 1.0;
uniform float prism_hint_glow = 0.0;
uniform sampler2D previous_texture : source_color, filter_linear;
uniform float transition_progress = 1.0;
uniform float switching_cue = 0.0;
uniform bool gallery_glass_style = false;
uniform vec4 gallery_tint = vec4(1.0);
uniform vec4 previous_gallery_tint = vec4(1.0);

void fragment() {
    vec4 current_color = texture(TEXTURE, UV);
    if (gallery_glass_style) {
        // The source illustrations have a built-in white emblem in their glass.
        // Replace only the high-value, low-saturation emblem strokes with nearby
        // glass pixels so Floor 3 can draw one consistent symbol set over the art.
        float emblem_region = smoothstep(0.355, 0.405, UV.x)
            * (1.0 - smoothstep(0.595, 0.645, UV.x))
            * smoothstep(0.30, 0.36, UV.y)
            * (1.0 - smoothstep(0.64, 0.70, UV.y));
        float brightest = max(current_color.r, max(current_color.g, current_color.b));
        float darkest = min(current_color.r, min(current_color.g, current_color.b));
        float pale_emblem = smoothstep(0.72, 0.96, brightest)
            * (1.0 - smoothstep(0.08, 0.25, brightest - darkest));
        vec4 glass_left = texture(TEXTURE, UV - vec2(0.105, 0.0));
        vec4 glass_right = texture(TEXTURE, UV + vec2(0.105, 0.0));
        vec4 nearby_glass = mix(glass_left, glass_right, step(0.5, UV.x));
        current_color.rgb = mix(
            current_color.rgb,
            nearby_glass.rgb,
            emblem_region * pale_emblem
        );

        // Recolor the inset glass while leaving the gold frame outside the glass
        // field untouched. Preserve the source facets and highlights.
        float glass_edge = 0.08 + abs(UV.y - 0.38) * 0.38;
        float glass_field = smoothstep(glass_edge, glass_edge + 0.055, UV.x)
            * (1.0 - smoothstep(1.0 - glass_edge - 0.055, 1.0 - glass_edge, UV.x))
            * smoothstep(0.08, 0.14, UV.y)
            * (1.0 - smoothstep(0.60, 0.68, UV.y));
        float source_luminance = dot(current_color.rgb, vec3(0.2126, 0.7152, 0.0722));
        float source_saturation = max(current_color.r, max(current_color.g, current_color.b))
            - min(current_color.r, min(current_color.g, current_color.b));
        float tint_strength = glass_field * smoothstep(0.08, 0.34, source_saturation);
        vec3 vivid_glass = mix(vec3(source_luminance), gallery_tint.rgb, 0.84);
        current_color.rgb = mix(current_color.rgb, vivid_glass, tint_strength);
    }
    if (transition_progress < 1.0) {
        vec4 previous_color = texture(previous_texture, UV);
        if (gallery_glass_style) {
            float emblem_region = smoothstep(0.355, 0.405, UV.x)
                * (1.0 - smoothstep(0.595, 0.645, UV.x))
                * smoothstep(0.30, 0.36, UV.y)
                * (1.0 - smoothstep(0.64, 0.70, UV.y));
            float brightest = max(previous_color.r, max(previous_color.g, previous_color.b));
            float darkest = min(previous_color.r, min(previous_color.g, previous_color.b));
            float pale_emblem = smoothstep(0.72, 0.96, brightest)
                * (1.0 - smoothstep(0.08, 0.25, brightest - darkest));
            vec4 glass_left = texture(previous_texture, UV - vec2(0.105, 0.0));
            vec4 glass_right = texture(previous_texture, UV + vec2(0.105, 0.0));
            vec4 nearby_glass = mix(glass_left, glass_right, step(0.5, UV.x));
            previous_color.rgb = mix(
                previous_color.rgb,
                nearby_glass.rgb,
                emblem_region * pale_emblem
            );
            float glass_edge = 0.08 + abs(UV.y - 0.38) * 0.38;
            float glass_field = smoothstep(glass_edge, glass_edge + 0.055, UV.x)
                * (1.0 - smoothstep(1.0 - glass_edge - 0.055, 1.0 - glass_edge, UV.x))
                * smoothstep(0.08, 0.14, UV.y)
                * (1.0 - smoothstep(0.60, 0.68, UV.y));
            float source_luminance = dot(previous_color.rgb, vec3(0.2126, 0.7152, 0.0722));
            float source_saturation = max(previous_color.r, max(previous_color.g, previous_color.b))
                - min(previous_color.r, min(previous_color.g, previous_color.b));
            float tint_strength = glass_field * smoothstep(0.08, 0.34, source_saturation);
            vec3 vivid_glass = mix(vec3(source_luminance), previous_gallery_tint.rgb, 0.84);
            previous_color.rgb = mix(previous_color.rgb, vivid_glass, tint_strength);
        }
        current_color = mix(previous_color, current_color, transition_progress);
        vec2 ripple_delta = (UV - vec2(0.5, 0.5)) * vec2(3.0, 1.0);
        float ripple_radius = transition_progress * 0.62;
        float ripple = 1.0 - smoothstep(
            0.015,
            0.065,
            abs(length(ripple_delta) - ripple_radius)
        );
        current_color.rgb = mix(
            current_color.rgb,
            vec3(1.0, 0.91, 0.67),
            ripple * (1.0 - transition_progress) * 0.55
        );
    }
    if (ghost_state) {
        float luminance = dot(current_color.rgb, vec3(0.2126, 0.7152, 0.0722));
        current_color.rgb = mix(vec3(luminance), current_color.rgb, ghost_saturation);
    }
    if (warning_enabled) {
        current_color.rgb = min(
            current_color.rgb * (1.0 + warning_intensity * 0.18),
            vec3(1.0)
        );
    }
    if (prism_hint_glow > 0.0) {
        current_color.rgb = mix(
            current_color.rgb,
            vec3(1.0, 0.86, 0.48),
            prism_hint_glow * 0.24
        );
    }
    if (switching_cue > 0.0) {
        vec2 cue_delta = (UV - vec2(0.82, 0.48)) / TEXTURE_PIXEL_SIZE;
        float cue_radius = length(cue_delta);
        float cue_ring = 1.0 - smoothstep(2.0, 4.0, abs(cue_radius - 15.0));
        float cue_hand = (1.0 - smoothstep(1.0, 3.0, abs(cue_delta.x)))
            * (1.0 - step(9.0, abs(cue_delta.y)));
        float cue_tick = (1.0 - smoothstep(1.0, 3.0, abs(cue_delta.y - cue_delta.x * 0.55)))
            * (1.0 - step(9.0, abs(cue_delta.x)));
        float cue = max(cue_ring, max(cue_hand, cue_tick)) * switching_cue;
        current_color.rgb = mix(current_color.rgb, vec3(1.0, 0.9, 0.58), cue * 0.9);
        current_color.a = max(current_color.a, cue * 0.9);
    }
    COLOR = current_color * COLOR;
}
"""

static var _floor2_platform_shader: Shader

@export var width: float = 180.0
@export var height: float = 26.0
@export var color_name: String = "red"
@export var phase_colors: Array[String] = []
@export var brass: bool = false
@export var active_color: String = "red"
@export var switches := false
@export var color_sequence: Array[String] = []
@export var phase_offset := 0
@export_range(0.0, 1.0, 0.01) var ghost_saturation := 1.0

var platform_collision: CollisionShape2D
var platform_visual: Node2D
var attuned_color_for_display: String = "red"
var floor1_stained_glass_style := false
var floor1_artwork: NinePatchRect
var floor1_overlay_nodes_removed := 0
var training_tiled_artwork: NinePatchRect
var training_tiled_artwork_style := false
var floor2_safety_enabled := false
var floor3_blended_symbols := false
var gallery_floor3_polish := false
var floor4_colorblind_symbols := false
var floor4_gallery_style := false
var floor4_ghost_shadow: Sprite2D
var floor5_readability_style := false
var floor5_rim_glow: Sprite2D
var floor5_crumbling := false
var floor5_crumble_area: Area2D
var floor5_crumble_remaining := -1.0
var floor5_crumble_reset_remaining := -1.0
var floor5_crumble_hidden := false
var per_platform_switching_enabled := false
@export var floor2_grace_duration := 0.15
@export var floor2_landing_leniency := 0.15
@export var floor2_landing_catch_distance := 80.0
var _floor2_grace_remaining := 0.0
var _floor2_landing_remaining := 0.0
var _floor2_was_supported := false
var _floor2_landing_catch_blocked := false
var _floor2_shader_material: ShaderMaterial
var _floor2_flash_remaining := 0.0
var _switch_transition_remaining := 0.0
var _phase_warning_next_color := ""
var _phase_warning_visible := false
var _phase_warning_pulse := 0.0
var _prism_hint_glow := false

func _ready() -> void:
    platform_collision = get_node("Collision") as CollisionShape2D
    platform_visual = get_node("Visual") as Node2D
    _update_collision_shape()
    _connect_gallery_colorblind_setting()
    set_attunement(attuned_color_for_display)
    if floor2_safety_enabled:
        _ensure_floor2_shader_material()
        _update_visual()

func _exit_tree() -> void:
    var callback := Callable(self, "_on_gallery_colorblind_symbols_changed")
    if PlayerData.colorblind_symbols_changed.is_connected(callback):
        PlayerData.colorblind_symbols_changed.disconnect(callback)

func setup(
    p_color_name: String,
    p_width: float,
    p_height: float,
    p_phase_colors: Array[String] = [],
    p_brass: bool = false
) -> void:
    color_name = p_color_name
    width = p_width
    height = p_height
    phase_colors = p_phase_colors.duplicate()
    brass = p_brass
    if phase_colors.size() > 0:
        active_color = phase_colors[0]
    else:
        active_color = color_name
    if is_inside_tree():
        _update_collision_shape()
    _update_visual()

func configure_floor2_safety(
    grace_duration: float,
    landing_leniency: float,
    landing_catch_distance: float,
    p_ghost_saturation: float
) -> void:
    floor2_safety_enabled = true
    floor2_grace_duration = maxf(0.0, grace_duration)
    floor2_landing_leniency = maxf(0.0, landing_leniency)
    floor2_landing_catch_distance = maxf(0.0, landing_catch_distance)
    ghost_saturation = clampf(p_ghost_saturation, 0.0, 1.0)
    _ensure_floor2_shader_material()
    _update_visual()

func configure_per_platform_switching(
    enabled: bool,
    p_switches: bool,
    p_color_sequence: Array[String],
    p_phase_offset: int = 0,
    p_color_hold_beats: int = 1
) -> void:
    per_platform_switching_enabled = enabled
    switches = p_switches if enabled else false
    color_sequence = p_color_sequence.duplicate() if enabled else []
    phase_offset = p_phase_offset if enabled else 0
    if enabled:
        if switches and not color_sequence.is_empty():
            phase_colors.clear()
            for color in color_sequence:
                for _hold_beat in range(maxi(1, p_color_hold_beats)):
                    phase_colors.append(color)
            active_color = phase_colors[posmod(phase_offset, phase_colors.size())]
        else:
            phase_colors.clear()
            active_color = color_name
    if is_inside_tree():
        _update_visual()

func _process(delta: float) -> void:
    if floor5_crumbling:
        _update_floor5_crumble(delta)
    if not floor2_safety_enabled and _switch_transition_remaining <= 0.0:
        return
    var visual_changed := false
    if floor2_safety_enabled and _floor2_flash_remaining > 0.0:
        _floor2_flash_remaining = maxf(0.0, _floor2_flash_remaining - delta)
        visual_changed = true
    if _switch_transition_remaining > 0.0:
        _switch_transition_remaining = maxf(0.0, _switch_transition_remaining - delta)
        visual_changed = true
    if visual_changed:
        _update_visual()

func _ensure_floor2_shader_material() -> void:
    if not is_instance_valid(platform_visual):
        return
    var artwork := platform_visual.get_node_or_null("Artwork") as Sprite2D
    if artwork == null or _floor2_shader_material != null:
        return
    _floor2_shader_material = ShaderMaterial.new()
    _floor2_shader_material.shader = _get_floor2_platform_shader()
    artwork.material = _floor2_shader_material

static func _get_floor2_platform_shader() -> Shader:
    if _floor2_platform_shader == null:
        _floor2_platform_shader = Shader.new()
        _floor2_platform_shader.code = FLOOR2_PLATFORM_SHADER_CODE
    return _floor2_platform_shader

func _start_floor2_flash() -> void:
    _floor2_flash_remaining = FLOOR2_TRANSITION_DURATION

func _start_switch_transition(previous_color: String) -> void:
    if not per_platform_switching_enabled or not switches:
        return
    var old_texture := PLATFORM_ART.get(previous_color) as Texture2D
    if old_texture == null:
        return
    _ensure_floor2_shader_material()
    if _floor2_shader_material == null:
        return
    _floor2_shader_material.set_shader_parameter("previous_texture", old_texture)
    if gallery_floor3_polish or floor4_gallery_style:
        _floor2_shader_material.set_shader_parameter(
            "previous_gallery_tint",
            _gallery_tint_for_platform(previous_color)
        )
    _switch_transition_remaining = FLOOR2_TRANSITION_DURATION

func set_floor1_stained_glass_style() -> void:
    floor1_stained_glass_style = true
    _update_visual()

func set_floor3_blended_style() -> void:
    floor3_blended_symbols = true
    _update_visual()

func set_floor4_colorblind_style() -> void:
    floor4_colorblind_symbols = true
    _connect_gallery_colorblind_setting()
    _update_visual()

func set_floor4_gallery_style() -> void:
    floor4_gallery_style = true
    floor4_colorblind_symbols = true
    _connect_gallery_colorblind_setting()
    _ensure_floor2_shader_material()
    _update_visual()

func set_floor5_readability_style() -> void:
    floor5_readability_style = true
    _update_visual()

func enable_floor5_crumbling() -> void:
    if floor5_crumbling:
        return
    floor5_crumbling = true
    floor5_crumble_area = Area2D.new()
    floor5_crumble_area.name = "Floor5CrumbleSensor"
    floor5_crumble_area.position = Vector2(0.0, -height * 0.5 - 5.0)
    floor5_crumble_area.collision_layer = 0
    floor5_crumble_area.collision_mask = 1
    var sensor_shape := CollisionShape2D.new()
    var sensor_rect := RectangleShape2D.new()
    sensor_rect.size = Vector2(maxf(80.0, width - 32.0), 32.0)
    sensor_shape.shape = sensor_rect
    floor5_crumble_area.add_child(sensor_shape)
    floor5_crumble_area.body_entered.connect(_on_floor5_crumble_body_entered)
    add_child(floor5_crumble_area)
    set_process(true)

func _on_floor5_crumble_body_entered(body: Node2D) -> void:
    var player_body := body as CharacterBody2D
    if player_body != null and player_body.get_meta("kind", "") == "player" \
            and player_body.velocity.y >= 0.0:
        floor5_crumble_remaining = 0.85

func _update_floor5_crumble(delta: float) -> void:
    if floor5_crumble_remaining > 0.0:
        floor5_crumble_remaining -= delta
        modulate.a = 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() * 0.025))
        if floor5_crumble_remaining <= 0.0:
            modulate.a = 0.0
            visible = false
            floor5_crumble_hidden = true
            floor5_crumble_reset_remaining = 2.5
            platform_collision.set_deferred("disabled", true)
    elif floor5_crumble_hidden:
        floor5_crumble_reset_remaining -= delta
        if floor5_crumble_reset_remaining <= 0.0:
            floor5_crumble_hidden = false
            floor5_crumble_remaining = -1.0
            visible = true
            modulate.a = 1.0
            platform_collision.set_deferred("disabled", false)

func set_gallery_floor3_polish() -> void:
    gallery_floor3_polish = true
    floor3_blended_symbols = true
    _connect_gallery_colorblind_setting()
    _ensure_floor2_shader_material()
    _update_visual()

func _connect_gallery_colorblind_setting() -> void:
    if not (floor2_safety_enabled or gallery_floor3_polish or floor4_colorblind_symbols) or not is_inside_tree():
        return
    var callback := Callable(self, "_on_gallery_colorblind_symbols_changed")
    if not PlayerData.colorblind_symbols_changed.is_connected(callback):
        PlayerData.colorblind_symbols_changed.connect(callback)

func _on_gallery_colorblind_symbols_changed(_enabled: bool) -> void:
    if floor2_safety_enabled or gallery_floor3_polish or floor4_colorblind_symbols:
        _update_visual()

func set_prism_hint_glow(enabled: bool) -> void:
    _prism_hint_glow = enabled
    if enabled:
        _ensure_floor2_shader_material()
    _update_visual()

func set_training_tiled_artwork_style() -> void:
    training_tiled_artwork_style = true
    if training_tiled_artwork == null:
        training_tiled_artwork = NinePatchRect.new()
        training_tiled_artwork.name = "TrainingTiledArtwork"
        training_tiled_artwork.patch_margin_left = 96
        training_tiled_artwork.patch_margin_right = 96
        training_tiled_artwork.patch_margin_top = 0
        training_tiled_artwork.patch_margin_bottom = 0
        training_tiled_artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
        training_tiled_artwork.z_index = -1
        platform_visual.add_child(training_tiled_artwork)
    var artwork_texture := PLATFORM_ART.get("brass") as Texture2D
    if artwork_texture == null:
        push_error("Missing Training exit platform artwork.")
        return
    (platform_visual.get_node("Artwork") as Sprite2D).visible = false
    training_tiled_artwork.texture = artwork_texture
    training_tiled_artwork.size = Vector2(width, float(artwork_texture.get_height()))
    training_tiled_artwork.position = Vector2(-width * 0.5, height * 0.35 - training_tiled_artwork.size.y * 0.5)

func refresh_for_beat(beat_index: int, floor2_player: CharacterBody2D = null) -> void:
    if per_platform_switching_enabled and (not switches or phase_colors.is_empty()):
        return
    var was_solid := is_solid_for(attuned_color_for_display)
    var was_supported := floor2_safety_enabled and _is_supported_by(floor2_player)
    var previous_color := active_color
    if per_platform_switching_enabled:
        if switches and not phase_colors.is_empty():
            active_color = phase_colors[
                posmod(beat_index + phase_offset, phase_colors.size())
            ]
        else:
            active_color = color_name
    elif phase_colors.size() > 0:
        active_color = phase_colors[beat_index % phase_colors.size()]
    else:
        active_color = color_name
    if active_color != previous_color:
        if per_platform_switching_enabled and switches:
            _start_switch_transition(previous_color)
        elif floor2_safety_enabled:
            _start_floor2_flash()
    _apply_solid_state(was_solid, was_supported, floor2_player)

func is_solid_for(target_color: String) -> bool:
    if brass:
        return true
    if phase_colors.size() > 0:
        return active_color == target_color
    return color_name == target_color

func set_attunement(target_color: String, floor2_player: CharacterBody2D = null) -> void:
    var was_solid := is_solid_for(attuned_color_for_display)
    var was_supported := floor2_safety_enabled and _is_supported_by(floor2_player)
    attuned_color_for_display = target_color
    _apply_solid_state(was_solid, was_supported, floor2_player)

func update_floor2_safety(delta: float, floor2_player: CharacterBody2D) -> void:
    if not floor2_safety_enabled or platform_collision == null:
        return
    var is_supported := _is_supported_by(floor2_player)
    var solid := is_solid_for(attuned_color_for_display)
    if _floor2_landing_catch_blocked and not is_supported \
            and _floor2_player_cleared_platform(floor2_player):
        _floor2_landing_catch_blocked = false
    var grace_before_update := _floor2_grace_remaining
    var landing_before_update := _floor2_landing_remaining
    var fall_window_expired := false
    if solid:
        _floor2_grace_remaining = 0.0
        _floor2_landing_remaining = 0.0
        _floor2_landing_catch_blocked = false
    elif is_supported:
        if not _floor2_was_supported:
            _floor2_landing_remaining = floor2_landing_leniency
        elif _floor2_grace_remaining > 0.0:
            _floor2_grace_remaining = maxf(0.0, _floor2_grace_remaining - delta)
        elif _floor2_landing_remaining > 0.0:
            _floor2_landing_remaining = maxf(0.0, _floor2_landing_remaining - delta)
        fall_window_expired = (
            (grace_before_update > 0.0 and _floor2_grace_remaining <= 0.0)
            or (landing_before_update > 0.0 and _floor2_landing_remaining <= 0.0)
        )
        if fall_window_expired:
            _floor2_landing_catch_blocked = true
    else:
        _floor2_grace_remaining = 0.0
        _floor2_landing_remaining = 0.0
    _floor2_was_supported = is_supported
    var landing_approach := not _floor2_landing_catch_blocked \
        and not is_supported and not solid and _is_landing_approach(floor2_player)
    platform_collision.disabled = not (
        solid
        or landing_approach
        or _floor2_grace_remaining > 0.0
        or _floor2_landing_remaining > 0.0
    )
    if fall_window_expired and is_supported and floor2_player is ChromaPlayer:
        floor2_player.request_floor2_forced_fall()

func _apply_solid_state(
    was_solid: bool,
    was_supported: bool,
    floor2_player: CharacterBody2D = null
) -> void:
    var solid := is_solid_for(attuned_color_for_display)
    if floor2_safety_enabled:
        _floor2_was_supported = was_supported
        if solid:
            _floor2_grace_remaining = 0.0
            _floor2_landing_remaining = 0.0
            _floor2_landing_catch_blocked = false
            if was_supported and floor2_player is ChromaPlayer:
                floor2_player.cancel_floor2_forced_fall()
        elif was_solid and was_supported:
            _floor2_grace_remaining = floor2_grace_duration
            _floor2_landing_remaining = 0.0
        if platform_collision != null:
            platform_collision.disabled = not (
                solid or _floor2_grace_remaining > 0.0 or _floor2_landing_remaining > 0.0
            )
    elif platform_collision != null:
        platform_collision.disabled = not solid
    _update_visual()

func _floor2_player_cleared_platform(floor2_player: CharacterBody2D) -> bool:
    if not is_instance_valid(floor2_player):
        return true
    var player_collision := floor2_player.get_node_or_null("CollisionShape2D") as CollisionShape2D
    if player_collision == null or player_collision.shape == null or platform_collision == null:
        return true
    var player_bounds: Rect2 = player_collision.global_transform * player_collision.shape.get_rect()
    var platform_bounds: Rect2 = platform_collision.global_transform * platform_collision.shape.get_rect()
    var horizontal_clear := player_bounds.end.x <= platform_bounds.position.x \
        or player_bounds.position.x >= platform_bounds.end.x
    var vertically_clear := player_bounds.position.y >= platform_bounds.end.y + 4.0 \
        or player_bounds.end.y < platform_bounds.position.y - floor2_landing_catch_distance
    return horizontal_clear or vertically_clear

func set_phase_warning(next_color: String, visible: bool, pulse: float) -> void:
    _phase_warning_visible = visible and not next_color.is_empty() and next_color != active_color \
        and (not per_platform_switching_enabled or switches)
    _phase_warning_next_color = next_color if _phase_warning_visible else ""
    _phase_warning_pulse = clampf(pulse, 0.0, 1.0)
    _update_visual()

func _is_supported_by(floor2_player: CharacterBody2D) -> bool:
    if not is_instance_valid(floor2_player) or not floor2_player.is_on_floor():
        return false
    for collision_index in range(floor2_player.get_slide_collision_count()):
        var collision := floor2_player.get_slide_collision(collision_index)
        if collision.get_collider() == self and collision.get_normal().dot(Vector2.UP) > 0.7:
            return true
    var player_collision := floor2_player.get_node_or_null("CollisionShape2D") as CollisionShape2D
    if player_collision == null or player_collision.shape == null or platform_collision == null:
        return false
    var player_bounds: Rect2 = player_collision.global_transform * player_collision.shape.get_rect()
    var platform_bounds: Rect2 = platform_collision.global_transform * platform_collision.shape.get_rect()
    return player_bounds.end.y >= platform_bounds.position.y - 5.0 \
        and player_bounds.end.y <= platform_bounds.position.y + 12.0 \
        and player_bounds.end.x > platform_bounds.position.x \
        and player_bounds.position.x < platform_bounds.end.x

func _is_landing_approach(floor2_player: CharacterBody2D) -> bool:
    if not is_instance_valid(floor2_player) or floor2_player.velocity.y <= 0.0:
        return false
    var player_collision := floor2_player.get_node_or_null("CollisionShape2D") as CollisionShape2D
    if player_collision == null or player_collision.shape == null or platform_collision == null:
        return false
    var player_bounds: Rect2 = player_collision.global_transform * player_collision.shape.get_rect()
    var platform_bounds: Rect2 = platform_collision.global_transform * platform_collision.shape.get_rect()
    var vertical_gap := platform_bounds.position.y - player_bounds.end.y
    return vertical_gap >= -4.0 and vertical_gap <= floor2_landing_catch_distance \
        and player_bounds.end.x > platform_bounds.position.x \
        and player_bounds.position.x < platform_bounds.end.x

func _update_collision_shape() -> void:
    if platform_collision != null and platform_collision.shape is RectangleShape2D:
        var collision_width := width * FLOOR1_COLLISION_WIDTH_FACTOR \
            if floor1_stained_glass_style else width
        (platform_collision.shape as RectangleShape2D).size = Vector2(collision_width, height)

func _update_visual() -> void:
    if platform_visual == null:
        return
    if floor4_colorblind_symbols:
        _remove_floor4_placeholder_visuals()
    var solid := brass or is_solid_for(attuned_color_for_display)
    if training_tiled_artwork_style:
        var artwork_texture := PLATFORM_ART.get("brass") as Texture2D
        (platform_visual.get_node("Artwork") as Sprite2D).visible = false
        if training_tiled_artwork != null:
            training_tiled_artwork.texture = artwork_texture
            training_tiled_artwork.size = Vector2(width, float(artwork_texture.get_height()))
            training_tiled_artwork.position = Vector2(-width * 0.5, height * 0.35 - training_tiled_artwork.size.y * 0.5)
            training_tiled_artwork.modulate = Color(1.0, 1.0, 1.0, 1.0 if solid else 0.72)
        for visual_name in ["Body", "Outline", "Stripe", "CircleSymbol", "TriangleSymbol", "SquareSymbol"]:
            (platform_visual.get_node(visual_name) as CanvasItem).visible = false
        return
    var artwork := platform_visual.get_node("Artwork") as Sprite2D
    var artwork_key := "brass" if brass else active_color
    var artwork_texture := PLATFORM_ART.get(artwork_key) as Texture2D
    if floor1_stained_glass_style:
        _update_floor1_artwork(artwork_texture, solid)
        for visual_name in ["Body", "Stripe", "CircleSymbol", "TriangleSymbol", "SquareSymbol"]:
            var visual := platform_visual.get_node_or_null(visual_name) as CanvasItem
            if visual != null:
                visual.visible = false
        artwork.visible = false
        var floor1_outline := platform_visual.get_node_or_null("Outline") as Line2D
        if floor1_outline != null:
            UIDiagnostics.debug_log("FLOOR1 RECT OVERLAY removed %s/Visual/Outline (Line2D)" % name)
            platform_visual.remove_child(floor1_outline)
            floor1_outline.free()
            floor1_overlay_nodes_removed += 1
        return
    var use_artwork := artwork_texture != null
    artwork.visible = use_artwork
    _update_floor4_ghost_shadow(artwork, artwork_texture, solid)
    for visual_name in ["Body", "Outline", "Stripe", "CircleSymbol", "TriangleSymbol", "SquareSymbol"]:
        var legacy_visual := platform_visual.get_node_or_null(visual_name) as CanvasItem
        if legacy_visual != null:
            legacy_visual.visible = not use_artwork
    if use_artwork:
        if gallery_floor3_polish or floor4_gallery_style:
            _remove_gallery_placeholder_visuals()
        platform_visual.scale = Vector2.ONE
        artwork.texture = artwork_texture
        var artwork_scale := width / float(artwork_texture.get_width())
        artwork.scale = Vector2.ONE * artwork_scale
        artwork.position = Vector2(0.0, height * 0.35)
        _update_floor5_rim_glow(artwork, artwork_texture)
        var artwork_alpha := 1.0 if solid else PlatformSpec.GHOST_ALPHA
        var flash_strength := _floor2_flash_remaining / FLOOR2_TRANSITION_DURATION \
            if floor2_safety_enabled and solid else 0.0
        var brightness := 1.0 + flash_strength * 0.7
        artwork.modulate = Color(brightness, brightness, brightness, artwork_alpha)
        if gallery_floor3_polish or floor4_gallery_style:
            if _floor2_shader_material == null:
                _ensure_floor2_shader_material()
            if _floor2_shader_material != null:
                _floor2_shader_material.set_shader_parameter("gallery_glass_style", true)
                _floor2_shader_material.set_shader_parameter(
                    "gallery_tint",
                    _gallery_tint_for_platform(active_color)
                )
            for symbol_name in ["CircleSymbol", "TriangleSymbol", "SquareSymbol"]:
                var symbol_layer := platform_visual.get_node(symbol_name) as Node2D
                platform_visual.move_child(symbol_layer, platform_visual.get_child_count() - 1)
        if floor4_colorblind_symbols:
            if PlayerData.colorblind_symbols:
                var symbol_color := _phase_warning_next_color \
                    if per_platform_switching_enabled and switches and _phase_warning_visible \
                    else active_color
                _update_gallery_floor3_symbols(symbol_color)
            else:
                _hide_platform_symbols()
        elif floor3_blended_symbols:
            var symbol_color := _phase_warning_next_color \
                if per_platform_switching_enabled and switches and _phase_warning_visible \
                else active_color
            if gallery_floor3_polish:
                _update_gallery_floor3_symbols(symbol_color)
            else:
                _set_floor3_symbols(symbol_color)
        elif floor2_safety_enabled and not solid:
            _set_shape_symbols(Palette.shape_for(active_color), _ghost_symbol_alpha())
        if _floor2_shader_material != null:
            if _switch_transition_remaining <= 0.0:
                _floor2_shader_material.set_shader_parameter("previous_texture", artwork_texture)
            _floor2_shader_material.set_shader_parameter("ghost_state", not solid)
            _floor2_shader_material.set_shader_parameter(
                "ghost_saturation",
                ghost_saturation if not solid else 1.0
            )
            _floor2_shader_material.set_shader_parameter("warning_enabled", _phase_warning_visible)
            _floor2_shader_material.set_shader_parameter("prism_hint_glow", 1.0 if _prism_hint_glow else 0.0)
            _floor2_shader_material.set_shader_parameter(
                "transition_progress",
                1.0 - _switch_transition_remaining / FLOOR2_TRANSITION_DURATION
                    if _switch_transition_remaining > 0.0 else 1.0
            )
            _floor2_shader_material.set_shader_parameter(
                "switching_cue",
                1.0 if per_platform_switching_enabled and switches else 0.0
            )
            var warning_intensity := _phase_warning_pulse
            if PhaseClock.reduced_flashing:
                warning_intensity *= 0.55
            _floor2_shader_material.set_shader_parameter("warning_intensity", warning_intensity)
        return
    var fill_color := Palette.get_color(active_color) if not brass else Palette.get_color("brass")
    if floor2_safety_enabled and _phase_warning_visible:
        var warning_intensity := _phase_warning_pulse
        if PhaseClock.reduced_flashing:
            warning_intensity *= 0.55
        fill_color = fill_color.lightened(warning_intensity * 0.18)
    if floor2_safety_enabled and _floor2_flash_remaining > 0.0:
        var flash_strength := _floor2_flash_remaining / FLOOR2_TRANSITION_DURATION
        fill_color = fill_color.lerp(Color.WHITE, flash_strength * 0.7)
    if not solid:
        fill_color.a = PlatformSpec.GHOST_ALPHA
    platform_visual.scale = Vector2(width / 180.0, height / 26.0)
    (platform_visual.get_node("Body") as Polygon2D).color = fill_color
    var outline := platform_visual.get_node("Outline") as Line2D
    if floor2_safety_enabled and not solid:
        outline.visible = false
    else:
        outline.default_color = Color("#1E1B24", 1.0 if solid else 0.65)
        outline.width = 5.0 if solid else 3.0
        outline.visible = true
    (platform_visual.get_node("Stripe") as ColorRect).visible = solid
    var shape := Palette.shape_for(active_color)
    var symbol_alpha := 0.95 if solid else _ghost_symbol_alpha() if floor2_safety_enabled else PlatformSpec.GHOST_ALPHA
    if floor3_blended_symbols:
        if gallery_floor3_polish:
            _update_gallery_floor3_symbols(active_color)
        else:
            _set_floor3_symbols(active_color)
    else:
        _set_shape_symbols(shape, symbol_alpha)

func _set_floor3_symbols(color: String) -> void:
    var shapes: Array[String] = []
    match color:
        "orange": shapes = ["CircleSymbol", "TriangleSymbol"]
        "green": shapes = ["TriangleSymbol", "SquareSymbol"]
        "purple": shapes = ["CircleSymbol", "SquareSymbol"]
        "red": shapes = ["CircleSymbol"]
        "yellow": shapes = ["TriangleSymbol"]
        "blue": shapes = ["SquareSymbol"]
    for symbol_name in ["CircleSymbol", "TriangleSymbol", "SquareSymbol"]:
        var symbol := platform_visual.get_node(symbol_name) as Node2D
        var shown := shapes.has(symbol_name)
        symbol.visible = shown
        symbol.position.x = -14.0 if shown and shapes.size() == 2 and symbol_name == shapes[0] else 14.0 if shown and shapes.size() == 2 else 0.0
        var fill := symbol.get_node("Fill") as Polygon2D
        var fill_color := fill.color
        fill_color.a = 1.0
        fill.color = fill_color
        (symbol.get_node("Outline") as Line2D).default_color = Color("#1E1B24", 1.0)

func _hide_platform_symbols() -> void:
    for symbol_name in ["CircleSymbol", "TriangleSymbol", "SquareSymbol"]:
        var symbol := platform_visual.get_node_or_null(symbol_name) as Node2D
        if symbol != null:
            symbol.visible = false

func _set_gallery_floor3_symbols(color: String) -> void:
    var shapes: Array[String] = []
    match color:
        "orange": shapes = ["CircleSymbol", "TriangleSymbol"]
        "green": shapes = ["TriangleSymbol", "SquareSymbol"]
        "purple": shapes = ["CircleSymbol", "SquareSymbol"]
        "red": shapes = ["CircleSymbol"]
        "yellow": shapes = ["TriangleSymbol"]
        "blue": shapes = ["SquareSymbol"]
    for symbol_name in ["CircleSymbol", "TriangleSymbol", "SquareSymbol"]:
        var symbol := platform_visual.get_node(symbol_name) as Node2D
        var shown := shapes.has(symbol_name)
        var paired := shapes.size() == 2
        symbol.visible = shown
        symbol.position.x = -11.0 if shown and paired and symbol_name == shapes[0] else 11.0 if shown and paired else 0.0
        symbol.scale = Vector2.ONE * (0.76 if paired else 0.88)
        var fill := symbol.get_node("Fill") as Polygon2D
        fill.color = Color("#FBF7EF", 1.0)
        var symbol_outline := symbol.get_node("Outline") as Line2D
        symbol_outline.default_color = Color("#1E1B24", 1.0)
        symbol_outline.width = 3.0 / symbol.scale.x

func _update_gallery_floor3_symbols(color: String) -> void:
    if not PlayerData.colorblind_symbols:
        for symbol_name in ["CircleSymbol", "TriangleSymbol", "SquareSymbol"]:
            var symbol := platform_visual.get_node_or_null(symbol_name) as Node2D
            if symbol != null:
                symbol.visible = false
        return
    _set_gallery_floor3_symbols(color)

func _gallery_tint_for_color(color: String) -> Color:
    match color:
        "red": return Color("#E63946")
        "yellow": return Color("#FFC93C")
        "blue": return Color("#2D6CDF")
        "orange": return Color("#F28C28")
        "green": return Color("#3FA34D")
        "purple": return Color("#8E44AD")
        _: return Color.WHITE

func _gallery_tint_for_platform(color: String) -> Color:
    if floor4_gallery_style and color == "purple":
        return Color("#8E44C9")
    return _gallery_tint_for_color(color)

func _remove_gallery_placeholder_visuals() -> void:
    for visual_name in ["Body", "Outline", "Stripe"]:
        var placeholder := platform_visual.get_node_or_null(visual_name)
        if placeholder == null:
            continue
        platform_visual.remove_child(placeholder)
        placeholder.queue_free()

func _remove_floor4_placeholder_visuals() -> void:
    for visual_name in ["Body", "Outline", "Stripe"]:
        var placeholder := platform_visual.get_node_or_null(visual_name)
        if placeholder == null:
            continue
        platform_visual.remove_child(placeholder)
        placeholder.free()

func _update_floor4_ghost_shadow(
    artwork: Sprite2D,
    artwork_texture: Texture2D,
    solid: bool
) -> void:
    if not (gallery_floor3_polish or floor4_colorblind_symbols) or brass or solid or artwork_texture == null:
        if is_instance_valid(floor4_ghost_shadow):
            floor4_ghost_shadow.visible = false
        return
    if floor4_ghost_shadow == null:
        floor4_ghost_shadow = Sprite2D.new()
        floor4_ghost_shadow.name = "Floor4GhostShadow"
        floor4_ghost_shadow.z_index = -1
        floor4_ghost_shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
        platform_visual.add_child(floor4_ghost_shadow)
    floor4_ghost_shadow.texture = artwork_texture
    floor4_ghost_shadow.scale = artwork.scale
    floor4_ghost_shadow.position = artwork.position + Vector2(0.0, 3.0)
    floor4_ghost_shadow.modulate = Color(0.0, 0.0, 0.0, 0.15)
    floor4_ghost_shadow.visible = true

func _update_floor5_rim_glow(artwork: Sprite2D, artwork_texture: Texture2D) -> void:
    if not floor5_readability_style or active_color not in ["blue", "purple"] or artwork_texture == null:
        if is_instance_valid(floor5_rim_glow):
            floor5_rim_glow.visible = false
        return
    if floor5_rim_glow == null:
        floor5_rim_glow = Sprite2D.new()
        floor5_rim_glow.name = "Floor5ColorRimGlow"
        floor5_rim_glow.z_index = -1
        floor5_rim_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
        var additive := CanvasItemMaterial.new()
        additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
        floor5_rim_glow.material = additive
        platform_visual.add_child(floor5_rim_glow)
    floor5_rim_glow.texture = artwork_texture
    floor5_rim_glow.scale = artwork.scale * 1.015
    floor5_rim_glow.position = artwork.position
    floor5_rim_glow.modulate = Color("#9BD8FF", 0.38) if active_color == "blue" \
        else Color("#D8B4FE", 0.42)
    floor5_rim_glow.visible = true

func _set_shape_symbols(shape: String, alpha: float) -> void:
    for symbol_name in ["CircleSymbol", "TriangleSymbol", "SquareSymbol"]:
        var symbol := platform_visual.get_node(symbol_name) as Node2D
        symbol.visible = (
            symbol_name == "CircleSymbol" and shape == "circle"
            or symbol_name == "TriangleSymbol" and shape == "triangle"
            or symbol_name == "SquareSymbol" and shape == "square"
        )
        var icon_fill := symbol.get_node("Fill") as Polygon2D
        var symbol_fill_color := icon_fill.color
        symbol_fill_color.a = alpha
        icon_fill.color = symbol_fill_color
        (symbol.get_node("Outline") as Line2D).default_color = Color("#1E1B24", alpha)

func _ghost_symbol_alpha() -> float:
    return 1.0 if PlayerData.colorblind_symbols else PlatformSpec.GHOST_ALPHA
func _update_floor1_artwork(artwork_texture: Texture2D, solid: bool) -> void:
    if artwork_texture == null:
        push_error("Missing Level 1 platform artwork for color: " + active_color)
        return
    if floor1_artwork == null:
        floor1_artwork = NinePatchRect.new()
        floor1_artwork.name = "Floor1StainedGlass"
        floor1_artwork.z_index = -1
        floor1_artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(floor1_artwork)
    floor1_artwork.texture = artwork_texture
    floor1_artwork.patch_margin_left = 96
    floor1_artwork.patch_margin_right = 96
    floor1_artwork.patch_margin_top = 0
    floor1_artwork.patch_margin_bottom = 0
    var width_scale := width / float(artwork_texture.get_width())
    var artwork_height := width * float(artwork_texture.get_height()) \
        / float(artwork_texture.get_width())
    var surface_offset := 24.0 * width_scale
    floor1_artwork.position = Vector2(
        -width * 0.5,
        -height * 0.5 - surface_offset
    )
    floor1_artwork.size = Vector2(width, artwork_height)
    floor1_artwork.modulate = Color(1.0, 1.0, 1.0, 1.0 if solid else 0.35)
