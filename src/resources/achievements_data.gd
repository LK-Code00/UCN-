extends Resource

## AchievementsData - Dados das conquistas

class_name AchievementsData

var achievements: Array[Dictionary] = []

func get_all() -> Array[Dictionary]:
	return achievements.duplicate()

func get_by_id(id: String) -> Dictionary:
	for ach in achievements:
		if ach.id == id:
			return ach
	return {}

func get_by_category(category: String) -> Array[Dictionary]:
	var result = []
	for ach in achievements:
		if ach.category == category:
			result.append(ach)
	return result

func get_categories() -> Array[String]:
	var cats = []
	for ach in achievements:
		if ach.category not in cats:
			cats.append(ach.category)
	return cats

func get_hidden() -> Array[Dictionary]:
	var result = []
	for ach in achievements:
		if ach.hidden:
			result.append(ach)
	return result

func to_dict() -> Dictionary:
	return {"achievements": achievements}

static func from_dict(data: Dictionary) -> AchievementsData:
	var ad = AchievementsData.new()
	ad.achievements = data.get("achievements", [])
	return ad