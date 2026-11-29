extends Node

const SETTINGS_PATH: String = "user://math_plane_settings.cfg"

var master_volume: float = 1.0
var music_volume: float = 0.8
var sfx_volume: float = 0.8
var fullscreen_enabled: bool = false
var windowed_window_size: Vector2i = Vector2i.ZERO

var streams: Dictionary = {
	"balloon_pop": [
		preload("res://assets/audio/sfx/01_BALAO_ESTOURO_POP.wav"),
		preload("res://assets/audio/sfx/02_BALAO_ESTOURO_AGUDO.wav"),
		preload("res://assets/audio/sfx/03_BALAO_ESTOURO_GRAVE.wav")
	],
	"button": preload("res://assets/audio/sfx/UI_MOUSE_CLICK.wav"),
	"popup_open": preload("res://assets/audio/sfx/05_UI_POPUP_ABRIR.wav"),
	"popup_close": preload("res://assets/audio/sfx/06_UI_POPUP_FECHAR.wav"),
	"toggle": preload("res://assets/audio/sfx/07_UI_TOGGLE_CONFIG.wav"),
	"correct": preload("res://assets/audio/sfx/08_FEEDBACK_ACERTO_MATEMATICA.wav"),
	"wrong": preload("res://assets/audio/sfx/09_FEEDBACK_ERRO_MATEMATICA.wav"),
	"heart": preload("res://assets/audio/sfx/10_FEEDBACK_PERDA_DE_CORACAO.wav"),
	"phase_complete": preload("res://assets/audio/sfx/11_FASE_CONCLUIDA_FANFARRA.wav"),
	"star_1": preload("res://assets/audio/sfx/12_RECOMPENSA_1_ESTRELA.wav"),
	"star_2": preload("res://assets/audio/sfx/13_RECOMPENSA_2_ESTRELAS.wav"),
	"star_3": preload("res://assets/audio/sfx/14_RECOMPENSA_3_ESTRELAS.wav"),
	"phase_failed": preload("res://assets/audio/sfx/15_FASE_NAO_CONCLUIDA.wav"),
	"star_glow": preload("res://assets/audio/sfx/16_RECOMPENSA_BRILHO_ESTRELA.wav"),
	"engine": preload("res://assets/audio/sfx/ENGINE_SUAVE_LOOP.wav")
}
var effect_players: Array[AudioStreamPlayer] = []
var loop_player: AudioStreamPlayer
var music_players: Array[AudioStreamPlayer] = []
var active_music_player: AudioStreamPlayer
var active_music_key: String = ""
var music_tween: Tween
var engine_tween: Tween
var active_cooldowns: Dictionary = {}
var settings_save_timer: Timer

const EFFECT_POOL_SIZE: int = 10
const UI_COOLDOWN: float = 0.05

var balloon_pop_index: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	_load_saved_settings()
	_create_effect_players()
	_apply_audio_settings()

	settings_save_timer = Timer.new()
	settings_save_timer.one_shot = true
	settings_save_timer.wait_time = 0.3
	add_child(settings_save_timer)
	settings_save_timer.timeout.connect(_save_settings)


func _ensure_audio_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		var bus_index: int = AudioServer.get_bus_index(bus_name)
		if bus_index < 0:
			bus_index = AudioServer.bus_count
			AudioServer.add_bus(bus_index)
			AudioServer.set_bus_name(bus_index, bus_name)
		AudioServer.set_bus_send(bus_index, "Master")


func _load_saved_settings() -> void:
	var current_size: Vector2i = DisplayServer.window_get_size()
	if current_size.x > 0 and current_size.y > 0:
		windowed_window_size = current_size
	var config: ConfigFile = ConfigFile.new()
	var load_result: int = config.load(SETTINGS_PATH)
	if load_result != OK:
		if FileAccess.file_exists(SETTINGS_PATH):
			push_warning("AudioManager: nao foi possivel carregar as configuracoes de audio.")
		return

	master_volume = clampf(float(config.get_value("audio", "master", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(config.get_value("audio", "music", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(config.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	fullscreen_enabled = bool(config.get_value("display", "fullscreen", fullscreen_enabled))
	_apply_window_mode(fullscreen_enabled)


func _save_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("audio", "master", master_volume)
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sfx", sfx_volume)
	config.set_value("display", "fullscreen", fullscreen_enabled)
	var save_result: int = config.save(SETTINGS_PATH)
	if save_result != OK:
		push_warning("AudioManager: nao foi possivel salvar as configuracoes.")


func _schedule_settings_save() -> void:
	if settings_save_timer != null:
		settings_save_timer.start()


func _volume_to_db(value: float) -> float:
	return -80.0 if value <= 0.001 else linear_to_db(value)


func _apply_audio_settings() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), _volume_to_db(master_volume))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), _volume_to_db(music_volume))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), _volume_to_db(sfx_volume))


func get_settings() -> Dictionary:
	return {
		"master": master_volume,
		"music": music_volume,
		"sfx": sfx_volume,
		"fullscreen": fullscreen_enabled
	}


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_apply_audio_settings()
	_schedule_settings_save()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_apply_audio_settings()
	_schedule_settings_save()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_apply_audio_settings()
	_schedule_settings_save()


func set_fullscreen(enabled: bool) -> void:
	fullscreen_enabled = enabled
	_apply_window_mode(enabled)
	_schedule_settings_save()


func _apply_window_mode(enabled: bool) -> void:
	var root_window: Window = get_tree().root
	if enabled:
		if root_window.mode != Window.MODE_FULLSCREEN:
			windowed_window_size = root_window.size
		root_window.mode = Window.MODE_FULLSCREEN
		return

	root_window.mode = Window.MODE_WINDOWED
	if windowed_window_size.x <= 0 or windowed_window_size.y <= 0:
		windowed_window_size = Vector2i(
			int(ProjectSettings.get_setting("display/window/size/viewport_width", 1600)),
			int(ProjectSettings.get_setting("display/window/size/viewport_height", 900))
		)
	root_window.size = windowed_window_size
	var screen_index: int = DisplayServer.window_get_current_screen()
	var screen_size: Vector2i = DisplayServer.screen_get_size(screen_index)
	root_window.position = Vector2i(Vector2(screen_size - windowed_window_size) / 2.0)


func _create_effect_players() -> void:
	for i in range(EFFECT_POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "SFXPlayer_%02d" % i
		player.bus = "SFX"
		add_child(player)
		effect_players.append(player)

	loop_player = AudioStreamPlayer.new()
	loop_player.name = "EngineLoop"
	loop_player.bus = "SFX"
	add_child(loop_player)

	for i in range(2):
		var music_player: AudioStreamPlayer = AudioStreamPlayer.new()
		music_player.name = "MusicPlayer_%02d" % i
		music_player.bus = "Music"
		music_player.volume_db = -80.0
		add_child(music_player)
		music_players.append(music_player)


func _get_free_player() -> AudioStreamPlayer:
	for player in effect_players:
		if not player.playing:
			return player
	return null


func _can_play(cooldown_key: String, cooldown: float) -> bool:
	var now: float = Time.get_unix_time_from_system()
	var last_played: float = float(active_cooldowns.get(cooldown_key, -9999.0))
	if now - last_played < cooldown:
		return false
	active_cooldowns[cooldown_key] = now
	return true


func play_effect(stream_key: String, volume_db: float = 0.0, cooldown_key: String = "", cooldown: float = 0.0) -> void:
	if not streams.has(stream_key):
		push_warning("AudioManager: som nao encontrado: " + stream_key)
		return
	if cooldown_key != "" and not _can_play(cooldown_key, cooldown):
		return
	var stream: AudioStream = streams[stream_key] as AudioStream
	if stream == null:
		push_warning("AudioManager: stream invalido: " + stream_key)
		return
	var player: AudioStreamPlayer = _get_free_player()
	if player == null:
		return
	player.stream = stream
	player.volume_db = volume_db
	player.stop()
	player.play()


func play_balloon_pop() -> void:
	var variations: Array = streams["balloon_pop"]
	balloon_pop_index = (balloon_pop_index + 1 + randi_range(0, 2)) % variations.size()
	var stream: AudioStream = variations[balloon_pop_index] as AudioStream
	if stream == null:
		return
	var player: AudioStreamPlayer = _get_free_player()
	if player == null:
		return
	player.stream = stream
	player.volume_db = -2.0
	player.stop()
	player.play()


func play_button_click() -> void:
	play_effect("button", -3.0, "button", UI_COOLDOWN)


func play_popup_open() -> void:
	play_effect("popup_open", -4.0, "popup_open", UI_COOLDOWN)


func play_popup_close() -> void:
	play_effect("popup_close", -4.0, "popup_close", UI_COOLDOWN)


func play_toggle() -> void:
	play_effect("toggle", -3.0, "toggle", UI_COOLDOWN)


func play_correct_answer() -> void:
	play_effect("correct", -2.0, "correct", 0.08)


func play_wrong_answer() -> void:
	play_effect("wrong", -2.0, "wrong", 0.08)


func play_lost_heart() -> void:
	play_effect("heart", -1.0, "heart", 0.08)


func play_phase_failed() -> void:
	play_effect("phase_failed", -12.0, "phase_failed", 0.10)


func play_locked_phase() -> void:
	play_effect("wrong", -7.0, "locked_phase", 0.20)


func play_victory_fanfare() -> float:
	var stream: AudioStream = streams["phase_complete"]
	play_effect("phase_complete", -1.0, "phase_complete", 0.10)
	return maxf(stream.get_length(), 0.4)


func play_star_reward(stars: int) -> void:
	play_effect("star_%d" % clampi(stars, 1, 3), -1.0)


func stop_victory_audio() -> void:
	var victory_streams: Array = [
		streams["phase_complete"], streams["star_1"], streams["star_2"],
		streams["star_3"], streams["star_glow"]
	]
	for player in effect_players:
		if player.playing and player.stream in victory_streams:
			player.stop()


func play_star_glow() -> void:
	play_effect("star_glow", -3.0, "star_glow", 0.06)


func start_engine_loop() -> void:
	if loop_player == null:
		return
	var engine_stream: AudioStream = streams["engine"] as AudioStream
	if engine_stream == null:
		return
	loop_player.stream = engine_stream
	if not loop_player.playing:
		loop_player.volume_db = -80.0
		loop_player.play()
	if engine_tween != null and engine_tween.is_valid():
		engine_tween.kill()
	engine_tween = create_tween()
	engine_tween.tween_property(loop_player, "volume_db", -28.0, 1.0)


func stop_engine_loop() -> void:
	if loop_player != null and loop_player.playing:
		if engine_tween != null and engine_tween.is_valid():
			engine_tween.kill()
		engine_tween = create_tween()
		engine_tween.tween_property(loop_player, "volume_db", -80.0, 0.7)
		engine_tween.finished.connect(func() -> void:
			if loop_player != null:
				loop_player.stop()
		)


func start_season_music(season: String) -> void:
	var path: String = "res://assets/audio/music/" + season + ".ogg"
	if not ResourceLoader.exists(path):
		return
	_crossfade_music(season, path, -16.0)


func start_menu_music() -> void:
	var path: String = "res://assets/audio/music/menu.ogg"
	if not ResourceLoader.exists(path):
		return
	_crossfade_music("menu", path, -16.0)


func _crossfade_music(music_key: String, path: String, target_volume_db: float) -> void:
	if music_key == active_music_key and active_music_player != null and active_music_player.playing:
		return
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		var ogg_stream: AudioStreamOggVorbis = stream as AudioStreamOggVorbis
		ogg_stream.loop = true
	var next_player: AudioStreamPlayer = music_players[0] if active_music_player != music_players[0] else music_players[1]
	if music_tween != null and music_tween.is_valid():
		music_tween.kill()
	next_player.stream = stream
	next_player.volume_db = -80.0
	next_player.play()
	var old_player: AudioStreamPlayer = active_music_player
	active_music_player = next_player
	active_music_key = music_key
	music_tween = create_tween()
	music_tween.set_parallel(true)
	music_tween.tween_property(next_player, "volume_db", target_volume_db, 2.0)
	if old_player != null:
		music_tween.tween_property(old_player, "volume_db", -80.0, 2.0)
	music_tween.finished.connect(func() -> void:
		if old_player != null and old_player.playing:
			old_player.stop()
	)


func stop_season_music() -> void:
	start_menu_music()
