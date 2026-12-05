extends RefCounted

## Freddy Fazbear - IA Específica
## Padrão: Standard + ri antes de se mover

class_name FreddyAI

@staticmethod
func make_decision(instance: AnimatronicInstance, office: OfficeSystems, cameras: CameraSystem) -> void:
	var data = instance.data
	var rng = instance.rng
	var loc = instance.current_location
	
	# Freddy ri aleatoriamente (audio cue)
	if rng.random_bool(0.08):
		AudioManager.play_sfx("freddy_laugh", Vector2(-400, 0), -15.0)
	
	# Se já na porta, tentar ataque
	if loc == "door_left" or loc == "door_right":
		instance.times_attacked += 1
		var side = 0 if loc == "door_left" else 1
		var blocked = office.is_door_closed(side)
		
		if blocked:
			instance.state = AnimatronicManager.AnimatronicState.AT_DOOR_LEFT if side == 0 else AnimatronicManager.AnimatronicState.AT_DOOR_RIGHT
			instance.next_decision_time = rng.randf_range(3.0, 7.0)
			instance.times_blocked += 1
		else:
			instance.state = AnimatronicManager.AnimatronicState.JUMPSCARING
			instance.jumpscare_triggered = true
			AnimatronicManager.animatronic_jumpscare.emit(instance.character_id)
		return
	
	# Movimento padrão pelo caminho de câmeras
	var next_cam = _get_next_camera(instance)
	if next_cam:
		instance.current_location = next_cam
		instance.state = AnimatronicManager.AnimatronicState.MOVING
		instance.times_moved += 1
		cameras.set_animatronic_at_camera(instance.character_id, next_cam)
		AnimatronicManager.animatronic_moved.emit(instance.character_id, loc, next_cam)
	else:
		# Fim do caminho -> ir para porta esquerda (preferência do Freddy)
		instance.current_location = "door_left"
		instance.state = AnimatronicManager.AnimatronicState.MOVING
		AnimatronicManager.animatronic_moved.emit(instance.character_id, loc, "door_left")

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
		return ""  # Fim do caminho
	
	# Não está no caminho, voltar para o início
	return path[0]

@staticmethod
func get_power_out_reaction() -> String:
	return "move_to_office"  # Freddy vai para o escritório no power out

@staticmethod
func get_jumpscare_properties() -> Dictionary:
	return {
		"duration": 2.5,
		"shake_intensity": 1.2,
		"zoom": true,
		"sound": "freddy_jumpscare"
	}