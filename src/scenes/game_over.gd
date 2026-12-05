extends Node2D

## GameOver - Tela de Game Over

@onready var _bg: ColorRect = $Background
@onready var _game_over_label: Label = $GameOverLabel
@onready var _animatronic_label: Label = $AnimatronicName
@onready var _night_label: Label = $NightInfo
@onready var _power_label: Label = $PowerInfo
@onready var _btn_retry: TextureButton = $BtnRetry
@onready var _btn_menu: TextureButton = $BtnMenu
@onready var _btn_char_select: TextureButton = $BtnCharacterSelect

var _last_animatronic: String = ""
var _power_out: bool = false

func _ready() -> void:
	_setup_buttons()
	_setup_info()
	_setup_animation()
	InputManager.show_buttons(true)

func _setup_buttons() -> void:
	_btn_retry.pressed.connect(_on_retry_pressed)
	_btn_menu.pressed.connect(_on_menu_pressed)
	_btn_char_select.pressed.connect(_on_char_select_pressed)

func _setup_info() -> void:
	_last_animatronic = GameManager.get_setting("last_jumpscare_animatronic", "Unknown")
	_power_out = GameManager.get_setting("last_power_out", false)
	
	_animatronic_label.text = _last_animatronic.upper() if _last_animatronic != "Unknown" else ""
	_night_label.text = "NIGHT %d  |  %s" % [
		GameManager.current_night,
		_power_out ? "POWER OUT" : "ATTACKED"
	]
	_power_label.text = "POWER: %.0f%%" % OfficeSystems.get_power()

func _setup_animation() -> void:
	# Fade in background
	_bg.modulate = Color(0, 0, 0, 0)
	var tween = create_tween()
	tween.tween_property(_bg, "modulate:a", 0.9, 0.5)
	
	# Scale animation no GAME OVER
	_game_over_label.scale = Vector2(3, 3)
	tween.tween_property(_game_over_label, "scale", Vector2(1, 1), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	# Shake screen
	tween.tween_callback(_shake_screen.bind())

func _shake_screen() -> void:
	var tween = create_tween()
	tween.set_loops(3)
	tween.tween_property(get_viewport(), "global_canvas_transform:origin:x", 10, 0.05)
	tween.tween_property(get_viewport(), "global_canvas_transform:origin:x", -10, 0.05)

func _on_retry_pressed() -> void:
	# Reiniciar mesma noite com mesma configuração
	GameManager.change_state(GameManager.GameState.PLAYING)

func _on_menu_pressed() -> void:
	GameManager.change_state(GameManager.GameState.MAIN_MENU)

func _on_char_select_pressed() -> void:
	GameManager.change_state(GameManager.GameState.CHARACTER_SELECT)