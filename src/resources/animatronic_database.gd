extends Resource

## AnimatronicDatabase - Database de todos os animatrônicos

class_name AnimatronicDatabase

var _characters: Dictionary = {}  # {character_id: AnimatronicData}
var _character_order: Array[String] = []  # Ordem para UI

func add_character(data: AnimatronicData) -> void:
	if data.character_id == "":
		push_error("AnimatronicData sem character_id!")
		return
	
	_characters[data.character_id] = data
	if data.character_id not in _character_order:
		_character_order.append(data.character_id)

func remove_character(character_id: String) -> void:
	_characters.erase(character_id)
	_character_order.erase(character_id)

func get_character(character_id: String) -> AnimatronicData:
	return _characters.get(character_id)

func has_character(character_id: String) -> bool:
	return _characters.has(character_id)

func get_all_characters() -> Array[AnimatronicData]:
	var result = []
	for id in _character_order:
		if _characters.has(id):
			result.append(_characters[id])
	return result

func get_character_ids() -> Array[String]:
	return _character_order.duplicate()

func get_character_count() -> int:
	return _character_order.size()

func get_unlocked_characters(profile: Dictionary) -> Array[AnimatronicData]:
	var result = []
	for data in get_all_characters():
		if data.is_unlocked(profile):
			result.append(data)
	return result

func get_locked_characters(profile: Dictionary) -> Array[AnimatronicData]:
	var result = []
	for data in get_all_characters():
		if not data.is_unlocked(profile):
			result.append(data)
	return result

# ============================================================================
# SERIALIZAÇÃO
# ============================================================================

func to_dict() -> Dictionary:
	var data = {}
	for id, char in _characters:
		data[id] = char.to_dict()
	return {
		"characters": data,
		"order": _character_order
	}

static func from_dict(data: Dictionary) -> AnimatronicDatabase:
	var db = AnimatronicDatabase.new()
	var chars_data = data.get("characters", {})
	var order = data.get("order", [])
	
	for id in order:
		if chars_data.has(id):
			var char = AnimatronicData.from_dict(chars_data[id])
			db.add_character(char)
	
	return db