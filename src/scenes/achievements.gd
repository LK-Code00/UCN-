extends Node2D

## Achievements - Tela de conquistas

@onready var _progress_bar: ProgressBar = $ProgressBar
@onready var _progress_label: Label = $ProgressLabel
@onready var _list: VBoxContainer = $ScrollContainer/AchievementsList
@onready var _btn_back: TextureButton = $BottomBar/BtnBack

var _achievements_data: Array[Dictionary] = []

func _ready() -> void:
	_setup_buttons()
	_load_achievements()
	_populate_list()
	_update_progress()
	InputManager.show_buttons(true)

func _setup_buttons() -> void:
	_btn_back.pressed.connect(_on_back_pressed)

func _load_achievements() -> void:
	var resource = ResourceLoader.load("res://assets/data/achievements.tres")
	if resource:
		_achievements_data = resource.get_achievements()
	else:
		_create_default_achievements()

func _create_default_achievements() -> void:
	_achievements_data = [
		# Noites
		{"id": "survive_night_1", "name": "Night 1 Survivor", "desc": "Complete Night 1", "category": "nights", "reward": 100, "hidden": false},
		{"id": "survive_night_2", "name": "Night 2 Survivor", "desc": "Complete Night 2", "category": "nights", "reward": 200, "hidden": false},
		{"id": "survive_night_3", "name": "Night 3 Survivor", "desc": "Complete Night 3", "category": "nights", "reward": 300, "hidden": false},
		{"id": "survive_night_4", "name": "Night 4 Survivor", "desc": "Complete Night 4", "category": "nights", "reward": 400, "hidden": false},
		{"id": "survive_night_5", "name": "Night 5 Survivor", "desc": "Complete Night 5", "category": "nights", "reward": 500, "hidden": false},
		{"id": "survive_night_6", "name": "Night 6 Survivor", "desc": "Complete Night 6", "category": "nights", "reward": 750, "hidden": false},
		{"id": "survive_night_7", "name": "Night 7 Survivor", "desc": "Complete Night 7", "category": "nights", "reward": 1000, "hidden": false},
		
		# Dificuldade
		{"id": "beat_10_20", "name": "10/20 Mode", "desc": "Beat 10/20 Mode", "category": "difficulty", "reward": 2000, "hidden": false},
		{"id": "beat_all_20", "name": "50/20 Mode", "desc": "Beat All 20 Mode (50/20)", "category": "difficulty", "reward": 10000, "hidden": false},
		
		# Personagens específicos
		{"id": "defeat_freddy_20", "name": "Freddy's Nightmare", "desc": "Survive Freddy at 20", "category": "chars", "reward": 500, "hidden": false},
		{"id": "defeat_foxy_20", "name": "Foxy's Fury", "desc": "Survive Foxy at 20", "category": "chars", "reward": 500, "hidden": false},
		{"id": "defeat_puppet_20", "name": "Puppet Master", "desc": "Survive Puppet at 20", "category": "chars", "reward": 500, "hidden": false},
		{"id": "defeat_springtrap_20", "name": "Springtrap's Return", "desc": "Survive Springtrap at 20", "category": "chars", "reward": 500, "hidden": false},
		
		# Secrets
		{"id": "golden_freddy", "name": "It's Me", "desc": "Encounter Golden Freddy", "category": "secrets", "reward": 1000, "hidden": true},
		{"id": "omc_meeting", "name": "Old Friend", "desc": "Meet Old Man Consequences", "category": "secrets", "reward": 2000, "hidden": true},
		{"id": "happy_frog", "name": "Happy Frog", "desc": "Find Happy Frog easter egg", "category": "secrets", "reward": 500, "hidden": true},
		
		# Colecionáveis
		{"id": "buy_all_skins", "name": "Interior Designer", "desc": "Buy all office skins", "category": "collection", "reward": 1000, "hidden": false},
		{"id": "unlock_all_cutscenes", "name": "Movie Buff", "desc": "Unlock all cutscenes", "category": "collection", "reward": 1000, "hidden": false},
		{"id": "unlock_all_music", "name": "Audiophile", "desc": "Unlock all music tracks", "category": "collection", "reward": 1000, "hidden": false},
		{"id": "max_fazcoins", "name": "Fazbear Tycoon", "desc": "Accumulate 50,000 Faz-Coins", "category": "collection", "reward": 5000, "hidden": false},
	]

func _populate_list() -> void:
	for child in _list.get_children():
		child.queue_free()
	
	var profile = GameManager.to_dict()
	var unlocked = profile.get("achievements_unlocked", {})
	
	# Agrupar por categoria
	var categories = {}
	for ach in _achievements_data:
		var cat = ach.category
		if not categories.has(cat):
			categories[cat] = []
		categories[cat].append(ach)
	
	# Ordem das categorias
	var cat_order = ["nights", "difficulty", "chars", "secrets", "collection"]
	var cat_names = {
		"nights": "NIGHTS",
		"difficulty": "DIFFICULTY",
		"chars": "CHARACTERS",
		"secrets": "SECRETS",
		"collection": "COLLECTION"
	}
	
	for cat in cat_order:
		if not categories.has(cat):
			continue
		
		# Category header
		var header = Label.new()
		header.text = cat_names.get(cat, cat.upper())
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		header.theme_override_font_sizes.font_size = 24
		header.add_theme_color_override("font_color", Color(1, 1, 0, 1))
		header.custom_minimum_size = Vector2(0, 40)
		_list.add_child(header)
		
		for ach in categories[cat]:
			var widget = _create_achievement_widget(ach, unlocked)
			_list.add_child(widget)

func _create_achievement_widget(ach: Dictionary, unlocked: Dictionary) -> Control:
	var container = HBoxContainer.new()
	container.custom_minimum_size = Vector2(0, 80)
	
	var is_unlocked = unlocked.has(ach.id)
	
	# Icon
	var icon = TextureRect.new()
	icon.custom_minimum_size = Vector2(64, 64)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if is_unlocked:
		icon.texture = ResourceLoader.load("res://assets/sprites/ui/ach_unlocked.png")
		icon.modulate = Color(1, 1, 1, 1)
	else:
		icon.texture = ResourceLoader.load("res://assets/sprites/ui/ach_locked.png")
		icon.modulate = Color(0.5, 0.5, 0.5, 1)
	container.add_child(icon)
	
	# Info
	var info = VBoxContainer.new()
	
	var name_label = Label.new()
	name_label.text = ach.name if is_unlocked else "???"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.theme_override_font_sizes.font_size = 20
	if is_unlocked:
		name_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	else:
		name_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6, 1))
	info.add_child(name_label)
	
	var desc_label = Label.new()
	desc_label.text = ach.desc if is_unlocked or not ach.hidden else "Hidden Achievement"
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	desc_label.theme_override_font_sizes.font_size = 14
	desc_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8, 1))
	info.add_child(desc_label)
	
	var reward_label = Label.new()
	reward_label.text = "Reward: %d Faz-Coins" % ach.reward
	reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	reward_label.theme_override_font_sizes.font_size = 14
	reward_label.add_theme_color_override("font_color", Color(1, 1, 0, 1))
	info.add_child(reward_label)
	
	container.add_child(info)
	
	# Spacer
	var spacer = Control.new()
	container.add_child(spacer)
	
	# Status
	var status_label = Label.new()
	if is_unlocked:
		status_label.text = "UNLOCKED"
		status_label.add_theme_color_override("font_color", Color(0, 1, 0, 1))
	else:
		status_label.text = "LOCKED"
		status_label.add_theme_color_override("font_color", Color(1, 0.3, 0.3, 1))
	status_label.custom_minimum_size = Vector2(120, 0)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.theme_override_font_sizes.font_size = 16
	container.add_child(status_label)
	
	return container

func _update_progress() -> void:
	var profile = GameManager.to_dict()
	var unlocked = profile.get("achievements_unlocked", {})
	var total = _achievements_data.size()
	var unlocked_count = 0
	
	for ach in _achievements_data:
		if unlocked.has(ach.id):
			unlocked_count += 1
	
	_progress_bar.max_value = total
	_progress_bar.value = unlocked_count
	_progress_label.text = "%d/%d Unlocked" % [unlocked_count, total]

func _on_back_pressed() -> void:
	GameManager.change_state(GameManager.GameState.MAIN_MENU)