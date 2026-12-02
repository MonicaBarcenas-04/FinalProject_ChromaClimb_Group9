extends Node

const SAMPLE_RATE := 22050
const MAX_PLAYERS := 12
const BUTTON_SFX_PATH := "res://audio/sfx/Second.mp3"
const SHARD_COLLECT_PATH := "res://audio/sfx/shards_normalized.wav"
const MAX_SHARD_PLAYERS := 6
const BUTTON_PITCH_MIN := 0.97
const BUTTON_PITCH_MAX := 1.03
const MENU_MUSIC_PATH := "res://audio/music/Toymaker\u2019s Workshop.mp3"
const MENU_MUSIC_GAIN_DB := -6.0
const GAMEPLAY_MUSIC_PATH := "res://audio/music/Following the Stream.mp3"
const GAMEPLAY_MUSIC_GAIN_DB := -6.0
const MUSIC_PATHS := {
	"menu_theme": MENU_MUSIC_PATH,
	"gameplay_theme": GAMEPLAY_MUSIC_PATH,
}
const SFX_PATHS := {
	"button": BUTTON_SFX_PATH,
	"hover": BUTTON_SFX_PATH,
	"ui_hover": BUTTON_SFX_PATH,
	"click": BUTTON_SFX_PATH,
	"ui_click": BUTTON_SFX_PATH,
	"back": BUTTON_SFX_PATH,
	"ui_back": BUTTON_SFX_PATH,
	"purchase": BUTTON_SFX_PATH,
	"ui_confirm": BUTTON_SFX_PATH,
	"ui_error": BUTTON_SFX_PATH,
	"ui_toggle": BUTTON_SFX_PATH,
	"respawn": "res://audio/sfx/respawn.wav",
	"shard_collect": SHARD_COLLECT_PATH,
}
@export var hover_sound_enabled := false
@export var ui_sfx_gain_db := 8.6
@export var streak_window := 1.0
@export var pitch_step := 0.06
@export var pitch_max := 1.4
@export var enable_streak_pitch := true
@export var volume_db := 0.0
const LEGACY_TONES := {
	"challenge": [740.0, 1260.0, 0.3, 0.17],
	"jump": [360.0, 620.0, 0.12, 0.14],
	"dash": [220.0, 90.0, 0.16, 0.18],
	"collect": [980.0, 1480.0, 0.12, 0.15],
	"checkpoint": [520.0, 1040.0, 0.28, 0.16],
	"impact": [180.0, 65.0, 0.2, 0.2],
}
const MUSIC_DUCK_DB := -8.0
const HOVER_INTERVAL_MSEC := 50

var _sfx_streams: Dictionary = {}
var _button_sfx: AudioStream
var _music_streams: Dictionary = {}
var _player_pool: Array[AudioStreamPlayer] = []
var _shard_player_pool: Array[AudioStreamPlayer] = []
var _shard_player_started_msec: Dictionary = {}
var _shard_collect_stream: AudioStream
var _shard_streak_count := 0
var _last_shard_pickup_msec := -1
var _music_players: Array[AudioStreamPlayer] = []
var _current_music_stream: AudioStream
var _pending_music_stream: AudioStream
var _current_music_player: AudioStreamPlayer
var _music_fade: Tween
var _last_hover_msec := -HOVER_INTERVAL_MSEC
var _last_missing_warning: Dictionary = {}
var _last_slider_tick: Dictionary = {}
var _audio_unlocked := false
var _music_ducked := false
var _music_volume := 1.0
var _sfx_volume := 1.0
var _muted := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_audio_unlocked = not OS.has_feature("web")
	get_tree().node_added.connect(_on_node_added)
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_ensure_sfx_limiter()
	_ensure_audio_players()
	for child in $ShardPlayers.get_children():
		var player := child as AudioStreamPlayer
		if player == null:
			push_error("AudioManager ShardPlayers must contain only AudioStreamPlayer nodes.")
			return
		player.bus = "SFX"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		_shard_player_pool.append(player)
	for child in $Players.get_children():
		var player := child as AudioStreamPlayer
		if player == null:
			push_error("AudioManager Players must contain only AudioStreamPlayer nodes.")
			return
		player.bus = "SFX"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		_player_pool.append(player)
	for child in $MusicPlayers.get_children():
		var player := child as AudioStreamPlayer
		if player == null:
			push_error("AudioManager MusicPlayers must contain only AudioStreamPlayer nodes.")
			return
		player.bus = "Music"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		player.volume_db = -80.0
		_music_players.append(player)
	if _player_pool.size() != MAX_PLAYERS:
		push_error("AudioManager requires exactly %d SFX player nodes." % MAX_PLAYERS)
		return
	_button_sfx = _load_button_stream()
	_sfx_streams["button"] = _button_sfx
	for sound_name in SFX_PATHS:
		var path := String(SFX_PATHS[sound_name])
		if sound_name == "shard_collect":
			_shard_collect_stream = _load_shard_collect_stream(path)
			_sfx_streams[sound_name] = _shard_collect_stream
		elif path == BUTTON_SFX_PATH:
			_sfx_streams[sound_name] = _button_sfx
		else:
			_sfx_streams[sound_name] = _load_sfx_stream_or_placeholder(String(sound_name), path)
	for track_name in MUSIC_PATHS:
		_music_streams[track_name] = _load_stream_or_placeholder(
			String(track_name), String(MUSIC_PATHS[track_name]), true
		)
	_music_volume = float(PlayerData.get("music_volume"))
	_sfx_volume = float(PlayerData.get("sfx_volume"))
	_muted = bool(PlayerData.get("audio_muted"))
	_apply_volumes()
	_connect_audio_feedback_tree(get_tree().root)

func _exit_tree() -> void:
	if _music_fade != null and _music_fade.is_valid():
		_music_fade.kill()
	for player in _music_players:
		player.stop()
		player.stream = null
	for player in _player_pool:
		player.stop()
		player.stream = null
	for player in _shard_player_pool:
		player.stop()
		player.stream = null
		_shard_player_started_msec.erase(player.get_instance_id())
	_current_music_player = null
	_current_music_stream = null
	_pending_music_stream = null
	_music_streams.clear()
	_sfx_streams.clear()

func _on_node_added(node: Node) -> void:
	_connect_audio_feedback(node)

func _connect_audio_feedback_tree(node: Node) -> void:
	_connect_audio_feedback(node)
	for child in node.get_children():
		_connect_audio_feedback_tree(child)

func _connect_audio_feedback(node: Node) -> void:
	if node is BaseButton:
		var button := node as BaseButton
		if button.has_meta("audio_manager_feedback_connected"):
			return
		button.set_meta("audio_manager_feedback_connected", true)
		button.set_meta("audio_focus_suppress_until", Time.get_ticks_msec() + 250)
		if not button.mouse_entered.is_connected(_on_button_mouse_entered.bind(button)):
			button.mouse_entered.connect(_on_button_mouse_entered.bind(button))
		if not button.focus_entered.is_connected(_on_button_focus_entered.bind(button)):
			button.focus_entered.connect(_on_button_focus_entered.bind(button))
		if button.toggle_mode:
			var toggled_callback := _on_button_toggled.bind(button)
			if not button.toggled.is_connected(toggled_callback):
				button.toggled.connect(toggled_callback)
		else:
			var pressed_callback := _on_button_pressed.bind(button)
			if not button.pressed.is_connected(pressed_callback):
				button.pressed.connect(pressed_callback)
		if button.has_meta("ui_error_on_disabled"):
			var disabled_callback := _on_disabled_button_gui_input.bind(button)
			if not button.gui_input.is_connected(disabled_callback):
				button.gui_input.connect(disabled_callback)
	elif node is Slider:
		var slider := node as Slider
		if slider.has_meta("audio_manager_feedback_connected"):
			return
		slider.set_meta("audio_manager_feedback_connected", true)
		var changed_callback := _on_slider_value_changed.bind(slider)
		var started_callback := _on_slider_drag_started.bind(slider)
		var ended_callback := _on_slider_drag_ended.bind(slider)
		if not slider.value_changed.is_connected(changed_callback):
			slider.value_changed.connect(changed_callback)
		if not slider.drag_started.is_connected(started_callback):
			slider.drag_started.connect(started_callback)
		if not slider.drag_ended.is_connected(ended_callback):
			slider.drag_ended.connect(ended_callback)

func _on_button_mouse_entered(button: BaseButton) -> void:
	if button.disabled or not hover_sound_enabled:
		return
	play_button_hover(button)

func _on_button_focus_entered(button: BaseButton) -> void:
	if not hover_sound_enabled or button.disabled or Time.get_ticks_msec() <= int(button.get_meta("audio_focus_suppress_until", 0)):
		return
	play_button_hover(button)

func _on_disabled_button_gui_input(event: InputEvent, button: BaseButton) -> void:
	if not button.disabled or not event is InputEventMouseButton:
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
		play_disabled_button(button)
		button.accept_event()

func _on_button_toggled(_pressed: bool, button: BaseButton) -> void:
	if not button.disabled:
		call_deferred("_play_toggle_sound", button)

func _play_toggle_sound(button: BaseButton) -> void:
	if is_instance_valid(button) and not button.disabled:
		play_button_sound(button)

func _on_button_pressed(button: BaseButton) -> void:
	play_button_sound(button)

func _on_slider_value_changed(_value: float, slider: Range) -> void:
	if not slider.get_meta("audio_slider_dragging", false):
		return
	var now := Time.get_ticks_msec()
	var key := slider.get_instance_id()
	if now - int(_last_slider_tick.get(key, -1000)) < 100:
		return
	_last_slider_tick[key] = now
	play_sfx("button", ui_sfx_gain_db - 6.0)

func _on_slider_drag_started(slider: Slider) -> void:
	slider.set_meta("audio_slider_dragging", true)

func _on_slider_drag_ended(_value_changed: bool, slider: Slider) -> void:
	slider.set_meta("audio_slider_dragging", false)

func _ensure_audio_players() -> void:
	var sfx_container := get_node_or_null("Players") as Node
	if sfx_container == null:
		sfx_container = Node.new()
		sfx_container.name = "Players"
		add_child(sfx_container)
	for index in range(MAX_PLAYERS):
		var player_name := "Player%d" % (index + 1)
		if sfx_container.has_node(player_name):
			continue
		var player := AudioStreamPlayer.new()
		player.name = player_name
		player.bus = "SFX"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		sfx_container.add_child(player)
	var shard_container := get_node_or_null("ShardPlayers") as Node
	if shard_container == null:
		shard_container = Node.new()
		shard_container.name = "ShardPlayers"
		add_child(shard_container)
	for index in range(MAX_SHARD_PLAYERS):
		var player_name := "ShardPlayer%d" % (index + 1)
		if shard_container.has_node(player_name):
			continue
		var player := AudioStreamPlayer.new()
		player.name = player_name
		player.bus = "SFX"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		shard_container.add_child(player)
	var music_container := get_node_or_null("MusicPlayers") as Node
	if music_container == null:
		music_container = Node.new()
		music_container.name = "MusicPlayers"
		add_child(music_container)
	for player_name in ["MusicA", "MusicB"]:
		if music_container.has_node(player_name):
			continue
		var player := AudioStreamPlayer.new()
		player.name = player_name
		player.bus = "Music"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		music_container.add_child(player)

func _input(event: InputEvent) -> void:
	if _audio_unlocked or not _is_audio_unlock_input(event):
		return
	_audio_unlocked = true
	if _pending_music_stream != null:
		var pending := _pending_music_stream
		_pending_music_stream = null
		play_music(pending)

func _is_audio_unlock_input(event: InputEvent) -> bool:
	if event is InputEventKey:
		return (event as InputEventKey).pressed and not (event as InputEventKey).echo
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).pressed
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).pressed
	return false

func get_music(track_name: String) -> AudioStream:
	if not _music_streams.has(track_name):
		push_warning("Unknown music track: %s" % track_name)
		return null
	return _music_streams[track_name] as AudioStream

func play_music(stream: AudioStream, fade_time: float = 1.0) -> void:
	if stream == null:
		return
	if stream == _current_music_stream or stream == _pending_music_stream:
		return
	if not _audio_unlocked:
		_pending_music_stream = stream
		return
	if _music_players.is_empty():
		push_warning("AudioManager has no music players.")
		return
	if _music_fade != null and _music_fade.is_valid():
		_music_fade.kill()
	var old_player := _current_music_player
	var next_player := _music_players[0] if old_player != _music_players[0] else _music_players[1]
	var target_volume_db := 0.0
	if stream == get_music("menu_theme"):
		target_volume_db = MENU_MUSIC_GAIN_DB
	elif stream == get_music("gameplay_theme"):
		target_volume_db = GAMEPLAY_MUSIC_GAIN_DB
	if next_player == old_player:
		next_player = _music_players[0]
	next_player.stop()
	next_player.stream = stream
	next_player.volume_db = -80.0
	next_player.play()
	_current_music_player = next_player
	_current_music_stream = stream
	var fade := maxf(0.0, fade_time)
	_music_fade = create_tween().set_parallel(true)
	_music_fade.tween_property(next_player, "volume_db", target_volume_db, fade).set_trans(Tween.TRANS_SINE)
	if old_player != null and old_player.playing:
		_music_fade.tween_property(old_player, "volume_db", -80.0, fade).set_trans(Tween.TRANS_SINE)
		_music_fade.chain().tween_callback(old_player.stop)
	if fade == 0.0:
		next_player.volume_db = target_volume_db
	UIDiagnostics.debug_log("MUSIC: %s on %s (%.1f dB)" % [stream.resource_path, next_player.bus, target_volume_db])
	_apply_volumes()

func stop_music(fade_time: float = 1.0) -> void:
	_pending_music_stream = null
	if _music_fade != null and _music_fade.is_valid():
		_music_fade.kill()
	var fade := maxf(0.0, fade_time)
	_music_fade = create_tween()
	for player in _music_players:
		if player.playing:
			_music_fade.tween_property(player, "volume_db", -80.0, fade).set_trans(Tween.TRANS_SINE)
	_music_fade.tween_callback(func() -> void:
		for player in _music_players:
			player.stop()
		_current_music_player = null
		_current_music_stream = null
	)

func play_sfx(sound: Variant, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	var stream: AudioStream
	var sound_name := "stream"
	if sound is AudioStream:
		stream = sound as AudioStream
	elif sound is String:
		sound_name = String(sound)
		if sound_name == "shard_collect":
			_play_shard_collect()
			return
		stream = _sfx_streams.get(sound_name) as AudioStream
		if stream == null and SFX_PATHS.get(sound_name, "") == BUTTON_SFX_PATH:
			return
		if stream == null and not _last_missing_warning.has("unknown:" + sound_name):
			UIDiagnostics.debug_log("WARNING: Unknown sound effect: %s" % sound_name)
			_last_missing_warning["unknown:" + sound_name] = true
			return
	else:
		if sound == null and not _last_missing_warning.has("null_stream"):
			UIDiagnostics.debug_log("WARNING: play_sfx received a null stream; skipping it.")
			_last_missing_warning["null_stream"] = true
		return
	if stream == null:
		if not _last_missing_warning.has("null:" + sound_name):
			UIDiagnostics.debug_log("WARNING: Sound effect %s has no stream; skipping it." % sound_name)
			_last_missing_warning["null:" + sound_name] = true
		return
	var player: AudioStreamPlayer
	for candidate in _player_pool:
		if not candidate.playing:
			player = candidate
			break
	if player == null:
		if not _last_missing_warning.has("pool_full"):
			UIDiagnostics.debug_log("WARNING: AudioManager SFX pool is full; overlapping sound was skipped.")
			_last_missing_warning["pool_full"] = true
		return
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	var stream_path := stream.resource_path if not stream.resource_path.is_empty() else sound_name
	UIDiagnostics.debug_log("SFX: %s on %s (%s)" % [stream_path, player.bus, sound_name])
	player.play()

func _load_shard_collect_stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		push_warning("Shard collection sound unavailable: %s" % path)
		return null
	var loaded := load(path) as AudioStream
	if loaded == null:
		push_warning("Shard collection sound could not be loaded as an audio stream: %s" % path)
		return null
	if loaded is AudioStreamMP3:
		(loaded as AudioStreamMP3).loop = false
	elif loaded is AudioStreamWAV:
		(loaded as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
	else:
		push_warning("Shard collection sound must be MP3 or WAV: %s" % path)
		return null
	return loaded

func _play_shard_collect() -> void:
	if _shard_collect_stream == null or _shard_player_pool.is_empty():
		return
	var now := Time.get_ticks_msec()
	if _last_shard_pickup_msec >= 0 and now - _last_shard_pickup_msec <= int(streak_window * 1000.0):
		_shard_streak_count += 1
	else:
		_shard_streak_count = 1
	_last_shard_pickup_msec = now
	var pitch := 1.0
	if enable_streak_pitch:
		pitch = minf(pitch_max, 1.0 + pitch_step * float(_shard_streak_count - 1))
		pitch = clampf(pitch + randf_range(-0.02, 0.02), 0.98, pitch_max)
	var pitch_volume_boost := 0.0
	if enable_streak_pitch and pitch_max > 1.0:
		var pitch_progress := clampf((pitch - 1.0) / (pitch_max - 1.0), 0.0, 1.0)
		pitch_volume_boost = 1.5 * pitch_progress
	var player: AudioStreamPlayer
	for candidate in _shard_player_pool:
		if not candidate.playing:
			player = candidate
			break
	if player == null:
		var oldest_msec := 9223372036854775807
		for candidate in _shard_player_pool:
			var started_msec := int(_shard_player_started_msec.get(candidate.get_instance_id(), 0))
			if started_msec < oldest_msec:
				oldest_msec = started_msec
				player = candidate
	if player == null:
		return
	player.stop()
	player.stream = _shard_collect_stream
	player.volume_db = volume_db + pitch_volume_boost
	player.pitch_scale = pitch
	_shard_player_started_msec[player.get_instance_id()] = now
	player.play()

func stop_sfx(sound_name: String) -> void:
	if sound_name != "shard_collect":
		return
	for player in _shard_player_pool:
		player.stop()
		player.stream = null
		_shard_player_started_msec.erase(player.get_instance_id())
	_shard_streak_count = 0
	_last_shard_pickup_msec = -1

func play_button_sound(button: BaseButton) -> void:
	if button == null or button.disabled:
		return
	var label := (button as Button).text.to_lower() if button is Button else ""
	for child in button.find_children("*", "Label", true, false):
		label += " " + (child as Label).text.to_lower()
	var button_name := String(button.name).to_lower()
	var sound_name := String(button.get_meta("ui_sfx", ""))
	if sound_name == "none":
		return
	if sound_name.is_empty():
		if label.strip_edges() == "x" or label.contains("back") or label.contains("cancel") \
				or label.contains("close") or label.contains("main menu") or label.contains("return") \
				or label.contains("keep playing") or label.contains("resume") or label.contains("done") \
				or button_name.contains("back") or button_name.contains("mainmenu") \
				or button_name.contains("cancel") or button_name.contains("close") \
				or button_name.contains("resume"):
			sound_name = "ui_back"
		elif label.contains("start climbing") or label.contains("retry") or label.contains("restart") \
				or label.contains("climb") or label.contains("equip") or label.contains("buy"):
			sound_name = "ui_confirm"
		else:
			sound_name = "ui_click"
	var pitch := randf_range(BUTTON_PITCH_MIN, BUTTON_PITCH_MAX)
	play_sfx(sound_name, ui_sfx_gain_db, pitch)

func play_button_hover(button: BaseButton = null) -> void:
	if not hover_sound_enabled or button != null and button.disabled:
		return
	var now := Time.get_ticks_msec()
	if now - _last_hover_msec < HOVER_INTERVAL_MSEC:
		return
	_last_hover_msec = now
	play_sfx("button", ui_sfx_gain_db - 6.0, randf_range(BUTTON_PITCH_MIN, BUTTON_PITCH_MAX))

func play_disabled_button(button: BaseButton) -> void:
	if button == null or not button.disabled:
		return
	play_sfx("ui_error", ui_sfx_gain_db - 3.0, 0.85)

func set_music_volume(value: float, save_setting: bool = true) -> void:
	_music_volume = clampf(value, 0.0, 1.0)
	_apply_volumes()
	if save_setting:
		PlayerData.set_audio_settings(_music_volume, _sfx_volume, _muted)

func set_sfx_volume(value: float, save_setting: bool = true) -> void:
	_sfx_volume = clampf(value, 0.0, 1.0)
	_apply_volumes()
	if save_setting:
		PlayerData.set_audio_settings(_music_volume, _sfx_volume, _muted)

func set_muted(value: bool, save_setting: bool = true) -> void:
	_muted = value
	_apply_volumes()
	if save_setting:
		PlayerData.set_audio_settings(_music_volume, _sfx_volume, _muted)

func set_music_ducked(value: bool) -> void:
	_music_ducked = value
	_apply_volumes()

func _apply_volumes() -> void:
	var music_db := linear_to_db(maxf(_music_volume, 0.0001))
	var sfx_db := linear_to_db(maxf(_sfx_volume, 0.0001))
	var music_bus := AudioServer.get_bus_index("Music")
	var sfx_bus := AudioServer.get_bus_index("SFX")
	if music_bus >= 0:
		AudioServer.set_bus_volume_db(music_bus, music_db + (MUSIC_DUCK_DB if _music_ducked else 0.0))
		AudioServer.set_bus_mute(music_bus, _muted)
	if sfx_bus >= 0:
		AudioServer.set_bus_volume_db(sfx_bus, sfx_db)
		AudioServer.set_bus_mute(sfx_bus, _muted)

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var bus_index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus_index, bus_name)
	AudioServer.set_bus_send(bus_index, "Master")

func _ensure_sfx_limiter() -> void:
	var bus_index := AudioServer.get_bus_index("SFX")
	if bus_index < 0:
		return
	for effect_index in range(AudioServer.get_bus_effect_count(bus_index)):
		var existing := AudioServer.get_bus_effect(bus_index, effect_index)
		if existing is AudioEffectHardLimiter:
			(existing as AudioEffectHardLimiter).ceiling_db = -1.0
			return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	limiter.pre_gain_db = 0.0
	AudioServer.add_bus_effect(bus_index, limiter)

func _load_sfx_stream_or_placeholder(sound_name: String, path: String) -> AudioStream:
	var stream: AudioStream
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	if stream != null:
		return stream
	if not _last_missing_warning.has(path):
		UIDiagnostics.debug_log("WARNING: Missing or invalid SFX %s at %s; using a generated tone." % [sound_name, path])
		_last_missing_warning[path] = true
	var start_frequency := 440.0
	var end_frequency := 660.0
	match sound_name:
		"ui_error":
			start_frequency = 240.0
			end_frequency = 170.0
		"ui_toggle":
			start_frequency = 520.0
			end_frequency = 720.0
		"respawn":
			start_frequency = 300.0
			end_frequency = 120.0
		"ui_confirm":
			start_frequency = 650.0
			end_frequency = 920.0
	UIDiagnostics.debug_log("SFX placeholder: %s (%s)" % [sound_name, path])
	return _make_tone(start_frequency, end_frequency, 0.12, 0.18)

func play_ui_sound(sound_name: String, pitch_scale: float = -1.0) -> void:
	var pitch := randf_range(BUTTON_PITCH_MIN, BUTTON_PITCH_MAX) if pitch_scale < 0.0 else pitch_scale
	play_sfx(sound_name, ui_sfx_gain_db, pitch)

func _load_button_stream() -> AudioStream:
	if not ResourceLoader.exists(BUTTON_SFX_PATH):
		if not _last_missing_warning.has(BUTTON_SFX_PATH):
			push_warning("Missing button sound effect: %s; button audio will stay silent." % BUTTON_SFX_PATH)
			_last_missing_warning[BUTTON_SFX_PATH] = true
		return null
	var stream := load(BUTTON_SFX_PATH) as AudioStreamMP3
	if stream == null and not _last_missing_warning.has(BUTTON_SFX_PATH):
		push_warning("Could not load button sound effect: %s; button audio will stay silent." % BUTTON_SFX_PATH)
		_last_missing_warning[BUTTON_SFX_PATH] = true
	return stream

func _load_stream_or_placeholder(stream_name: String, path: String, is_music: bool) -> AudioStream:
	var stream: AudioStream
	var source_path := path
	if not ResourceLoader.exists(source_path) and is_music:
		var wav_placeholder := path.trim_suffix(".ogg") + ".wav"
		if ResourceLoader.exists(wav_placeholder):
			source_path = wav_placeholder
	if ResourceLoader.exists(source_path):
		stream = load(source_path) as AudioStream
	if stream == null:
		if not _last_missing_warning.has(path):
			if is_music and stream_name in ["menu_theme", "gameplay_theme"]:
				push_warning("Missing %s music file %s; music will remain silent." % [stream_name, path])
			else:
				push_warning("Missing audio file %s; using a generated placeholder." % path)
			_last_missing_warning[path] = true
		if is_music and stream_name in ["menu_theme", "gameplay_theme"]:
			return null
		stream = _make_placeholder_music(stream_name) if is_music else _make_tone(440.0, 660.0, 0.1, 0.1)
	if is_music:
		if stream is AudioStreamWAV:
			(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		elif stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		elif stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
	return stream

func _make_placeholder_music(track_name: String) -> AudioStreamWAV:
	var first_frequency := 164.81 if track_name == "menu_theme" else 110.0
	var second_frequency := 246.94 if track_name == "menu_theme" else 164.81
	var sample_count := SAMPLE_RATE * 4
	var samples := PackedByteArray()
	samples.resize(sample_count * 2)
	for index in range(sample_count):
		var time := float(index) / float(SAMPLE_RATE)
		var envelope := 0.14 + 0.05 * sin(TAU * time / 4.0)
		var value := (sin(TAU * first_frequency * time) + sin(TAU * second_frequency * time) * 0.35) * envelope
		samples.encode_s16(index * 2, roundi(clampf(value, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.data = samples
	return stream

func _make_tone(start_frequency: float, end_frequency: float, duration: float, volume: float) -> AudioStreamWAV:
	var sample_count := int(SAMPLE_RATE * duration)
	var samples := PackedByteArray()
	samples.resize(sample_count * 2)
	var phase := 0.0
	for index in range(sample_count):
		var progress := float(index) / float(sample_count)
		var frequency := lerpf(start_frequency, end_frequency, progress)
		phase += TAU * frequency / float(SAMPLE_RATE)
		var attack := minf(1.0, progress / 0.025)
		var envelope := attack * pow(1.0 - progress, 2.0)
		var value := (sin(phase) + sin(phase * 2.0) * 0.12) * envelope * volume
		samples.encode_s16(index * 2, roundi(clampf(value, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = samples
	return stream
