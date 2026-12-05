extends CanvasLayer

## HUD - Interface do jogo (Energia, Hora, Noite, Dificuldade)

class_name HUD

# ============================================================================
# REFERÊNCIAS
# ============================================================================

@onready var _power_meter: ProgressBar = $PowerMeter
@onready var _power_label: Label = $PowerLabel
@onready var _hour_label: Label = $HourLabel
@onready var _night_label: Label = $NightLabel
@onready var _difficulty_label: Label = $DifficultyLabel
@onready var _warning_label: Label = $WarningLabel

# Efeitos visuais
@onready var _power_warning_tween: Tween = null
@onready var _critical_effect: ShaderMaterial = null

# ============================================================================
# INICIALIZAÇÃO
# ============================================================================

func _ready() -> void:
	_setup_connections()
	_update_all()

func _setup_connections() -> void:
	GameManager.game_state_changed.connect(_on_game_state_changed)
	GameManager.hour_changed.connect(_on_hour_changed)
	GameManager.night_started.connect(_on_night_started)
	GameManager.faz_coins_changed.connect(_on_coins_changed)
	OfficeSystems.power_changed.connect(_on_power_changed)
	OfficeSystems.power_out.connect(_on_power_out)

# ============================================================================
# ATUALIZAÇÕES
# ============================================================================

func _update_all() -> void:
	_update_power()
	_update_hour()
	_update_night()
	_update_difficulty()

func _update_power() -> void:
	var power = OfficeSystems.get_power()
	var drain = OfficeSystems.get_power_drain_rate()
	
	if _power_meter:
		_power_meter.value = power
	
	if _power_label:
		_power_label.text = "POWER: %.0f%%" % power
	
	# Avisos visuais
	if power <= 10.0:
		_show_critical_warning("CRITICAL POWER!")
		_pulse_power_meter(true)
	elif power <= 25.0:
		_show_warning("LOW POWER")
		_pulse_power_meter(true)
	else:
		_hide_warning()
		_pulse_power_meter(false)

func _update_hour() -> void:
	var hour = GameManager.current_hour
	var hour_names = ["12 AM", "1 AM", "2 AM", "3 AM", "4 AM", "5 AM", "6 AM"]
	var hour_text = hour_names[hour] if hour < hour_names.size() else "%d AM" % hour
	
	if _hour_label:
		_hour_label.text = hour_text
	
	# Cor baseada na hora (mais vermelho conforme passa)
	var progress = hour / 6.0
	if _hour_label:
		_hour_label.add_theme_color_override("font_color", Color(1.0, 1.0 - progress * 0.5, 0.0))

func _update_night() -> void:
	if _night_label:
		_night_label.text = "NIGHT %d" % GameManager.current_night

func _update_difficulty() -> void:
	if _difficulty_label:
		var total = GameManager.get_total_difficulty()
		var count = GameManager.get_active_character_count()
		_difficulty_label.text = "DIFFICULTY: %d/20 (%d active)" % [total, count]

func _show_warning(text: String) -> void:
	if _warning_label:
		_warning_label.text = text
		_warning_label.visible = true
		_warning_label.add_theme_color_override("font_color", Color(1, 1, 0, 1))

func _show_critical_warning(text: String) -> void:
	if _warning_label:
		_warning_label.text = text
		_warning_label.visible = true
		_warning_label.add_theme_color_override("font_color", Color(1, 0, 0, 1))
		
		# Piscar
		if not _power_warning_tween or not _power_warning_tween.is_running():
			_power_warning_tween = create_tween()
			_power_warning_tween.set_loops()
			_power_warning_tween.tween_property(_warning_label, "modulate:a", 0.3, 0.5)
			_power_warning_tween.tween_property(_warning_label, "modulate:a", 1.0, 0.5)

func _hide_warning() -> void:
	if _warning_label:
		_warning_label.visible = false
	if _power_warning_tween and _power_warning_tween.is_running():
		_power_warning_tween.kill()
		_power_warning_tween = null
	if _warning_label:
		_warning_label.modulate = Color(1, 1, 1, 1)

func _pulse_power_meter(enable: bool) -> void:
	if _power_meter:
		if enable:
			# Adicionar shader de pulso ou animar cor
			_power_meter.add_theme_color_override("fill_color", Color(1, 0.2, 0.2, 1))
		else:
			_power_meter.add_theme_color_override("fill_color", Color(0, 1, 0, 1))

# ============================================================================
# CALLBACKS
# ============================================================================

func _on_game_state_changed(new_state: int, old_state: int) -> void:
	match new_state:
		GameManager.GameState.PLAYING:
			visible = true
			_update_all()
		GameManager.GameState.GAME_OVER:
			_show_game_over()
		GameManager.GameState.MAIN_MENU:
			visible = false
		_:
			pass

func _on_hour_changed(hour: int) -> void:
	_update_hour()
	AudioManager.play_sfx("hour_bell")

func _on_night_started(night: int) -> void:
	_update_night()
	_update_difficulty()

func _on_coins_changed(amount: int) -> void:
	# Atualizar display de moedas se houver
	pass

func _on_power_changed(percent: float) -> void:
	_update_power()

func _on_power_out() -> void:
	_show_critical_warning("POWER OUT!")
	AudioManager.play_sfx("power_out")

func _show_game_over() -> void:
	# Overlay de game over
	var overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.8)
	overlay.rect_min_size = get_viewport_rect().size
	overlay.z_index = 200
	add_child(overlay)
	
	var label = Label.new()
	label.text = "GAME OVER"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.theme_override_font_sizes.font_size = 72
	label.add_theme_color_override("font_color", Color(1, 0, 0, 1))
	label.anchors_preset = Control.PRESET_FULL_RECT
	overlay.add_child(label)
	
	# Animação de entrada
	overlay.modulate = Color(1, 1, 1, 0)
	var tween = create_tween()
	tween.tween_property(overlay, "modulate:a", 1.0, 1.0)