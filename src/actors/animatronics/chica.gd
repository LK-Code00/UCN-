extends RefCounted

## Chica - IA Específica
## Padrão: Standard, porta direita, faz barulho na cozinha

class_name ChicaAI

@staticmethod
func make_decision(instance: AnimatronicInstance, office: OfficeSystems, cameras: CameraSystem) -> void:
	var data = instance.data
	var rng = instance.rng
	var loc = instance.current_location
	
	# Chica faz barulho de panelas na cozinha (cam_2)
	if loc == "cam_2" and rng.random_bool(0.15):
		AudioManager.play_sfx("chica_kitchen", Vector2(0, 0), -10.0)
	
	if loc == "door_left" or loc == "door_right":
		instance.times_attacked += 1
		var side = 0 if loc == "door_left" else 1
		var blocked = office.is_door_closed(side)
		
		if blocked:
			instance.state = AnimatronicManager.AnimatronicState.AT_DOOR_LEFT if side == 0 else AnimatronicManager.AnimatronicState.AT_DOOR_RIGHT
			instance.next_decision_time = rng.randf_range(2.5, 6.0)
			instance.times_blocked += 1
		else:
			instance.state = AnimatronicManager.AnimatronicState.JUMPSCARING
			instance.jumpscare_triggered = true
			AnimatronicManager.animatronic_jumpscare.emit(instance.character_id)
		return
	
	var next_cam = _get_next_camera(instance)
	if next_cam:
		instance.current_location = next_cam
		instance.state = AnimatronicManager.AnimatronicState.MOVING
		instance.times_moved += 1
		cameras.set_animatronic_at_camera(instance.character_id, next_cam)
		AnimatronicManager.animatronic_moved.emit(instance.character_id, loc, next_cam)
	else:
		instance.current_location = "door_right"
		instance.state = AnimatronicManager.AnimatronicState.MOVING
		AnimatronicManager.animatronic_moved.emit(instance.character_id, loc, "door_right")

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
		"shake_intensity": 1.0,
		"zoom": true,
		"sound": "chica_jumpscare"
	}