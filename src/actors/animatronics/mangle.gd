extends RefCounted

## Mangle - IA Específica
## Vem pelo teto/duto direito, faz ruído de estática no rádio

class_name MangleAI

@staticmethod
func make_decision(instance: AnimatronicInstance, office: OfficeSystems, cameras: CameraSystem) -> void:
	var data = instance.data
	var rng = instance.rng
	var loc = instance.current_location
	
	# Mangle emite estática no rádio quando perto
	if loc == "vent_right" or loc == "duct_right" or loc == "door_right":
		var intensity = 1.0
		if loc == "door_right":
			intensity = 2.0
		cameras.set_static_intensity(intensity * 0.3)
		AudioManager.play_sfx("mangle_static", Vector2(400, 0), -10.0)
	
	if loc == "door_right" or loc == "duct_right":
		instance.times_attacked += 1
		var sealed = office.is_duct_sealed(1) if office.has_method("is_duct_sealed") else false
		var door_closed = office.is_door_closed(1)
		
		# Mangle entra pelo duto direito, porta não bloqueia (vem do teto)
		if sealed:
			instance.state = AnimatronicManager.AnimatronicState.AT_DUCT_RIGHT
			instance.next_decision_time = rng.randf_range(2.0, 6.0)
			instance.times_blocked += 1
			# Tenta porta direita se duto selado
			if not door_closed:
				instance.current_location = "door_right"
		elif not door_closed:
			instance.current_location = "door_right"
			instance.state = AnimatronicManager.AnimatronicState.MOVING
			AnimatronicManager.animatronic_moved.emit(instance.character_id, loc, "door_right")
		else:
			# Porta fechada mas duto aberto - Mangle vem pelo teto
			instance.state = AnimatronicManager.AnimatronicState.AT_DUCT_RIGHT
			instance.next_decision_time = rng.randf_range(3.0, 7.0)
		return
	
	# Se na porta direita
	if loc == "door_right":
		instance.times_attacked += 1
		var blocked = office.is_door_closed(1)
		
		if blocked:
			instance.state = AnimatronicManager.AnimatronicState.AT_DOOR_RIGHT
			instance.next_decision_time = rng.randf_range(2.0, 5.0)
			instance.times_blocked += 1
		else:
			instance.state = AnimatronicManager.AnimatronicState.JUMPSCARING
			instance.jumpscare_triggered = true
			AnimatronicManager.animatronic_jumpscare.emit(instance.character_id)
		return
	
	# Movimento padrão: Kid's Cove -> Party Rooms -> Vents
	var next_cam = _get_next_camera(instance)
	if next_cam:
		instance.current_location = next_cam
		instance.state = AnimatronicManager.AnimatronicState.MOVING
		instance.times_moved += 1
		cameras.set_animatronic_at_camera(instance.character_id, next_cam)
		AnimatronicManager.animatronic_moved.emit(instance.character_id, loc, next_cam)
	else:
		instance.current_location = "vent_right"
		instance.state = AnimatronicManager.AnimatronicState.MOVING
		AnimatronicManager.animatronic_moved.emit(instance.character_id, loc, "vent_right")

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
		"duration": 2.5,
		"shake_intensity": 1.3,
		"zoom": true,
		"sound": "mangle_jumpscare"
	}