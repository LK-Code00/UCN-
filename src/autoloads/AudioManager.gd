extends Node

## AudioManager - Sistema de áudio centralizado
## Mapeia: Sound/Music objects do Clickteam → AudioStreamPlayer + Bus system

class_name AudioManager

# ============================================================================
# CONSTANTES E CACHE
# ============================================================================

# Pool de players de SFX para evitar alocação
const SFX_POOL_SIZE = 32
const MUSIC_CROSSFADE_TIME = 1.5

var _sfx_pool: Array[AudioStreamPlayer2D] = []
var _sfx_pool_index: int = 0
var _music_player: AudioStreamPlayer2D
var _music_next: AudioStreamPlayer2D
var _ambience_player: AudioStreamPlayer2D
var _voice_player: AudioStreamPlayer2D
var _jumpscare_player: AudioStreamPlayer2D

# Cache de streams carregados
var _stream_cache: Dictionary = {}  # {path: AudioStream}

# Estado da música
var _current_music: String = ""
var _music_tension: float = 0.0  # 0.0 a 1.0
var _music_paused: bool = false

# Sinais
signal music_changed(music_id: String)
signal music_ended(music_id: String)

# ============================================================================
# INICIALIZAÇÃO
# ============================================================================

func _ready() -> void:
	# Criar players
	_music_player = AudioStreamPlayer2D.new()
	_music_player.bus = "Music"
	_music_player.autoplay = false
	add_child(_music_player)
	
	_music_next = AudioStreamPlayer2D.new()
	_music_next.bus = "Music"
	_music_next.autoplay = false
	_music_next.volume_db = -80.0  # Silencioso inicialmente
	add_child(_music_next)
	
	_ambience_player = AudioStreamPlayer2D.new()
	_ambience_player.bus = "Music"
	_ambience_player.autoplay = false
	add_child(_ambience_player)
	
	_voice_player = AudioStreamPlayer2D.new()
	_voice_player.bus = "Voice"
	_voice_player.autoplay = false
	add_child(_voice_player)
	
	_jumpscare_player = AudioStreamPlayer2D.new()
	_jumpscare_player.bus = "Jumpscare"
	_jumpscare_player.autoplay = false
	add_child(_jumpscare_player)
	
	# Pool de SFX
	for i in range(SFX_POOL_SIZE):
		var player = AudioStreamPlayer2D.new()
		player.bus = "SFX"
		player.autoplay = false
		add_child(player)
		_sfx_pool.append(player)
	
	# Carregar bus layout se existir
	_load_bus_layout()

func _load_bus_layout() -> void:
	var layout = ResourceLoader.load("res://audio/bus_layout.tres")
	if layout:
		AudioServer.set_bus_layout(layout)

# ============================================================================
# CARREGAMENTO DE ASSETS (COM CACHE)
# ============================================================================

func _get_stream(path: String) -> AudioStream:
	if path in _stream_cache:
		return _stream_cache[path]
	
	var stream = ResourceLoader.load(path)
	if stream:
		_stream_cache[path] = stream
		return stream
	
	# Fallback: tentar carregar com thread (para arquivos grandes)
	var loader = ResourceLoader.load_threaded_request(path)
	while ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_LOADED:
		await get_tree().process_frame
	stream = ResourceLoader.load_threaded_get(path)
	if stream:
		_stream_cache[path] = stream
	return stream

func preload_music(music_id: String) -> void:
	var path = "res://assets/audio/music/%s.ogg" % music_id
	_get_stream(path)

func preload_sfx(sfx_id: String) -> void:
	var path = "res://assets/audio/sfx/%s.wav" % sfx_id
	_get_stream(path)

# ============================================================================
# MÚSICA
# ============================================================================

func play_music(music_id: String, fade_in: float = 0.0, loop: bool = true) -> void:
	if _current_music == music_id and _music_player.playing:
		return
	
	var stream = _get_stream("res://assets/audio/music/%s.ogg" % music_id)
	if not stream:
		push_warning("Música não encontrada: %s" % music_id)
		return
	
	# Crossfade se houver música tocando
	if _music_player.playing and fade_in > 0.0:
		_start_crossfade(music_id, stream, fade_in, loop)
	else:
		_music_player.stream = stream
		_music_player.loop = loop
		_music_player.play()
		if fade_in > 0.0:
			_music_player.volume_db = -80.0
			_tween_volume(_music_player, 0.0, fade_in)
		_current_music = music_id
		music_changed.emit(music_id)

func _start_crossfade(music_id: String, stream: AudioStream, fade_time: float, loop: bool) -> void:
	_music_next.stream = stream
	_music_next.loop = loop
	_music_next.volume_db = -80.0
	_music_next.play()
	
	# Fade out atual, fade in próxima
	var tween = create_tween()
	tween.tween_property(_music_player, "volume_db", -80.0, fade_time)
	tween.tween_property(_music_next, "volume_db", 0.0, fade_time)
	tween.finished.connect(_on_crossfade_finished.bind(music_id, loop))

func _on_crossfade_finished(music_id: String, loop: bool) -> void:
	# Trocar players
	var temp = _music_player
	_music_player = _music_next
	_music_next = temp
	_music_next.volume_db = -80.0
	_music_next.stop()
	_music_next.stream = null
	
	_current_music = music_id
	_music_player.loop = loop
	music_changed.emit(music_id)

func stop_music(fade_out: float = 1.0) -> void:
	if fade_out > 0.0 and _music_player.playing:
		var tween = create_tween()
		tween.tween_property(_music_player, "volume_db", -80.0, fade_out)
		tween.finished.connect(_music_player.stop.bind())
	else:
		_music_player.stop()
		_music_next.stop()
	_current_music = ""

func pause_music() -> void:
	if _music_player.playing:
		_music_player.pause()
		_music_paused = true

func resume_music() -> void:
	if _music_paused:
		_music_player.play()
		_music_paused = false

func set_music_tension(tension: float) -> void:
	# 0.0 = calmo, 1.0 = tenso
	# Pode trocar layer da música, adicionar batidas, etc.
	_music_tension = clamp(tension, 0.0, 1.0)
	# TODO: Implementar sistema de layers de tensão

func get_current_music() -> String:
	return _current_music

# ============================================================================
# SFX (COM OBJECT POOLING)
# ============================================================================

func play_sfx(sfx_id: String, position: Vector2 = Vector2.ZERO, volume_db: float = 0.0, pitch: float = 1.0) -> AudioStreamPlayer2D:
	var stream = _get_stream("res://assets/audio/sfx/%s.wav" % sfx_id)
	if not stream:
		push_warning("SFX não encontrado: %s" % sfx_id)
		return null
	
	var player = _sfx_pool[_sfx_pool_index]
	_sfx_pool_index = (_sfx_pool_index + 1) % SFX_POOL_SIZE
	
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.global_position = position
	player.play()
	
	return player

func play_sfx_3d(sfx_id: String, position: Vector2, max_distance: float = 500.0) -> void:
	# Volume baseado na distância (atenuação simples)
	var listener_pos = get_viewport().get_camera_2d().global_position if get_viewport().get_camera_2d() else Vector2.ZERO
	var dist = listener_pos.distance_to(position)
	var volume_db = clamp(-dist / max_distance * 40.0, -40.0, 0.0)
	play_sfx(sfx_id, position, volume_db)

# ============================================================================
# VOICE / DIÁLOGOS
# ============================================================================

func play_voice(voice_id: String) -> void:
	var stream = _get_stream("res://assets/audio/voice/%s.ogg" % voice_id)
	if not stream:
		return
	_voice_player.stream = stream
	_voice_player.play()

# ============================================================================
# JUMPSCARE AUDIO
# ============================================================================

func play_jumpscare(jumpscare_id: String) -> void:
	# Ducking: baixar música e SFX
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), -40.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), -20.0)
	
	var stream = _get_stream("res://assets/audio/jumpscares/%s.wav" % jumpscare_id)
	if not stream:
		# Fallback genérico
		stream = _get_stream("res://assets/audio/jumpscares/generic.wav")
	
	_jumpscare_player.stream = stream
	_jumpscare_player.volume_db = 0.0  # Volume máximo garantido pelo bus
	_jumpscare_player.play()
	
	# Restaurar volumes após o jumpscare
	await get_tree().create_timer(stream.get_length() + 0.5).timeout
	_restore_volumes()

func _restore_volumes() -> void:
	var settings = GameManager.settings
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(settings["audio/music_volume"]))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(settings["audio/sfx_volume"]))

# ============================================================================
# AMBIENTE ESCRITÓRIO
# ============================================================================

func play_office_ambience(ambience_id: String = "office_hum", volume_db: float = -20.0) -> void:
	var stream = _get_stream("res://assets/audio/ambience/%s.ogg" % ambience_id)
	if not stream:
		return
	_ambience_player.stream = stream
	_ambience_player.loop = true
	_ambience_player.volume_db = volume_db
	_ambience_player.play()

func stop_office_ambience(fade_out: float = 1.0) -> void:
	if fade_out > 0.0:
		var tween = create_tween()
		tween.tween_property(_ambience_player, "volume_db", -80.0, fade_out)
		tween.finished.connect(_ambience_player.stop.bind())
	else:
		_ambience_player.stop()

# ============================================================================
# UTILITÁRIOS
# ============================================================================

func linear_to_db(linear: float) -> float:
	if linear <= 0.0:
		return -80.0
	return 20.0 * log10(linear)

func db_to_linear(db: float) -> float:
	return pow(10.0, db / 20.0)

func stop_all() -> void:
	_music_player.stop()
	_music_next.stop()
	_ambience_player.stop()
	_voice_player.stop()
	_jumpscare_player.stop()
	for player in _sfx_pool:
		player.stop()
	_current_music = ""

func set_bus_volume(bus_name: String, volume_db: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus_name), volume_db)

func get_bus_volume(bus_name: String) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus_name))