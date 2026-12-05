extends Resource

## CameraMaps - Dados dos mapas de câmera

class_name CameraMaps

var _maps: Dictionary = {}

func add_map(camera_id: String, name: String, texture_path: String, positions: Dictionary = {}) -> void:
	_maps[camera_id] = {
		"name": name,
		"texture": texture_path,
		"positions": positions
	}

func get_maps() -> Dictionary:
	return _maps.duplicate()

func get_map(camera_id: String) -> Dictionary:
	return _maps.get(camera_id, {})

func has_map(camera_id: String) -> bool:
	return _maps.has(camera_id)

# ============================================================================
# MAPAS PADRÃO UCN
# ============================================================================

func create_default_maps() -> void:
	# Cam 1 - Show Stage
	add_map("cam_1", "Show Stage", "res://assets/sprites/cameras/cam_1.png", {
		"freddy": Vector2(400, 300),
		"bonnie": Vector2(600, 300),
		"chica": Vector2(800, 300),
	})
	
	# Cam 2 - Dining Area
	add_map("cam_2", "Dining Area", "res://assets/sprites/cameras/cam_2.png", {
		"bonnie": Vector2(500, 350),
		"chica": Vector2(700, 350),
	})
	
	# Cam 3 - Pirate Cove
	add_map("cam_3", "Pirate Cove", "res://assets/sprites/cameras/cam_3.png", {
		"foxy": Vector2(640, 360),
	})
	
	# Cam 4 - West Hall
	add_map("cam_4", "West Hall", "res://assets/sprites/cameras/cam_4.png", {
		"freddy": Vector2(300, 360),
		"bonnie": Vector2(500, 360),
	})
	
	# Cam 5 - West Hall Corner
	add_map("cam_5", "West Hall Corner", "res://assets/sprites/cameras/cam_5.png", {
		"freddy": Vector2(400, 360),
		"bonnie": Vector2(600, 360),
	})
	
	# Cam 6 - East Hall
	add_map("cam_6", "East Hall", "res://assets/sprites/cameras/cam_6.png", {
		"chica": Vector2(700, 360),
		"foxy": Vector2(900, 360),
	})
	
	# Cam 7 - East Hall Corner
	add_map("cam_7", "East Hall Corner", "res://assets/sprites/cameras/cam_7.png", {
		"chica": Vector2(600, 360),
	})
	
	# Cam 8 - Office
	add_map("cam_8", "Office", "res://assets/sprites/cameras/cam_8.png", {})
	
	# Cam 9 - Parts/Service
	add_map("cam_9", "Parts/Service", "res://assets/sprites/cameras/cam_9.png", {
		"withered_freddy": Vector2(400, 300),
		"withered_bonnie": Vector2(600, 300),
		"withered_chica": Vector2(800, 300),
		"withered_foxy": Vector2(500, 500),
	})
	
	# Cam 10 - Ventilation
	add_map("cam_10", "Ventilation", "res://assets/sprites/cameras/cam_10.png", {
		"balloon_boy": Vector2(640, 360),
		"mangle": Vector2(800, 360),
	})

# ============================================================================
# SERIALIZAÇÃO
# ============================================================================

func to_dict() -> Dictionary:
	return {"maps": _maps}

static func from_dict(data: Dictionary) -> CameraMaps:
	var cm = CameraMaps.new()
	cm._maps = data.get("maps", {})
	return cm