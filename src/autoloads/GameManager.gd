@tool
extends Node

## GameManager - Singleton global do jogo
## Mapeia: Variáveis Globais do Clickteam Fusion → Autoload Godot

class_name GameManager

# ============================================================================
# ENUMS E CONSTANTES
# ============================================================================

enum GameState {
	MAIN_MENU,
	CHARACTER_SELECT,
	CUSTOM_NIGHT_SETUP,
	PLAYING,
	PAUSED,
	GAME_OVER,
	JUMPSCARE,
	SHOP,
	ACHIEVEMENTS,
	ENDING_CUTSCENE,
	OPTIONS
}

enum NightResult {
	IN_PROGRESS,
	SURVIVED,
	GAME_OVER,
	POWER_OUT
}

# Estados do jogo
var current_state: GameState = GameState.MAIN_MENU
var previous_state: GameState = GameState.MAIN_MENU

# Progresso da noite atual
var current_night: int = 1
var current_hour: int = 0  # 0-5 (12AM, 1AM, 2AM, 3AM, 4AM, 5AM, 6AM=vitória)
var hour_timer: float = 0.0
var hours_per_night: int = 6
var hour_duration: float = 86.0  # Segundos por hora (ajustável por dificuldade)

# Personagens selecionados e suas dificuldades (0-20)
var selected_characters: Dictionary = {}  # {character_id: difficulty}
var active_preset: String = ""

# Moeda e unlocks
var faz_coins: int = 0
var total_faz_coins_earned: int = 0
var unlocked_skins: Array[String] = []
var unlocked_cutscenes: Array[String] = []
var unlocked_music: Array[String] = []
var unlocked_extras: Array[String] = []

# Conquistas
var achievements_unlocked: Dictionary = {}  # {achievement_id: timestamp}

# Configurações persistentes
var settings: Dictionary = {
	"graphics_quality": 2,  # 0=Low, 1=Medium, 2=High
	"vsync": true,
	"fps_cap": 60,
	"scanlines_enabled": true,
	"crt_shader_enabled": false,
	
	"master_volume": 1.0,
	"music_volume": 0.8,
	"sfx_volume": 1.0,
	"voice_volume": 1.0,
	"jumpscare_volume": 1.0,
	
	"touch_layout": "default",
	"touch_button_scale": 1.0,
	"touch_button_opacity": 0.8,
	"haptic_feedback": true,
	"gamepad_enabled": true,
	
	"auto_pause_on_focus_loss": true,
	"confirm_quit": true,
	"reduced_jumpscare_intensity": false,
	"colorblind_mode": "none",
	
	"language": "pt"
}

# Seed RNG para replicar comportamento do Fusion
var rng_seed: int = 0
var night_seed: int = 0

# Sinais
signal game_state_changed(new_state: GameState, old_state: GameState)
signal night_started(night: int)
signal hour_changed(hour: int)
signal night_ended(result: NightResult, night: int)
signal faz_coins_changed(amount: int)
signal achievement_unlocked(achievement_id: String)
signal settings_changed(category: String)

# ============================================================================
# INICIALIZAÇÃO
# ============================================================================

func _ready() -> void:
	# Carregar save ao iniciar
	SaveSystem.load_game()
	_load_settings()
	_init_rng()

func _init_rng() -> void:
	# Inicializar seed baseada em tempo + contador
	rng_seed = (Time.get_ticks_msec() * 1103515245 + 12345) & 0x7FFFFFFF
	RNGManager.set_global_seed(rng_seed)

# ============================================================================
# GERENCIAMENTO DE ESTADO
# ============================================================================

func change_state(new_state: GameState) -> void:
	if new_state == current_state:
		return
	
	previous_state = current_state
	current_state = new_state
	game_state_changed.emit(new_state, previous_state)
	
	# Ações específicas por estado
	match new_state:
		GameState.MAIN_MENU:
			AudioManager.play_music("menu_theme", fade_in=2.0)
		GameState.CHARACTER_SELECT:
			AudioManager.play_music("character_select", fade_in=1.0)
		GameState.PLAYING:
			_start_night()
		GameState.GAME_OVER:
			AudioManager.stop_music(fade_out=0.5)
			AudioManager.play_sfx("game_over")
		GameState.SHOP:
			AudioManager.play_music("shop_theme", fade_in=1.0)
		GameState.ENDING_CUTSCENE:
			AudioManager.stop_music(fade_out=1.0)
	
	SaveSystem.auto_save()

func _start_night() -> void:
	night_seed = RNGManager.generate_seed()
	RNGManager.set_night_seed(night_seed)
	
	current_hour = 0
	hour_timer = 0.0
	night_started.emit(current_night)
	
	# Notificar AnimatronicManager para spawnar personagens
	AnimatronicManager.start_night(current_night, selected_characters, night_seed)
	
	AudioManager.play_music("office_ambience", fade_in=1.0)

func advance_hour() -> void:
	current_hour += 1
	hour_timer = 0.0
	hour_changed.emit(current_hour)
	
	# Mudar música de tensão conforme hora avança
	AudioManager.set_music_tension(current_hour / hours_per_night)
	
	if current_hour >= hours_per_night:
		_win_night()

func _win_night() -> void:
	AnimatronicManager.stop_all()
	
	# Calcular recompensa
	var base_reward = 100
	var difficulty_bonus = 0
	for difficulty in selected_characters.values():
		difficulty_bonus += difficulty * 5
	
	var reward = base_reward + difficulty_bonus
	add_faz_coins(reward)
	
	# Desbloquear conquistas
	_check_night_achievements()
	
	night_ended.emit(NightResult.SURVIVED, current_night)
	
	# Próxima noite ou menu
	if current_night >= 7:  # UCN tem 7 noites base
		_unlock_ending("normal")
		change_state(GameState.ENDING_CUTSCENE)
	else:
		current_night += 1
		change_state(GameState.MAIN_MENU)

func game_over(power_out: bool = false) -> void:
	AnimatronicManager.stop_all()
	
	var result = NightResult.POWER_OUT if power_out else NightResult.GAME_OVER
	night_ended.emit(result, current_night)
	change_state(GameState.GAME_OVER)

# ============================================================================
# PERSONAGENS E DIFICULDADE
# ============================================================================

func set_character_difficulty(character_id: String, difficulty: int) -> void:
	difficulty = clamp(difficulty, 0, 20)
	if difficulty > 0:
		selected_characters[character_id] = difficulty
	else:
		selected_characters.erase(character_id)

func get_character_difficulty(character_id: String) -> int:
	return selected_characters.get(character_id, 0)

func apply_preset(preset_name: String) -> void:
	active_preset = preset_name
	selected_characters.clear()
	
	match preset_name:
		"golden_freddy":
			# Exemplo de preset - valores reais virão do data
			selected_characters["freddy"] = 1
			selected_characters["golden_freddy"] = 1
		"10_20_mode":
			for char in get_all_character_ids():
				selected_characters[char] = 10
		"all_20":
			for char in get_all_character_ids():
				selected_characters[char] = 20
		"random":
			for char in get_all_character_ids():
				selected_characters[char] = RNGManager.randi_range(0, 20)

func get_all_character_ids() -> Array[String]:
	# Retorna lista de todos os IDs de personagens disponíveis
	# Será preenchido a partir dos assets extraídos
	return [
		"freddy", "bonnie", "chica", "foxy", "golden_freddy",
		"toy_freddy", "toy_bonnie", "toy_chica", "mangle", "balloon_boy",
		"puppet", "withered_freddy", "withered_bonnie", "withered_chica", "withered_foxy",
		"springtrap", "phantom_freddy", "phantom_bonnie", "phantom_chica", "phantom_foxy",
		"phantom_mangle", "phantom_puppet", "nightmare_freddy", "nightmare_bonnie",
		"nightmare_chica", "nightmare_foxy", "nightmarionne", "nightmare_bb",
		"plushtrap", "circus_baby", "ballora", "funtime_freddy", "funtime_foxy",
		"minireena", "bidybab", "electrobab", "yenndo", "lolbit",
		"happy_frog", "mr_hippo", "pigpatch", "nedd_bear", "orville_elephant",
		"help", "el_chip", "deedee", "old_man_consequences", "shadow_freddy",
		"shadow_bonnie", "xor"
	]

# ============================================================================
# MOEDA E UNLOCKS
# ============================================================================

func add_faz_coins(amount: int) -> void:
	faz_coins += amount
	total_faz_coins_earned += amount
	faz_coins_changed.emit(faz_coins)
	SaveSystem.auto_save()

func spend_faz_coins(amount: int) -> bool:
	if faz_coins >= amount:
		faz_coins -= amount
		faz_coins_changed.emit(faz_coins)
		SaveSystem.auto_save()
		return true
	return false

func unlock_skin(skin_id: String) -> void:
	if skin_id not in unlocked_skins:
		unlocked_skins.append(skin_id)
		SaveSystem.auto_save()

func unlock_cutscene(cutscene_id: String) -> void:
	if cutscene_id not in unlocked_cutscenes:
		unlocked_cutscenes.append(cutscene_id)
		SaveSystem.auto_save()

func unlock_ending(ending_id: String) -> void:
	unlock_cutscene(ending_id)
	# Adicionar à galeria de finais

# ============================================================================
# CONQUISTAS
# ============================================================================

func unlock_achievement(achievement_id: String) -> void:
	if achievement_id not in achievements_unlocked:
		achievements_unlocked[achievement_id] = Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_system())
		achievement_unlocked.emit(achievement_id)
		SaveSystem.auto_save()
		# Mostrar notificação
		UI.show_achievement_popup(achievement_id)

func _check_night_achievements() -> void:
	# Verificar conquistas baseadas na noite completada
	pass  # Implementar baseado na lista de conquistas

# ============================================================================
# CONFIGURAÇÕES
# ============================================================================

func _load_settings() -> void:
	var config = ConfigFile.new()
	if config.load("user://settings.cfg") == OK:
		for section in config.get_sections():
			for key in config.get_section_keys(section):
				var full_key = "%s/%s" % [section, key]
				if full_key in settings:
					settings[full_key] = config.get_value(section, key)
		_apply_settings()

func save_settings() -> void:
	var config = ConfigFile.new()
	for key, value in settings:
		var parts = key.split("/")
		if parts.size() == 2:
			config.set_value(parts[0], parts[1], value)
	config.save("user://settings.cfg")

func set_setting(key: String, value: Variant) -> void:
	if key in settings:
		settings[key] = value
		_apply_setting(key, value)
		settings_changed.emit(key.split("/")[0])
		save_settings()

func get_setting(key: String) -> Variant:
	return settings.get(key, null)

func _apply_settings() -> void:
	for key, value in settings:
		_apply_setting(key, value)

func _apply_setting(key: String, value: Variant) -> void:
	match key:
		"graphics/vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if value else DisplayServer.VSYNC_DISABLED)
		"graphics/fps_cap":
			Engine.max_fps = int(value)
		"audio/master_volume":
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(value))
		"audio/music_volume":
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(value))
		"audio/sfx_volume":
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(value))
		"audio/jumpscare_volume":
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Jumpscare"), linear_to_db(value))
		"gameplay/auto_pause_on_focus_loss":
			# Configurado no project.godot
			pass

# ============================================================================
# UTILITÁRIOS
# ============================================================================

func linear_to_db(linear: float) -> float:
	if linear <= 0.0:
		return -80.0
	return 20.0 * log10(linear)

func db_to_linear(db: float) -> float:
	return pow(10.0, db / 20.0)

func is_playing() -> bool:
	return current_state == GameState.PLAYING

func get_night_progress() -> float:
	return current_hour / hours_per_night

func get_active_character_count() -> int:
	var count = 0
	for diff in selected_characters.values():
		if diff > 0:
			count += 1
	return count

func get_total_difficulty() -> int:
	var total = 0
	for diff in selected_characters.values():
		total += diff
	return total

# ============================================================================
# SERIALIZAÇÃO PARA SAVE
# ============================================================================

func to_dict() -> Dictionary:
	return {
		"current_night": current_night,
		"faz_coins": faz_coins,
		"total_faz_coins_earned": total_faz_coins_earned,
		"unlocked_skins": unlocked_skins,
		"unlocked_cutscenes": unlocked_cutscenes,
		"unlocked_music": unlocked_music,
		"unlocked_extras": unlocked_extras,
		"achievements_unlocked": achievements_unlocked,
		"settings": settings,
		"rng_seed": rng_seed
	}

func from_dict(data: Dictionary) -> void:
	current_night = data.get("current_night", 1)
	faz_coins = data.get("faz_coins", 0)
	total_faz_coins_earned = data.get("total_faz_coins_earned", 0)
	unlocked_skins = data.get("unlocked_skins", [])
	unlocked_cutscenes = data.get("unlocked_cutscenes", [])
	unlocked_music = data.get("unlocked_music", [])
	unlocked_extras = data.get("unlocked_extras", [])
	achievements_unlocked = data.get("achievements_unlocked", {})
	settings = data.get("settings", settings)
	rng_seed = data.get("rng_seed", 0)
	
	_apply_settings()
	RNGManager.set_global_seed(rng_seed)