extends Node

## AssetManager - Carregamento assíncrono e streaming de assets pesados
## Para lidar com 1.6 GB de assets sem estourar memória

class_name AssetManager

# ============================================================================
# CONFIGURAÇÃO
# ============================================================================

const MAX_CACHE_SIZE_MB = 200
const CACHE_CLEANUP_THRESHOLD_MB = 180
const PRELOAD_CRITICAL_ASSETS = [
	"res://assets/sprites/office/background.png",
	"res://assets/sprites/office/doors.png",
	"res://assets/sprites/office/hud.png",
	"res://assets/audio/music/office_ambience.ogg",
	"res://assets/audio/sfx/door_open.wav",
	"res://assets/audio/sfx/door_close.wav",
	"res://assets/audio/sfx/light_click.wav",
	"res://assets/audio/jumpscares/generic.wav",
]

# Cache LRU: {path: {resource: Resource, last_used: float, size_mb: float}}
var _cache: Dictionary = {}
var _cache_size_mb: float = 0.0

# Loading requests em andamento: {path: {request_id, promise, callbacks}}
var _loading_requests: Dictionary = {}

# Assets críticos pré-carregados
var _critical_loaded: bool = false

# Sinais
signal asset_loaded(path: String, resource: Resource)
signal asset_load_failed(path: String, error: String)
signal preload_progress(progress: float, current: String)
signal cache_cleared(freed_mb: float)

# ============================================================================
# INICIALIZAÇÃO
# ============================================================================

func _ready() -> void:
	# Iniciar pré-carregamento crítico
	_preload_critical_async()

func _preload_critical_async() -> void:
	var total = PRELOAD_CRITICAL_ASSETS.size()
	var loaded = 0
	
	for path in PRELOAD_CRITICAL_ASSETS:
		load_async(path).then(func(res: Resource):
			loaded += 1
			preload_progress.emit(loaded / total, path)
			if loaded >= total:
				_critical_loaded = true
				print("AssetManager: Pré-carregamento crítico concluído")
		).catch(func(err):
			push_warning("Falha ao pré-carregar: %s - %s" % [path, err])
		)

# ============================================================================
# CARREGAMENTO SÍNCRONO (para assets pequenos/críticos)
# ============================================================================

func load(path: String) -> Resource:
	if _cache.has(path):
		_update_cache_access(path)
		return _cache[path].resource
	
	var resource = ResourceLoader.load(path)
	if resource:
		_add_to_cache(path, resource)
	return resource

func load_or_null(path: String) -> Resource:
	var res = load(path)
	if not res:
		push_warning("Asset não encontrado: %s" % path)
	return res

# ============================================================================
# CARREGAMENTO ASSÍNCRONO (para assets grandes)
# ============================================================================

func load_async(path: String) -> GDScript:
	"""Retorna uma Promise-like (GDScript) para carregamento assíncrono"""
	var script = GDScript.new()
	var source_code = """
extends RefCounted

@export var path: String
@export var completed: bool = false
@export var result: Resource
@export var error: String

func _init(p_path: String):
	path = p_path
	ResourceLoader.load_threaded_request(path)
	
func _process(delta):
	if not completed:
		var status = ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			result = ResourceLoader.load_threaded_get(path)
			completed = true
			emit_signal("finished", result)
		elif status == ResourceLoader.THREAD_LOAD_FAILED:
			error = "Failed to load: " + path
			completed = true
			emit_signal("failed", error)

signal finished(resource: Resource)
signal failed(error: String)
"""
	script.source_code = source_code
	var instance = script.new()
	instance.connect("finished", Callable(self, "_on_async_load_finished").bind(path))
	instance.connect("failed", Callable(self, "_on_async_load_failed").bind(path))
	
	_loading_requests[path] = instance
	return instance

func _on_async_load_finished(path: String, resource: Resource) -> void:
	_add_to_cache(path, resource)
	asset_loaded.emit(path, resource)
	_loading_requests.erase(path)

func _on_async_load_failed(path: String, error: String) -> void:
	push_error("AssetManager: %s" % error)
	asset_load_failed.emit(path, error)
	_loading_requests.erase(path)

# ============================================================================
# PRELOAD DE CENA/NOITE
# ============================================================================

func preload_night_assets(night: int, characters: Array[String]) -> void:
	"""Pré-carrega assets necessários para uma noite específica"""
	var paths = _get_night_asset_paths(night, characters)
	
	for path in paths:
		if not _cache.has(path):
			load_async(path)

func _get_night_asset_paths(night: int, characters: Array[String]) -> Array[String]:
	var paths = []
	
	# Escritório base
	paths.append("res://assets/sprites/office/background.png")
	paths.append("res://assets/sprites/office/doors.png")
	paths.append("res://assets/sprites/office/hud.png")
	
	# Personagens ativos
	for char_id in characters:
		paths.append("res://assets/sprites/animatronics/%s/idle.png" % char_id)
		paths.append("res://assets/sprites/animatronics/%s/jumpscare.png" % char_id)
		paths.append("res://assets/sprites/animatronics/%s/camera.png" % char_id)
		paths.append("res://assets/audio/sfx/%s_step.wav" % char_id)
		paths.append("res://assets/audio/jumpscares/%s.wav" % char_id)
	
	# Mapas de câmera
	paths.append("res://assets/sprites/cameras/map_%d.png" % night)
	
	# Áudio ambiente
	paths.append("res://assets/audio/music/office_ambience.ogg")
	paths.append("res://assets/audio/music/tension_%d.ogg" % min(night, 6))
	
	return paths

func unload_night_assets(night: int, characters: Array[String]) -> void:
	"""Libera assets da noite anterior (mantém cache LRU)"""
	var paths = _get_night_asset_paths(night, characters)
	
	for path in paths:
		# Não remover imediatamente, deixar LRU cuidar
		# Mas marcar como menos prioritário
		if _cache.has(path):
			_cache[path].last_used = 0  # Será limpo primeiro

# ============================================================================
# GERENCIAMENTO DE CACHE LRU
# ============================================================================

func _add_to_cache(path: String, resource: Resource) -> void:
	var size_mb = _estimate_resource_size(resource) / (1024.0 * 1024.0)
	
	# Verificar se precisa limpar cache
	if _cache_size_mb + size_mb > MAX_CACHE_SIZE_MB:
		_cleanup_cache(size_mb)
	
	_cache[path] = {
		"resource": resource,
		"last_used": Time.get_ticks_msec() / 1000.0,
		"size_mb": size_mb
	}
	_cache_size_mb += size_mb

func _update_cache_access(path: String) -> void:
	if _cache.has(path):
		_cache[path].last_used = Time.get_ticks_msec() / 1000.0

func _cleanup_cache(needed_mb: float) -> void:
	var freed = 0.0
	
	# Ordenar por último acesso (mais antigo primeiro)
	var sorted_paths = _cache.keys()
	sorted_paths.sort_custom(self, "_sort_cache_by_age")
	
	for path in sorted_paths:
		if freed >= needed_mb and _cache_size_mb < CACHE_CLEANUP_THRESHOLD_MB:
			break
		
		var entry = _cache[path]
		freed += entry.size_mb
		_cache_size_mb -= entry.size_mb
		_cache.erase(path)
	
	if freed > 0:
		cache_cleared.emit(freed)
		print("AssetManager: Cache limpo, %.2f MB liberados" % freed)

func _sort_cache_by_age(a: String, b: String) -> int:
	var ta = _cache[a].last_used
	var tb = _cache[b].last_used
	return 1 if ta > tb else -1

func _estimate_resource_size(resource: Resource) -> int:
	# Estimativa grosseira baseada no tipo
	if resource is Texture2D:
		var tex = resource
		return tex.get_width() * tex.get_height() * 4  # RGBA8
	elif resource is AudioStream:
		# Estimar por duração * bitrate
		return int(resource.get_length() * 128000)  # ~128 kbps
	elif resource is PackedScene:
		return 1024 * 1024  # 1MB estimado
	else:
		return 100 * 1024  # 100KB default

# ============================================================================
# UTILITÁRIOS
# ============================================================================

func get_cached_resource(path: String) -> Resource:
	if _cache.has(path):
		_update_cache_access(path)
		return _cache[path].resource
	return null

func is_cached(path: String) -> bool:
	return _cache.has(path)

func get_cache_stats() -> Dictionary:
	var by_type = {}
	for path, entry in _cache:
		var rtype = entry.resource.get_class()
		if not by_type.has(rtype):
			by_type[rtype] = {"count": 0, "size_mb": 0.0}
		by_type[rtype].count += 1
		by_type[rtype].size_mb += entry.size_mb
	
	return {
		"total_entries": _cache.size(),
		"total_size_mb": _cache_size_mb,
		"max_size_mb": MAX_CACHE_SIZE_MB,
		"by_type": by_type
	}

func clear_cache() -> void:
	var freed = _cache_size_mb
	_cache.clear()
	_cache_size_mb = 0.0
	cache_cleared.emit(freed)

func preload_scene(path: String) -> PackedScene:
	return load(path) as PackedScene

# ============================================================================
# INTEGRAÇÃO COM GAMEMANAGER
# ============================================================================

func on_night_start(night: int, characters: Array[String]) -> void:
	preload_night_assets(night, characters)

func on_night_end(night: int, characters: Array[String]) -> void:
	unload_night_assets(night, characters)
	
	# Limpeza periódica
	if _cache_size_mb > CACHE_CLEANUP_THRESHOLD_MB:
		_cleanup_cache(_cache_size_mb * 0.3)