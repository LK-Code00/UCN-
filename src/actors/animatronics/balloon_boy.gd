extends RefCounted

## Balloon Boy - IA Específica
## Não mata, mas desliga luzes e ri

class_name BalloonBoyAI

@staticmethod
func make_decision(instance: AnimatronicInstance, office: AnimatronicManager, cameras: CameraSystem) -> void:
	var data = instance.data
	var rng = instance.rng
	var loc = instance.current_location
	
	# Balloon Boy segue caminho: Game Area -> Party Room -> Left Vent -> Office
	if loc == "door_left" or loc == "vent_left" or loc == "duct_left":
		instance.times_attacked += 1
		
		# Verificar se duto esquerdo está selado
		var sealed = office.is_duct_sealed(0) if office.has_method("is_duct_sealed") else false
		
		if sealed or loc == "door_left":
			instance.state = AnimatronicManager.AnimatronicState.AT_DUCT_LEFT
			instance.next_decision_time = rng.randf_range(3.0, 8.0)
			instance.times_blocked += 1
			
			# Se bloqueado na porta, desliga luzes
			if loc == "door_left":
				office.set_light_left(false)
				AudioManager.play_sfx("bb_laugh")
				instance.next_decision_time = rng.randf_range(5.0, 10.0)
				# Volta para vent
				instance.current_location = "vent_left"
		else:
			# Entra no escritório - NÃO MATA, mas desliga lanternas e fica
			instance.current_location = "office_bb"
			instance.state = AnimatronicManager.AnimatronicState.IDLE
			office.set_light_left(false)
			office.set_light_right(false)
			AudioManager.play_sfx("bb_laugh", Vector2(-300, 0))
			AudioManager.play_sfx("bb_hello", Vector2(-300, 0))
			instance.next_decision_time = rng.randf_range(15.0, 30.0)  # Fica um tempo
		return
	
	# Movimento padrão pelo caminho
	var next_cam = _get_next_camera(instance)
	if next_cam:
		instance.current_location = next_cam
		instance.state = AnimatronicManager.AnimatronicState.MOVING
		instance.times_moved += 1
		cameras.set_animatronic_at_camera(instance.character_id, next_cam)
		AnimatronicManager.animatronic_moved.emit(instance.character_id, loc, next_cam)
	else:
		# Fim do caminho -> duto esquerdo
		instance.current_location = "vent_left"
		instance.state = AnimatronicManager.AnimatronicState.MOVING
		AnimatronicManager.animatronic_moved.emit(instance.character_id, loc, "vent_left")

@staticmethod
func _get_next_camera(instance: AnimatronicInstance) -> String:
	var path = instance.data.camera_path
	var current = instance.current_location
	
	if path.is_empty():
		return ""
	
	var idx = path.find(current)
	if idx >= 0 and idx < path.size() - 1:
		return path[idx + 1]
	elif idx == path.size() - 1:
		return ""
	
	return path[0]

@staticmethod
func get_power_out_reaction() -> String:
	return "deactivate"  # BB não ataca no power out

@staticmethod
func get_jumpscare_properties() -> Dictionary:
	return {
		"duration": 0.0,  # Não tem jumpscare tradicional
		"shake_intensity": 0.0,
		"zoom": false,
		"sound": ""
	}