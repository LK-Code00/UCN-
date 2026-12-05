extends Resource

## EndingsData - Dados dos finais

class_name EndingsData

var endings: Array[Dictionary] = []

func get_all() -> Array[Dictionary]:
	return endings.duplicate()

func get_by_id(id: String) -> Dictionary:
	for e in endings:
		if e.id == id:
			return e
	return {}

func get_unlocked(profile: Dictionary) -> Array[Dictionary]:
	var unlocked = []
	var unlocked_cutscenes = profile.get("unlocked_cutscenes", [])
	var max_night = profile.get("max_night_beaten", 0)
	var achievements = profile.get("achievements_unlocked", {})
	
	for e in endings:
		var unlocked = false
		var cond = e.unlock_condition
		
		if cond.begins_with("beat_night:"):
			var night = int(cond.split(":")[1])
			if max_night >= night:
				unlocked = true
		elif cond.begins_with("preset:"):
			var preset = cond.split(":")[1]
			if preset in achievements:
				unlocked = true
		elif cond.begins_with("reach:"):
			var target = cond.split(":")[1]
			if target in unlocked_cutscenes:
				unlocked = true
		elif cond.begins_with("easter_egg:"):
			var egg = cond.split(":")[1]
			if egg in unlocked_cutscenes:
				unlocked = true
		elif cond.begins_with("achievement:"):
			var ach = cond.split(":")[1]
			if ach in achievements:
				unlocked = true
		elif cond.begins_with("secret:"):
			var sec = cond.split(":")[1]
			if sec in unlocked_cutscenes:
				unlocked = true
		
		if unlocked:
			unlocked.append(e)
	
	return unlocked

func get_locked(profile: Dictionary) -> Array[Dictionary]:
	var locked = []
	var unlocked = get_unlocked(profile)
	var unlocked_ids = []
	for e in unlocked:
		unlocked_ids.append(e.id)
	
	for e in endings:
		if e.id not in unlocked_ids:
			locked.append(e)
	return locked

func to_dict() -> Dictionary:
	return {"endings": endings}

static func from_dict(data: Dictionary) -> EndingsData:
	var ed = EndingsData.new()
	ed.endings = data.get("endings", [])
	return ed