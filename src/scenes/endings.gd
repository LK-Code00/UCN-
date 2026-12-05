extends Node2D

## Endings Gallery - Finais desbloqueados

@onready var _grid: GridContainer = $ScrollContainer/EndingsGrid
@onready var _btn_back: TextureButton = $BottomBar/BtnBack

var _endings_data: Array[Dictionary] = []

func _ready() -> void:
	_setup_buttons()
	_load_endings()
	_populate_grid()
	InputManager.show_buttons(true)

func _setup_buttons() -> void:
	_btn_back.pressed.connect(_on_back_pressed)

func _load_endings() -> void:
	var resource = ResourceLoader.load("res://assets/data/endings.tres")
	if resource:
		_endings_data = resource.get_endings()
	else:
		_create_default_endings()

func _create_default_endings() -> void:
	_endings_data = [
		{"id": "normal", "name": "Normal Ending", "desc": "Survive 5 nights", "unlock": "beat_night_5", "image": "res://assets/sprites/endings/normal.png", "video": "res://assets/video/ending_normal.mp4"},
		{"id": "golden_freddy", "name": "Golden Freddy Ending", "desc": "Complete Golden Freddy mode (1/9/8/7)", "unlock": "golden_freddy_mode", "image": "res://assets/sprites/endings/golden_freddy.png", "video": "res://assets/video/ending_golden.mp4"},
		{"id": "omc", "name": "Old Man Consequences", "desc": "Reach Old Man Consequences", "unlock": "reach_omc", "image": "res://assets/sprites/endings/omc.png", "video": "res://assets/video/ending_omc.mp4"},
		{"id": "happy_frog", "name": "Happy Frog", "desc": "Find the Happy Frog minigame", "unlock": "happy_frog", "image": "res://assets/sprites/endings/happy_frog.png", "video": ""},
		{"id": "mediocre", "name": "Mediocre Ending", "desc": "Complete all challenges", "unlock": "all_challenges", "image": "res://assets/sprites/endings/mediocre.png", "video": "res://assets/video/ending_mediocre.mp4"},
		{"id": "secret_1", "name": "???", "desc": "???", "unlock": "secret_1", "image": "res://assets/sprites/endings/secret_1.png", "video": "", "hidden": true},
		{"id": "secret_2", "name": "???", "desc": "???", "unlock": "secret_2", "image": "res://assets/sprites/endings/secret_2.png", "video": "", "hidden": true},
	]

func _populate_grid() -> void:
	for child in _grid.get_children():
		child.queue_free()
	
	var profile = GameManager.to_dict()
	var unlocked_cutscenes = profile.get("unlocked_cutscenes", [])
	
	for ending in _endings_data:
		var widget = _create_ending_widget(ending, unlocked_cutscenes)
		_grid.add_child(widget)

func _create_ending_widget(ending: Dictionary, unlocked: Array) -> Control:
	var container = VBoxContainer.new()
	container.custom_minimum_size = Vector2(360, 260)
	
	var is_unlocked = ending.id in unlocked or ending.unlock == "beat_night_5" and GameManager.current_night > 5
	var hidden = ending.get("hidden", false)
	
	# Preview image
	var preview = TextureRect.new()
	preview.custom_minimum_size = Vector2(320, 180)
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	
	if is_unlocked:
		var tex = ResourceLoader.load(ending.image)
		if tex:
			preview.texture = tex
	else:
		# Locked placeholder
		preview.texture = ResourceLoader.load("res://assets/sprites/ui/ending_locked.png")
		preview.modulate = Color(0.3, 0.3, 0.3, 1)
	
	container.add_child(preview)
	
	# Name
	var name_label = Label.new()
	if is_unlocked or not hidden:
		name_label.text = ending.name
	else:
		name_label.text = "???"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.theme_override_font_sizes.font_size = 20
	container.add_child(name_label)
	
	# Description
	var desc_label = Label.new()
	if is_unlocked:
		desc_label.text = ending.desc
	else:
		desc_label.text = "Locked" if not hidden else "???"
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_label.theme_override_font_sizes.font_size = 14
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(desc_label)
	
	# Buttons
	var btn_hbox = HBoxContainer.new()
	btn_hbox.alignment = HBoxContainer.ALIGNMENT_CENTER
	
	if is_unlocked and ending.video != "":
		var watch_btn = TextureButton.new()
		watch_btn.text = "WATCH"
		watch_btn.custom_minimum_size = Vector2(120, 40)
		watch_btn.theme_override_font_sizes.font_size = 16
		watch_btn.pressed.connect(_on_watch_pressed.bind(ending.video))
		btn_hbox.add_child(watch_btn)
	
	var replay_btn = TextureButton.new()
	replay_btn.text = is_unlocked and "REPLAY" or "LOCKED"
	replay_btn.custom_minimum_size = Vector2(120, 40)
	replay_btn.theme_override_font_sizes.font_size = 16
	replay_btn.disabled = not is_unlocked
	if is_unlocked:
		replay_btn.pressed.connect(_on_replay_pressed.bind(ending.id))
	btn_hbox.add_child(replay_btn)
	
	container.add_child(btn_hbox)
	
	return container

func _on_watch_pressed(video_path: String) -> void:
	# Abrir player de vídeo
	var video_player = VideoPlayer.new()
	video_player.stream = ResourceLoader.load(video_path)
	video_player.autoplay = true
	
	var popup = PopupPanel.new()
	popup.popup_centered(Vector2i(960, 540))
	popup.add_child(video_player)
	get_tree().root.add_child(popup)
	
	video_player.finished.connect(popup.queue_free.bind())

func _on_replay_pressed(ending_id: String) -> void:
	# Rejogar final (ir para cutscene)
	GameManager.change_state(GameManager.GameState.ENDING_CUTSCENE)
	# TODO: Passar ending_id para a cutscene

func _on_back_pressed() -> void:
	GameManager.change_state(GameManager.GameState.MAIN_MENU)