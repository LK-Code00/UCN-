extends Node

## SaveSystem - Persistência de dados (substitui kcini.mfx)
## Formato: JSON (mais legível e versionável que INI)

class_name SaveSystem

const SAVE_VERSION = 2
const SAVE_SLOTS = 3
const AUTO_SAVE_INTERVAL = 30.0  # segundos

var _auto_save_timer: float = 0.0
var _pending_auto_save: bool = false

signal save_completed(slot: int)
signal load_completed(slot: int)
signal save_failed(error: String)

# ============================================================================
# INICIALIZAÇÃO
# ============================================================================

func _ready() -> void:
	# Garantir diretório de saves
	DirAccess.make_dir_recursive_absolute("user://saves/")
	DirAccess.make_dir_recursive_absolute("user://cache/")

func _process(delta: float) -> void:
	if _pending_auto_save:
		_auto_save_timer += delta
		if _auto_save_timer >= AUTO_SAVE_INTERVAL:
			auto_save()
			_auto_save_timer = 0.0

# ============================================================================
# SAVE PRINCIPAL
# ============================================================================

func save_game(slot: int = 0) -> bool:
	var save_data = {
		"version": SAVE_VERSION,
		"timestamp": Time.get_unix_time_from_system(),
		"datetime": Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_system()),
		"game_manager": GameManager.to_dict(),
		# Outros managers podem ser adicionados aqui
	}
	
	var file_path = "user://saves/save_slot_%d.json" % slot
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	
	if not file:
		save_failed.emit("Não foi possível abrir arquivo para escrita: %s" % file_path)
		return false
	
	var json_str = JSON.stringify(save_data, "\t")
	file.store_string(json_str)
	file.close()
	
	save_completed.emit(slot)
	return true

func load_game(slot: int = 0) -> bool:
	var file_path = "user://saves/save_slot_%d.json" % slot
	
	if not FileAccess.file_exists(file_path):
		# Primeiro jogo - criar save vazio
		_create_new_game()
		return true
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		save_failed.emit("Não foi possível abrir arquivo para leitura: %s" % file_path)
		return false
	
	var json_str = file.get_as_text()
	file.close()
	
	var parse_result = JSON.parse_string(json_str)
	if parse_result.get("error") != OK:
		save_failed.emit("Erro ao parsear JSON: %s" % parse_result.get("error_string", "unknown"))
		return false
	
	var save_data = parse_result.get("result", {})
	
	# Verificar versão e migrar se necessário
	if save_data.get("version", 1) < SAVE_VERSION:
		save_data = _migrate_save(save_data)
	
	# Restaurar GameManager
	if save_data.has("game_manager"):
		GameManager.from_dict(save_data["game_manager"])
	
	load_completed.emit(slot)
	return true

func auto_save() -> void:
	if GameManager.current_state == GameManager.GameState.PLAYING:
		# Não auto-save durante gameplay ativo (pode causar lag)
		_pending_auto_save = true
		return
	
	_pending_auto_save = false
	save_game(0)  # Slot 0 = auto-save

func _create_new_game() -> void:
	GameManager.current_night = 1
	GameManager.faz_coins = 0
	GameManager.total_faz_coins_earned = 0
	GameManager.unlocked_skins = []
	GameManager.unlocked_cutscenes = []
	GameManager.unlocked_music = []
	GameManager.unlocked_extras = []
	GameManager.achievements_unlocked = {}
	GameManager.settings = GameManager.settings.duplicate()  # Reset para defaults
	save_game(0)

# ============================================================================
# MIGRAÇÃO DE SAVES
# ============================================================================

func _migrate_save(data: Dictionary) -> Dictionary:
	var old_version = data.get("version", 1)
	
	if old_version < 2:
		# Migração v1 -> v2: adicionar novos campos
		if not data.has("game_manager"):
			data["game_manager"] = {}
		data["game_manager"]["unlocked_extras"] = data["game_manager"].get("unlocked_extras", [])
		# ... outras migrações
	
	data["version"] = SAVE_VERSION
	return data

# ============================================================================
# GERENCIAMENTO DE SLOTS
# ============================================================================

func get_save_info(slot: int) -> Dictionary:
	var file_path = "user://saves/save_slot_%d.json" % slot
	
	if not FileAccess.file_exists(file_path):
		return {"empty": true}
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		return {"empty": true, "error": "read_failed"}
	
	var json_str = file.get_as_text()
	file.close()
	
	var parse_result = JSON.parse_string(json_str)
	if parse_result.get("error") != OK:
		return {"empty": true, "error": "parse_failed"}
	
	var save_data = parse_result.get("result", {})
	var gm = save_data.get("game_manager", {})
	
	return {
		"empty": false,
		"version": save_data.get("version", 1),
		"timestamp": save_data.get("timestamp", 0),
		"datetime": save_data.get("datetime", {}),
		"current_night": gm.get("current_night", 1),
		"faz_coins": gm.get("faz_coins", 0),
		"total_difficulty": gm.get("total_difficulty", 0),
		"unlocked_count": gm.get("unlocked_skins", []).size() + gm.get("unlocked_cutscenes", []).size(),
		"achievements_count": gm.get("achievements_unlocked", {}).size()
	}

func delete_save(slot: int) -> bool:
	var file_path = "user://saves/save_slot_%d.json" % slot
	if FileAccess.file_exists(file_path):
		return DirAccess.remove_absolute(file_path)
	return false

func copy_save(from_slot: int, to_slot: int) -> bool:
	var src = "user://saves/save_slot_%d.json" % from_slot
	var dst = "user://saves/save_slot_%d.json" % to_slot
	if FileAccess.file_exists(src):
		return DirAccess.copy_absolute(src, dst)
	return false

# ============================================================================
# BACKUP E RESTAURAÇÃO
# ============================================================================

func create_backup(slot: int = 0) -> String:
	var timestamp = Time.get_unix_time_from_system()
	var backup_path = "user://saves/backup_slot_%d_%d.json" % [slot, timestamp]
	var src = "user://saves/save_slot_%d.json" % slot
	
	if FileAccess.file_exists(src):
		DirAccess.copy_absolute(src, backup_path)
		return backup_path
	return ""

func restore_backup(backup_path: String, slot: int = 0) -> bool:
	if FileAccess.file_exists(backup_path):
		var dst = "user://saves/save_slot_%d.json" % slot
		return DirAccess.copy_absolute(backup_path, dst)
	return false

func list_backups(slot: int = 0) -> Array[String]:
	var dir = DirAccess.open("user://saves/")
	if not dir:
		return []
	
	var backups = []
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if file_name.begins_with("backup_slot_%d_" % slot) and file_name.ends_with(".json"):
			backups.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	
	backups.sort_custom(self, "_sort_backups_desc")
	return backups

func _sort_backups_desc(a: String, b: String) -> int:
	# Ordenar por timestamp decrescente (mais recente primeiro)
	var ta = int(a.split("_")[-1].replace(".json", ""))
	var tb = int(b.split("_")[-1].replace(".json", ""))
	return tb - ta

# ============================================================================
# EXPORTAÇÃO/IMPORTAÇÃO (PARA TRANSFERÊNCIA ENTRE DISPOSITIVOS)
# ============================================================================

func export_save(slot: int = 0) -> String:
	var file_path = "user://saves/save_slot_%d.json" % slot
	if FileAccess.file_exists(file_path):
		var file = FileAccess.open(file_path, FileAccess.READ)
		var content = file.get_as_text()
		file.close()
		return content
	return ""

func import_save(json_string: String, slot: int = 0) -> bool:
	var parse_result = JSON.parse_string(json_string)
	if parse_result.get("error") != OK:
		return false
	
	var file_path = "user://saves/save_slot_%d.json" % slot
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if not file:
		return false
	
	file.store_string(json_string)
	file.close()
	return true