extends Node

## AnimatronicManager - Gerenciador central de todos os animatrônicos
## Coordena IA, spawn, movimento, ataques e jumpscares

class_name AnimatronicManager

# ============================================================================
# ENUMS E CONSTANTES
# ============================================================================

enum AnimatronicState {
	INACTIVE,      # Não selecionado / desativado
	IDLE,          # Aguardando timer de decisão
	MOVING,        # Movendo entre câmeras
	AT_DOOR_LEFT,  # Na porta esquerda
	AT_DOOR_RIGHT, # Na porta direita
	AT_DUCT_LEFT,  # No duto esquerdo
	AT_DUCT_RIGHT, # No duto direito
	AT_WINDOW,     # Na janela (se aplicável)
	JUMPSCARING,   # Executando jumpscare
	DEACTIVATED    # Derrotado / power out
}

enum OfficeSide {
	LEFT,
	RIGHT,
	CENTER
}

# ============================================================================
# DADOS DOS ANIMATRÔNICOS (Carregados de resource)
# ============================================================================

@export var animatronic_database: Resource  # AnimatronicDatabase resource

# Instâncias ativas: {character_id: AnimatronicInstance}
var _active_animatronics: Dictionary = {}

# Referências aos sistemas do escritório
var _office_systems: Node = null
var _camera_system: Node = null

# Estado da noite
var _night_active: bool = false
var _current_night: int = 1
var _night_seed: int = 0

# RNG próprio para determinismo
var _rng: RNGManager = null

# Order de atualização fixa (para determinismo)
var _update_order: Array[String] = []

# Sinais
signal animatronic_spawned(character_id: String, instance: Object)
signal animatronic_moved(character_id: String, from_location: String, to_location: String)
signal animatronic_attacking(character_id: String, side: OfficeSide)
signal animatronic_jumpscare(character_id: String)
signal animatronic_deactivated(character_id: String)
signal night_cleared()
signal all_deactivated()

# ============================================================================
# INICIALIZAÇÃO
# ============================================================================

func _ready() -> void:
	_rng = RNGManager.new()
	_load_database()

func _load_database() -> void:
	# Carregar database de assets/data/animatronics.tres
	var db = ResourceLoader.load("res://assets/data/animatronics.tres")
	if db:
		animatronic_database = db
		print("AnimatronicManager: Database carregado com %d personagens" % db.get_character_count())
	else:
		push_warning("AnimatronicManager: Database não encontrado, usando defaults")
		_create_default_database()

func _create_default_database() -> void:
	# Fallback: criar database mínimo em código
	var db = AnimatronicDatabase.new()
	
	# Adicionar personagens base (dados serão sobrescritos pelo resource)
	var base_chars = [
		"freddy", "bonnie", "chica", "foxy", "golden_freddy",
		"toy_freddy", "toy_bonnie", "toy_chica", "mangle", "balloon_boy",
		"puppet", "withered_freddy", "withered_bonnie", "withered_chica", "withered_foxy",
		"springtrap", "circus_baby", "ballora", "funtime_freddy", "funtime_foxy",
	]
	
	for char_id in base_chars:
		var data = AnimatronicData.new()
		data.character_id = char_id
		data.display_name = char_id.capitalize()
		data.base_ai_level = 1
		data.movement_pattern = "standard"
		db.add_character(data)
	
	animatronic_database = db

# ============================================================================
# INICIO DE NOITE
# ============================================================================

func start_night(night: int, selected_characters: Dictionary, seed: int) -> void:
	_night_active = true
	_current_night = night
	_night_seed = seed
	_rng.set_night_seed(seed)
	
	# Limpar noite anterior
	_active_animatronics.clear()
	_update_order.clear()
	
	# Spawnar personagens selecionados
	for char_id, difficulty in selected_characters:
		if difficulty > 0:
			_spawn_animatronic(char_id, difficulty)
	
	# Determinar ordem de atualização (alfabética para determinismo)
	_update_order = _active_animatronics.keys()
	_update_order.sort()
	
	# Iniciar timers iniciais
	for instance in _active_animatronics.values():
		_initialize_animatronic(instance)
	
	print("AnimatronicManager: Noite %d iniciada com %d animatrônicos" % [night, _active_animatronics.size()])

func _spawn_animatronic(character_id: String, difficulty: int) -> void:
	var data = animatronic_database.get_character(character_id)
	if not data:
		push_warning("Personagem não encontrado no database: %s" % character_id)
		return
	
	var instance = AnimatronicInstance.new()
.instance.character_id = character_id
	instance.data = data
	instance.difficulty = difficulty
	instance.state = AnimatronicState.IDLE
	instance.current_location = data.start_location
	instance.ai_timer = 0.0
	instance.next_decision_time = _calculate_initial_decision_time(data, difficulty)
	instance.rng = _rng.get_system_rng("anim_%s" % character_id)
	instance.jumpscare_triggered = false
	instance.power_out_reaction = data.power_out_reaction
	
	_active_animatronics[character_id] = instance
	animatronic_spawned.emit(character_id, instance)

func _initialize_animatronic(instance: AnimatronicInstance) -> void:
	# Configurar timer inicial baseado no padrão de movimento
	var data = instance.data
	instance.ai_timer = 0.0
	
	# Primeira decisão mais rápida para personagens agressivos
	var base_time = data.base_decision_time
	var difficulty_mod = 1.0 - (instance.difficulty / 20.0) * 0.5  # Mais difícil = mais rápido
	instance.next_decision_time = base_time * difficulty_mod * instance.rng.randf_range(0.5, 1.5)

func _calculate_initial_decision_time(data: AnimatronicData, difficulty: int) -> float:
	var base = data.base_decision_time
	var mod = 1.0 - (difficulty / 20.0) * 0.5
	return base * mod

# ============================================================================
# LOOP PRINCIPAL
# ============================================================================

func _process(delta: float) -> void:
	if not _night_active:
		return
	
	# Atualizar cada animatrônico na ordem fixa
	for char_id in _update_order:
		var instance = _active_animatronics[char_id]
		if instance.state != AnimatronicState.INACTIVE and instance.state != AnimatronicState.DEACTIVATED:
			_update_animatronic(instance, delta)

func _update_animatronic(instance: AnimatronicInstance, delta: float) -> void:
	instance.ai_timer += delta
	
	# Verificar se é hora de tomar decisão
	if instance.ai_timer >= instance.next_decision_time:
		_make_decision(instance)
		instance.ai_timer = 0.0
		instance.next_decision_time = _calculate_next_decision_time(instance)

func _make_decision(instance: AnimatronicInstance) -> void:
	var data = instance.data
	var current_loc = instance.current_location
	
	# Se está em jumpscare, não decide nada
	if instance.state == AnimatronicState.JUMPSCARING:
		return
	
	# Verificar condições especiais
	if _check_special_conditions(instance):
		return
	
	# Lógica de decisão baseada no padrão de movimento
	match data.movement_pattern:
		"standard":
			_decide_standard(instance)
		"foxy":
			_decide_foxy(instance)
		"freddy":
			_decide_freddy(instance)
		"puppet":
			_decide_puppet(instance)
		"springtrap":
			_decide_springtrap(instance)
		"custom":
			_decide_custom(instance)
		_:
			_decide_standard(instance)

# ============================================================================
# PADRÕES DE MOVIMENTO ESPECÍFICOS
# ============================================================================

func _decide_standard(instance: AnimatronicInstance) -> void:
	"""Padrão: Câmera → Câmera → Porta/Duto → Ataque"""
	var data = instance.data
	var loc = instance.current_location
	
	# Se já na porta/duto, tentar ataque
	if loc.begins_with("door_") or loc.begins_with("duct_"):
		_attempt_attack(instance)
		return
	
	# Escolher próxima câmera baseada no caminho definido
	var next_cam = _choose_next_camera(instance)
	if next_cam:
		_move_to(instance, next_cam)
	else:
		# Sem próxima câmera, ir para porta/duto
		_approach_office(instance)

func _decide_foxy(instance: AnimatronicInstance) -> void:
	"""Foxy: Fica em Pirate Cove → Corre para porta → Ataque"""
	var loc = instance.current_location
	
	if loc == "pirate_cove":
		# Verificar se deve sair (baseado em dificuldade e observação)
		var should_leave = instance.rng.random_bool(instance.difficulty / 20.0 * 0.3)
		if should_leave:
			_move_to(instance, "west_hall")
	elif loc == "west_hall":
		# Correr para porta
		_move_to(instance, "door_left")
	elif loc == "door_left":
		_attempt_attack(instance)

func _decide_freddy(instance: AnimatronicInstance) -> void:
	"""Freddy: Move-se apenas quando não observado, ri antes de atacar"""
	var loc = instance.current_location
	
	# Freddy ri (audio cue) antes de se mover
	if instance.rng.random_bool(0.1):
		AudioManager.play_sfx("freddy_laugh", Vector2.ZERO, -10.0)
	
	# Movimento padrão mas mais lento
	_decide_standard(instance)

func _decide_puppet(instance: AnimatronicInstance) -> void:
	"""Puppet: Music box mechanic - sai se music box acabar"""
	# Verificar music box (gerenciado pelo OfficeSystems)
	var music_box_winding = _office_systems.get_music_box_progress() if _office_systems else 1.0
	
	if music_box_winding <= 0.0:
		# Music box acabou - Puppet ataca inevitavelmente
		if instance.current_location != "door_left" and instance.current_location != "door_right":
			_move_to(instance, "door_left")
		else:
			_attempt_attack(instance)
	else:
		# Comportamento padrão mas não ataca se music box > 0
		_decide_standard(instance)

func _decide_springtrap(instance: AnimatronicInstance) -> void:
	"""Springtrap: Audio lure mechanic - segue som"""
	var audio_lure_location = _office_systems.get_audio_lure_location() if _office_systems else ""
	
	if audio_lure_location != "":
		# Seguir audio lure
		_move_towards(instance, audio_lure_location)
	else:
		# Comportamento padrão
		_decide_standard(instance)

func _decide_custom(instance: AnimatronicInstance) -> void:
	"""Personagens com lógica customizada (via script específico)"""
	# Tentar chamar método customizado se existir
	var script_path = "res://src/actors/animatronics/%s.gd" % instance.character_id
	var script = ResourceLoader.load(script_path)
	if script and script.has_method("make_decision"):
		var custom_instance = script.new()
		custom_instance.make_decision(instance, _office_systems, _camera_system)
	else:
		_decide_standard(instance)

# ============================================================================
# MOVIMENTO E ATAQUE
# ============================================================================

func _choose_next_camera(instance: AnimatronicInstance) -> String:
	var data = instance.data
	var path = data.camera_path
	var current = instance.current_location
	
	if path.is_empty():
		return ""
	
	# Encontrar índice atual no caminho
	var idx = path.find(current)
	if idx >= 0 and idx < path.size() - 1:
		return path[idx + 1]
	elif idx == path.size() - 1:
		# Chegou ao fim do caminho
		return ""
	
	# Não está no caminho, ir para o primeiro
	return path[0]

func _move_to(instance: AnimatronicInstance, target_location: String) -> void:
	var old_loc = instance.current_location
	instance.current_location = target_location
	instance.state = AnimatronicState.MOVING
	
	animatronic_moved.emit(instance.character_id, old_loc, target_location)
	
	# Atualizar câmera system se necessário
	if _camera_system and target_location.begins_with("cam_"):
		_camera_system.set_animatronic_at_camera(instance.character_id, target_location)

func _move_towards(instance: AnimatronicInstance, target: String) -> void:
	# Lógica de pathfinding simplificada
	var current = instance.current_location
	
	# Se adjacente, mover direto
	if _are_locations_adjacent(current, target):
		_move_to(instance, target)
	else:
		# Mover para próximo passo no caminho
		var next_step = _get_next_step_towards(current, target)
		if next_step:
			_move_to(instance, next_step)

func _approach_office(instance: AnimatronicInstance) -> void:
	"""Decide qual lado do escritório abordar"""
	var data = instance.data
	var preferred_side = data.preferred_office_side
	
	# Variar lado baseado em RNG e dificuldade
	if instance.rng.random_bool(0.5):
		preferred_side = "left" if preferred_side == "right" else "right"
	
	var target = "door_%s" % preferred_side
	if data.can_use_ducts and instance.rng.random_bool(0.3):
		target = "duct_%s" % preferred_side
	
	_move_to(instance, target)

func _attempt_attack(instance: AnimatronicInstance) -> void:
	var loc = instance.current_location
	var side = OfficeSide.LEFT if "left" in loc else OfficeSide.RIGHT
	
	# Verificar se porta/duto está fechado
	var blocked = false
	if loc.begins_with("door_"):
		blocked = _office_systems.is_door_closed(side) if _office_systems else false
	elif loc.begins_with("duct_"):
		blocked = _office_systems.is_duct_sealed(side) if _office_systems else false
	
	if blocked:
		# Bloqueado - esperar ou recuar
		instance.state = AnimatronicState.AT_DOOR_LEFT if side == OfficeSide.LEFT else AnimatronicState.AT_DOOR_RIGHT
		instance.next_decision_time = instance.rng.randf_range(2.0, 5.0)
		animatronic_attacking.emit(instance.character_id, side)
	else:
		# SUCESSO - JUMPSCARE!
		_trigger_jumpscare(instance, side)

func _trigger_jumpscare(instance: AnimatronicInstance, side: OfficeSide) -> void:
	instance.state = AnimatronicState.JUMPSCARING
	instance.jumpscare_triggered = true
	
	animatronic_jumpscare.emit(instance.character_id)
	
	# Notificar GameManager para game over
	GameManager.game_over()

# ============================================================================
# CONDIÇÕES ESPECIAIS
# ============================================================================

func _check_special_conditions(instance: AnimatronicInstance) -> bool:
	var data = instance.data
	
	# Power Out
	if GameManager.current_state == GameManager.GameState.PLAYING and GameManager.get_night_progress() >= 1.0:
		# 6 AM - vitória, animatrônicos param
		instance.state = AnimatronicState.DEACTIVATED
		return true
	
	# Power Out reaction
	if _is_power_out() and not instance.jumpscare_triggered:
		_react_to_power_out(instance)
		return true
	
	# Death Coin / Faz-Coin effects
	if _check_item_effects(instance):
		return true
	
	return false

func _is_power_out() -> bool:
	# Verificar se energia acabou
	return GameManager.get_setting("gameplay/power_out") == true  # Será implementado

func _react_to_power_out(instance: AnimatronicInstance) -> void:
	var reaction = instance.power_out_reaction
	
	match reaction:
		"immediate_jumpscare":
			_trigger_jumpscare(instance, OfficeSide.LEFT)
		"move_to_office":
			_approach_office(instance)
		"wait_then_attack":
			instance.next_decision_time = instance.rng.randf_range(5.0, 15.0)
		"deactivate":
			instance.state = AnimatronicState.DEACTIVATED
		_:
			_approach_office(instance)

func _check_item_effects(instance: AnimatronicInstance) -> bool:
	# Death Coin: remove personagem instantaneamente
	if GameManager.get_setting("items/death_coin_used_%s" % instance.character_id):
		instance.state = AnimatronicState.DEACTIVATED
		animatronic_deactivated.emit(instance.character_id)
		return true
	
	# Faz-Coin: reduz agressividade temporariamente
	if GameManager.get_setting("items/faz_coin_active"):
		instance.next_decision_time *= 2.0
	
	return false

# ============================================================================
# UTILITÁRIOS DE MAPA
# ============================================================================

func _are_locations_adjacent(a: String, b: String) -> bool:
	# Verificar adjacência no mapa (simplificado)
	var adjacency = {
		"cam_1": ["cam_2", "cam_3"],
		"cam_2": ["cam_1", "cam_4"],
		"cam_3": ["cam_1", "cam_5"],
		"west_hall": ["door_left", "cam_1"],
		"east_hall": ["door_right", "cam_2"],
		# ... mais adjacências
	}
	
	if adjacency.has(a):
		return b in adjacency[a]
	if adjacency.has(b):
		return a in adjacency[b]
	return false

func _get_next_step_towards(current: String, target: String) -> String:
	# BFS simplificado para encontrar próximo passo
	# TODO: Implementar pathfinding real baseado no mapa
	return _choose_next_camera(_create_temp_instance(current))

func _create_temp_instance(loc: String) -> AnimatronicInstance:
	var inst = AnimatronicInstance.new()
	inst.current_location = loc
	return inst

func _calculate_next_decision_time(instance: AnimatronicInstance) -> float:
	var data = instance.data
	var base = data.base_decision_time
	
	# Modificadores
	var difficulty_mod = 1.0 - (instance.difficulty / 20.0) * 0.6
	var location_mod = 1.0
	
	if instance.current_location.begins_with("door_") or instance.current_location.begins_with("duct_"):
		location_mod = 0.5  # Decide mais rápido na porta
	elif instance.current_location == "pirate_cove":
		location_mod = 2.0  # Mais lento no cove
	
	return base * difficulty_mod * location_mod * instance.rng.randf_range(0.7, 1.3)

# ============================================================================
# CONTROLE DE NOITE
# ============================================================================

func stop_all() -> void:
	_night_active = false
	for instance in _active_animatronics.values():
		instance.state = AnimatronicState.INACTIVE
	_active_animatronics.clear()
	_update_order.clear()

func deactivate_animatronic(character_id: String) -> void:
	if _active_animatronics.has(character_id):
		var instance = _active_animatronics[character_id]
		instance.state = AnimatronicState.DEACTIVATED
		animatronic_deactivated.emit(character_id)
		
		# Verificar se todos desativados
		var all_dead = true
		for inst in _active_animatronics.values():
			if inst.state != AnimatronicState.DEACTIVATED and inst.state != AnimatronicState.INACTIVE:
				all_dead = false
				break
		
		if all_dead:
			all_deactivated.emit()

func get_animatronic_state(character_id: String) -> AnimatronicState:
	if _active_animatronics.has(character_id):
		return _active_animatronics[character_id].state
	return AnimatronicState.INACTIVE

func get_animatronic_location(character_id: String) -> String:
	if _active_animatronics.has(character_id):
		return _active_animatronics[character_id].current_location
	return ""

func get_active_count() -> int:
	var count = 0
	for instance in _active_animatronics.values():
		if instance.state != AnimatronicState.INACTIVE and instance.state != AnimatronicState.DEACTIVATED:
			count += 1
	return count

# ============================================================================
# INTEGRAÇÃO COM SISTEMAS
# ============================================================================

func set_office_systems(systems: Node) -> void:
	_office_systems = systems

func set_camera_system(system: Node) -> void:
	_camera_system = system

# ============================================================================
# SERIALIZAÇÃO
# ============================================================================

func to_dict() -> Dictionary:
	var data = {}
	for char_id, instance in _active_animatronics:
		data[char_id] = {
			"character_id": instance.character_id,
			"difficulty": instance.difficulty,
			"state": instance.state,
			"current_location": instance.current_location,
			"ai_timer": instance.ai_timer,
			"next_decision_time": instance.next_decision_time,
			"jumpscare_triggered": instance.jumpscare_triggered,
			"rng_seed": instance.rng.get_global_seed()
		}
	return {
		"night_active": _night_active,
		"current_night": _current_night,
		"night_seed": _night_seed,
		"animatronics": data
	}

func from_dict(data: Dictionary) -> void:
	_night_active = data.get("night_active", false)
	_current_night = data.get("current_night", 1)
	_night_seed = data.get("night_seed", 0)
	_rng.set_night_seed(_night_seed)
	
	# Recriar instâncias (simplificado - apenas para save/load de estado)
	# Nota: Save/Load completo requer re-spawn