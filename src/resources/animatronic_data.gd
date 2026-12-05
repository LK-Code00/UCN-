extends Resource

## AnimatronicData - Dados estáticos de um animatrônico
## Carregado de assets/data/animatronics.tres

class_name AnimatronicData

# Identificação
@export var character_id: String = ""
@export var display_name: String = ""
@export var description: String = ""

# Dificuldade base (0-20)
@export var base_ai_level: int = 1

# Padrão de movimento
@export var movement_pattern: String = "standard"  # standard, foxy, freddy, puppet, springtrap, custom

# Caminho de câmeras (ordem de visita)
@export var camera_path: Array[String] = []

# Localização inicial
@export var start_location: String = "cam_1"

# Tempo base de decisão (segundos)
@export var base_decision_time: float = 5.0

# Lado preferido do escritório
@export var preferred_office_side: String = "left"  # left, right, random

# Pode usar dutos?
@export var can_use_ducts: bool = false

# Pode usar janelas?
@export var can_use_windows: bool = false

# Reação a power out
@export var power_out_reaction: String = "move_to_office"  # immediate_jumpscare, move_to_office, wait_then_attack, deactivate

# Configurações de IA por nível de dificuldade (0-20)
@export var ai_params: Dictionary = {}

# Assets
@export var sprite_idle: String = ""
@export var sprite_walk: String = ""
@export var sprite_jumpscare: String = ""
@export var sprite_camera: String = ""
@export var sound_step: String = ""
@export var sound_jumpscare: String = ""
@export var sound_attack: String = ""
@export var sound_ambient: String = ""

# Jumpscare
@export var jumpscare_duration: float = 2.0
@export var jumpscare_shake_intensity: float = 1.0
@export var jumpscare_zoom: bool = true

# Desbloqueio
@export var unlock_condition: String = ""  # Ex: "beat_night_5", "buy_shop"
@export var unlock_cost: int = 0  # Faz-Coins

# ============================================================================
# MÉTODOS
# ============================================================================

func get_ai_param(param: String, difficulty: int) -> Variant:
	"""Retorna parâmetro de IA para dificuldade específica"""
	if ai_params.has(param):
		var param_data = ai_params[param]
		if param_data is Array and param_data.size() == 21:
			return param_data[difficulty]
		elif param_data is Dictionary and param_data.has(str(difficulty)):
			return param_data[str(difficulty)]
	return param_data  # Valor padrão

func get_movement_speed(difficulty: int) -> float:
	return get_ai_param("movement_speed", difficulty) or 1.0

func get_attack_probability(difficulty: int) -> float:
	return get_ai_param("attack_probability", difficulty) or 0.5

func get_decision_time_modifier(difficulty: int) -> float:
	return get_ai_param("decision_time_mod", difficulty) or 1.0

func is_unlocked(profile: Dictionary) -> bool:
	"""Verifica se personagem está desbloqueado"""
	if unlock_condition == "":
		return true
	
	match unlock_condition:
		"beat_night_5":
			return profile.get("max_night_beaten", 0) >= 5
		"beat_night_7":
			return profile.get("max_night_beaten", 0) >= 7
		"buy_shop":
			return character_id in profile.get("unlocked_characters", [])
		"achievement_" + _:
			var ach_id = unlock_condition.replace("achievement_", "")
			return ach_id in profile.get("achievements_unlocked", {})
		_:
			return true

func to_dict() -> Dictionary:
	return {
		"character_id": character_id,
		"display_name": display_name,
		"description": description,
		"base_ai_level": base_ai_level,
		"movement_pattern": movement_pattern,
		"camera_path": camera_path,
		"start_location": start_location,
		"base_decision_time": base_decision_time,
		"preferred_office_side": preferred_office_side,
		"can_use_ducts": can_use_ducts,
		"can_use_windows": can_use_windows,
		"power_out_reaction": power_out_reaction,
		"ai_params": ai_params,
		"sprite_idle": sprite_idle,
		"sprite_walk": sprite_walk,
		"sprite_jumpscare": sprite_jumpscare,
		"sprite_camera": sprite_camera,
		"sound_step": sound_step,
		"sound_jumpscare": sound_jumpscare,
		"sound_attack": sound_attack,
		"sound_ambient": sound_ambient,
		"jumpscare_duration": jumpscare_duration,
		"jumpscare_shake_intensity": jumpscare_shake_intensity,
		"jumpscare_zoom": jumpscare_zoom,
		"unlock_condition": unlock_condition,
		"unlock_cost": unlock_cost
	}

static func from_dict(data: Dictionary) -> AnimatronicData:
	var ad = AnimatronicData.new()
	ad.character_id = data.get("character_id", "")
	ad.display_name = data.get("display_name", "")
	ad.description = data.get("description", "")
	ad.base_ai_level = data.get("base_ai_level", 1)
	ad.movement_pattern = data.get("movement_pattern", "standard")
	ad.camera_path = data.get("camera_path", [])
	ad.start_location = data.get("start_location", "cam_1")
	ad.base_decision_time = data.get("base_decision_time", 5.0)
	ad.preferred_office_side = data.get("preferred_office_side", "left")
	ad.can_use_ducts = data.get("can_use_ducts", false)
	ad.can_use_windows = data.get("can_use_windows", false)
	ad.power_out_reaction = data.get("power_out_reaction", "move_to_office")
	ad.ai_params = data.get("ai_params", {})
	ad.sprite_idle = data.get("sprite_idle", "")
	ad.sprite_walk = data.get("sprite_walk", "")
	ad.sprite_jumpscare = data.get("sprite_jumpscare", "")
	ad.sprite_camera = data.get("sprite_camera", "")
	ad.sound_step = data.get("sound_step", "")
	ad.sound_jumpscare = data.get("sound_jumpscare", "")
	ad.sound_attack = data.get("sound_attack", "")
	ad.sound_ambient = data.get("sound_ambient", "")
	ad.jumpscare_duration = data.get("jumpscare_duration", 2.0)
	ad.jumpscare_shake_intensity = data.get("jumpscare_shake_intensity", 1.0)
	ad.jumpscare_zoom = data.get("jumpscare_zoom", true)
	ad.unlock_condition = data.get("unlock_condition", "")
	ad.unlock_cost = data.get("unlock_cost", 0)
	return ad