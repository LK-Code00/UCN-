extends Node

## OfficeSystems - Sistemas do escritório (Portas, Dutos, Ventilação, Energia, Music Box)

class_name OfficeSystems

# ============================================================================
# SINAIS
# ============================================================================

signal power_changed(percent: float)
signal power_out()
signal door_state_changed(side: int, closed: bool)  # 0=left, 1=right
signal light_state_changed(side: int, on: bool)
signal duct_state_changed(side: int, sealed: bool)
signal ventilation_changed(active: bool)
signal music_box_changed(winding: float)
signal temperature_changed(temp: float)
signal audio_lure_activated(location: String)

# ============================================================================
# CONSTANTES DE CONSUMO (Baseado no UCN original)
# ============================================================================

# Consumo base por segundo (porcentagem da bateria)
const BASE_POWER_DRAIN = 0.5  # 0.5%/seg = 30%/min = 100% em ~3.3 min sem ações

# Consumo por ação (porcentagem/segundo enquanto ativo)
const DOOR_POWER_DRAIN = 5.0      # 5%/seg por porta fechada
const LIGHT_POWER_DRAIN = 3.0     # 3%/seg por luz de duto
const MONITOR_POWER_DRAIN = 2.0   # 2%/seg com monitor aberto
const VENT_POWER_DRAIN = 1.5      # 1.5%/seg ventilação ativa
const HEATER_POWER_DRAIN = 2.5    # 2.5%/seg aquecedor
const AUDIO_LURE_COST = 2.0       # 2% por uso

# Limites
const MIN_POWER = 0.0
const MAX_POWER = 100.0
const CRITICAL_POWER = 10.0

# Music Box
const MUSIC_BOX_MAX_WINDING = 100.0
const MUSIC_BOX_DRAIN_RATE = 2.0  # %/seg quando não sendo carregada
const MUSIC_BOX_WIND_RATE = 10.0  # %/seg quando carregando

# Ventilação/Temperatura
const MAX_TEMPERATURE = 100.0
const BASE_TEMP_RISE = 0.5  # °C/seg
const VENT_COOL_RATE = 2.0  # °C/seg

# ============================================================================
# ESTADO
# ============================================================================

var _power: float = MAX_POWER
var _power_drain_rate: float = BASE_POWER_DRAIN

# Portas
var _door_left_closed: bool = false
var _door_right_closed: bool = false

# Luzes de duto
var _light_left_on: bool = false
var _light_right_on: bool = false

# Dutos selados (mecânica extra do Plus)
var _duct_left_sealed: bool = false
var _duct_right_sealed: bool = false

# Ventilação
var _ventilation_active: bool = false
var _heater_active: bool = false

# Music Box
var _music_box_winding: float = MUSIC_BOX_MAX_WINDING
var _winding_music_box: bool = false

# Temperatura
var _temperature: float = 20.0

# Audio Lure
var _audio_lure_location: String = ""
var _audio_lure_timer: float = 0.0
const AUDIO_LURE_DURATION = 10.0

# Timers
var _power_out_timer: float = 0.0
const POWER_OUT_GRACE_PERIOD = 3.0  # Segundos após 0% antes do jumpscare

# Referências visuais
var _door_left_node: Node2D = null
var _door_right_node: Node2D = null
var _door_left_light: Node2D = null
var _door_right_light: Node2D = null
var _duct_left_light: Node2D = null
var _duct_right_light: Node2D = null
var _duct_left_anim: Node2D = null
var _duct_right_anim: Node2D = null
var _power_meter: ProgressBar = null
var _hour_label: Label = null

# ============================================================================
# INICIALIZAÇÃO
# ============================================================================

func _ready() -> void:
	# Buscar referências dos nós visuais
	_door_left_node = get_node_or_null("../Doors/DoorLeft")
	_door_right_node = get_node_or_null("../Doors/DoorRight")
	_door_left_light = get_node_or_null("../Doors/DoorLeftLight")
	_door_right_light = get_node_or_null("../Doors/DoorRightLight")
	_duct_left_light = get_node_or_null("../Ducts/DuctLeft/DuctLeftLight")
	_duct_right_light = get_node_or_null("../Ducts/DuctRight/DuctRightLight")
	_duct_left_anim = get_node_or_null("../Ducts/DuctLeft/DuctLeftAnimatronic")
	_duct_right_anim = get_node_or_null("../Ducts/DuctRight/DuctRightAnimatronic")
	_power_meter = get_node_or_null("../PowerMeter")
	_hour_label = get_node_or_null("../HourDisplay")
	
	_reset_systems()

func _reset_systems() -> void:
	_power = MAX_POWER
	_power_drain_rate = BASE_POWER_DRAIN
	
	_door_left_closed = false
	_door_right_closed = false
	_light_left_on = false
	_light_right_on = false
	_duct_left_sealed = false
	_duct_right_sealed = false
	_ventilation_active = false
	_heater_active = false
	_music_box_winding = MUSIC_BOX_MAX_WINDING
	_winding_music_box = false
	_temperature = 20.0
	_audio_lure_location = ""
	_audio_lure_timer = 0.0
	_power_out_timer = 0.0
	
	_update_visuals()

# ============================================================================
# LOOP PRINCIPAL
# ============================================================================

func _process(delta: float) -> void:
	if not GameManager.is_playing():
		return
	
	_update_power(delta)
	_update_music_box(delta)
	_update_temperature(delta)
	_update_audio_lure(delta)
	_update_visuals()
	_check_power_out()

func _update_power(delta: float) -> void:
	var drain = BASE_POWER_DRAIN
	
	# Portas
	if _door_left_closed:
		drain += DOOR_POWER_DRAIN
	if _door_right_closed:
		drain += DOOR_POWER_DRAIN
	
	# Luzes
	if _light_left_on:
		drain += LIGHT_POWER_DRAIN
	if _light_right_on:
		drain += LIGHT_POWER_DRAIN
	
	# Dutos selados (consumo extra)
	if _duct_left_sealed:
		drain += 1.0
	if _duct_right_sealed:
		drain += 1.0
	
	# Monitor
	if CameraSystem.is_monitor_open():
		drain += MONITOR_POWER_DRAIN
	
	# Ventilação
	if _ventilation_active:
		drain += VENT_POWER_DRAIN
	if _heater_active:
		drain += HEATER_POWER_DRAIN
	
	_power_drain_rate = drain
	_power = max(MIN_POWER, _power - drain * delta)
	
	power_changed.emit(_power)
	
	if _power_meter:
		_power_meter.value = _power

func _update_music_box(delta: float) -> void:
	if _winding_music_box:
		_music_box_winding = min(MUSIC_BOX_MAX_WINDING, _music_box_winding + MUSIC_BOX_WIND_RATE * delta)
	else:
		_music_box_winding = max(0.0, _music_box_winding - MUSIC_BOX_DRAIN_RATE * delta)
	
	music_box_changed.emit(_music_box_winding / MUSIC_BOX_MAX_WINDING)

func _update_temperature(delta: float) -> void:
	var temp_change = BASE_TEMP_RISE * delta
	
	if _ventilation_active:
		temp_change -= VENT_COOL_RATE * delta
	if _heater_active:
		temp_change += VENT_COOL_RATE * delta  # Aquecedor aumenta temp
	
	_temperature = clamp(_temperature + temp_change, 0.0, MAX_TEMPERATURE)
	temperature_changed.emit(_temperature / MAX_TEMPERATURE)

func _update_audio_lure(delta: float) -> void:
	if _audio_lure_timer > 0:
		_audio_lure_timer -= delta
		if _audio_lure_timer <= 0:
			_audio_lure_location = ""

func _check_power_out() -> void:
	if _power <= MIN_POWER:
		_power_out_timer += get_process_delta_time()
		if _power_out_timer >= POWER_OUT_GRACE_PERIOD:
			power_out.emit()
			_power_out_timer = 0.0
	else:
		_power_out_timer = 0.0

# ============================================================================
# CONTROLES - PORTAS
# ============================================================================

func toggle_door_left() -> void:
	_door_left_closed = not _door_left_closed
	_play_door_sound(_door_left_closed)
	door_state_changed.emit(0, _door_left_closed)
	_update_door_visual(0)

func toggle_door_right() -> void:
	_door_right_closed = not _door_right_closed
	_play_door_sound(_door_right_closed)
	door_state_changed.emit(1, _door_right_closed)
	_update_door_visual(1)

func set_door_left(closed: bool) -> void:
	if _door_left_closed != closed:
		_door_left_closed = closed
		_play_door_sound(closed)
		door_state_changed.emit(0, closed)
		_update_door_visual(0)

func set_door_right(closed: bool) -> void:
	if _door_right_closed != closed:
		_door_right_closed = closed
		_play_door_sound(closed)
		door_state_changed.emit(1, closed)
		_update_door_visual(1)

func is_door_closed(side: int) -> bool:
	return _door_left_closed if side == 0 else _door_right_closed

func is_door_left_closed() -> bool:
	return _door_left_closed

func is_door_right_closed() -> bool:
	return _door_right_closed

func _play_door_sound(closing: bool) -> void:
	var sound = "door_close" if closing else "door_open"
	AudioManager.play_sfx(sound)

func _update_door_visual(side: int) -> void:
	var door = _door_left_node if side == 0 else _door_right_node
	var light = _door_left_light if side == 0 else _door_right_light
	var closed = _door_left_closed if side == 0 else _door_right_closed
	
	if door and door is AnimatedSprite2D:
		var anim = "left_" if side == 0 else "right_"
		anim += "closed" if closed else "open"
		door.animation = anim
	
	if light:
		light.visible = true
		light.modulate = Color(1, 0, 0, 1) if closed else Color(0, 1, 0, 1)  # Vermelho=fechada, Verde=aberta

func _update_visuals() -> void:
	_update_door_visual(0)
	_update_door_visual(1)
	
	# Luzes de duto
	if _duct_left_light:
		_duct_left_light.visible = _light_left_on
	if _duct_right_light:
		_duct_right_light.visible = _light_right_on

# ============================================================================
# CONTROLES - LUZES DE DUTO
# ============================================================================

func toggle_light_left() -> void:
	_light_left_on = not _light_left_on
	light_state_changed.emit(0, _light_left_on)

func toggle_light_right() -> void:
	_light_right_on = not _light_right_on
	light_state_changed.emit(1, _light_right_on)

func set_light_left(on: bool) -> void:
	_light_left_on = on
	light_state_changed.emit(0, on)

func set_light_right(on: bool) -> void:
	_light_right_on = on
	light_state_changed.emit(1, on)

func is_light_on(side: int) -> bool:
	return _light_left_on if side == 0 else _light_right_on

# ============================================================================
# CONTROLES - DUTOS SELADOS (Plus mechanic)
# ============================================================================

func toggle_duct_left() -> void:
	_duct_left_sealed = not _duct_left_sealed
	duct_state_changed.emit(0, _duct_left_sealed)

func toggle_duct_right() -> void:
	_duct_right_sealed = not _duct_right_sealed
	duct_state_changed.emit(1, _duct_right_sealed)

func is_duct_sealed(side: int) -> bool:
	return _duct_left_sealed if side == 0 else _duct_right_sealed

# ============================================================================
# CONTROLES - VENTILAÇÃO E AQUECEDOR
# ============================================================================

func set_ventilation(active: bool) -> void:
	_ventilation_active = active
	ventilation_changed.emit(active)

func set_heater(active: bool) -> void:
	_heater_active = active

func get_ventilation_active() -> bool:
	return _ventilation_active

func get_heater_active() -> bool:
	return _heater_active

# ============================================================================
# CONTROLES - MUSIC BOX
# ============================================================================

func wind_music_box(winding: bool) -> void:
	_winding_music_box = winding

func get_music_box_progress() -> float:
	return _music_box_winding / MUSIC_BOX_MAX_WINDING

func get_music_box_winding() -> float:
	return _music_box_winding

# ============================================================================
# CONTROLES - AUDIO LURE
# ============================================================================

func activate_audio_lure(location: String) -> bool:
	if _power < AUDIO_LURE_COST:
		return false
	
	_power -= AUDIO_LURE_COST
	_audio_lure_location = location
	_audio_lure_timer = AUDIO_LURE_DURATION
	
	audio_lure_activated.emit(location)
	AudioManager.play_sfx("audio_lure")
	return true

func get_audio_lure_location() -> String:
	if _audio_lure_timer > 0:
		return _audio_lure_location
	return ""

# ============================================================================
# TEMPERATURA
# ============================================================================

func get_temperature() -> float:
	return _temperature

func get_temperature_normalized() -> float:
	return _temperature / MAX_TEMPERATURE

# ============================================================================
# ENERGIA
# ============================================================================

func get_power() -> float:
	return _power

func get_power_normalized() -> float:
	return _power / MAX_POWER

func get_power_drain_rate() -> float:
	return _power_drain_rate

func add_power(amount: float) -> void:
	_power = clamp(_power + amount, MIN_POWER, MAX_POWER)
	power_changed.emit(_power)

# ============================================================================
# ANIMATRÔNICOS NOS DUTOS (Visual)
# ============================================================================

func show_animatronic_in_duct(side: int, character_id: String) -> void:
	var anim = _duct_left_anim if side == 0 else _duct_right_anim
	if anim and anim is AnimatedSprite2D:
		# Carregar sprite do personagem
		var sprite_path = "res://assets/sprites/animatronics/%s/duct.tres" % character_id
		var frames = ResourceLoader.load(sprite_path)
		if frames:
			anim.frames = frames
			anim.animation = "idle"
		anim.visible = true
		AudioManager.play_sfx("duct_step", Vector2(side * 1000 - 500, 0))

func hide_animatronic_in_duct(side: int) -> void:
	var anim = _duct_left_anim if side == 0 else _duct_right_anim
	if anim:
		anim.visible = false

# ============================================================================
# GETTERS PARA ANIMATRONICMANAGER
# ============================================================================

func get_door_state(side: int) -> bool:
	return is_door_closed(side)

func get_light_state(side: int) -> bool:
	return is_light_on(side)

func get_duct_state(side: int) -> bool:
	return is_duct_sealed(side)