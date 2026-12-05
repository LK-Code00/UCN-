extends Node

## RNGManager - Gerenciador de aleatoriedade replicando PRNG do Clickteam Fusion
## O Fusion usa LCG (Linear Congruential Generator) com parâmetros específicos

class_name RNGManager

# ============================================================================
# CONSTANTES DO LCG DO CLICKTEAM FUSION
# ============================================================================

# Parâmetros conhecidos do LCG do Fusion (baseado em análise reversa)
# Fusion usa: seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
# Retorna: seed >> 16 (15 bits significativos)
const LCG_MULTIPLIER = 1103515245
const LCG_INCREMENT = 12345
const LCG_MODULUS = 0x80000000  # 2^31
const LCG_MASK = 0x7FFFFFFF     # 2^31 - 1

# ============================================================================
# ESTADO
# ============================================================================

var _global_seed: int = 0
var _night_seed: int = 0
var _current_seed: int = 0

# Seeds por sistema (para determinismo)
var _system_seeds: Dictionary = {}  # {system_name: seed}

# Histórico para debug/replay
var _rng_history: Array[Dictionary] = []
const MAX_HISTORY = 10000

# Sinais
signal seed_changed(new_seed: int)

# ============================================================================
# INICIALIZAÇÃO
# ============================================================================

func _ready() -> void:
	# Seed inicial baseada em tempo
	_global_seed = (Time.get_ticks_msec() * LCG_MULTIPLIER + LCG_INCREMENT) & LCG_MASK
	_current_seed = _global_seed

# ============================================================================
# LCG CORE (Réplica exata do Fusion)
# ============================================================================

func _next_int() -> int:
	"""Gera próximo inteiro 31-bit (réplica do Fusion)"""
	_current_seed = (_current_seed * LCG_MULTIPLIER + LCG_INCREMENT) & LCG_MASK
	return _current_seed

func _next_short() -> int:
	"""Retorna 15 bits superiores (como Fusion faz para random())"""
	return _next_int() >> 16

func randi() -> int:
	"""Inteiro aleatório 0 a 2^31-1"""
	return _next_int()

func randi_range(min: int, max: int) -> int:
	"""Inteiro aleatório [min, max]"""
	var range = max - min + 1
	return min + (_next_int() % range)

func randf() -> float:
	"""Float aleatório [0.0, 1.0) - réplica do Fusion random()"""
	return _next_short() / 32768.0  # 2^15

func randf_range(min: float, max: float) -> float:
	"""Float aleatório [min, max)"""
	return min + randf() * (max - min)

# ============================================================================
# SEEDS POR SISTEMA (Determinismo por subsistema)
# ============================================================================

func get_system_rng(system_name: String) -> "RNGManager":
	"""Retorna RNG independente para um subsistema (animatrônico, câmera, etc.)"""
	if not _system_seeds.has(system_name):
		# Derivar seed do seed global + hash do nome
		var hash = hash_string(system_name)
		_system_seeds[system_name] = (_global_seed ^ hash) & LCG_MASK
	
	var rng = RNGManager.new()
	rng._current_seed = _system_seeds[system_name]
	return rng

func set_system_seed(system_name: String, seed: int) -> void:
	_system_seeds[system_name] = seed & LCG_MASK

func get_system_seed(system_name: String) -> int:
	return _system_seeds.get(system_name, 0)

# ============================================================================
# SEED GLOBAL E NOITE
# ============================================================================

func set_global_seed(seed: int) -> void:
	_global_seed = seed & LCG_MASK
	_current_seed = _global_seed
	seed_changed.emit(_global_seed)

func get_global_seed() -> int:
	return _global_seed

func generate_seed() -> int:
	"""Gera nova seed baseada no estado atual"""
	return _next_int()

func set_night_seed(seed: int) -> void:
	_night_seed = seed & LCG_MASK
	_current_seed = _night_seed

func get_night_seed() -> int:
	return _night_seed

func reset_to_night_seed() -> void:
	_current_seed = _night_seed

# ============================================================================
# DISTRIBUIÇÕES ESPECÍFICAS (Para IA dos animatrônicos)
# ============================================================================

func random_weighted(weights: Array[float]) -> int:
	"""Escolhe índice baseado em pesos (soma não precisa ser 1.0)"""
	var total = 0.0
	for w in weights:
		total += w
	
	var r = randf() * total
	var acc = 0.0
	for i, w in enumerate(weights):
		acc += w
		if r < acc:
			return i
	return weights.size() - 1

func random_choice(choices: Array) -> Variant:
	"""Escolhe elemento aleatório de array"""
	if choices.is_empty():
		return null
	return choices[randi_range(0, choices.size() - 1)]

func random_shuffle(array: Array) -> Array:
	"""Fisher-Yates shuffle determinístico"""
	var arr = array.duplicate()
	for i in range(arr.size() - 1, 0, -1):
		var j = randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
	return arr

func random_bool(probability: float = 0.5) -> bool:
	"""Boolean aleatório com probabilidade"""
	return randf() < probability

func random_sign() -> int:
	"""Retorna -1 ou 1"""
	return 1 if randi() & 1 else -1

# ============================================================================
# DISTRIBUIÇÕES AVANÇADAS
# ============================================================================

func rand_gaussian(mean: float = 0.0, stddev: float = 1.0) -> float:
	"""Box-Muller transform para distribuição normal"""
	var u1 = randf()
	var u2 = randf()
	var z = sqrt(-2.0 * log(u1)) * cos(2.0 * PI * u2)
	return mean + z * stddev

func rand_triangular(min: float, max: float, mode: float) -> float:
	"""Distribuição triangular"""
	var u = randf()
	var f = (mode - min) / (max - min)
	if u < f:
		return min + sqrt(u * (max - min) * (mode - min))
	else:
		return max - sqrt((1.0 - u) * (max - min) * (max - mode))

# ============================================================================
# HASH PARA DERIVAR SEEDS
# ============================================================================

func hash_string(s: String) -> int:
	"""Hash simples determinístico (FNV-1a 32-bit)"""
	var hash = 0x811c9dc5
	for c in s:
		hash ^= ord(c)
		hash = (hash * 0x01000193) & 0xFFFFFFFF
	return hash

# ============================================================================
# HISTÓRICO E DEBUG
# ============================================================================

func _log_call(func_name: String, args: Array, result: Variant) -> void:
	if _rng_history.size() >= MAX_HISTORY:
		_rng_history.pop_front()
	
	_rng_history.append({
		"frame": Engine.get_frames_drawn(),
		"time": Time.get_ticks_msec(),
		"func": func_name,
		"args": args,
		"result": result,
		"seed": _current_seed
	})

func get_history(limit: int = 100) -> Array:
	return _rng_history.slice(-limit)

func clear_history() -> void:
	_rng_history.clear()

# ============================================================================
# SERIALIZAÇÃO (Para save/load e replay)
# ============================================================================

func to_dict() -> Dictionary:
	return {
		"global_seed": _global_seed,
		"night_seed": _night_seed,
		"current_seed": _current_seed,
		"system_seeds": _system_seeds
	}

func from_dict(data: Dictionary) -> void:
	_global_seed = data.get("global_seed", 0)
	_night_seed = data.get("night_seed", 0)
	_current_seed = data.get("current_seed", 0)
	_system_seeds = data.get("system_seeds", {})

# ============================================================================
# COMPATIBILIDADE COM GODOT RANDOMIZER
# ============================================================================

func randomize() -> void:
	"""Re-seed com tempo atual (como Godot's randomize())"""
	set_global_seed((Time.get_ticks_msec() * LCG_MULTIPLIER + LCG_INCREMENT) & LCG_MASK)

# Para compatibilidade com código que usa `randi()` global do Godot
func seed(value: int) -> void:
	set_global_seed(value)