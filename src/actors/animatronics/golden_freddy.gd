extends RefCounted

## Golden Freddy - IA Específica (Condicional)
## Aparece apenas se condições específicas forem atendidas

class_name GoldenFreddyAI

# Condições de spawn (baseadas no UCN original)
# - Ambos Freddy e Golden Freddy em dificuldade > 0
# - Ou: Golden Freddy difficulty = 1, Freddy = 1 (Golden Freddy mode)
# - Ou: Câmera 2B (custom night)

@staticmethod
func should_spawn(instance: AnimatronicInstance, office: OfficeSystems, cameras: CameraSystem) -> bool:
	var data = instance.data
	var rng = instance.rng
	
	# Verificar se Freddy também está ativo
	var freddy_active = AnimatronicManager.get_animatronic_state("freddy") != AnimatronicManager.AnimatronicState.INACTIVE
	var freddy_diff = GameManager.get_character_difficulty("freddy")
	var gf_diff = instance.difficulty
	
	# Condição clássica: Freddy 1 + Golden Freddy 1
	if freddy_diff == 1 and gf_diff == 1 and freddy_active:
		return true
	
	# Condição: Câmera 2B (olhar por muito tempo)
	if cameras.get_current_camera() == "cam_2b":
		var time_looking = cameras.get_time_looking_at("cam_2b")
		if time_looking > 5.0 and rng.random_bool(0.1):
			return true
	
	# Condição aleatória rara em high difficulty
	if gf_diff >= 10 and rng.random_bool(0.001 * (gf_diff / 20.0)):
		return true
	
	return false

@staticmethod
func make_decision(instance: AnimatronicInstance, office: OfficeSystems, cameras: CameraSystem) -> void:
	var data = instance.data
	var rng = instance.rng
	var loc = instance.current_location
	
	# Golden Freddy não se move normalmente - aparece no escritório
	if loc == "office" or loc == "door_left" or loc == "door_right":
		# Já no escritório - jumpscare se jogador não fechar porta OU olhar para ele
		var player_looking = cameras.get_current_camera() == "office" or cameras.get_current_camera() == "cam_8"
		
		if player_looking:
			# Se jogador olha para ele, ele ataca (paradoxo)
			instance.state = AnimatronicManager.AnimatronicState.JUMPSCARING
			instance.jumpscare_triggered = true
			AnimatronicManager.animatronic_jumpscare.emit(instance.character_id)
		else:
			# Se não olha, fica lá (jumpscare timer)
			instance.next_decision_time = 1.0
		return
	
	# Verificar se deve spawnar
	if should_spawn(instance, office, cameras):
		instance.current_location = "office"
		instance.state = AnimatronicManager.AnimatronicState.MOVING
		AnimatronicManager.animatronic_moved.emit(instance.character_id, "spawn", "office")
		AudioManager.play_sfx("golden_freddy_spawn")
		instance.next_decision_time = 3.0  # Tempo para jogador reagir
	else:
		instance.next_decision_time = rng.randf_range(30.0, 60.0)

@staticmethod
func get_power_out_reaction() -> String:
	return "deactivate"

@staticmethod
func get_jumpscare_properties() -> Dictionary:
	return {
		"duration": 4.0,
		"shake_intensity": 2.0,
		"zoom": true,
		"sound": "golden_freddy_jumpscare",
		"crash_game": true  # Fecha o jogo no original
	}