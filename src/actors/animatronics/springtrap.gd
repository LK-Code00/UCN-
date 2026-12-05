extends RefCounted

## Springtrap - IA Específica (FNAF 3)
## Segue Audio Lure, mais rápido conforme dificuldade

class_name SpringtrapAI

@staticmethod
func make_decision(instance: AnimatronicInstance, office: OfficeSystems, cameras: CameraSystem) -> void:
	var data = instance.data
	var rng = instance.rng
	var loc = instance.current_location
	
	# Springtrap segue Audio Lure se ativo
	var lure_loc = office.get_audio_lure_location()
	
	if lure_loc != "" and lure_loc != loc:
		# Move em direção ao audio lure
		_move_towards_lure(instance, cameras, lure_loc)
		instance.next_decision_time = rng.randf_range(1.0, 3.0) / (instance.difficulty / 10.0 + 0.5)
		return
	
	# Se no duto/porta
	if loc == "door_left" or loc == "door_right" or loc == "vent_left" or loc == "vent_right":
		var is_left = "left" in loc
		var side = 0 if is_left else 1
		var is_vent = "vent" in loc or "duct" in loc
		
		if is_vent:
			var sealed = office.is_duct_sealed(side) if office.has_method("is_duct_sealed") else false
			if sealed:
				instance.state = AnimatronicManager.AnimatronicState.AT_DUCT_LEFT if is_left else AnimatronicManager.AnimatronicState.AT_DUCT_RIGHT
				instance.next_decision_time = rng.randf_range(2.0, 5.0)
				instance.times_blocked += 1
				# Tenta porta correspondente
				var door_loc = "door_left" if is_left else "door_right"
				if not office.is_door_closed(side):
					instance.current_location = door_loc
				return
		
		# Na porta
		var blocked = office.is_door_closed(side)
		if blocked:
			instance.state = AnimatronicManager.AnimatronicState.AT_DOOR_LEFT if is_left else AnimatronicManager.AnimatronicState.AT_DOOR_RIGHT
			instance.next_decision_time = rng.randf_range(1.5, 4.0)
			instance.times_blocked += 1
		else:
			instance.state = AnimatronicManager.AnimatronicState.JUMPSCARING
			instance.jumpscare_triggered = true
			AnimatronicManager.animatronic_jumpscare.emit(instance.character_id)
		return
	
	# Comportamento padrão: segue lure ou patrulha
	if lure_loc != "":
		_move_towards_lure(instance, cameras, lure_loc)
	else:
		var next_cam = _get_next_camera(instance)
		if next_cam:
			instance.current_location = next_cam
			instance.state = AnimatronicManager.AnimatronicState.MOVING
			instance.times_moved += 1
			cameras.set_animatronic_at_camera(instance.character_id, next_cam)
			AnimatronicManager.animatronic_moved.emit(instance.character_id, loc, next_cam)
		else:
			# Escolhe lado aleatório
			var side = "left" if rng.random_bool(0.5) else "right"
			instance.current_location = "vent_%s" % side
			instance.state = AnimatronicManager.AnimatronicState.MOVING
			AnimatronicManager.animatronic_moved.emit(instance.character_id, loc, "vent_%s" % side)
	
	# Velocidade baseada na dificuldade
	var speed_mod = 1.0 + (instance.difficulty / 20.0) * 1.5
	instance.next_decision_time = rng.randf_range(2.0, 6.0) / speed_mod

@staticmethod
func _move_towards_lure(instance: AnimatronicInstance, cameras: CameraSystem, lure_loc: String) -> void:
	var current = instance.current_location
	
	# Mapear localizações para caminho
	var path_map = {
		"cam_1": ["vent_left", "door_left"],
		"cam_2": ["vent_left", "door_left"],
		"cam_3": ["vent_left", "door_left"],
		"cam_4": ["vent_left", "door_left"],
		"cam_5": ["vent_left", "door_left"],
		"cam_6": ["vent_right", "door_right"],
		"cam_7": ["vent_right", "door_right"],
		"cam_8": ["vent_right", "door_right"],
		"cam_9": ["vent_right", "door_right"],
		"cam_10": ["vent_right", "door_right"],
	}
	
	var path = path_map.get(lure_loc, [])
	if path.is_empty():
		return
	
	# Encontrar próximo passo no caminho
	var idx = path.find(current)
	if idx >= 0 and idx < path.size() - 1:
		var next_step = path[idx + 1]
		instance.current_location = next_step
		instance.state = AnimatronicManager.AnimatronicState.MOVING
		AnimatronicManager.animatronic_moved.emit(instance.character_id, current, next_step)
	elif idx == -1:
		# Não está no caminho, vai para o primeiro
		instance.current_location = path[0]
		instance.state = AnimatronicManager.AnimatronicState.MOVING
		AnimatronicManager.animatronic_moved.emit(instance.character_id, current, path[0])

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
	return "immediate_jumpscare"

@staticmethod
func get_jumpscare_properties() -> Dictionary:
	return {
		"duration": 2.0,
		"shake_intensity": 1.5,
		"zoom": true,
		"sound": "springtrap_jumpscare"
	}