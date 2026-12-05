extends RefCounted

## Foxy - IA Específica (Única)
## Padrão: Pirate Cove -> Corre para porta esquerda se não observado

class_name FoxyAI

# Estados internos do Foxy
const STATE_IN_COVE = "in_cove"
const STATE_PEEKING = "peeking"
const STATE_RUNNING = "running"
const STATE_AT_DOOR = "at_door"

@staticmethod
func make_decision(instance: AnimatronicInstance, office: OfficeSystems, cameras: CameraSystem) -> void:
	var data = instance.data
	var rng = instance.rng
	var loc = instance.current_location
	
	# Estado interno salvo nos metadados da instância
	var foxy_state = instance.data.ai_params.get("foxy_state", STATE_IN_COVE)
	var peek_count = instance.data.ai_params.get("foxy_peek_count", 0)
	
	match foxy_state:
		STATE_IN_COVE:
			# Foxy fica no Pirate Cove, espreita às vezes
			if rng.random_bool(0.05 * instance.difficulty / 20.0):
				instance.data.ai_params["foxy_state"] = STATE_PEEKING
				instance.data.ai_params["foxy_peek_count"] = 0
				instance.current_location = "cam_3_peek"
				cameras.set_animatronic_at_camera(instance.character_id, "cam_3_peek")
				AudioManager.play_sfx("foxy_peek")
				instance.next_decision_time = rng.randf_range(1.0, 3.0)
			else:
				instance.next_decision_time = rng.randf_range(5.0, 15.0)
		
		STATE_PEEKING:
			# Espreita algumas vezes antes de decidir correr
			peek_count += 1
			instance.data.ai_params["foxy_peek_count"] = peek_count
			
			# Verificar se jogador está olhando para Pirate Cove (cam_3)
			var being_watched = cameras.get_current_camera() == "cam_3" or cameras.get_current_camera() == "cam_3_peek"
			
			if being_watched:
				# Se observado, volta para cove
				instance.data.ai_params["foxy_state"] = STATE_IN_COVE
				instance.current_location = "pirate_cove"
				cameras.set_animatronic_at_camera(instance.character_id, "pirate_cove")
				instance.next_decision_time = rng.randf_range(10.0, 20.0)
			elif peek_count >= 3:
				# Decide correr
				instance.data.ai_params["foxy_state"] = STATE_RUNNING
				instance.current_location = "west_hall"
				instance.state = AnimatronicManager.AnimatronicState.MOVING
				AnimatronicManager.animatronic_moved.emit(instance.character_id, "pirate_cove", "west_hall")
				AudioManager.play_sfx("foxy_run", Vector2(-600, 0))
				instance.next_decision_time = rng.randf_range(3.0, 6.0) / (instance.difficulty / 10.0 + 0.5)
			else:
				# Continua espreitando
				instance.next_decision_time = rng.randf_range(1.0, 2.0)
		
		STATE_RUNNING:
			# Correndo pelo West Hall
			if loc == "west_hall":
				instance.current_location = "door_left"
				instance.state = AnimatronicManager.AnimatronicState.MOVING
				AnimatronicManager.animatronic_moved.emit(instance.character_id, "west_hall", "door_left")
				instance.data.ai_params["foxy_state"] = STATE_AT_DOOR
				instance.next_decision_time = rng.randf_range(0.5, 1.5)
		
		STATE_AT_DOOR:
			# Na porta esquerda
			if loc == "door_left":
				instance.times_attacked += 1
				var blocked = office.is_door_closed(0)
				
				if blocked:
					instance.state = AnimatronicManager.AnimatronicState.AT_DOOR_LEFT
					instance.next_decision_time = rng.randf_range(2.0, 5.0)
					instance.times_blocked += 1
					# Volta para cove após ser bloqueado
					instance.data.ai_params["foxy_state"] = STATE_IN_COVE
					instance.current_location = "pirate_cove"
					cameras.set_animatronic_at_camera(instance.character_id, "pirate_cove")
				else:
					instance.state = AnimatronicManager.AnimatronicState.JUMPSCARING
					instance.jumpscare_triggered = true
					AnimatronicManager.animatronic_jumpscare.emit(instance.character_id)
		
		_:
			instance.data.ai_params["foxy_state"] = STATE_IN_COVE

@staticmethod
func get_power_out_reaction() -> String:
	return "immediate_jumpscare"  # Foxy ataca instantaneamente no power out

@staticmethod
func get_jumpscare_properties() -> Dictionary:
	return {
		"duration": 1.5,
		"shake_intensity": 1.5,
		"zoom": true,
		"sound": "foxy_jumpscare"
	}