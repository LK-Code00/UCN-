extends Node2D

## CustomNightSetup - Configuração de Custom Night

@onready var _grid: GridContainer = $ScrollContainer/CharacterGrid
@onready var _total_label: Label = $TotalDifficulty
@onready var _preset_buttons: HBoxContainer = $BottomBar/PresetButtons
@onready var _btn_back: TextureButton = $ActionButtons/BtnBack
@onready var _btn_start: TextureButton = $ActionButtons/BtnStart

var _character_widgets: Dictionary = {}

func _ready() -> void:
	_setup_buttons()
	_populate_characters()
	_update_total()
	InputManager.show_buttons(true)

func _setup_buttons() -> void:
	for btn in _preset_buttons.get_children():
		if btn is TextureButton:
			btn.pressed.connect(_on_preset_pressed.bind(btn.text))
	
	_btn_back.pressed.connect(_on_back_pressed)
	_btn_start.pressed.connect(_on_start_pressed)

func _populate_characters() -> void:
	for child in _grid.get_children():
		child.queue_free()
	_character_widgets.clear()
	
	var db = AnimatronicManager.animatronic_database
	if not db:
		return
	
	var profile = GameManager.to_dict()
	var characters = db.get_all_characters()
	
	for data in characters:
		var widget = _create_character_widget(data, profile)
		_grid.add_child(widget)
		_character_widgets[data.character_id] = widget

func _create_character_widget(data: AnimatronicData, profile: Dictionary) -> Control:
	var container = VBoxContainer.new()
	container.custom_minimum_size = Vector2(200, 200)
	
	# Portrait
	var portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(180, 180)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var tex = ResourceLoader.load(data.sprite_idle) or ResourceLoader.load(data.sprite_camera)
	if tex:
		portrait.texture = tex
	container.add_child(portrait)
	
	# Name
	var name_label = Label.new()
	name_label.text = data.display_name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.theme_override_font_sizes.font_size = 16
	container.add_child(name_label)
	
	# Difficulty slider
	var slider_hbox = HBoxContainer.new()
	var diff_label = Label.new()
	diff_label.text = "0"
	diff_label.custom_minimum_size = Vector2(40, 30)
	diff_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diff_label.theme_override_font_sizes.font_size = 20
	slider_hbox.add_child(diff_label)
	
	var slider = HSlider.new()
	slider.min_value = 0
	slider.max_value = 20
	slider.step = 1
	slider.value = GameManager.get_character_difficulty(data.character_id)
	slider.custom_minimum_size = Vector2(160, 30)
	slider.value_changed.connect(_on_difficulty_changed.bind(data.character_id, diff_label))
	slider_hbox.add_child(slider)
	container.add_child(slider_hbox)
	
	# Locked overlay
	if not data.is_unlocked(profile):
		var lock = TextureRect.new()
		lock.texture = ResourceLoader.load("res://assets/sprites/ui/lock.png")
		lock.custom_minimum_size = Vector2(40, 40)
		lock.anchors_preset = Control.PRESET_FULL_RECT
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		container.add_child(lock)
		slider.disabled = true
	
	container.name = "Widget_%s" % data.character_id
	return container

func _on_difficulty_changed(character_id: String, value: float, label: Label) -> void:
	var diff = int(value)
	GameManager.set_character_difficulty(character_id, diff)
	label.text = str(diff)
	_update_total()

func _update_total() -> void:
	var total = GameManager.get_total_difficulty()
	var count = GameManager.get_active_character_count()
	_total_label.text = "Total Difficulty: %d/20 (%d active)" % [total, count]
	_btn_start.disabled = count == 0

func _on_preset_pressed(preset_name: String) -> void:
	var preset_map = {
		"GOLDEN FREDDY": "golden_freddy",
		"10/20 MODE": "10_20_mode",
		"ALL 20": "all_20",
		"RANDOM": "random",
		"CLEAR": "clear"
	}
	
	var preset_id = preset_map.get(preset_name, "")
	if preset_id == "clear":
		GameManager.selected_characters.clear()
	else:
		GameManager.apply_preset(preset_id)
	
	_refresh_widgets()
	_update_total()

func _refresh_widgets() -> void:
	for char_id, widget in _character_widgets:
		var slider_hbox = widget.get_node_or_null("HBoxContainer")
		if slider_hbox:
			var slider = slider_hbox.get_node_or_null("HSlider")
			var label = slider_hbox.get_node_or_null("Label")
			if slider:
				slider.value = GameManager.get_character_difficulty(char_id)
			if label:
				label.text = str(GameManager.get_character_difficulty(char_id))

func _on_back_pressed() -> void:
	GameManager.change_state(GameManager.GameState.MAIN_MENU)

func _on_start_pressed() -> void:
	if GameManager.get_active_character_count() == 0:
		_show_error("Selecione pelo menos um personagem!")
		return
	
	GameManager.change_state(GameManager.GameState.PLAYING)

func _show_error(message: String) -> void:
	var dialog = AcceptDialog.new()
	dialog.dialog_text = message
	dialog.ok_button_text = "OK"
	get_tree().root.add_child(dialog)
	dialog.popup_centered()