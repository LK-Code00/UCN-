extends Node2D

## MainMenu - Menu principal do jogo

@onready var _btn_new_game: TextureButton = $MenuContainer/BtnNewGame
@onready var _btn_continue: TextureButton = $MenuContainer/BtnContinue
@onready var _btn_custom_night: TextureButton = $MenuContainer/BtnCustomNight
@onready var _btn_shop: TextureButton = $MenuContainer/BtnShop
@onready var _btn_achievements: TextureButton = $MenuContainer/BtnAchievements
@onready var _btn_options: TextureButton = $MenuContainer/BtnOptions
@onready var _btn_quit: TextureButton = $MenuContainer/BtnQuit

func _ready() -> void:
	_setup_buttons()
	_update_continue_button()
	AudioManager.play_music("menu_theme", fade_in=2.0)
	
	# Mostrar botões virtuais
	InputManager.show_buttons(true)

func _setup_buttons() -> void:
	_btn_new_game.pressed.connect(_on_new_game_pressed)
	_btn_continue.pressed.connect(_on_continue_pressed)
	_btn_custom_night.pressed.connect(_on_custom_night_pressed)
	_btn_shop.pressed.connect(_on_shop_pressed)
	_btn_achievements.pressed.connect(_on_achievements_pressed)
	_btn_options.pressed.connect(_on_options_pressed)
	_btn_quit.pressed.connect(_on_quit_pressed)
	
	# Navegação por teclado/gamepad
	_focus_first_button()

func _focus_first_button() -> void:
	_btn_new_game.grab_focus()

func _update_continue_button() -> void:
	var has_save = SaveSystem.get_save_info(0).get("empty", true) == false
	_btn_continue.disabled = not has_save
	if not has_save:
		_btn_continue.add_theme_color_override("font_disabled_color", Color(0.5, 0.5, 0.5, 0.5))

func _on_new_game_pressed() -> void:
	GameManager.current_night = 1
	GameManager.selected_characters.clear()
	GameManager.change_state(GameManager.GameState.CHARACTER_SELECT)

func _on_continue_pressed() -> void:
	if SaveSystem.load_game(0):
		GameManager.change_state(GameManager.GameState.PLAYING)

func _on_custom_night_pressed() -> void:
	GameManager.change_state(GameManager.GameState.CUSTOM_NIGHT_SETUP)

func _on_shop_pressed() -> void:
	GameManager.change_state(GameManager.GameState.SHOP)

func _on_achievements_pressed() -> void:
	GameManager.change_state(GameManager.GameState.ACHIEVEMENTS)

func _on_options_pressed() -> void:
	GameManager.change_state(GameManager.GameState.OPTIONS)

func _on_quit_pressed() -> void:
	if GameManager.get_setting("gameplay/confirm_quit"):
		_show_quit_confirmation()
	else:
		get_tree().quit()

func _show_quit_confirmation() -> void:
	var dialog = ConfirmationDialog.new()
	dialog.dialog_text = "Tem certeza que deseja sair?"
	dialog.ok_button_text = "Sim"
	dialog.cancel_button_text = "Não"
	dialog.confirmed.connect(get_tree().quit.bind())
	get_tree().root.add_child(dialog)
	dialog.popup_centered()

# Input handling para navegação
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE:
				_on_quit_pressed()
			KEY_ENTER, KEY_SPACE:
				if _btn_new_game.has_focus():
					_on_new_game_pressed()
				elif _btn_continue.has_focus():
					_on_continue_pressed()
				elif _btn_custom_night.has_focus():
					_on_custom_night_pressed()
				elif _btn_shop.has_focus():
					_on_shop_pressed()
				elif _btn_achievements.has_focus():
					_on_achievements_pressed()
				elif _btn_options.has_focus():
					_on_options_pressed()
				elif _btn_quit.has_focus():
					_on_quit_pressed()