extends Resource

## ShopData - Dados da loja

class_name ShopData

var office_skins: Array[Dictionary] = []
var char_skins: Array[Dictionary] = []
var cutscenes: Array[Dictionary] = []
var music: Array[Dictionary] = []
var extras: Array[Dictionary] = []

func get_all_items() -> Array[Dictionary]:
	var all = []
	all.append_array(office_skins)
	all.append_array(char_skins)
	all.append_array(cutscenes)
	all.append_array(music)
	all.append_array(extras)
	return all

func get_item_by_id(id: String) -> Dictionary:
	for item in get_all_items():
		if item.id == id:
			return item
	return {}

func get_items_by_category(category: String) -> Array[Dictionary]:
	match category:
		"office_skins": return office_skins
		"char_skins": return char_skins
		"cutscenes": return cutscenes
		"music": return music
		"extras": return extras
		_: return []

func to_dict() -> Dictionary:
	return {
		"office_skins": office_skins,
		"char_skins": char_skins,
		"cutscenes": cutscenes,
		"music": music,
		"extras": extras
	}

static func from_dict(data: Dictionary) -> ShopData:
	var sd = ShopData.new()
	sd.office_skins = data.get("office_skins", [])
	sd.char_skins = data.get("char_skins", [])
	sd.cutscenes = data.get("cutscenes", [])
	sd.music = data.get("music", [])
	sd.extras = data.get("extras", [])
	return sd