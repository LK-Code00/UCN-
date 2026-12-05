extends Node2D

## Shop - Loja de skins, cutscenes, música e extras

@onready var _coins_label: Label = $CoinsDisplay/CoinsLabel
@onready var _category_tabs: TabContainer = $CategoryTabs
@onready var _office_skins_grid: GridContainer = $CategoryTabs/OfficeSkinsTab/OfficeSkinsGrid
@onready var _char_skins_grid: GridContainer = $CategoryTabs/CharSkinsTab/CharSkinsGrid
@onready var _cutscenes_list: VBoxContainer = $CategoryTabs/CutscenesTab/CutscenesList
@onready var _music_list: VBoxContainer = $CategoryTabs/MusicTab/MusicList
@onready var _extras_grid: GridContainer = $CategoryTabs/ExtrasTab/ExtrasGrid
@onready var _btn_back: TextureButton = $BottomBar/BtnBack

var _shop_data: Dictionary = {}
var _current_category: String = "office_skins"

func _ready() -> void:
	_setup_buttons()
	_load_shop_data()
	_refresh_coins()
	_populate_all_categories()
	InputManager.show_buttons(true)

func _setup_buttons() -> void:
	_btn_back.pressed.connect(_on_back_pressed)
	_category_tabs.tab_changed.connect(_on_tab_changed)

func _load_shop_data() -> void:
	# Carregar do resource
	var resource = ResourceLoader.load("res://assets/data/shop.tres")
	if resource:
		_shop_data = resource.get_data()
	else:
		_create_default_shop_data()

func _create_default_shop_data() -> void:
	_shop_data = {
		"office_skins": [
			{"id": "office_classic", "name": "Classic Office", "cost": 0, "unlocked": true, "preview": "res://assets/sprites/shop/office_classic.png"},
			{"id": "office_fnaf1", "name": "FNAF 1 Office", "cost": 500, "unlocked": false, "preview": "res://assets/sprites/shop/office_fnaf1.png"},
			{"id": "office_fnaf2", "name": "FNAF 2 Office", "cost": 750, "unlocked": false, "preview": "res://assets/sprites/shop/office_fnaf2.png"},
			{"id": "office_fnaf3", "name": "FNAF 3 Office", "cost": 1000, "unlocked": false, "preview": "res://assets/sprites/shop/office_fnaf3.png"},
			{"id": "office_sl", "name": "Sister Location", "cost": 1500, "unlocked": false, "preview": "res://assets/sprites/shop/office_sl.png"},
			{"id": "office_custom", "name": "Custom Night", "cost": 2000, "unlocked": false, "preview": "res://assets/sprites/shop/office_custom.png"},
		],
		"char_skins": [
			{"id": "freddy_golden", "name": "Golden Freddy", "character": "freddy", "cost": 1000, "unlocked": false, "preview": "res://assets/sprites/shop/freddy_golden.png"},
			{"id": "bonnie_toy", "name": "Toy Bonnie", "character": "bonnie", "cost": 800, "unlocked": false, "preview": "res://assets/sprites/shop/bonnie_toy.png"},
			{"id": "chica_withered", "name": "Withered Chica", "character": "chica", "cost": 1200, "unlocked": false, "preview": "res://assets/sprites/shop/chica_withered.png"},
		],
		"cutscenes": [
			{"id": "ending_normal", "name": "Normal Ending", "cost": 0, "unlocked": true, "preview": "res://assets/sprites/shop/ending_normal.png"},
			{"id": "ending_golden", "name": "Golden Freddy Ending", "cost": 2000, "unlocked": false, "preview": "res://assets/sprites/shop/ending_golden.png"},
			{"id": "ending_omc", "name": "Old Man Consequences", "cost": 3000, "unlocked": false, "preview": "res://assets/sprites/shop/ending_omc.png"},
		],
		"music": [
			{"id": "menu_theme", "name": "Menu Theme", "cost": 0, "unlocked": true, "preview": "res://assets/audio/music/menu_theme.ogg"},
			{"id": "office_ambience", "name": "Office Ambience", "cost": 500, "unlocked": false, "preview": "res://assets/audio/music/office_ambience.ogg"},
			{"id": "tension_1", "name": "Tension 1AM", "cost": 500, "unlocked": false, "preview": "res://assets/audio/music/tension_1.ogg"},
		],
		"extras": [
			{"id": "death_coin", "name": "Death Coin", "cost": 5000, "unlocked": false, "description": "Remove um animatrônico da noite", "preview": "res://assets/sprites/shop/death_coin.png"},
			{"id": "fazcoin_bonus", "name": "Faz-Coin Bonus", "cost": 2000, "unlocked": false, "description": "Dobra Faz-Coins por 3 noites", "preview": "res://assets/sprites/shop/fazcoin_bonus.png"},
		]
	}

func _refresh_coins() -> void:
	_coins_label.text = str(GameManager.faz_coins)

func _on_tab_changed(tab_index: int) -> void:
	var tabs = ["office_skins", "char_skins", "cutscenes", "music", "extras"]
	if tab_index >= 0 and tab_index < tabs.size():
		_current_category = tabs[tab_index]
		_populate_category(_current_category)

func _populate_all_categories() -> void:
	for cat in ["office_skins", "char_skins", "cutscenes", "music", "extras"]:
		_populate_category(cat)

func _populate_category(category: String) -> void:
	var grid = _get_grid_for_category(category)
	if not grid:
		return
	
	# Limpar grid
	for child in grid.get_children():
		child.queue_free()
	
	var items = _shop_data.get(category, [])
	var profile = GameManager.to_dict()
	
	for item in items:
		var widget = _create_shop_item(item, category, profile)
		grid.add_child(widget)

func _get_grid_for_category(category: String) -> GridContainer:
	match category:
		"office_skins": return _office_skins_grid
		"char_skins": return _char_skins_grid
		"extras": return _extras_grid
		"cutscenes": return null  # Usa VBoxContainer
		"music": return null
		_: return null

func _create_shop_item(item: Dictionary, category: String, profile: Dictionary) -> Control:
	var container = VBoxContainer.new()
	container.custom_minimum_size = Vector2(260, 260)
	
	# Preview image
	var preview = TextureRect.new()
	preview.custom_minimum_size = Vector2(240, 180)
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var tex = ResourceLoader.load(item.preview)
	if tex:
		preview.texture = tex
	container.add_child(preview)
	
	# Name
	var name_label = Label.new()
	name_label.text = item.name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.theme_override_font_sizes.font_size = 18
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(name_label)
	
	# Cost / Unlocked status
	var cost_hbox = HBoxContainer.new()
	cost_hbox.alignment = HBoxContainer.ALIGNMENT_CENTER
	
	var coin_icon = TextureRect.new()
	coin_icon.texture = ResourceLoader.load("res://assets/sprites/ui/fazcoin.png")
	coin_icon.custom_minimum_size = Vector2(24, 24)
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cost_hbox.add_child(coin_icon)
	
	var cost_label = Label.new()
	var unlocked = item.unlocked or item.id in profile.get("unlocked_skins", []) or item.id in profile.get("unlocked_cutscenes", [])
	
	if unlocked:
		cost_label.text = "OWNED"
		cost_label.add_theme_color_override("font_color", Color(0, 1, 0, 1))
	else:
		cost_label.text = str(item.cost)
		cost_label.add_theme_color_override("font_color", Color(1, 1, 0, 1))
	
	cost_label.theme_override_font_sizes.font_size = 20
	cost_hbox.add_child(cost_label)
	container.add_child(cost_hbox)
	
	# Buy button
	if not unlocked:
		var btn = TextureButton.new()
		btn.text = "BUY"
		btn.custom_minimum_size = Vector2(120, 40)
		btn.theme_override_font_sizes.font_size = 18
		btn.disabled = GameManager.faz_coins < item.cost
		btn.pressed.connect(_on_buy_pressed.bind(item, category, btn, cost_label))
		container.add_child(btn)
	else:
		var equip_btn = TextureButton.new()
		equip_btn.text = "EQUIP"
		equip_btn.custom_minimum_size = Vector2(120, 40)
		equip_btn.theme_override_font_sizes.font_size = 18
		equip_btn.pressed.connect(_on_equip_pressed.bind(item, category))
		container.add_child(equip_btn)
	
	return container

func _on_buy_pressed(item: Dictionary, category: String, btn: TextureButton, cost_label: Label) -> void:
	if GameManager.spend_faz_coins(item.cost):
		# Desbloquear
		item.unlocked = true
		GameManager.unlock_skin(item.id)
		
		# Atualizar UI
		btn.queue_free()
		cost_label.text = "OWNED"
		cost_label.add_theme_color_override("font_color", Color(0, 1, 0, 1))
		
		var equip_btn = TextureButton.new()
		equip_btn.text = "EQUIP"
		equip_btn.custom_minimum_size = Vector2(120, 40)
		equip_btn.theme_override_font_sizes.font_size = 18
		equip_btn.pressed.connect(_on_equip_pressed.bind(item, category))
		btn.get_parent().add_child(equip_btn)
		
		_refresh_coins()
		AudioManager.play_sfx("shop_buy")
	else:
		AudioManager.play_sfx("shop_denied")

func _on_equip_pressed(item: Dictionary, category: String) -> void:
	# Aplicar skin/item
	match category:
		"office_skins":
			GameManager.set_setting("office_skin", item.id)
		"char_skins":
			GameManager.set_setting("char_skin_%s" % item.character, item.id)
		"cutscenes":
			GameManager.unlock_cutscene(item.id)
		"music":
			GameManager.unlock_music(item.id)
		"extras":
			GameManager.unlock_extra(item.id)
	
	AudioManager.play_sfx("shop_equip")
	_show_message("Equipado: %s" % item.name)

func _on_back_pressed() -> void:
	GameManager.change_state(GameManager.GameState.MAIN_MENU)

func _show_message(text: String) -> void:
	var popup = PopupPanel.new()
	popup.popup_centered(Vector2i(400, 100))
	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.theme_override_font_sizes.font_size = 20
	popup.add_child(label)
	get_tree().root.add_child(popup)
	
	var tween = create_tween()
	tween.tween_callback(popup.queue_free.bind()).set_delay(2.0)