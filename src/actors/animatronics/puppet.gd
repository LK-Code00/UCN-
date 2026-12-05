extends RefCounted

## The Puppet (Marionette) - IA Específica
## Mecânica: Music Box - deve ser carregada ou ataca inevitavelmente

class_name PuppetAI

@staticmethod
func make_decision(instance: AnimatronicInstance, office: OfficeSystems, cameras: CameraSystem) -> void:
	var data = instance.data
	var rng = instance.rng
	var loc = instance.current_location
	
	# Verificar Music Box
	var music_box = office.get_music_box_progress()  # 0.0 a 1.0
	
	# Se Music Box acabou, Puppet ataca INEVITAVELMENTE
	if music_box <= 0.0:
		# Move diretamente para o escritório se não estiver lá
		if loc != "door_left" and loc != "door_right":
			instance.current_location = "door_left"
			instance.state = AnimatronicManager.AnimatronicState.MOVING
			AnimatronicManager.animatronic_moved.emit(instance.character_id, loc, "door_left")
			AudioManager.play_sfx("puppet_pop", Vector2(-400, 0))
			instance.next_decision_time = 0.5
		else:
			# Já na porta - JUMPSCARE GARANTIDO (porta não bloqueia Puppet com music box 0)
			instance.state = AnimatronicManager.AnimatronicState.JUMPSCARING
			instance.jumpscare_triggered = true
			AnimatronicManager.animatronic_jumpscare.emit(instance.character_id)
		return
	
	# Music Box > 0: Comportamento normal (mais passivo)
	# Puppet fica no Prize Corner (cam_9) a maior parte do tempo
	if loc == "prize_corner" or loc == "cam_9":
		# Ocasionalmente move para câmeras adjacentes
		if rng.random_bool(0.02):
			var next = _choose_random_adjacent(instance)
			if next:
				instance.current_location = next
				instance.state = AnimatronicManager.AnimatronicState.MOVING
				cameras.set_animatronic_at_camera(instance.character_id, next)
				AnimatronicManager.animatronic_moved.emit(instance.character_id, loc, next)
		instance.next_decision_time = rng.randf_range(10.0, 30.0)
		return
	
	# Se saiu do Prize Corner, tende a voltar
	if loc != "prize_corner" and loc != "door_left" and loc != "door_right":
		if rng.random_bool(0.3):
			instance.current_location = "prize_corner"
			instance.state = AnimatronicManager.AnimatronicState.MOVING
			cameras.set_animatronic_at_camera(instance.character_id, "prize_corner")
			AnimatronicManager.animatronic_moved.emit(instance.character_id, loc, "prize_corner")
			instance.next_decision_time = rng.randf_range(5.0, 10.0)
			return
	
	# Se chegou na porta (raro com music box > 0)
	if loc == "door_left" or loc == "door_right":
		var side = 0 if loc == "door_left" else 1
		var blocked = office.is_door_closed(side)
		
		if blocked:
			instance.state = AnimatronicManager.AnimatronicState.AT_DOOR_LEFT if side == 0 else AnimatronicManager.AnimatronicState.AT_DOOR_RIGHT
			instance.next_decision_time = rng.randf_range(5.0, 15.0)
			# Volta para Prize Corner
			instance.current_location = "prize_corner"
			cameras.set_animatronic_at_camera(instance.character_id, "prize_corner")
			AnimatronicManager.animatronic_moved.emit(instance.character_id, loc, "prize_corner")
		else:
			instance.state = AnimatronicManager.AnimatronicState.JUMPSCARING
			instance.jumpscare_triggered = true
			AnimatronicManager.animatronic_jumpscare.emit(instance.character_id)
		return
	
	instance.next_decision_time = rng.randf_range(8.0, 20.0)

@staticmethod
func _choose_random_adjacent(instance: AnimatronicInstance) -> String:
	var current = instance.current_location
	var adjacents = {
		"prize_corner": ["cam_9", "cam_10"],
		"cam_9": ["prize_corner", "cam_10"],
		"cam_10": ["prize_corner", "cam_9"],
	}
	var options = adjacents.get(current, [])
	if options.is_empty():
		return ""
	return options[instance.rng.randi_range(0, options.size() - 1)]

@staticmethod
func get_power_out_reaction() -> String:
	return "deactivate"  # Puppet para no power out (music box para)

@staticmethod
func get_jumpscare_properties() -> Dictionary:
	return {
		"duration": 3.5,
		"shake_intensity": 1.0,
		"zoom": true,
		"sound": "puppet_jumpscare"
	}